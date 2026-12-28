import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:table_calendar/table_calendar.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_generative_ai/google_generative_ai.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '/services/translation/translation_mixin.dart';
import '/config/api_keys.dart';

/// Watering Planner Screen
/// Complete watering schedule builder with calendar, plant-specific times,
/// weather-adaptive alerts, and watering history
class WateringPlannerScreen extends StatefulWidget {
  const WateringPlannerScreen({super.key});

  @override
  State<WateringPlannerScreen> createState() => _WateringPlannerScreenState();
}

class _WateringPlannerScreenState extends State<WateringPlannerScreen>
    with SingleTickerProviderStateMixin, TranslationMixin {
  late TabController _tabController;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  String? _userId;

  CalendarFormat _calendarFormat = CalendarFormat.week;
  DateTime _focusedDay = DateTime.now();
  DateTime? _selectedDay;

  List<Map<String, dynamic>> _plants = [];
  List<Map<String, dynamic>> _schedules = [];
  List<Map<String, dynamic>> _history = [];
  Map<String, dynamic> _wateringStats = {};
  bool _loading = true;

  // AI Features
  GenerativeModel? _aiModel;
  List<Map<String, dynamic>> _aiSuggestions = [];
  Map<String, dynamic> _aiInsights = {};
  List<Map<String, dynamic>> _productRecommendations = [];
  bool _loadingAI = false;
  bool _loadingProducts = false;

  // Real-time listeners
  final List<void Function()> _realtimeListeners = [];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    _selectedDay = _focusedDay;
    _initializeAI();
    _loadCurrentUser();
    _setupAuthListener();
  }

  @override
  void dispose() {
    _tabController.dispose();
    // Cancel all real-time listeners
    for (final unsubscribe in _realtimeListeners) {
      unsubscribe();
    }
    super.dispose();
  }

  /// Initialize Gemini AI
  void _initializeAI() {
    final apiKey = ApiKeys.gemini;
    // Try Gemini 3 first, fallback to Gemini 2.0
    try {
      _aiModel = GenerativeModel(
        model: 'gemini-3-pro-preview',
        apiKey: apiKey,
      ); // NEW: Gemini 3 (Nov 18, 2025)
    } catch (e) {
      debugPrint('Gemini 3 not available, using Gemini 2.0: $e');
      _aiModel = GenerativeModel(model: 'gemini-2.0-flash-exp', apiKey: apiKey);
    }
  }

  /// Get language instruction for AI prompts
  Future<String> _getLanguageInstruction() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final userLanguage = prefs.getString('selected_language') ?? 'en';
      if (userLanguage == 'en') return '';
      final languageNames = {
        'en': 'English',
        'hi': 'Hindi',
        'kn': 'Kannada',
        'te': 'Telugu',
        'ta': 'Tamil',
      };
      final userLanguageName = languageNames[userLanguage] ?? 'English';
      return '\n\nIMPORTANT: Respond in $userLanguageName language only. Provide all suggestions, descriptions, and tips in $userLanguageName. Keep JSON keys in English.\n';
    } catch (e) {
      return '';
    }
  }

  /// Load current user from Firebase Auth
  Future<void> _loadCurrentUser() async {
    final user = _auth.currentUser;
    if (user != null) {
      setState(() {
        _userId = user.uid;
      });
      _setupRealtimeStreams();
    }
  }

  /// Setup auth state listener
  void _setupAuthListener() {
    _auth.authStateChanges().listen((User? user) {
      if (mounted) {
        setState(() {
          _userId = user?.uid;
        });
        if (user != null) {
          _setupRealtimeStreams();
        }
      }
    });
  }

  /// Setup real-time Firestore listeners
  void _setupRealtimeStreams() {
    if (_userId == null) return;

    // Cancel previous listeners
    for (final unsubscribe in _realtimeListeners) {
      unsubscribe();
    }
    _realtimeListeners.clear();

    setState(() => _loading = true);

    // Listen to user's plants from My Garden (Real-time)
    // Note: my_garden_plants doesn't have userId field, load all plants
    final plantsSubscription = _firestore
        .collection('my_garden_plants')
        .orderBy('createdAt', descending: true)
        .limit(100)
        .snapshots()
        .listen(
          (snapshot) {
            if (!mounted) return;
            setState(() {
              _plants = snapshot.docs
                  .map((doc) => {'id': doc.id, ...doc.data()})
                  .toList();
              _loading = false;
            });

            debugPrint('🌱 Loaded ${_plants.length} plants from My Garden');

            // Load AI features if plants exist
            if (_plants.isNotEmpty) {
              _loadAISuggestions();
              _loadProductRecommendations();
            } else {
              // Add demo data if no plants
              _addDemoData();
            }
          },
          onError: (e) {
            debugPrint('Plants stream error: $e');
            // Add demo data on error
            _addDemoData();
          },
        );
    _realtimeListeners.add(plantsSubscription.cancel);

    // Listen to watering schedules (Real-time)
    final schedulesSubscription = _firestore
        .collection('gardeners')
        .doc(_userId!)
        .collection('watering_schedules')
        .orderBy('createdAt', descending: true)
        .snapshots()
        .listen(
          (snapshot) {
            if (!mounted) return;
            setState(() {
              _schedules = snapshot.docs
                  .map((doc) => {'id': doc.id, ...doc.data()})
                  .toList();
            });
            _loadAIInsights();
            _updateScheduleNotifications();
          },
          onError: (e) {
            debugPrint('Schedules stream error: $e');
          },
        );
    _realtimeListeners.add(schedulesSubscription.cancel);

    // Listen to watering history (Real-time)
    final historySubscription = _firestore
        .collection('gardeners')
        .doc(_userId!)
        .collection('watering_history')
        .orderBy('date', descending: true)
        .limit(100)
        .snapshots()
        .listen(
          (snapshot) {
            if (!mounted) return;
            setState(() {
              _history = snapshot.docs
                  .map((doc) => {'id': doc.id, ...doc.data()})
                  .toList();
              _loading = false;
            });
            _loadAIInsights();
          },
          onError: (e) {
            debugPrint('History stream error: $e');
            if (mounted) setState(() => _loading = false);
          },
        );
    _realtimeListeners.add(historySubscription.cancel);

    // Listen to watering statistics (Real-time)
    final statsSubscription = _firestore
        .collection('gardeners')
        .doc(_userId!)
        .collection('watering_statistics')
        .doc('stats')
        .snapshots()
        .listen(
          (snapshot) {
            if (!mounted) return;
            if (snapshot.exists) {
              setState(() {
                _wateringStats = snapshot.data() ?? {};
              });
            } else {
              // Initialize statistics document if it doesn't exist
              _initializeStatistics();
            }
          },
          onError: (e) {
            debugPrint('Statistics stream error: $e');
          },
        );
    _realtimeListeners.add(statsSubscription.cancel);
  }

  /// Initialize statistics document
  Future<void> _initializeStatistics() async {
    if (_userId == null) return;

    try {
      await _firestore
          .collection('gardeners')
          .doc(_userId!)
          .collection('watering_statistics')
          .doc('stats')
          .set({
            'totalWaterings': 0,
            'totalSchedules': 0,
            'activeSchedules': 0,
            'lastUpdated': FieldValue.serverTimestamp(),
            'createdAt': FieldValue.serverTimestamp(),
          });
    } catch (e) {
      debugPrint('Error initializing statistics: $e');
    }
  }

  /// Update schedule notifications (placeholder for future notification integration)
  void _updateScheduleNotifications() {
    // Future implementation: Update local notifications for watering schedules
    debugPrint(
      'Schedule notifications updated: ${_schedules.length} schedules',
    );
  }

  /// Add demo data to help users understand the feature
  Future<void> _addDemoData() async {
    debugPrint('📝 Adding demo watering data...');

    setState(() {
      // Demo schedules
      _schedules = [
        {
          'id': 'demo1',
          'plantName': 'Tomato (Demo)',
          'frequency': 'Daily',
          'time': '08:00',
          'weatherAdaptive': true,
          'enabled': true,
          'isDemo': true,
        },
        {
          'id': 'demo2',
          'plantName': 'Basil (Demo)',
          'frequency': 'Every 2 days',
          'time': '07:30',
          'weatherAdaptive': false,
          'enabled': true,
          'isDemo': true,
        },
        {
          'id': 'demo3',
          'plantName': 'Rose (Demo)',
          'frequency': 'Every 3 days',
          'time': '18:00',
          'weatherAdaptive': true,
          'enabled': false,
          'isDemo': true,
        },
      ];

      // Demo history
      final now = DateTime.now();
      _history = [
        {
          'id': 'history1',
          'plantName': 'Tomato (Demo)',
          'amount': 'Moderate',
          'notes': 'Morning watering, soil was dry',
          'date': Timestamp.fromDate(now),
          'time': '8:15 AM',
          'isDemo': true,
        },
        {
          'id': 'history2',
          'plantName': 'Basil (Demo)',
          'amount': 'Light',
          'notes': 'Early morning mist, less water needed',
          'date': Timestamp.fromDate(now.subtract(const Duration(days: 1))),
          'time': '7:45 AM',
          'isDemo': true,
        },
        {
          'id': 'history3',
          'plantName': 'Rose (Demo)',
          'amount': 'Heavy',
          'notes': 'Deep watering for healthy roots',
          'date': Timestamp.fromDate(now.subtract(const Duration(days: 2))),
          'time': '6:30 PM',
          'isDemo': true,
        },
        {
          'id': 'history4',
          'plantName': 'Cucumber (Demo)',
          'amount': 'Moderate',
          'notes': 'Regular scheduled watering',
          'date': Timestamp.fromDate(now.subtract(const Duration(days: 3))),
          'time': '8:00 AM',
          'isDemo': true,
        },
      ];

      // Demo statistics
      _wateringStats = {
        'totalWaterings': 12,
        'totalSchedules': 3,
        'activeSchedules': 2,
      };

      // Demo AI suggestions
      _aiSuggestions = [
        {
          'title': 'Morning Watering Optimal',
          'description':
              'Water your plants between 6-10 AM for best absorption and to prevent fungal diseases',
          'priority': 'high',
          'icon': 'wb_sunny',
        },
        {
          'title': 'Check Soil Moisture',
          'description':
              'Before watering, check if soil is dry 2 inches deep to avoid overwatering',
          'priority': 'medium',
          'icon': 'water_drop',
        },
        {
          'title': 'Weather-Adaptive Schedule',
          'description':
              'Enable weather-adaptive mode to automatically adjust watering based on rainfall',
          'priority': 'medium',
          'icon': 'schedule',
        },
      ];

      // Demo AI insights
      _aiInsights = {
        'streak': 5,
        'consistency': 'excellent',
        'tip':
            'Great job! You\'ve been consistently watering your plants. Keep maintaining this routine.',
        'nextAction': 'Check tomato plants for any signs of overwatering',
      };

      _loading = false;
    });

    debugPrint('✅ Demo data loaded successfully');
  }

  /// Load AI-powered watering suggestions
  Future<void> _loadAISuggestions() async {
    if (_aiModel == null || _plants.isEmpty) return;

    setState(() => _loadingAI = true);

    try {
      final plantList = _plants.map((p) => p['name']).join(', ');
      final languageInstruction = await _getLanguageInstruction();
      final prompt =
          '''
You are a smart garden watering assistant. Based on the following plants: $plantList$languageInstruction

Provide 3-4 personalized watering suggestions in JSON format:
[
  {
    "title": "suggestion title",
    "description": "detailed recommendation",
    "priority": "high/medium/low",
    "icon": "water_drop/schedule/wb_sunny/opacity"
  }
]

Consider:
- Optimal watering times for each plant type
- Seasonal watering needs
- Water conservation tips
- Common watering mistakes to avoid

Return only valid JSON array, no markdown formatting.
''';

      final response = await _aiModel!.generateContent([Content.text(prompt)]);
      final text = response.text ?? '';

      // Parse JSON
      final cleanText = text
          .replaceAll('```json', '')
          .replaceAll('```', '')
          .trim();
      final suggestions = List<Map<String, dynamic>>.from(
        (jsonDecode(cleanText) as List).map(
          (item) => Map<String, dynamic>.from(item),
        ),
      );

      setState(() {
        _aiSuggestions = suggestions;
        _loadingAI = false;
      });
    } catch (e) {
      setState(() => _loadingAI = false);
      debugPrint('AI Suggestions Error: $e');
    }
  }

  /// Load AI insights for watering progress
  Future<void> _loadAIInsights() async {
    if (_aiModel == null || _history.isEmpty) return;

    try {
      final recentHistory = _history.take(10).toList();
      final historyText = recentHistory
          .map((h) => '${h['plantName']}: ${h['amount']} on ${h['date']}')
          .join(', ');

      final prompt =
          '''
Analyze this watering history: $historyText

Provide insights in JSON format:
{
  "streak": number of consecutive days watered,
  "consistency": "excellent/good/needs improvement",
  "tip": "personalized tip to improve watering habits",
  "nextAction": "recommended next watering action"
}

Return only valid JSON, no markdown.
''';

      final response = await _aiModel!.generateContent([Content.text(prompt)]);
      final text = response.text ?? '';

      final cleanText = text
          .replaceAll('```json', '')
          .replaceAll('```', '')
          .trim();
      final insights = jsonDecode(cleanText) as Map<String, dynamic>;

      setState(() {
        _aiInsights = insights;
      });
    } catch (e) {
      debugPrint('AI Insights Error: $e');
    }
  }

  /// Load AI-powered product recommendations for gardening
  Future<void> _loadProductRecommendations() async {
    if (_aiModel == null || _plants.isEmpty) return;

    setState(() => _loadingProducts = true);

    try {
      final plantTypes = _plants.map((p) => p['name'] ?? '').toList();
      final gardenSize = _plants.length;
      final hasSchedules = _schedules.isNotEmpty;

      final prompt =
          '''
You are a gardening products expert. Based on these home garden details:
- Plants: ${plantTypes.join(', ')}
- Garden size: $gardenSize plants
- Has watering schedule: $hasSchedules

Recommend 5-6 essential watering products for home gardening in JSON format:
[
  {
    "name": "product name",
    "category": "watering_can/sprinkler/drip_system/moisture_meter/timer/hose",
    "description": "why this product is useful for their garden",
    "benefits": ["benefit 1", "benefit 2", "benefit 3"],
    "price_range": "budget/mid_range/premium",
    "priority": "essential/recommended/optional",
    "best_for": "what plants or situations"
  }
]

Focus on:
- Practical watering tools for home gardens
- Water conservation products
- Automation tools (timers, drip systems)
- Measurement tools (moisture meters)
- Products suitable for their plant types

Return only valid JSON array, no markdown.
''';

      final response = await _aiModel!.generateContent([Content.text(prompt)]);
      final text = response.text ?? '';

      final cleanText = text
          .replaceAll('```json', '')
          .replaceAll('```', '')
          .trim();
      final products = List<Map<String, dynamic>>.from(
        (jsonDecode(cleanText) as List).map(
          (item) => Map<String, dynamic>.from(item),
        ),
      );

      setState(() {
        _productRecommendations = products;
        _loadingProducts = false;
      });

      // Save recommendations to Firestore for history
      if (_userId != null) {
        await _firestore
            .collection('gardeners')
            .doc(_userId!)
            .collection('watering_product_recommendations')
            .doc('recommendations')
            .set({
              'recommendations': products,
              'generatedAt': FieldValue.serverTimestamp(),
              'plantCount': gardenSize,
              'userId': _userId!,
            }, SetOptions(merge: true));
      }
    } catch (e) {
      setState(() => _loadingProducts = false);
      debugPrint('Product Recommendations Error: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F9F5),
      body: CustomScrollView(
        slivers: [
          _buildAppBar(),
          SliverToBoxAdapter(child: _buildStatsCard()),
          SliverToBoxAdapter(child: _buildTabBar()),
          _buildTabContent(),
        ],
      ),
      floatingActionButton: _tabController.index == 0
          ? FloatingActionButton.extended(
              onPressed: () => _showAddScheduleDialog(),
              backgroundColor: const Color(0xFF2E7D32),
              icon: const Icon(Icons.add),
              label: Text(tr('Add Schedule')),
            )
          : _tabController.index == 2
          ? FloatingActionButton.extended(
              onPressed: () => _showLogWateringDialog(),
              backgroundColor: Colors.blue,
              icon: const Icon(Icons.water_drop),
              label: Text(tr('Log Water')),
            )
          : _tabController.index == 3
          ? FloatingActionButton.extended(
              onPressed: _loadProductRecommendations,
              backgroundColor: Colors.green,
              icon: const Icon(Icons.refresh),
              label: Text(tr('Refresh')),
            )
          : null,
    );
  }

  Widget _buildStatsCard() {
    if (_wateringStats.isEmpty) return const SizedBox.shrink();

    final totalWaterings = _wateringStats['totalWaterings'] ?? 0;
    final totalSchedules = _wateringStats['totalSchedules'] ?? 0;
    final activeSchedules = _wateringStats['activeSchedules'] ?? 0;

    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFE8F5E9), Color(0xFFC8E6C9)],
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _buildStatItem(
            Icons.water_drop,
            '$totalWaterings',
            tr('Total Waterings'),
          ),
          Container(width: 1, height: 40, color: Colors.green.shade300),
          _buildStatItem(Icons.schedule, '$totalSchedules', tr('Schedules')),
          Container(width: 1, height: 40, color: Colors.green.shade300),
          _buildStatItem(Icons.check_circle, '$activeSchedules', tr('Active')),
        ],
      ),
    );
  }

  Widget _buildStatItem(IconData icon, String value, String label) {
    return Column(
      children: [
        Icon(icon, color: const Color(0xFF2E7D32), size: 24),
        const SizedBox(height: 8),
        Text(
          value,
          style: const TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: Color(0xFF2E7D32),
          ),
        ),
        Text(
          label,
          style: TextStyle(fontSize: 12, color: Colors.grey[700]),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }

  Widget _buildAppBar() {
    return SliverAppBar(
      expandedHeight: 120,
      floating: false,
      pinned: true,
      backgroundColor: const Color(0xFF2E7D32),
      flexibleSpace: FlexibleSpaceBar(
        title: const Text(
          '💧 Watering Planner',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        background: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF2E7D32), Color(0xFF1B5E20)],
            ),
          ),
          child: Stack(
            children: [
              Positioned(
                right: -20,
                bottom: -20,
                child: Icon(
                  Icons.water_drop,
                  size: 120,
                  color: Colors.white.withValues(alpha: 0.1),
                ),
              ),
            ],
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
        labelColor: const Color(0xFF2E7D32),
        unselectedLabelColor: Colors.grey,
        indicatorColor: const Color(0xFF2E7D32),
        isScrollable: true,
        onTap: (index) {
          setState(() {});
          if (index == 3 &&
              _productRecommendations.isEmpty &&
              !_loadingProducts) {
            _loadProductRecommendations();
          }
        },
        tabs: [
          Tab(icon: const Icon(Icons.schedule), text: tr('Schedule')),
          Tab(icon: const Icon(Icons.calendar_today), text: tr('Calendar')),
          Tab(icon: const Icon(Icons.history), text: tr('History')),
          Tab(icon: const Icon(Icons.shopping_bag), text: tr('Products')),
        ],
      ),
    );
  }

  Widget _buildTabContent() {
    if (_loading) {
      return const SliverFillRemaining(
        child: Center(
          child: CircularProgressIndicator(color: Color(0xFF2E7D32)),
        ),
      );
    }

    return SliverFillRemaining(
      child: TabBarView(
        controller: _tabController,
        children: [
          _buildScheduleTab(),
          _buildCalendarTab(),
          _buildHistoryTab(),
          _buildProductsTab(),
        ],
      ),
    );
  }

  // SCHEDULE TAB
  Widget _buildScheduleTab() {
    // Check if showing demo data
    final hasDemo = _schedules.any((s) => s['isDemo'] == true);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Demo Data Banner
        if (hasDemo) ...[
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [Colors.blue.shade50, Colors.blue.shade100],
              ),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.blue.shade300),
            ),
            child: Row(
              children: [
                Icon(Icons.info_outline, color: Colors.blue.shade700, size: 24),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        tr('📚 Demo Mode'),
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: Colors.blue.shade900,
                          fontSize: 14,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        tr(
                          'This is sample data to show how the watering planner works. Add plants to My Garden to create your own schedules!',
                        ),
                        style: TextStyle(
                          color: Colors.blue.shade800,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
        ],

        // AI Insights Banner
        if (_aiInsights.isNotEmpty) _buildAIInsightsBanner(),
        if (_aiInsights.isNotEmpty) const SizedBox(height: 16),

        // AI Suggestions
        if (_aiSuggestions.isNotEmpty) ...[
          _buildAISuggestionsSection(),
          const SizedBox(height: 24),
        ],

        // Schedules
        if (_schedules.isEmpty)
          _buildEmptyState(
            tr('No Watering Schedules'),
            tr('Create a schedule to get reminders for watering your plants'),
            Icons.schedule,
          )
        else
          ..._schedules.asMap().entries.map(
            (entry) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: _buildScheduleCard(entry.value, entry.key),
            ),
          ),
      ],
    );
  }

  Widget _buildAIInsightsBanner() {
    final streak = _aiInsights['streak'] ?? 0;
    final consistency = _aiInsights['consistency'] ?? 'unknown';
    final tip = _aiInsights['tip'] ?? 'Keep up the great work!';

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF1976D2), Color(0xFF1565C0)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.blue.withValues(alpha: 0.3),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(
                  Icons.analytics,
                  color: Colors.white,
                  size: 24,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  tr('🤖 AI Progress Insights'),
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _buildInsightItem(
                  Icons.local_fire_department,
                  '$streak ${tr('Day${streak != 1 ? 's' : ''}')}',
                  tr('Streak'),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: _buildInsightItem(
                  Icons.check_circle,
                  consistency,
                  tr('Consistency'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.tips_and_updates,
                  color: Colors.white,
                  size: 20,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    tip,
                    style: const TextStyle(color: Colors.white, fontSize: 14),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInsightItem(IconData icon, String value, String label) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        children: [
          Icon(icon, color: Colors.white, size: 24),
          const SizedBox(height: 8),
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
            textAlign: TextAlign.center,
          ),
          Text(
            label,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.9),
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAISuggestionsSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(Icons.lightbulb, color: Color(0xFF2E7D32)),
            const SizedBox(width: 8),
            Text(
              tr('AI Watering Recommendations'),
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Color(0xFF2E7D32),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (_loadingAI)
          const Center(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: CircularProgressIndicator(color: Color(0xFF2E7D32)),
            ),
          )
        else
          ..._aiSuggestions.map(
            (suggestion) => _buildAISuggestionCard(suggestion),
          ),
      ],
    );
  }

  Widget _buildAISuggestionCard(Map<String, dynamic> suggestion) {
    final title = suggestion['title'] ?? '';
    final description = suggestion['description'] ?? '';
    final priority = suggestion['priority'] ?? 'medium';
    final iconName = suggestion['icon'] ?? 'water_drop';

    IconData icon;
    switch (iconName) {
      case 'schedule':
        icon = Icons.schedule;
        break;
      case 'wb_sunny':
        icon = Icons.wb_sunny;
        break;
      case 'opacity':
        icon = Icons.opacity;
        break;
      default:
        icon = Icons.water_drop;
    }

    Color priorityColor;
    switch (priority) {
      case 'high':
        priorityColor = Colors.red;
        break;
      case 'low':
        priorityColor = Colors.blue;
        break;
      default:
        priorityColor = Colors.orange;
    }

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          border: Border(left: BorderSide(color: priorityColor, width: 4)),
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: priorityColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, color: priorityColor, size: 24),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      description,
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.grey[700],
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildScheduleCard(Map<String, dynamic> schedule, int index) {
    final plantName = schedule['plantName'] ?? 'Unknown Plant';
    final frequency = schedule['frequency'] ?? 'Daily';
    final time = schedule['time'] ?? '08:00';
    final weatherAdaptive = schedule['weatherAdaptive'] ?? true;
    final enabled = schedule['enabled'] ?? true;
    final isDemo = schedule['isDemo'] == true;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          gradient: enabled
              ? LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Colors.blue.shade50, Colors.blue.shade100],
                )
              : null,
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: enabled
                          ? Colors.blue.withValues(alpha: 0.2)
                          : Colors.grey.withValues(alpha: 0.2),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.water_drop,
                      color: enabled ? Colors.blue : Colors.grey,
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                plantName,
                                style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                            if (isDemo)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.orange.shade100,
                                  borderRadius: BorderRadius.circular(6),
                                  border: Border.all(
                                    color: Colors.orange.shade300,
                                  ),
                                ),
                                child: Text(
                                  'DEMO',
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.orange.shade700,
                                  ),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            Icon(
                              Icons.schedule,
                              size: 14,
                              color: Colors.grey[600],
                            ),
                            const SizedBox(width: 4),
                            Text(
                              '$frequency at $time',
                              style: TextStyle(
                                color: Colors.grey[600],
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  Switch(
                    value: enabled,
                    onChanged: (val) => _toggleSchedule(index, val),
                    activeThumbColor: Colors.blue,
                  ),
                ],
              ),
              if (weatherAdaptive) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.green.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: Colors.green.withValues(alpha: 0.3),
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.wb_sunny, size: 16, color: Colors.green[700]),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Weather-adaptive: Will skip if rain is forecasted',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.green[700],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton.icon(
                    onPressed: () => _editSchedule(index),
                    icon: const Icon(Icons.edit, size: 16),
                    label: Text(tr('Edit')),
                  ),
                  TextButton.icon(
                    onPressed: () => _deleteSchedule(index),
                    icon: const Icon(Icons.delete, size: 16),
                    label: Text(tr('Delete')),
                    style: TextButton.styleFrom(foregroundColor: Colors.red),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  // CALENDAR TAB
  Widget _buildCalendarTab() {
    return Column(
      children: [
        Container(
          margin: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.05),
                blurRadius: 10,
              ),
            ],
          ),
          child: TableCalendar(
            firstDay: DateTime.now().subtract(const Duration(days: 365)),
            lastDay: DateTime.now().add(const Duration(days: 365)),
            focusedDay: _focusedDay,
            calendarFormat: _calendarFormat,
            selectedDayPredicate: (day) => isSameDay(_selectedDay, day),
            onDaySelected: (selectedDay, focusedDay) {
              setState(() {
                _selectedDay = selectedDay;
                _focusedDay = focusedDay;
              });
            },
            onFormatChanged: (format) {
              setState(() {
                _calendarFormat = format;
              });
            },
            calendarStyle: CalendarStyle(
              selectedDecoration: const BoxDecoration(
                color: Color(0xFF2E7D32),
                shape: BoxShape.circle,
              ),
              todayDecoration: BoxDecoration(
                color: const Color(0xFF2E7D32).withValues(alpha: 0.3),
                shape: BoxShape.circle,
              ),
              markerDecoration: const BoxDecoration(
                color: Colors.blue,
                shape: BoxShape.circle,
              ),
            ),
            eventLoader: (day) => _getEventsForDay(day),
          ),
        ),
        Expanded(child: _buildDayScheduleList()),
      ],
    );
  }

  Widget _buildDayScheduleList() {
    final schedulesForDay = _getSchedulesForDay(_selectedDay!);

    if (schedulesForDay.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.water_drop_outlined,
                size: 64,
                color: Colors.grey[300],
              ),
              const SizedBox(height: 16),
              Text(
                tr('No watering scheduled'),
                style: TextStyle(fontSize: 16, color: Colors.grey[600]),
              ),
              Text(
                DateFormat.yMMMd().format(_selectedDay!),
                style: TextStyle(color: Colors.grey[500]),
              ),
            ],
          ),
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      itemCount: schedulesForDay.length,
      itemBuilder: (context, i) {
        final schedule = schedulesForDay[i];
        return Card(
          margin: const EdgeInsets.only(bottom: 12),
          child: ListTile(
            leading: CircleAvatar(
              backgroundColor: Colors.blue.shade100,
              child: const Icon(Icons.water_drop, color: Colors.blue),
            ),
            title: Text(schedule['plantName'] ?? ''),
            subtitle: Text('${schedule['time']} - ${schedule['frequency']}'),
            trailing: IconButton(
              icon: const Icon(Icons.check_circle_outline, color: Colors.green),
              onPressed: () => _markAsWatered(schedule),
            ),
          ),
        );
      },
    );
  }

  // HISTORY TAB
  Widget _buildHistoryTab() {
    if (_history.isEmpty) {
      return _buildEmptyState(
        tr('No Watering History'),
        tr('Log your watering activities to track plant care'),
        Icons.history,
      );
    }

    // Check if showing demo data
    final hasDemo = _history.any((h) => h['isDemo'] == true);

    // Group history by date
    final groupedHistory = <String, List<Map<String, dynamic>>>{};
    for (final entry in _history) {
      final dateValue = entry['date'];
      DateTime? day;

      if (dateValue is Timestamp) {
        day = dateValue.toDate();
      } else if (dateValue is String) {
        day = DateTime.tryParse(dateValue);
      }

      if (day == null) continue;

      final dateKey = DateFormat.yMMMd().format(day);

      if (!groupedHistory.containsKey(dateKey)) {
        groupedHistory[dateKey] = [];
      }
      groupedHistory[dateKey]!.add(entry);
    }

    final sortedDates = groupedHistory.keys.toList()
      ..sort((a, b) {
        final dateA = DateFormat.yMMMd().parse(a);
        final dateB = DateFormat.yMMMd().parse(b);
        return dateB.compareTo(dateA);
      });

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: hasDemo ? sortedDates.length + 1 : sortedDates.length,
      itemBuilder: (context, i) {
        // Show demo banner at top
        if (hasDemo && i == 0) {
          return Column(
            children: [
              Container(
                margin: const EdgeInsets.only(bottom: 16),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Colors.blue.shade50, Colors.blue.shade100],
                  ),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.blue.shade300),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.info_outline,
                      color: Colors.blue.shade700,
                      size: 24,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            tr('📚 Demo History'),
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: Colors.blue.shade900,
                              fontSize: 14,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            tr(
                              'Sample watering logs to demonstrate tracking. Start logging your own watering activities!',
                            ),
                            style: TextStyle(
                              color: Colors.blue.shade800,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        }

        final dateIndex = hasDemo ? i - 1 : i;
        final dateKey = sortedDates[dateIndex];
        final entries = groupedHistory[dateKey]!;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Text(
                dateKey,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF2E7D32),
                ),
              ),
            ),
            ...entries.map((entry) => _buildHistoryCard(entry)),
            const SizedBox(height: 8),
          ],
        );
      },
    );
  }

  Widget _buildHistoryCard(Map<String, dynamic> entry) {
    final plantName = entry['plantName'] ?? 'Unknown';
    final time = entry['time'] ?? '';
    final amount = entry['amount'] ?? 'Not specified';
    final notes = entry['notes'] ?? '';
    final isDemo = entry['isDemo'] == true;

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: const CircleAvatar(
          backgroundColor: Color(0xFFE3F2FD),
          child: Icon(Icons.water_drop, color: Colors.blue, size: 20),
        ),
        title: Row(
          children: [
            Expanded(child: Text(plantName)),
            if (isDemo)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: Colors.orange.shade100,
                  borderRadius: BorderRadius.circular(4),
                  border: Border.all(color: Colors.orange.shade300),
                ),
                child: Text(
                  'DEMO',
                  style: TextStyle(
                    fontSize: 9,
                    fontWeight: FontWeight.bold,
                    color: Colors.orange.shade700,
                  ),
                ),
              ),
          ],
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('$time • $amount'),
            if (notes.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                notes,
                style: TextStyle(
                  fontSize: 12,
                  fontStyle: FontStyle.italic,
                  color: Colors.grey[600],
                ),
              ),
            ],
          ],
        ),
        isThreeLine: notes.isNotEmpty,
        trailing: const Icon(Icons.check_circle, color: Colors.green, size: 20),
      ),
    );
  }

  Widget _buildEmptyState(String title, String subtitle, IconData icon) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 80, color: Colors.grey[300]),
            const SizedBox(height: 16),
            Text(
              title,
              style: TextStyle(fontSize: 18, color: Colors.grey[600]),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              subtitle,
              style: TextStyle(color: Colors.grey[500]),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  // PRODUCTS TAB
  Widget _buildProductsTab() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Header
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF4CAF50), Color(0xFF66BB6A)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: Colors.green.withValues(alpha: 0.3),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.3),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.shopping_bag,
                      color: Colors.white,
                      size: 28,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          tr('Watering Products'),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          tr('🤖 AI-Recommended for Your Garden'),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.info_outline,
                      color: Colors.white,
                      size: 18,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        tr(
                          'Personalized recommendations based on your {count} plants',
                        ).replaceAll('{count}', '${_plants.length}'),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 20),

        // Loading state
        if (_loadingProducts)
          Center(
            child: Padding(
              padding: const EdgeInsets.all(32),
              child: Column(
                children: [
                  const CircularProgressIndicator(color: Color(0xFF2E7D32)),
                  const SizedBox(height: 16),
                  Text(
                    tr('Analyzing your garden...'),
                    style: const TextStyle(color: Colors.grey),
                  ),
                ],
              ),
            ),
          )
        // Products list
        else if (_productRecommendations.isEmpty)
          _buildEmptyState(
            tr('No Recommendations Yet'),
            tr(
              'Add plants to your garden to get personalized product recommendations',
            ),
            Icons.shopping_bag_outlined,
          )
        else
          ..._productRecommendations.map(
            (product) => _buildProductCard(product),
          ),
      ],
    );
  }

  Widget _buildProductCard(Map<String, dynamic> product) {
    final name = product['name'] ?? '';
    final category = product['category'] ?? '';
    final description = product['description'] ?? '';
    final benefits = List<String>.from(product['benefits'] ?? []);
    final priceRange = product['price_range'] ?? 'mid_range';
    final priority = product['priority'] ?? 'recommended';
    final bestFor = product['best_for'] ?? '';

    // Category icon
    IconData categoryIcon;
    Color categoryColor;
    switch (category) {
      case 'watering_can':
        categoryIcon = Icons.water_drop;
        categoryColor = Colors.blue;
        break;
      case 'sprinkler':
        categoryIcon = Icons.shower;
        categoryColor = Colors.cyan;
        break;
      case 'drip_system':
        categoryIcon = Icons.water;
        categoryColor = Colors.teal;
        break;
      case 'moisture_meter':
        categoryIcon = Icons.speed;
        categoryColor = Colors.orange;
        break;
      case 'timer':
        categoryIcon = Icons.timer;
        categoryColor = Colors.purple;
        break;
      case 'hose':
        categoryIcon = Icons.settings_input_hdmi;
        categoryColor = Colors.green;
        break;
      default:
        categoryIcon = Icons.shopping_cart;
        categoryColor = Colors.grey;
    }

    // Priority badge color
    Color priorityColor;
    String priorityLabel;
    switch (priority) {
      case 'essential':
        priorityColor = Colors.red;
        priorityLabel = tr('Essential');
        break;
      case 'optional':
        priorityColor = Colors.grey;
        priorityLabel = tr('Optional');
        break;
      default:
        priorityColor = Colors.orange;
        priorityLabel = tr('Recommended');
    }

    // Price range display
    String priceDisplay;
    switch (priceRange) {
      case 'budget':
        priceDisplay = tr('\$ Budget-friendly');
        break;
      case 'premium':
        priceDisplay = tr('\$\$\$ Premium');
        break;
      default:
        priceDisplay = tr('\$\$ Mid-range');
    }

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header with category and priority
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: categoryColor.withValues(alpha: 0.1),
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(16),
                topRight: Radius.circular(16),
              ),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: categoryColor.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(categoryIcon, color: categoryColor, size: 28),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: priorityColor.withValues(alpha: 0.2),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              priorityLabel,
                              style: TextStyle(
                                color: priorityColor,
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            priceDisplay,
                            style: TextStyle(
                              color: Colors.grey[700],
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Description and benefits
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  description,
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.grey[700],
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 12),

                // Best for
                if (bestFor.isNotEmpty) ...[
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Colors.green.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: Colors.green.withValues(alpha: 0.3),
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.check_circle,
                          size: 16,
                          color: Colors.green[700],
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Best for: $bestFor',
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.green[700],
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                ],

                // Benefits
                if (benefits.isNotEmpty) ...[
                  Text(
                    tr('Key Benefits:'),
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  ...benefits.map(
                    (benefit) => Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            Icons.fiber_manual_record,
                            size: 8,
                            color: categoryColor,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              benefit,
                              style: TextStyle(
                                fontSize: 13,
                                color: Colors.grey[700],
                                height: 1.3,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),

          // Action button
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () => _showProductDetails(product),
                icon: const Icon(Icons.info_outline, size: 18),
                label: Text(tr('Learn More')),
                style: ElevatedButton.styleFrom(
                  backgroundColor: categoryColor,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showProductDetails(Map<String, dynamic> product) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            const Icon(Icons.shopping_bag, color: Color(0xFF2E7D32)),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                product['name'] ?? '',
                style: const TextStyle(fontSize: 18),
              ),
            ),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                product['description'] ?? '',
                style: const TextStyle(fontSize: 14, height: 1.5),
              ),
              const SizedBox(height: 16),
              Text(
                tr('Where to Buy:'),
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              _buildBuyOption(
                tr('🛒 Local Garden Centers'),
                tr('Visit nearby stores'),
              ),
              _buildBuyOption(
                tr('🌐 Online Marketplaces'),
                tr('Amazon, Flipkart, etc.'),
              ),
              _buildBuyOption(
                tr('🏪 Hardware Stores'),
                tr('Home Depot, Lowe\'s, etc.'),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(tr('Close')),
          ),
        ],
      ),
    );
  }

  Widget _buildBuyOption(String title, String subtitle) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  subtitle,
                  style: TextStyle(fontSize: 11, color: Colors.grey[600]),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // HELPER METHODS
  List<dynamic> _getEventsForDay(DateTime day) {
    return _schedules.where((schedule) {
      final frequency = schedule['frequency'] ?? 'Daily';
      if (frequency == 'Daily') return true;
      if (frequency == 'Every 2 days') {
        final diff = day.difference(DateTime.now()).inDays;
        return diff % 2 == 0;
      }
      if (frequency == 'Every 3 days') {
        final diff = day.difference(DateTime.now()).inDays;
        return diff % 3 == 0;
      }
      if (frequency == 'Weekly') {
        final diff = day.difference(DateTime.now()).inDays;
        return diff % 7 == 0;
      }
      return false;
    }).toList();
  }

  List<Map<String, dynamic>> _getSchedulesForDay(DateTime day) {
    return _schedules.where((schedule) {
      final enabled = schedule['enabled'] ?? true;
      if (!enabled) return false;

      final frequency = schedule['frequency'] ?? 'Daily';
      if (frequency == 'Daily') return true;

      if (frequency == 'Every 2 days') {
        final diff = day.difference(DateTime.now()).inDays.abs();
        return diff % 2 == 0;
      }
      if (frequency == 'Every 3 days') {
        final diff = day.difference(DateTime.now()).inDays.abs();
        return diff % 3 == 0;
      }
      if (frequency == 'Weekly') {
        return day.weekday == DateTime.now().weekday;
      }
      return false;
    }).toList();
  }

  // DIALOG METHODS
  void _showAddScheduleDialog() {
    // Check if viewing demo data
    final hasDemo = _schedules.any((s) => s['isDemo'] == true);

    if (_plants.isEmpty && !hasDemo) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Add plants to My Garden first to create real schedules',
          ),
          backgroundColor: Colors.orange,
          duration: Duration(seconds: 3),
        ),
      );
      return;
    }

    if (_plants.isEmpty && hasDemo) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'This is demo mode. Add plants to My Garden to create your own schedules!',
          ),
          backgroundColor: Colors.blue,
          duration: Duration(seconds: 3),
        ),
      );
      return;
    }

    String selectedPlant = _plants.first['name'] ?? '';
    String frequency = 'Daily';
    TimeOfDay time = const TimeOfDay(hour: 8, minute: 0);
    bool weatherAdaptive = true;

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(tr('Add Watering Schedule')),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  initialValue: selectedPlant,
                  decoration: InputDecoration(
                    labelText: tr('Select Plant'),
                    border: const OutlineInputBorder(),
                  ),
                  items: _plants
                      .map(
                        (p) => DropdownMenuItem<String>(
                          value: p['name'] as String?,
                          child: Text(p['name'] ?? ''),
                        ),
                      )
                      .toList(),
                  onChanged: (val) {
                    setDialogState(() => selectedPlant = val ?? '');
                  },
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  initialValue: frequency,
                  decoration: InputDecoration(
                    labelText: tr('Frequency'),
                    border: const OutlineInputBorder(),
                  ),
                  items:
                      [
                            tr('Daily'),
                            tr('Every 2 days'),
                            tr('Every 3 days'),
                            tr('Weekly'),
                          ]
                          .map(
                            (f) => DropdownMenuItem(value: f, child: Text(f)),
                          )
                          .toList(),
                  onChanged: (val) {
                    setDialogState(() => frequency = val ?? 'Daily');
                  },
                ),
                const SizedBox(height: 16),
                ListTile(
                  title: Text(tr('Time')),
                  subtitle: Text(time.format(context)),
                  trailing: const Icon(Icons.access_time),
                  onTap: () async {
                    final picked = await showTimePicker(
                      context: context,
                      initialTime: time,
                    );
                    if (picked != null) {
                      setDialogState(() => time = picked);
                    }
                  },
                ),
                SwitchListTile(
                  title: Text(tr('Weather Adaptive')),
                  subtitle: Text(tr('Skip watering if rain is forecasted')),
                  value: weatherAdaptive,
                  onChanged: (val) {
                    setDialogState(() => weatherAdaptive = val);
                  },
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
              onPressed: () =>
                  _addSchedule(selectedPlant, frequency, time, weatherAdaptive),
              child: Text(tr('Add')),
            ),
          ],
        ),
      ),
    );
  }

  void _showLogWateringDialog() {
    // Check if viewing demo data
    final hasDemo = _history.any((h) => h['isDemo'] == true);

    if (_plants.isEmpty && !hasDemo) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            tr('Add plants to My Garden first to log real watering'),
          ),
          backgroundColor: Colors.orange,
          duration: const Duration(seconds: 3),
        ),
      );
      return;
    }

    if (_plants.isEmpty && hasDemo) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            tr(
              'This is demo mode. Add plants to My Garden to log your own watering!',
            ),
          ),
          backgroundColor: Colors.blue,
          duration: const Duration(seconds: 3),
        ),
      );
      return;
    }

    String selectedPlant = _plants.first['name'] ?? '';
    String amount = 'Moderate';
    final notesController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(tr('Log Watering')),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  initialValue: selectedPlant,
                  decoration: InputDecoration(
                    labelText: tr('Plant'),
                    border: const OutlineInputBorder(),
                  ),
                  items: _plants
                      .map(
                        (p) => DropdownMenuItem<String>(
                          value: p['name'] as String?,
                          child: Text(p['name'] ?? ''),
                        ),
                      )
                      .toList(),
                  onChanged: (val) {
                    setDialogState(() => selectedPlant = val ?? '');
                  },
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  initialValue: amount,
                  decoration: InputDecoration(
                    labelText: tr('Amount'),
                    border: const OutlineInputBorder(),
                  ),
                  items: [tr('Light'), tr('Moderate'), tr('Heavy')]
                      .map((a) => DropdownMenuItem(value: a, child: Text(a)))
                      .toList(),
                  onChanged: (val) {
                    setDialogState(() => amount = val ?? 'Moderate');
                  },
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: notesController,
                  decoration: InputDecoration(
                    labelText: tr('Notes (optional)'),
                    border: const OutlineInputBorder(),
                  ),
                  maxLines: 2,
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
              onPressed: () =>
                  _logWatering(selectedPlant, amount, notesController.text),
              child: Text(tr('Log')),
            ),
          ],
        ),
      ),
    );
  }

  // DATA OPERATIONS
  Future<void> _addSchedule(
    String plantName,
    String frequency,
    TimeOfDay time,
    bool weatherAdaptive,
  ) async {
    if (_userId == null) return;

    final schedule = {
      'plantName': plantName,
      'frequency': frequency,
      'time':
          '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}',
      'weatherAdaptive': weatherAdaptive,
      'enabled': true,
      'createdAt': FieldValue.serverTimestamp(),
      'userId': _userId!,
    };

    try {
      // Add schedule to Firestore
      await _firestore
          .collection('gardeners')
          .doc(_userId!)
          .collection('watering_schedules')
          .add({...schedule, 'userId': _userId!});

      // Update statistics
      await _firestore
          .collection('gardeners')
          .doc(_userId!)
          .collection('watering_statistics')
          .doc('stats')
          .set({
            'totalSchedules': FieldValue.increment(1),
            'activeSchedules': FieldValue.increment(1),
            'schedulesByFrequency.$frequency': FieldValue.increment(1),
            'lastUpdated': FieldValue.serverTimestamp(),
          }, SetOptions(merge: true));

      if (!mounted) return;
      Navigator.pop(context);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(tr('Schedule added successfully!')),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            tr(
              'Error adding schedule: {error}',
            ).replaceAll('{error}', e.toString()),
          ),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _logWatering(
    String plantName,
    String amount,
    String notes,
  ) async {
    if (_userId == null) return;

    final entry = {
      'plantName': plantName,
      'amount': amount,
      'notes': notes,
      'date': Timestamp.fromDate(DateTime.now()),
      'time': DateFormat('h:mm a').format(DateTime.now()),
      'userId': _userId!,
    };

    try {
      // Add history entry to Firestore
      await _firestore
          .collection('gardeners')
          .doc(_userId!)
          .collection('watering_history')
          .add({...entry, 'userId': _userId!});

      // Update statistics
      await _firestore
          .collection('gardeners')
          .doc(_userId!)
          .collection('watering_statistics')
          .doc('stats')
          .set({
            'totalWaterings': FieldValue.increment(1),
            'wateringsByAmount.$amount': FieldValue.increment(1),
            'lastWatered': FieldValue.serverTimestamp(),
            'lastUpdated': FieldValue.serverTimestamp(),
          }, SetOptions(merge: true));

      // Update plant's last watered timestamp
      final plantQuery = await _firestore
          .collection('my_garden_plants')
          .where('userId', isEqualTo: _userId!)
          .where('name', isEqualTo: plantName)
          .limit(1)
          .get();

      if (plantQuery.docs.isNotEmpty) {
        await plantQuery.docs.first.reference.update({
          'lastWatered': FieldValue.serverTimestamp(),
        });
      }

      if (!mounted) return;
      Navigator.pop(context);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(tr('Watering logged!')),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            tr(
              'Error logging watering: {error}',
            ).replaceAll('{error}', e.toString()),
          ),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _toggleSchedule(int index, bool enabled) async {
    if (_userId == null) return;

    final scheduleId = _schedules[index]['id'];
    if (scheduleId == null) return;

    try {
      await _firestore
          .collection('gardeners')
          .doc(_userId!)
          .collection('watering_schedules')
          .doc(scheduleId)
          .update({
            'enabled': enabled,
            'updatedAt': FieldValue.serverTimestamp(),
          });

      // Update statistics
      await _firestore
          .collection('gardeners')
          .doc(_userId!)
          .collection('watering_statistics')
          .doc('stats')
          .set({
            'activeSchedules': FieldValue.increment(enabled ? 1 : -1),
            'lastUpdated': FieldValue.serverTimestamp(),
          }, SetOptions(merge: true));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            tr(
              'Error updating schedule: {error}',
            ).replaceAll('{error}', e.toString()),
          ),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  void _editSchedule(int index) {
    //  Implement edit functionality
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(tr('Edit feature coming soon!'))));
  }

  Future<void> _deleteSchedule(int index) async {
    if (_userId == null) return;

    final scheduleId = _schedules[index]['id'];
    final frequency = _schedules[index]['frequency'] ?? 'Daily';

    if (scheduleId == null) return;

    try {
      // Delete from Firestore
      await _firestore
          .collection('gardeners')
          .doc(_userId!)
          .collection('watering_schedules')
          .doc(scheduleId)
          .delete();

      // Update statistics
      await _firestore
          .collection('gardeners')
          .doc(_userId!)
          .collection('watering_statistics')
          .doc('stats')
          .set({
            'totalSchedules': FieldValue.increment(-1),
            'activeSchedules': FieldValue.increment(
              _schedules[index]['enabled'] == true ? -1 : 0,
            ),
            'schedulesByFrequency.$frequency': FieldValue.increment(-1),
            'lastUpdated': FieldValue.serverTimestamp(),
          }, SetOptions(merge: true));

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(tr('Schedule deleted')),
          backgroundColor: Colors.orange,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            tr(
              'Error deleting schedule: {error}',
            ).replaceAll('{error}', e.toString()),
          ),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  void _markAsWatered(Map<String, dynamic> schedule) {
    _logWatering(
      schedule['plantName'] ?? '',
      'Scheduled',
      'Completed scheduled watering',
    );
  }
}
