import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '/services/garden_integrations_ai_service.dart';
import '/services/translation/translation_mixin.dart';

/// Garden Integration Features Screen
///
/// Real-time Cloud-Synced Analytics Dashboard powered by:
/// - Firebase Firestore: Real-time database with live updates
/// - Gemini 2.0 Flash AI: Intelligent expense optimization and insights
///
/// Features:
/// 1. EXPENSE TRACKER
///    - Add/delete expenses with instant cloud sync
///    - Real-time expense monitoring across devices
///    - AI-powered expense optimization suggestions
///    - Category-wise expense breakdown
///
/// 2. CARBON FOOTPRINT CALCULATOR
///    - Live carbon savings tracking
///    - Environmental impact metrics
///    - AI sustainability improvement tips
///    - Real-time biodiversity monitoring
///
/// 3. PRODUCE SAVINGS ESTIMATOR
///    - ROI calculations with live data
///    - Monthly savings projections
///    - AI budget forecasting
///    - Harvest value tracking
///
/// All data syncs in real-time via Firestore listeners.
/// Demo data provides fallback for offline/testing scenarios.
class GardenIntegrationsScreen extends StatefulWidget {
  const GardenIntegrationsScreen({super.key});

  @override
  State<GardenIntegrationsScreen> createState() =>
      _GardenIntegrationsScreenState();
}

class _GardenIntegrationsScreenState extends State<GardenIntegrationsScreen>
    with SingleTickerProviderStateMixin, TranslationMixin {
  late TabController _tabController;

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  static const String _expensesCollection = 'garden_integrations_expenses';
  static const String _statsCollection = 'garden_integrations_stats';

  List<Expense> _expenses = [];
  Map<String, dynamic> _gardenStats = {};
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _setupRealtimeStreams();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  void _setupRealtimeStreams() {
    // Real-time listener for expenses with error handling
    _firestore
        .collection(_expensesCollection)
        .orderBy('timestamp', descending: true)
        .limit(100) // Limit to prevent excessive data loading
        .snapshots()
        .listen(
          (snapshot) {
            if (mounted) {
              setState(() {
                _expenses = snapshot.docs.map((doc) {
                  final data = doc.data();
                  data['id'] = doc.id;
                  return Expense.fromJson(data);
                }).toList();
                _loading = false;
              });
            }
          },
          onError: (error) {
            debugPrint('⚠️ Firestore expenses error: $error');
            // Use demo data on error (helpful for testing without backend)
            if (mounted) {
              setState(() {
                _expenses = _getDemoExpenses();
                _loading = false;
              });
            }
          },
        );

    // Real-time listener for garden stats with error handling
    _firestore
        .collection(_statsCollection)
        .doc('current')
        .snapshots()
        .listen(
          (snapshot) {
            if (mounted) {
              if (snapshot.exists) {
                setState(() {
                  _gardenStats = snapshot.data() ?? _getDefaultStats();
                  _loading = false;
                });
              } else {
                // Initialize default stats in Firestore if document doesn't exist
                _initializeDefaultStats();
              }
            }
          },
          onError: (error) {
            debugPrint('⚠️ Firestore stats error: $error');
            // Use default stats on error (helpful for testing without backend)
            if (mounted) {
              setState(() {
                _gardenStats = _getDefaultStats();
                _loading = false;
              });
            }
          },
        );

    // Set loading to false after a timeout to prevent infinite loading
    Future.delayed(const Duration(seconds: 2), () {
      if (mounted && _loading) {
        setState(() {
          _loading = false;
          if (_expenses.isEmpty) {
            _expenses = _getDemoExpenses();
          }
          if (_gardenStats.isEmpty) {
            _gardenStats = _getDefaultStats();
          }
        });
      }
    });
  }

  /// Initialize default stats in Firestore for new users
  Future<void> _initializeDefaultStats() async {
    try {
      final defaultStats = _getDefaultStats();
      defaultStats['timestamp'] = FieldValue.serverTimestamp();

      await _firestore
          .collection(_statsCollection)
          .doc('current')
          .set(defaultStats);

      if (mounted) {
        setState(() {
          _gardenStats = defaultStats;
          _loading = false;
        });
      }
    } catch (e) {
      debugPrint('⚠️ Error initializing default stats: $e');
      if (mounted) {
        setState(() {
          _gardenStats = _getDefaultStats();
          _loading = false;
        });
      }
    }
  }

  Map<String, dynamic> _getDefaultStats() {
    return {
      'gardenSize': 50.0,
      'plantCount': 12,
      'monthlyHarvestValue': 3500.0, // INR
      'waterSaved': 2400,
      'plasticAvoided': 15,
      'insectSpecies': 12,
    };
  }

  List<Expense> _getDemoExpenses() {
    return [
      Expense(
        id: 'demo1',
        description: 'Tomato Seeds',
        amount: 150.0,
        category: 'Seeds',
        date: DateTime.now()
            .subtract(const Duration(days: 30))
            .toString()
            .split(' ')[0],
      ),
      Expense(
        id: 'demo2',
        description: 'Garden Spade',
        amount: 450.0,
        category: 'Tools',
        date: DateTime.now()
            .subtract(const Duration(days: 25))
            .toString()
            .split(' ')[0],
      ),
      Expense(
        id: 'demo3',
        description: 'Organic Fertilizer',
        amount: 320.0,
        category: 'Fertilizer',
        date: DateTime.now()
            .subtract(const Duration(days: 15))
            .toString()
            .split(' ')[0],
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F5),
      body: CustomScrollView(
        slivers: [
          _buildAppBar(),
          SliverToBoxAdapter(child: _buildTabBar()),
          SliverFillRemaining(
            child: TabBarView(
              controller: _tabController,
              children: [
                _buildExpenseTab(),
                _buildCarbonTab(),
                _buildSavingsTab(),
              ],
            ),
          ),
        ],
      ),
      floatingActionButton: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          FloatingActionButton(
            onPressed: _showAIAssistant,
            backgroundColor: const Color(0xFF6A1B9A),
            heroTag: 'ai_assistant',
            child: const Icon(Icons.psychology),
          ),
          if (_tabController.index == 0) ...[
            const SizedBox(height: 12),
            FloatingActionButton.extended(
              onPressed: _addExpense,
              icon: const Icon(Icons.add),
              label: Text(tr('Add Expense')),
              backgroundColor: const Color(0xFF00897B),
              heroTag: 'add_expense',
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildAppBar() {
    return SliverAppBar(
      expandedHeight: 140,
      pinned: true,
      backgroundColor: const Color(0xFF00897B),
      flexibleSpace: FlexibleSpaceBar(
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              tr('Garden Analytics'),
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(width: 8),
            // Real-time sync indicator
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: Colors.green[400],
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.cloud_done, size: 12, color: Colors.white),
                  const SizedBox(width: 4),
                  Text(
                    tr('Live'),
                    style: const TextStyle(fontSize: 10, color: Colors.white),
                  ),
                ],
              ),
            ),
          ],
        ),
        background: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [const Color(0xFF00897B), const Color(0xFF00695C)],
            ),
          ),
          child: const Center(
            child: Icon(Icons.analytics, size: 60, color: Colors.white30),
          ),
        ),
      ),
    );
  }

  Widget _buildTabBar() {
    return Container(
      color: Colors.white,
      child: TabBar(
        controller: _tabController,
        labelColor: const Color(0xFF00897B),
        unselectedLabelColor: Colors.grey,
        indicatorColor: const Color(0xFF00897B),
        tabs: [
          Tab(text: tr('Expenses'), icon: const Icon(Icons.attach_money)),
          Tab(text: tr('Carbon'), icon: const Icon(Icons.eco)),
          Tab(text: tr('Savings'), icon: const Icon(Icons.savings)),
        ],
      ),
    );
  }

  Widget _buildExpenseTab() {
    if (_loading) return const Center(child: CircularProgressIndicator());

    final totalExpenses = _expenses.fold<double>(
      0,
      (total, e) => total + e.amount,
    );

    return Column(
      children: [
        // AI Analysis Button
        if (_expenses.isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _showExpenseOptimization,
                icon: const Icon(Icons.auto_awesome),
                label: Text(tr('AI Expense Analysis')),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF6A1B9A),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.all(16),
                ),
              ),
            ),
          ),
        // Summary card
        Card(
          margin: const EdgeInsets.all(16),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                Text(
                  tr('Total Expenses'),
                  style: const TextStyle(fontSize: 16, color: Colors.grey),
                ),
                const SizedBox(height: 8),
                Text(
                  '₹${totalExpenses.toStringAsFixed(0)}',
                  style: const TextStyle(
                    fontSize: 36,
                    fontWeight: FontWeight.bold,
                    color: Colors.red,
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _buildStatItem(tr('Seeds'), _getCategoryTotal('Seeds')),
                    _buildStatItem(tr('Tools'), _getCategoryTotal('Tools')),
                    _buildStatItem(tr('Soil'), _getCategoryTotal('Soil')),
                    _buildStatItem(tr('Other'), _getCategoryTotal('Other')),
                  ],
                ),
              ],
            ),
          ),
        ),

        // Expense list
        Expanded(
          child: _expenses.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.receipt_long,
                        size: 80,
                        color: Colors.grey[400],
                      ),
                      const SizedBox(height: 16),
                      Text(
                        tr('No expenses yet'),
                        style: const TextStyle(fontSize: 18),
                      ),
                      const SizedBox(height: 8),
                      Text(tr('Tap + to add your first expense')),
                    ],
                  ),
                )
              : ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: _expenses.length,
                  separatorBuilder: (context, index) =>
                      const SizedBox(height: 8),
                  itemBuilder: (context, index) {
                    final expense = _expenses[index];
                    return _buildExpenseCard(expense, index);
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildCarbonTab() {
    // Calculate carbon footprint using real-time garden stats
    final gardenSize = _gardenStats['gardenSize'] ?? 50.0;
    final carbonSaved = gardenSize * 0.5; // 0.5 kg CO2 per sq ft per year
    final treesEquivalent = (carbonSaved / 21).toStringAsFixed(
      1,
    ); // 21 kg per tree/year
    final waterSaved = _gardenStats['waterSaved'] ?? 2400;
    final plasticAvoided = _gardenStats['plasticAvoided'] ?? 15;
    final insectSpecies = _gardenStats['insectSpecies'] ?? 12;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          color: Colors.green[50],
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                const Icon(Icons.eco, size: 60, color: Colors.green),
                const SizedBox(height: 16),
                Text(
                  tr('Carbon Footprint Reduction'),
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  '${carbonSaved.toStringAsFixed(0)} kg CO₂',
                  style: const TextStyle(
                    fontSize: 36,
                    fontWeight: FontWeight.bold,
                    color: Colors.green,
                  ),
                ),
                Text(
                  tr('saved per year'),
                  style: const TextStyle(color: Colors.grey),
                ),
                const SizedBox(height: 16),
                Text(
                  tr(
                    '= {trees} trees planted',
                  ).replaceAll('{trees}', treesEquivalent),
                  style: const TextStyle(
                    fontSize: 16,
                    fontStyle: FontStyle.italic,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  tr(
                    'Garden size: {size} sq ft',
                  ).replaceAll('{size}', gardenSize.toStringAsFixed(0)),
                  style: const TextStyle(fontSize: 14, color: Colors.grey),
                ),
              ],
            ),
          ),
        ),

        const SizedBox(height: 16),
        Text(
          tr('How Your Garden Helps'),
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),

        _buildCarbonCard(
          tr('No Transportation'),
          tr('Eliminates food miles from farm to store'),
          '${(carbonSaved * 0.4).toStringAsFixed(0)} kg CO₂',
          Icons.local_shipping,
        ),
        _buildCarbonCard(
          tr('No Packaging'),
          tr('Reduces plastic and packaging waste'),
          '${(carbonSaved * 0.3).toStringAsFixed(0)} kg CO₂',
          Icons.inventory_2,
        ),
        _buildCarbonCard(
          tr('Carbon Sequestration'),
          tr('Plants absorb CO₂ from atmosphere'),
          '${(carbonSaved * 0.3).toStringAsFixed(0)} kg CO₂',
          Icons.nature,
        ),

        const SizedBox(height: 16),
        Text(
          tr('Environmental Impact'),
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),

        _buildImpactCard(
          tr('Water Saved'),
          '${waterSaved.toString().replaceAllMapped(RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'), (Match m) => '${m[1]},')} gallons/year',
          Icons.water_drop,
          Colors.blue,
        ),
        _buildImpactCard(
          tr('Plastic Avoided'),
          tr('{plastic} lbs/year').replaceAll('{plastic}', '$plasticAvoided'),
          Icons.delete,
          Colors.orange,
        ),
        _buildImpactCard(
          tr('Biodiversity'),
          tr(
            '+{species} insect species',
          ).replaceAll('{species}', '$insectSpecies'),
          Icons.bug_report,
          Colors.purple,
        ),

        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: ElevatedButton.icon(
                onPressed: _showCarbonImprovementTips,
                icon: const Icon(Icons.auto_awesome),
                label: Text(tr('AI Sustainability Tips')),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF6A1B9A),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.all(16),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: ElevatedButton.icon(
                onPressed: _showSustainabilityScore,
                icon: const Icon(Icons.eco),
                label: Text(tr('Sustainability Score')),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF4A148C),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.all(16),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        ElevatedButton.icon(
          onPressed: _updateGardenStats,
          icon: const Icon(Icons.edit),
          label: Text(tr('Update Garden Stats')),
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.green,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.all(16),
          ),
        ),
      ],
    );
  }

  Widget _buildSavingsTab() {
    final totalExpenses = _expenses.fold<double>(
      0,
      (total, e) => total + e.amount,
    );
    final monthlyExpenses = _expenses.isEmpty ? 0.0 : totalExpenses / 12;

    final monthlyHarvest = _gardenStats['monthlyHarvestValue'] ?? 85.0;
    final monthlySavings = monthlyHarvest - monthlyExpenses;
    final yearlyROI = monthlyExpenses > 0
        ? ((monthlyHarvest * 12) / (monthlyExpenses * 12) * 100)
        : 0.0;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          color: Colors.amber[50],
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                const Icon(Icons.savings, size: 60, color: Colors.amber),
                const SizedBox(height: 16),
                Text(
                  tr('Monthly Savings'),
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  '₹${monthlySavings.toStringAsFixed(0)}',
                  style: TextStyle(
                    fontSize: 36,
                    fontWeight: FontWeight.bold,
                    color: monthlySavings > 0 ? Colors.green : Colors.red,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  tr(
                    'ROI: {roi}%',
                  ).replaceAll('{roi}', yearlyROI.toStringAsFixed(0)),
                  style: const TextStyle(fontSize: 16, color: Colors.grey),
                ),
              ],
            ),
          ),
        ),

        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      const Icon(Icons.shopping_cart, color: Colors.red),
                      const SizedBox(height: 8),
                      Text(
                        tr('Expenses'),
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      Text(
                        '₹${monthlyExpenses.toStringAsFixed(0)}/mo',
                        style: const TextStyle(color: Colors.red),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      const Icon(Icons.agriculture, color: Colors.green),
                      const SizedBox(height: 8),
                      Text(
                        tr('Harvest Value'),
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      Text(
                        '₹${monthlyHarvest.toStringAsFixed(0)}/mo',
                        style: const TextStyle(color: Colors.green),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),

        const SizedBox(height: 16),
        Text(
          tr('Typical Savings by Produce'),
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),

        _buildSavingsCard(
          tr('Tomatoes'),
          tr('Save ₹3600/year'),
          tr('2.5 kg/month @ ₹60/kg savings'),
        ),
        _buildSavingsCard(
          tr('Lettuce'),
          tr('Save ₹4800/year'),
          tr('Weekly harvest @ ₹80/kg savings'),
        ),
        _buildSavingsCard(
          tr('Herbs'),
          tr('Save ₹9600/year'),
          tr('Basil alone saves ₹800/month'),
        ),
        _buildSavingsCard(
          tr('Peppers'),
          tr('Save ₹2400/year'),
          tr('1.5 kg/month @ ₹70/kg savings'),
        ),

        const SizedBox(height: 16),
        Card(
          color: Colors.green[50],
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                const Icon(Icons.trending_up, color: Colors.green, size: 40),
                const SizedBox(height: 12),
                Text(
                  tr('First Year ROI'),
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  tr(
                    'Most gardens break even in year 1-2. By year 3, you\'re saving 300-500% of investment!',
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),

        const SizedBox(height: 16),
        ElevatedButton.icon(
          onPressed: _showSavingsForecast,
          icon: const Icon(Icons.auto_awesome),
          label: Text(tr('AI ROI & Budget Forecast')),
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF6A1B9A),
            foregroundColor: Colors.white,
            padding: const EdgeInsets.all(16),
          ),
        ),
        const SizedBox(height: 12),
        ElevatedButton.icon(
          onPressed: _updateHarvestValue,
          icon: const Icon(Icons.edit),
          label: Text(tr('Update Monthly Harvest Value')),
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.amber[700],
            foregroundColor: Colors.white,
            padding: const EdgeInsets.all(16),
          ),
        ),
      ],
    );
  }

  Widget _buildStatItem(String label, double amount) {
    return Column(
      children: [
        Text(
          '₹${amount.toStringAsFixed(0)}',
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        Text(label, style: const TextStyle(fontSize: 12, color: Colors.grey)),
      ],
    );
  }

  double _getCategoryTotal(String category) {
    return _expenses
        .where((e) => e.category == category)
        .fold<double>(0, (total, e) => total + e.amount);
  }

  Widget _buildExpenseCard(Expense expense, int index) {
    final icons = {
      'Seeds': Icons.spa,
      'Tools': Icons.build,
      'Soil': Icons.terrain,
      'Fertilizer': Icons.science,
      'Other': Icons.more_horiz,
    };

    final colors = {
      'Seeds': Colors.green,
      'Tools': Colors.blue,
      'Soil': Colors.brown,
      'Fertilizer': Colors.purple,
      'Other': Colors.grey,
    };

    return Card(
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: colors[expense.category]?.withValues(alpha: 0.1),
          child: Icon(icons[expense.category], color: colors[expense.category]),
        ),
        title: Text(
          expense.description,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Text('${expense.category} • ${expense.date}'),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '₹${expense.amount.toStringAsFixed(0)}',
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: Colors.red,
              ),
            ),
            IconButton(
              icon: const Icon(Icons.delete_outline, color: Colors.red),
              onPressed: () => _deleteExpense(index),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCarbonCard(
    String title,
    String description,
    String amount,
    IconData icon,
  ) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: Icon(icon, color: Colors.green, size: 32),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Text(description),
        trailing: Text(
          amount,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            color: Colors.green,
          ),
        ),
      ),
    );
  }

  Widget _buildImpactCard(
    String title,
    String value,
    IconData icon,
    Color color,
  ) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: Icon(icon, color: color),
        title: Text(title),
        trailing: Text(
          value,
          style: TextStyle(fontWeight: FontWeight.bold, color: color),
        ),
      ),
    );
  }

  Widget _buildSavingsCard(String item, String savings, String details) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        title: Text(item, style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Text(details, style: const TextStyle(fontSize: 12)),
        trailing: Text(
          savings,
          style: const TextStyle(
            color: Colors.green,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }

  Future<void> _addExpense() async {
    final result = await showDialog<Expense>(
      context: context,
      builder: (context) => const AddExpenseDialog(),
    );

    if (result != null) {
      try {
        // Add to Firestore with real-time sync
        await _firestore.collection(_expensesCollection).add({
          'description': result.description,
          'amount': result.amount,
          'category': result.category,
          'date': result.date,
          'timestamp': FieldValue.serverTimestamp(),
        });

        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(tr('💰 Expense added and synced to cloud!')),
            backgroundColor: Colors.green,
            duration: const Duration(seconds: 2),
          ),
        );
      } catch (e) {
        debugPrint('Error adding expense: $e');
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              tr(
                '❌ Failed to add expense: {error}',
              ).replaceAll('{error}', e.toString()),
            ),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 3),
          ),
        );
      }
    }
  }

  Future<void> _deleteExpense(int index) async {
    final expense = _expenses[index];
    final expenseId = expense.toJson()['id'] as String?;

    if (expenseId == null) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(tr('Delete Expense')),
        content: Text(tr('Are you sure you want to delete this expense?')),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(tr('Cancel')),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: Text(tr('Delete')),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      // Delete from Firestore with real-time sync
      await _firestore.collection(_expensesCollection).doc(expenseId).delete();

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(tr('🗑️ Expense deleted from cloud database')),
          backgroundColor: Colors.orange,
          duration: const Duration(seconds: 2),
        ),
      );
    } catch (e) {
      debugPrint('Error deleting expense: $e');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            tr(
              '❌ Failed to delete: {error}',
            ).replaceAll('{error}', e.toString()),
          ),
          backgroundColor: Colors.red,
          duration: const Duration(seconds: 3),
        ),
      );
    }
  }

  Future<void> _updateGardenStats() async {
    final gardenSize = _gardenStats['gardenSize'] ?? 50.0;
    final plantCount = _gardenStats['plantCount'] ?? 12;

    final sizeController = TextEditingController(text: gardenSize.toString());
    final plantController = TextEditingController(text: plantCount.toString());

    final result = await showDialog<Map<String, double>>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(tr('Update Garden Stats')),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: sizeController,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: tr('Garden Size (sq ft)'),
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: plantController,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: tr('Number of Plants'),
                border: const OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(tr('Cancel')),
          ),
          ElevatedButton(
            onPressed: () {
              final size = double.tryParse(sizeController.text) ?? gardenSize;
              final plants =
                  double.tryParse(plantController.text) ??
                  plantCount.toDouble();
              Navigator.pop(context, {
                'gardenSize': size,
                'plantCount': plants,
              });
            },
            child: Text(tr('Update')),
          ),
        ],
      ),
    );

    if (result != null) {
      try {
        // Check if document exists first
        final docSnapshot = await _firestore
            .collection(_statsCollection)
            .doc('current')
            .get();

        final updatedData = {
          'gardenSize': result['gardenSize'],
          'plantCount': result['plantCount']?.toInt(),
          'waterSaved': (result['gardenSize']! * 48)
              .toInt(), // 48 gal/sq ft/year
          'plasticAvoided': (result['gardenSize']! * 0.3).toInt(),
          'insectSpecies': (result['plantCount']! * 1.2).toInt(),
          'timestamp': FieldValue.serverTimestamp(),
        };

        if (docSnapshot.exists) {
          // Update existing document
          await _firestore
              .collection(_statsCollection)
              .doc('current')
              .update(updatedData);
        } else {
          // Create new document with all required fields
          updatedData['monthlyHarvestValue'] = 3500.0;
          await _firestore
              .collection(_statsCollection)
              .doc('current')
              .set(updatedData);
        }

        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(tr('✅ Garden stats updated in real-time!')),
            backgroundColor: Colors.green,
            duration: const Duration(seconds: 2),
          ),
        );
      } catch (e) {
        debugPrint('Error updating stats: $e');
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              tr(
                '❌ Update failed: {error}',
              ).replaceAll('{error}', e.toString()),
            ),
            backgroundColor: Colors.red,
          ),
        );
      }
    }

    sizeController.dispose();
    plantController.dispose();
  }

  Future<void> _updateHarvestValue() async {
    final currentValue = _gardenStats['monthlyHarvestValue'] ?? 3500.0;
    final controller = TextEditingController(text: currentValue.toString());

    final result = await showDialog<double>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(tr('Update Monthly Harvest Value')),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: controller,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: tr('Monthly Harvest Value (₹)'),
                border: const OutlineInputBorder(),
                prefixText: '₹',
                helperText: tr(
                  'Enter estimated monthly harvest value in rupees',
                ),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(tr('Cancel')),
          ),
          ElevatedButton(
            onPressed: () {
              final value = double.tryParse(controller.text) ?? currentValue;
              Navigator.pop(context, value);
            },
            child: Text(tr('Update')),
          ),
        ],
      ),
    );

    if (result != null) {
      try {
        // Check if document exists first
        final docSnapshot = await _firestore
            .collection(_statsCollection)
            .doc('current')
            .get();

        if (docSnapshot.exists) {
          // Update existing document
          await _firestore.collection(_statsCollection).doc('current').update({
            'monthlyHarvestValue': result,
            'timestamp': FieldValue.serverTimestamp(),
          });
        } else {
          // Create new document with all required fields
          final defaultStats = _getDefaultStats();
          defaultStats['monthlyHarvestValue'] = result;
          defaultStats['timestamp'] = FieldValue.serverTimestamp();
          await _firestore
              .collection(_statsCollection)
              .doc('current')
              .set(defaultStats);
        }

        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(tr('✅ Harvest value updated in real-time!')),
            backgroundColor: Colors.green,
            duration: const Duration(seconds: 2),
          ),
        );
      } catch (e) {
        debugPrint('Error updating harvest value: $e');
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              tr(
                '❌ Update failed: {error}',
              ).replaceAll('{error}', e.toString()),
            ),
            backgroundColor: Colors.red,
          ),
        );
      }
    }

    controller.dispose();
  }

  // AI FEATURES METHODS

  void _showAIAssistant() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => AIGardenAssistantDialog(
        expenses: _expenses.map((e) => e.toJson()).toList(),
        gardenStats: _gardenStats,
      ),
    );
  }

  void _showExpenseOptimization() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => AIExpenseOptimizationDialog(
        expenses: _expenses.map((e) => e.toJson()).toList(),
        gardenSize: _gardenStats['gardenSize'] ?? 50.0,
      ),
    );
  }

  void _showCarbonImprovementTips() {
    final gardenSize = _gardenStats['gardenSize'] ?? 50.0;
    final carbonSaved = gardenSize * 0.5;
    final plantCount = _gardenStats['plantCount'] ?? 12;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => AICarbonImprovementDialog(
        gardenSize: gardenSize,
        carbonSaved: carbonSaved,
        plantCount: plantCount,
      ),
    );
  }

  void _showSavingsForecast() {
    final totalExpenses = _expenses.fold<double>(
      0,
      (total, e) => total + e.amount,
    );
    final monthlyExpenses = _expenses.isEmpty ? 0.0 : totalExpenses / 12;
    final monthlyHarvest = _gardenStats['monthlyHarvestValue'] ?? 85.0;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => AISavingsForecastDialog(
        currentMonthlyExpenses: monthlyExpenses,
        currentMonthlyHarvest: monthlyHarvest,
        expenses: _expenses.map((e) => e.toJson()).toList(),
      ),
    );
  }

  void _showSustainabilityScore() {
    final gardenSize = _gardenStats['gardenSize'] ?? 50.0;
    final carbonSaved = gardenSize * 0.5;
    final waterSaved = _gardenStats['waterSaved'] ?? 2400;
    final plasticAvoided = _gardenStats['plasticAvoided'] ?? 15;
    final biodiversity = _gardenStats['insectSpecies'] ?? 12;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => AISustainabilityScoreDialog(
        gardenSize: gardenSize,
        carbonSaved: carbonSaved,
        waterSaved: waterSaved.toDouble(),
        plasticAvoided: plasticAvoided,
        biodiversityCount: biodiversity,
      ),
    );
  }
}

// Add Expense Dialog
class AddExpenseDialog extends StatefulWidget {
  const AddExpenseDialog({super.key});

  @override
  State<AddExpenseDialog> createState() => _AddExpenseDialogState();
}

class _AddExpenseDialogState extends State<AddExpenseDialog>
    with TranslationMixin {
  final _formKey = GlobalKey<FormState>();
  final _descController = TextEditingController();
  final _amountController = TextEditingController();
  String _selectedCategory = 'Seeds';

  @override
  void dispose() {
    _descController.dispose();
    _amountController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(tr('Add Expense')),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextFormField(
              controller: _descController,
              decoration: InputDecoration(
                labelText: tr('Description'),
                hintText: tr('Tomato seeds'),
              ),
              validator: (v) => v?.isEmpty == true ? tr('Required') : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _amountController,
              decoration: InputDecoration(
                labelText: tr('Amount'),
                prefixText: '\$',
              ),
              keyboardType: TextInputType.number,
              validator: (v) {
                if (v?.isEmpty == true) return tr('Required');
                if (double.tryParse(v!) == null) return tr('Invalid number');
                return null;
              },
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: _selectedCategory,
              decoration: InputDecoration(labelText: tr('Category')),
              items: ['Seeds', 'Tools', 'Soil', 'Fertilizer', 'Other']
                  .map((c) => DropdownMenuItem(value: c, child: Text(tr(c))))
                  .toList(),
              onChanged: (v) => setState(() => _selectedCategory = v!),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(tr('Cancel')),
        ),
        ElevatedButton(
          onPressed: () {
            if (_formKey.currentState!.validate()) {
              final expense = Expense(
                description: _descController.text,
                amount: double.parse(_amountController.text),
                category: _selectedCategory,
                date: DateTime.now().toString().split(' ')[0],
              );
              Navigator.pop(context, expense);
            }
          },
          child: Text(tr('Add')),
        ),
      ],
    );
  }
}

// Expense Data Model
class Expense {
  final String? id;
  final String description;
  final double amount;
  final String category;
  final String date;

  Expense({
    this.id,
    required this.description,
    required this.amount,
    required this.category,
    required this.date,
  });

  Map<String, dynamic> toJson() => {
    if (id != null) 'id': id,
    'description': description,
    'amount': amount,
    'category': category,
    'date': date,
  };

  factory Expense.fromJson(Map<String, dynamic> json) => Expense(
    id: json['id'],
    description: json['description'] ?? '',
    amount: (json['amount'] ?? 0).toDouble(),
    category: json['category'] ?? 'Other',
    date: json['date'] ?? DateTime.now().toString().split(' ')[0],
  );
}

// AI DIALOG WIDGETS

class AIGardenAssistantDialog extends StatefulWidget {
  final List<Map<String, dynamic>> expenses;
  final Map<String, dynamic> gardenStats;

  const AIGardenAssistantDialog({
    super.key,
    required this.expenses,
    required this.gardenStats,
  });

  @override
  State<AIGardenAssistantDialog> createState() =>
      _AIGardenAssistantDialogState();
}

class _AIGardenAssistantDialogState extends State<AIGardenAssistantDialog>
    with TranslationMixin {
  final TextEditingController _controller = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final List<Map<String, String>> _conversation = [];
  bool _isLoading = false;

  final List<String> _quickQuestions = [
    'How can I reduce my expenses?',
    'What is my best ROI strategy?',
    'How to improve carbon footprint?',
    'Suggest cost-saving alternatives',
    'Best plants for maximum savings',
  ];

  void _askQuestion(String question) async {
    if (question.trim().isEmpty) return;

    setState(() {
      _conversation.add({'role': 'user', 'message': question});
      _isLoading = true;
    });

    try {
      final context = {'expenses': widget.expenses, ...widget.gardenStats};
      final response =
          await GardenIntegrationsAIService.askQuestion(
            question: question,
            context: context,
          ).timeout(
            const Duration(seconds: 30),
            onTimeout: () =>
                throw Exception('AI request timed out. Please try again.'),
          );

      setState(() {
        _conversation.add({'role': 'assistant', 'message': response});
        _isLoading = false;
      });

      Future.delayed(const Duration(milliseconds: 100), () {
        if (_scrollController.hasClients) {
          _scrollController.animateTo(
            _scrollController.position.maxScrollExtent,
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeOut,
          );
        }
      });
    } catch (e) {
      final errorMessage = e.toString().contains('timeout')
          ? tr(
              '⏱️ Request timed out. AI is taking longer than usual. Please try again.',
            )
          : e.toString().contains('API key')
          ? tr(
              '🔑 AI service configuration issue. Please check API key settings.',
            )
          : e.toString().contains('network')
          ? tr(
              '📡 Network connection issue. Please check your internet connection.',
            )
          : tr(
              '❌ AI service temporarily unavailable. Error: {error}',
            ).replaceAll('{error}', e.toString());

      setState(() {
        _conversation.add({'role': 'assistant', 'message': errorMessage});
        _isLoading = false;
      });

      debugPrint('AI Question Error: $e');
    }

    _controller.clear();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: MediaQuery.of(context).size.height * 0.85,
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [Color(0xFF6A1B9A), Color(0xFF4A148C)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
            ),
            child: Row(
              children: [
                const Icon(Icons.psychology, color: Colors.white, size: 32),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        tr('AI Garden Assistant'),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        tr('Ask me anything about your garden analytics'),
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close, color: Colors.white),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
          ),
          if (_conversation.isEmpty)
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(
                      Icons.chat_bubble_outline,
                      size: 64,
                      color: Colors.grey,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      tr('Quick Questions'),
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 16),
                    ..._quickQuestions.map(
                      (q) => Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: OutlinedButton(
                          onPressed: () => _askQuestion(q),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: const Color(0xFF6A1B9A),
                            side: const BorderSide(color: Color(0xFF6A1B9A)),
                          ),
                          child: Text(tr(q)),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            )
          else
            Expanded(
              child: ListView.builder(
                controller: _scrollController,
                padding: const EdgeInsets.all(16),
                itemCount: _conversation.length,
                itemBuilder: (context, index) {
                  final msg = _conversation[index];
                  final isUser = msg['role'] == 'user';
                  return Align(
                    alignment: isUser
                        ? Alignment.centerRight
                        : Alignment.centerLeft,
                    child: Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      padding: const EdgeInsets.all(12),
                      constraints: BoxConstraints(
                        maxWidth: MediaQuery.of(context).size.width * 0.75,
                      ),
                      decoration: BoxDecoration(
                        color: isUser
                            ? const Color(0xFF6A1B9A)
                            : Colors.grey[200],
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        msg['message']!,
                        style: TextStyle(
                          color: isUser ? Colors.white : Colors.black87,
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          if (_isLoading)
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                  const SizedBox(width: 12),
                  Text(tr('AI is thinking...')),
                ],
              ),
            ),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.grey[100],
              border: Border(top: BorderSide(color: Colors.grey[300]!)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _controller,
                    decoration: InputDecoration(
                      hintText: tr('Ask a question...'),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(24),
                        borderSide: BorderSide.none,
                      ),
                      filled: true,
                      fillColor: Colors.white,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 12,
                      ),
                    ),
                    onSubmitted: _askQuestion,
                  ),
                ),
                const SizedBox(width: 8),
                FloatingActionButton(
                  onPressed: () => _askQuestion(_controller.text),
                  backgroundColor: const Color(0xFF6A1B9A),
                  mini: true,
                  child: const Icon(Icons.send),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class AIExpenseOptimizationDialog extends StatefulWidget {
  final List<Map<String, dynamic>> expenses;
  final double gardenSize;

  const AIExpenseOptimizationDialog({
    super.key,
    required this.expenses,
    required this.gardenSize,
  });

  @override
  State<AIExpenseOptimizationDialog> createState() =>
      _AIExpenseOptimizationDialogState();
}

class _AIExpenseOptimizationDialogState
    extends State<AIExpenseOptimizationDialog>
    with TranslationMixin {
  Map<String, dynamic>? _analysis;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadAnalysis();
  }

  void _loadAnalysis() async {
    try {
      final result =
          await GardenIntegrationsAIService.getExpenseOptimization(
            expenses: widget.expenses,
            gardenSize: widget.gardenSize,
          ).timeout(
            const Duration(seconds: 30),
            onTimeout: () => throw Exception('AI analysis timed out'),
          );

      if (mounted) {
        setState(() {
          _analysis = result;
          _isLoading = false;
        });
      }
    } catch (e) {
      debugPrint('Expense Optimization Error: $e');
      if (mounted) {
        setState(() {
          _analysis = {
            'overallAssessment': tr(
              'Unable to generate AI analysis at this time.',
            ),
            'error': e.toString(),
          };
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: MediaQuery.of(context).size.height * 0.85,
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [Color(0xFF6A1B9A), Color(0xFF4A148C)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
            ),
            child: Row(
              children: [
                const Icon(Icons.auto_awesome, color: Colors.white, size: 32),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        tr('AI Expense Optimization'),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        tr('Smart cost-saving strategies'),
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close, color: Colors.white),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
          ),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _analysis == null
                ? Center(child: Text(tr('Failed to load analysis')))
                : ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      Card(
                        color: Colors.green[50],
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  const Icon(
                                    Icons.health_and_safety,
                                    color: Colors.green,
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    tr('Budget Health'),
                                    style: const TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              Text(
                                _analysis!['budgetHealth'] ?? 'Good',
                                style: const TextStyle(fontSize: 16),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        tr('Cost Savings'),
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      if (_analysis!['costSavings'] != null) ...[
                        _buildSavingCard(
                          'Immediate Savings',
                          _analysis!['costSavings']['immediate'] ?? '',
                          Icons.flash_on,
                          Colors.orange,
                        ),
                        _buildSavingCard(
                          tr('Long-term Savings'),
                          _analysis!['costSavings']['longTerm'] ?? '',
                          Icons.trending_up,
                          Colors.green,
                        ),
                      ],
                      const SizedBox(height: 16),
                      Text(
                        tr('Alternative Solutions'),
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      if (_analysis!['alternatives'] != null)
                        ...(_analysis!['alternatives'] as List).map(
                          (alt) => Card(
                            margin: const EdgeInsets.only(bottom: 8),
                            child: ListTile(
                              leading: const Icon(
                                Icons.lightbulb_outline,
                                color: Color(0xFF6A1B9A),
                              ),
                              title: Text(alt.toString()),
                            ),
                          ),
                        ),
                      const SizedBox(height: 16),
                      Text(
                        tr('DIY Options'),
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      if (_analysis!['diyOptions'] != null)
                        ...(_analysis!['diyOptions'] as List).map(
                          (diy) => Card(
                            margin: const EdgeInsets.only(bottom: 8),
                            child: ListTile(
                              leading: const Icon(
                                Icons.construction,
                                color: Colors.blue,
                              ),
                              title: Text(diy.toString()),
                            ),
                          ),
                        ),
                      const SizedBox(height: 16),
                      if (_analysis!['monthlyBudgetRecommendation'] != null)
                        Card(
                          color: Colors.blue[50],
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    const Icon(
                                      Icons.account_balance_wallet,
                                      color: Colors.blue,
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      tr('Monthly Budget'),
                                      style: const TextStyle(
                                        fontSize: 18,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 12),
                                Text(
                                  _analysis!['monthlyBudgetRecommendation'],
                                  style: const TextStyle(fontSize: 16),
                                ),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildSavingCard(
    String title,
    String description,
    IconData icon,
    Color color,
  ) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        leading: Icon(icon, color: color),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Text(description),
      ),
    );
  }
}

class AICarbonImprovementDialog extends StatefulWidget {
  final double gardenSize;
  final double carbonSaved;
  final int plantCount;

  const AICarbonImprovementDialog({
    super.key,
    required this.gardenSize,
    required this.carbonSaved,
    required this.plantCount,
  });

  @override
  State<AICarbonImprovementDialog> createState() =>
      _AICarbonImprovementDialogState();
}

class _AICarbonImprovementDialogState extends State<AICarbonImprovementDialog>
    with TranslationMixin {
  Map<String, dynamic>? _tips;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadTips();
  }

  void _loadTips() async {
    try {
      final result = await GardenIntegrationsAIService.getCarbonImprovementTips(
        gardenSize: widget.gardenSize,
        carbonSaved: widget.carbonSaved,
        plantCount: widget.plantCount,
      );
      setState(() {
        _tips = {'text': result};
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: MediaQuery.of(context).size.height * 0.85,
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [Color(0xFF6A1B9A), Color(0xFF4A148C)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
            ),
            child: Row(
              children: [
                const Icon(Icons.eco, color: Colors.white, size: 32),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        tr('AI Sustainability Tips'),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        tr('Improve your carbon footprint'),
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close, color: Colors.white),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
          ),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _tips == null
                ? Center(child: Text(tr('Failed to load tips')))
                : SingleChildScrollView(
                    padding: const EdgeInsets.all(16),
                    child: Text(
                      _tips!['text'] ?? tr('No tips available'),
                      style: const TextStyle(fontSize: 14),
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

class AISavingsForecastDialog extends StatefulWidget {
  final double currentMonthlyExpenses;
  final double currentMonthlyHarvest;
  final List<Map<String, dynamic>> expenses;

  const AISavingsForecastDialog({
    super.key,
    required this.currentMonthlyExpenses,
    required this.currentMonthlyHarvest,
    required this.expenses,
  });

  @override
  State<AISavingsForecastDialog> createState() =>
      _AISavingsForecastDialogState();
}

class _AISavingsForecastDialogState extends State<AISavingsForecastDialog>
    with TranslationMixin {
  Map<String, dynamic>? _forecast;
  String? _roi;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadForecast();
  }

  void _loadForecast() async {
    try {
      final totalExpenses = widget.expenses.fold<double>(
        0,
        (total, e) => total + (e['amount'] as num).toDouble(),
      );
      final totalHarvest = widget.currentMonthlyHarvest * 12;
      final monthsTracked = 12;

      final forecastResult =
          await GardenIntegrationsAIService.getBudgetForecast(
            currentMonthlyExpenses: widget.currentMonthlyExpenses,
            currentMonthlyHarvest: widget.currentMonthlyHarvest,
            expenses: widget.expenses,
          );
      final roiResult = await GardenIntegrationsAIService.getROIAnalysis(
        totalInvestment: totalExpenses,
        totalReturns: totalHarvest,
        monthsTracked: monthsTracked,
      );
      setState(() {
        _forecast = forecastResult;
        _roi = roiResult;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: MediaQuery.of(context).size.height * 0.85,
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [Color(0xFF6A1B9A), Color(0xFF4A148C)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
            ),
            child: Row(
              children: [
                const Icon(Icons.trending_up, color: Colors.white, size: 32),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        tr('AI ROI & Budget Forecast'),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        tr('Predictive financial analysis'),
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close, color: Colors.white),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
          ),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _forecast == null || _roi == null
                ? Center(child: Text(tr('Failed to load forecast')))
                : ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      Text(
                        tr('ROI Analysis'),
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Card(
                        color: Colors.green[50],
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Text(
                            _roi ?? tr('Loading...'),
                            style: const TextStyle(fontSize: 14),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        tr('Budget Forecasts'),
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      if (_forecast!['sixMonths'] != null)
                        _buildForecastCard(
                          tr('6-Month Forecast'),
                          _forecast!['sixMonths'],
                          Icons.calendar_today,
                          Colors.blue,
                        ),
                      if (_forecast!['oneYear'] != null)
                        _buildForecastCard(
                          tr('1-Year Forecast'),
                          _forecast!['oneYear'],
                          Icons.calendar_month,
                          Colors.green,
                        ),
                      if (_forecast!['threeYears'] != null)
                        _buildForecastCard(
                          tr('3-Year Forecast'),
                          _forecast!['threeYears'],
                          Icons.calendar_view_month,
                          Colors.purple,
                        ),
                      const SizedBox(height: 16),
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildForecastCard(
    String title,
    String description,
    IconData icon,
    Color color,
  ) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        leading: Icon(icon, color: color),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Text(description),
      ),
    );
  }
}

class AISustainabilityScoreDialog extends StatefulWidget {
  final double gardenSize;
  final double carbonSaved;
  final double waterSaved;
  final int plasticAvoided;
  final int biodiversityCount;

  const AISustainabilityScoreDialog({
    super.key,
    required this.gardenSize,
    required this.carbonSaved,
    required this.waterSaved,
    required this.plasticAvoided,
    required this.biodiversityCount,
  });

  @override
  State<AISustainabilityScoreDialog> createState() =>
      _AISustainabilityScoreDialogState();
}

class _AISustainabilityScoreDialogState
    extends State<AISustainabilityScoreDialog>
    with TranslationMixin {
  Map<String, dynamic>? _score;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadScore();
  }

  void _loadScore() async {
    try {
      final result = await GardenIntegrationsAIService.getSustainabilityScore(
        gardenSize: widget.gardenSize,
        carbonSaved: widget.carbonSaved,
        waterSaved: widget.waterSaved,
        plasticAvoided: widget.plasticAvoided,
        biodiversityCount: widget.biodiversityCount,
      );
      setState(() {
        _score = result;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: MediaQuery.of(context).size.height * 0.85,
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [Color(0xFF4A148C), Color(0xFF6A1B9A)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
            ),
            child: Row(
              children: [
                const Icon(Icons.eco, color: Colors.white, size: 32),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        tr('Sustainability Score'),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        tr('Your environmental impact rating'),
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close, color: Colors.white),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
          ),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _score == null
                ? Center(child: Text(tr('Failed to load score')))
                : ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      Card(
                        color: Colors.green[50],
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            children: [
                              Text(
                                '${_score!['overallScore'] ?? 0}/100',
                                style: const TextStyle(
                                  fontSize: 48,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.green,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                _score!['rating'] ?? tr('Good'),
                                style: const TextStyle(
                                  fontSize: 24,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                _score!['summary'] ?? '',
                                textAlign: TextAlign.center,
                                style: const TextStyle(fontSize: 14),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        tr('Category Scores'),
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      if (_score!['categories'] != null)
                        ...(_score!['categories'] as Map<String, dynamic>)
                            .entries
                            .map(
                              (entry) => Card(
                                margin: const EdgeInsets.only(bottom: 8),
                                child: ListTile(
                                  leading: CircleAvatar(
                                    backgroundColor: _getScoreColor(
                                      entry.value,
                                    ),
                                    child: Text(
                                      '${entry.value}',
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ),
                                  title: Text(_formatCategoryName(entry.key)),
                                  trailing: Icon(
                                    entry.value >= 80
                                        ? Icons.check_circle
                                        : entry.value >= 60
                                        ? Icons.warning
                                        : Icons.error,
                                    color: _getScoreColor(entry.value),
                                  ),
                                ),
                              ),
                            ),
                      const SizedBox(height: 16),
                      Text(
                        tr('Improvement Areas'),
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      if (_score!['improvements'] != null)
                        ...(_score!['improvements'] as List).map(
                          (improvement) => Card(
                            margin: const EdgeInsets.only(bottom: 8),
                            child: ListTile(
                              leading: const Icon(
                                Icons.trending_up,
                                color: Color(0xFF6A1B9A),
                              ),
                              title: Text(improvement.toString()),
                            ),
                          ),
                        ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  Color _getScoreColor(int score) {
    if (score >= 80) return Colors.green;
    if (score >= 60) return Colors.orange;
    return Colors.red;
  }

  String _formatCategoryName(String name) {
    return name
        .split('_')
        .map((word) => word[0].toUpperCase() + word.substring(1))
        .join(' ');
  }
}
