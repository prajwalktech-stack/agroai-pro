import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import 'dart:io';
import 'dart:async';
import '/services/translation/translation_mixin.dart';
import 'add_plant_dialog.dart';
import '/app/gardening_root_scaffold.dart';

class MyGardenScreenEnhanced extends StatefulWidget {
  const MyGardenScreenEnhanced({super.key});

  @override
  State<MyGardenScreenEnhanced> createState() => _MyGardenScreenEnhancedState();
}

class _MyGardenScreenEnhancedState extends State<MyGardenScreenEnhanced>
    with SingleTickerProviderStateMixin, TranslationMixin {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  // ignore: unused_field
  final FirebaseStorage _storage = FirebaseStorage.instance;

  // Role-based subcollection paths - data stored under gardeners/{userId}/
  String get _plantsCollection =>
      'gardeners/${_auth.currentUser?.uid ?? "anonymous"}/my_garden_plants';

  final List<Map<String, dynamic>> _plants = [];
  bool _loading = true;
  late TabController _tabController;
  String _filterStatus = 'all'; // all, healthy, needs_attention, critical
  Map<String, dynamic>? _stats;
  final List<Map<String, dynamic>> _todayTasks = [];

  // Local storage key
  static const String _localStorageKey = 'my_garden_plants_local';
  bool _useLocalStorage = false; // Fallback flag

  // Stream subscription to cancel on dispose
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _plantsSubscription;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _loadFromLocalStorage(); // Load local data first
    _setupRealtimeStreams();
    _loadData().catchError((error) {
      debugPrint('Error loading initial data: $error');
      if (mounted) setState(() => _loading = false);
    });

    // Fallback: Set loading to false after 5 seconds if still loading
    Future.delayed(const Duration(seconds: 5), () {
      if (mounted && _loading) {
        setState(() => _loading = false);
      }
    });
  }

  @override
  void dispose() {
    _plantsSubscription?.cancel(); // Cancel stream subscription
    _tabController.dispose();
    super.dispose();
  }

  // LOCAL STORAGE METHODS - Backup when Firebase fails
  Future<void> _loadFromLocalStorage() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final plantsJson = prefs.getString(_localStorageKey);

      if (plantsJson != null && plantsJson.isNotEmpty) {
        final List<dynamic> decoded = jsonDecode(plantsJson);
        setState(() {
          _plants.clear();
          for (final item in decoded) {
            _plants.add(Map<String, dynamic>.from(item));
          }
          _useLocalStorage = true;
          _loading = false;
        });
        debugPrint('✅ Loaded ${_plants.length} plants from local storage');
        _loadTodayTasks();
        _calculateStats();
      }
    } catch (e) {
      debugPrint('❌ Error loading from local storage: $e');
    }
  }

  Future<void> _saveToLocalStorage() async {
    try {
      final prefs = await SharedPreferences.getInstance();

      // Convert Timestamps to ISO strings for JSON encoding
      final plantsForStorage = _plants.map((plant) {
        final plantCopy = Map<String, dynamic>.from(plant);

        // Convert Timestamp fields to strings
        if (plantCopy['plantedDate'] is Timestamp) {
          plantCopy['plantedDate'] = (plantCopy['plantedDate'] as Timestamp)
              .toDate()
              .toIso8601String();
        }
        if (plantCopy['lastWatered'] is Timestamp) {
          plantCopy['lastWatered'] = (plantCopy['lastWatered'] as Timestamp)
              .toDate()
              .toIso8601String();
        }
        if (plantCopy['lastFertilized'] is Timestamp) {
          plantCopy['lastFertilized'] =
              (plantCopy['lastFertilized'] as Timestamp)
                  .toDate()
                  .toIso8601String();
        }
        if (plantCopy['createdAt'] is Timestamp) {
          plantCopy['createdAt'] = (plantCopy['createdAt'] as Timestamp)
              .toDate()
              .toIso8601String();
        }
        if (plantCopy['updatedAt'] is Timestamp) {
          plantCopy['updatedAt'] = (plantCopy['updatedAt'] as Timestamp)
              .toDate()
              .toIso8601String();
        }

        return plantCopy;
      }).toList();

      final plantsJson = jsonEncode(plantsForStorage);
      await prefs.setString(_localStorageKey, plantsJson);
      debugPrint('✅ Saved ${_plants.length} plants to local storage');
    } catch (e) {
      debugPrint('❌ Error saving to local storage: $e');
    }
  }

  // Sync local plants to Firebase (for future offline-first functionality)
  // ignore: unused_element
  Future<void> _syncLocalToFirebase() async {
    try {
      if (!_useLocalStorage || _plants.isEmpty) return;

      debugPrint('🔄 Syncing ${_plants.length} local plants to Firebase...');

      for (final plant in _plants) {
        // Skip if already has Firebase ID
        if (plant['id'] != null && plant['id'].toString().length > 10) {
          continue;
        }

        // Remove local ID and add to Firebase
        final plantData = Map<String, dynamic>.from(plant);
        plantData.remove('id');

        final docRef = await _firestore
            .collection(_plantsCollection)
            .add(plantData);
        debugPrint('✅ Synced plant: ${plant['name']} with ID: ${docRef.id}');
      }

      debugPrint('✅ Local to Firebase sync complete');
      _useLocalStorage = false;
    } catch (e) {
      debugPrint('❌ Error syncing to Firebase: $e');
    }
  }

  Future<void> _loadData() async {
    await Future.wait([_loadTodayTasks(), _calculateStats()]);
  }

  void _setupRealtimeStreams() {
    // Listen to user's plants subcollection - role-based data isolation
    // Data stored under gardeners/{userId}/my_garden_plants
    final userId = _auth.currentUser?.uid;
    if (userId == null) {
      debugPrint('❌ No user logged in, cannot load plants');
      setState(() => _loading = false);
      return;
    }

    _plantsSubscription = _firestore
        .collection('gardeners')
        .doc(userId)
        .collection('my_garden_plants')
        .limit(100)
        .snapshots()
        .listen(
          (snapshot) {
            if (!mounted) return; // Don't process if widget is disposed

            debugPrint(
              '📊 Received ${snapshot.docs.length} plants from Firestore',
            );

            if (snapshot.docs.isEmpty) {
              // No plants in Firebase, check local storage or show empty state
              if (mounted) {
                setState(() {
                  _loading = false;
                });
              }
              return;
            }

            if (mounted) {
              setState(() {
                _plants.clear();
                for (final doc in snapshot.docs) {
                  final data = doc.data();
                  data['id'] = doc.id;
                  data['syncedToFirebase'] = true;
                  _plants.add(data);
                  debugPrint('✅ Loaded plant: ${data['name']}');
                }
                // Sort locally by plantedDate
                _plants.sort((a, b) {
                  try {
                    DateTime? dateA;
                    DateTime? dateB;

                    if (a['plantedDate'] is Timestamp) {
                      dateA = (a['plantedDate'] as Timestamp).toDate();
                    } else if (a['plantedDate'] is String) {
                      dateA = DateTime.parse(a['plantedDate']);
                    } else if (a['createdAt'] is Timestamp) {
                      dateA = (a['createdAt'] as Timestamp).toDate();
                    }

                    if (b['plantedDate'] is Timestamp) {
                      dateB = (b['plantedDate'] as Timestamp).toDate();
                    } else if (b['plantedDate'] is String) {
                      dateB = DateTime.parse(b['plantedDate']);
                    } else if (b['createdAt'] is Timestamp) {
                      dateB = (b['createdAt'] as Timestamp).toDate();
                    }

                    // Handle null dates - put them at the end
                    if (dateA == null && dateB == null) return 0;
                    if (dateA == null) return 1; // Move nulls to end
                    if (dateB == null) return -1; // Move nulls to end

                    return dateB.compareTo(
                      dateA,
                    ); // Descending order (newest first)
                  } catch (e) {
                    debugPrint('Sort error: $e');
                    return 0;
                  }
                });

                _loading = false;
                _useLocalStorage = false; // Successfully connected to Firebase
              });
            }

            // Save to local storage as backup
            _saveToLocalStorage();
            _loadTodayTasks();
            _calculateStats();
          },
          onError: (error) {
            if (!mounted) return; // Don't process if widget is disposed

            debugPrint('❌ Error loading plants from Firestore: $error');
            setState(() {
              _loading = false;
              _useLocalStorage = true; // Fall back to local storage
            });

            // Show user-friendly message
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text(
                    '📴 Offline mode - showing locally saved plants',
                  ),
                  backgroundColor: Colors.orange,
                  duration: Duration(seconds: 3),
                ),
              );
            }
          },
        );
  }

  Future<void> _loadTodayTasks() async {
    _todayTasks.clear();
    final today = DateTime.now();

    for (final plant in _plants) {
      // Check watering schedule
      if (plant['lastWatered'] != null) {
        DateTime? lastWatered;
        try {
          if (plant['lastWatered'] is Timestamp) {
            lastWatered = (plant['lastWatered'] as Timestamp).toDate();
          } else if (plant['lastWatered'] is String) {
            lastWatered = DateTime.parse(plant['lastWatered']);
          }
        } catch (e) {
          debugPrint('Error parsing lastWatered: $e');
        }

        if (lastWatered != null) {
          final daysSince = today.difference(lastWatered).inDays;
          final intervalDays = plant['intervalDays'] ?? 7;

          if (daysSince >= intervalDays) {
            _todayTasks.add({
              'type': 'water',
              'plant': plant['name'],
              'plantId': plant['id'],
              'icon': Icons.water_drop,
              'color': Colors.blue,
              'message': 'Water ${plant['name']}',
            });
          }
        }
      }

      // Check fertilization
      if (plant['lastFertilized'] != null) {
        DateTime? lastFert;
        try {
          if (plant['lastFertilized'] is Timestamp) {
            lastFert = (plant['lastFertilized'] as Timestamp).toDate();
          } else if (plant['lastFertilized'] is String) {
            lastFert = DateTime.parse(plant['lastFertilized']);
          }
        } catch (e) {
          debugPrint('Error parsing lastFertilized: $e');
        }

        if (lastFert != null) {
          final daysSince = today.difference(lastFert).inDays;

          if (daysSince >= 14) {
            _todayTasks.add({
              'type': 'fertilize',
              'plant': plant['name'],
              'plantId': plant['id'],
              'icon': Icons.eco,
              'color': Colors.green,
              'message': 'Fertilize ${plant['name']}',
            });
          }
        }
      }

      // Check for harvest readiness
      if (plant['growthStage'] == 'fruiting' && plant['plantedDate'] != null) {
        DateTime? planted;
        try {
          if (plant['plantedDate'] is Timestamp) {
            planted = (plant['plantedDate'] as Timestamp).toDate();
          } else if (plant['plantedDate'] is String) {
            planted = DateTime.parse(plant['plantedDate']);
          }
        } catch (e) {
          debugPrint('Error parsing plantedDate: $e');
        }

        if (planted != null) {
          final daysGrowing = today.difference(planted).inDays;
          final harvestDays = plant['harvestDays'] ?? 60;

          if (daysGrowing >= harvestDays) {
            _todayTasks.add({
              'type': 'harvest',
              'plant': plant['name'],
              'plantId': plant['id'],
              'icon': Icons.agriculture,
              'color': Colors.orange,
              'message': '${plant['name']} ready to harvest!',
            });
          }
        }
      }
    }
  }

  Future<void> _calculateStats() async {
    final total = _plants.length;
    final healthy = _plants.where((p) => p['healthStatus'] == 'healthy').length;
    final needsAttention = _plants
        .where((p) => p['healthStatus'] == 'needs_attention')
        .length;
    final critical = _plants
        .where((p) => p['healthStatus'] == 'critical')
        .length;

    var totalHarvests = 0;
    for (final plant in _plants) {
      totalHarvests += (plant['harvestCount'] ?? 0) as int;
    }

    setState(() {
      _stats = {
        'total': total,
        'healthy': healthy,
        'needsAttention': needsAttention,
        'critical': critical,
        'totalHarvests': totalHarvests,
        'todayTasks': _todayTasks.length,
      };
    });
  }

  List<Map<String, dynamic>> get _filteredPlants {
    if (_filterStatus == 'all') return _plants;
    return _plants.where((p) => p['healthStatus'] == _filterStatus).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F9F5),
      body: _loading
          ? const Center(
              child: CircularProgressIndicator(color: Color(0xFF2E7D32)),
            )
          : CustomScrollView(
              slivers: [
                _buildAppBar(),
                _buildStatsSection(),
                _buildTasksSection(),
                _buildFilterChips(),
                _buildPlantsGrid(),
              ],
            ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          debugPrint('🌱 Opening Add Plant Dialog...');
          debugPrint('🌱 Current plants count: ${_plants.length}');

          // Capture messenger before async gap
          final messenger = ScaffoldMessenger.of(context);

          await showDialog(
            context: context,
            builder: (context) => const AddPlantDialog(),
          );

          // Always refresh after dialog closes (plant may have been added)
          debugPrint('🌱 Refreshing plant data...');

          // Force a refresh
          if (!mounted) return;
          setState(() => _loading = true);
          await Future.delayed(const Duration(milliseconds: 800));
          await _loadData();
          if (!mounted) return;
          setState(() => _loading = false);

          debugPrint('🌱 After refresh: ${_plants.length} plants');

          if (_plants.isNotEmpty) {
            messenger.showSnackBar(
              SnackBar(
                content: Text('🌱 Garden: ${_plants.length} plant(s)'),
                backgroundColor: Colors.green,
                duration: const Duration(seconds: 2),
              ),
            );
          }
        },
        backgroundColor: const Color(0xFF2E7D32),
        icon: const Icon(Icons.add),
        label: Text(tr('Add Plant')),
      ),
    );
  }

  Widget _buildAppBar() {
    return SliverAppBar(
      expandedHeight: 120,
      floating: false,
      pinned: true,
      automaticallyImplyLeading: false,
      leading: IconButton(
        icon: const Icon(Icons.menu),
        onPressed: () {
          // Open the parent scaffold's drawer using the global key
          final scaffoldState = gardeningScaffoldKey.currentState;
          if (scaffoldState != null) {
            scaffoldState.openDrawer();
          }
        },
        tooltip: 'Menu',
      ),
      backgroundColor: const Color(0xFF2E7D32),
      flexibleSpace: FlexibleSpaceBar(
        title: Text(
          tr('My Garden'),
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
        background: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [const Color(0xFF2E7D32), const Color(0xFF1B5E20)],
            ),
          ),
          child: Stack(
            children: [
              Positioned(
                right: -20,
                bottom: -20,
                child: Icon(
                  Icons.grass,
                  size: 120,
                  color: Colors.white.withValues(alpha: 0.1),
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        // Offline mode indicator
        if (_useLocalStorage)
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.orange,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.cloud_off, size: 14, color: Colors.white),
                    const SizedBox(width: 4),
                    Text(
                      tr('Offline'),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        IconButton(
          icon: const Icon(Icons.search),
          onPressed: () => _showSearchDialog(),
        ),
        IconButton(
          icon: const Icon(Icons.refresh),
          onPressed: () async {
            debugPrint('🔄 Manual refresh triggered');
            setState(() => _loading = true);
            await _loadData();
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    tr(
                      '✅ Refreshed: {count} plants loaded',
                    ).replaceAll('{count}', _plants.length.toString()),
                  ),
                  duration: const Duration(seconds: 2),
                ),
              );
            }
          },
          tooltip: tr('Refresh'),
        ),
        IconButton(
          icon: const Icon(Icons.sort),
          onPressed: () => _showSortDialog(),
        ),
        PopupMenuButton<String>(
          icon: const Icon(Icons.more_vert),
          onSelected: (value) async {
            if (value == 'clear_data') {
              final result = await showDialog<bool>(
                context: context,
                builder: (context) => _buildClearDataDialog(),
              );

              if (result == true && mounted) {
                // Data was cleared, refresh the view
                setState(() {
                  _plants.clear();
                  _loading = true;
                });
                await Future.delayed(const Duration(milliseconds: 500));
                await _loadData();
                if (mounted) setState(() => _loading = false);
              }
            }
          },
          itemBuilder: (context) => [
            PopupMenuItem(
              value: 'clear_data',
              child: Row(
                children: [
                  const Icon(Icons.delete_forever, color: Colors.red),
                  const SizedBox(width: 8),
                  Text(tr('Clear All Data')),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildStatsSection() {
    if (_stats == null) {
      return const SliverToBoxAdapter(child: SizedBox.shrink());
    }

    return SliverToBoxAdapter(
      child: Container(
        margin: const EdgeInsets.all(16),
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.analytics_outlined, color: Color(0xFF2E7D32)),
                const SizedBox(width: 8),
                Text(
                  tr('Garden Overview'),
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF1B5E20),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildStatCard(
                  tr('Total Plants'),
                  _stats!['total'].toString(),
                  Icons.yard,
                  const Color(0xFF2E7D32),
                ),
                _buildStatCard(
                  tr('Healthy'),
                  _stats!['healthy'].toString(),
                  Icons.favorite,
                  Colors.green,
                ),
                _buildStatCard(
                  tr('Tasks Today'),
                  _stats!['todayTasks'].toString(),
                  Icons.task_alt,
                  Colors.orange,
                ),
                _buildStatCard(
                  tr('Harvests'),
                  _stats!['totalHarvests'].toString(),
                  Icons.agriculture,
                  Colors.brown,
                ),
              ],
            ),
            if (_stats!['needsAttention'] > 0 || _stats!['critical'] > 0) ...[
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.orange.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: Colors.orange.withValues(alpha: 0.3),
                  ),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.warning_amber,
                      color: Colors.orange,
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        '${_stats!['needsAttention']} plant(s) need attention, ${_stats!['critical']} in critical condition',
                        style: const TextStyle(
                          color: Colors.orange,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildStatCard(
    String label,
    String value,
    IconData icon,
    Color color,
  ) {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.1),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, color: color, size: 24),
        ),
        const SizedBox(height: 8),
        Text(
          value,
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
        Text(
          label,
          style: TextStyle(fontSize: 11, color: Colors.grey[600]),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }

  Widget _buildTasksSection() {
    if (_todayTasks.isEmpty) {
      return const SliverToBoxAdapter(child: SizedBox.shrink());
    }

    return SliverToBoxAdapter(
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.today, color: Color(0xFF2E7D32), size: 20),
                const SizedBox(width: 8),
                const Text(
                  'Today\'s Tasks',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF1B5E20),
                  ),
                ),
                const Spacer(),
                TextButton(
                  onPressed: () => _showAllTasks(),
                  child: const Text('View All'),
                ),
              ],
            ),
            const SizedBox(height: 12),
            ...List.generate(
              _todayTasks.length > 3 ? 3 : _todayTasks.length,
              (i) => _buildTaskCard(_todayTasks[i]),
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  Widget _buildTaskCard(Map<String, dynamic> task) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: task['color'].withOpacity(0.3)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: task['color'].withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(task['icon'], color: task['color'], size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              task['message'],
              style: const TextStyle(fontWeight: FontWeight.w500),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.check_circle_outline),
            color: Colors.green,
            onPressed: () => _completeTask(task),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChips() {
    return SliverToBoxAdapter(
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        height: 50,
        child: ListView(
          scrollDirection: Axis.horizontal,
          children: [
            _buildFilterChip(tr('All'), 'all', _plants.length),
            _buildFilterChip(tr('Healthy'), 'healthy', _stats?['healthy'] ?? 0),
            _buildFilterChip(
              tr('Needs Attention'),
              'needs_attention',
              _stats?['needsAttention'] ?? 0,
            ),
            _buildFilterChip(
              tr('Critical'),
              'critical',
              _stats?['critical'] ?? 0,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFilterChip(String label, String status, int count) {
    final selected = _filterStatus == status;
    return Container(
      margin: const EdgeInsets.only(right: 8),
      child: FilterChip(
        label: Text('$label ($count)'),
        selected: selected,
        onSelected: (val) {
          setState(() => _filterStatus = status);
        },
        backgroundColor: Colors.white,
        selectedColor: const Color(0xFF2E7D32).withValues(alpha: 0.2),
        checkmarkColor: const Color(0xFF2E7D32),
        labelStyle: TextStyle(
          color: selected ? const Color(0xFF2E7D32) : Colors.grey[700],
          fontWeight: selected ? FontWeight.bold : FontWeight.normal,
        ),
      ),
    );
  }

  Widget _buildPlantsGrid() {
    final filtered = _filteredPlants;

    debugPrint(
      '🌱 Building plants grid: ${filtered.length} plants (total: ${_plants.length})',
    );

    if (filtered.isEmpty) {
      return SliverToBoxAdapter(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(
              children: [
                Icon(Icons.yard, size: 80, color: Colors.grey[300]),
                const SizedBox(height: 16),
                Text(
                  _filterStatus == 'all'
                      ? tr('No plants in your garden yet')
                      : tr('No plants with this status'),
                  style: TextStyle(fontSize: 18, color: Colors.grey[600]),
                ),
                const SizedBox(height: 8),
                Text(
                  _filterStatus == 'all'
                      ? tr('Tap the "+ Add Plant" button below to get started!')
                      : tr('Try changing the filter'),
                  style: TextStyle(color: Colors.grey[500]),
                  textAlign: TextAlign.center,
                ),
                if (_useLocalStorage) ...[
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.orange.shade50,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.orange.shade200),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.cloud_off,
                          color: Colors.orange.shade700,
                          size: 20,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            tr(
                              'You\'re offline. Plants you add will sync when online.',
                            ),
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.orange.shade900,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      );
    }

    return SliverPadding(
      padding: const EdgeInsets.all(16),
      sliver: SliverGrid(
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
          childAspectRatio: 0.75,
        ),
        delegate: SliverChildBuilderDelegate(
          (context, i) => _buildPlantCard(filtered[i]),
          childCount: filtered.length,
        ),
      ),
    );
  }

  Widget _buildPlantCard(Map<String, dynamic> plant) {
    final healthStatus = plant['healthStatus'] ?? 'healthy';
    final Color statusColor = healthStatus == 'healthy'
        ? Colors.green
        : healthStatus == 'needs_attention'
        ? Colors.orange
        : Colors.red;

    final growthStage = plant['growthStage'] ?? 'vegetative';

    int daysGrowing = 0;
    if (plant['plantedDate'] != null) {
      try {
        DateTime? plantedDate;
        if (plant['plantedDate'] is Timestamp) {
          plantedDate = (plant['plantedDate'] as Timestamp).toDate();
        } else if (plant['plantedDate'] is String) {
          plantedDate = DateTime.parse(plant['plantedDate']);
        }
        if (plantedDate != null) {
          daysGrowing = DateTime.now().difference(plantedDate).inDays;
        }
      } catch (e) {
        debugPrint('Error parsing plantedDate in card: $e');
      }
    }

    return GestureDetector(
      onTap: () => _showPlantDetails(plant),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.08),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Plant Image/Icon
            Container(
              height: 120,
              decoration: BoxDecoration(
                color: const Color(0xFF2E7D32).withValues(alpha: 0.1),
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(16),
                ),
              ),
              child: Stack(
                children: [
                  // Show image if available, otherwise show emoji
                  if (plant['imagePath'] != null &&
                      plant['imagePath'].toString().isNotEmpty)
                    ClipRRect(
                      borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(16),
                      ),
                      child: Image.file(
                        File(plant['imagePath']),
                        width: double.infinity,
                        height: 120,
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) {
                          // Fallback to emoji if image fails to load
                          return Center(
                            child: Text(
                              plant['emoji'] ?? '🌱',
                              style: const TextStyle(fontSize: 60),
                            ),
                          );
                        },
                      ),
                    )
                  else
                    Center(
                      child: Text(
                        plant['emoji'] ?? '🌱',
                        style: const TextStyle(fontSize: 60),
                      ),
                    ),
                  // Health status badge
                  Positioned(
                    top: 8,
                    right: 8,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: statusColor,
                        borderRadius: BorderRadius.circular(12),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.2),
                            blurRadius: 4,
                          ),
                        ],
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            healthStatus == 'healthy'
                                ? Icons.favorite
                                : healthStatus == 'needs_attention'
                                ? Icons.warning_amber
                                : Icons.error,
                            color: Colors.white,
                            size: 12,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    plant['name'] ?? 'Unknown Plant',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _getGrowthStageLabel(growthStage),
                    style: TextStyle(fontSize: 11, color: Colors.grey[600]),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Icon(
                        Icons.calendar_today,
                        size: 12,
                        color: Colors.grey[600],
                      ),
                      const SizedBox(width: 4),
                      Text(
                        '$daysGrowing days',
                        style: TextStyle(fontSize: 11, color: Colors.grey[600]),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _getGrowthStageLabel(String stage) {
    switch (stage) {
      case 'seedling':
        return '🌱 Seedling';
      case 'vegetative':
        return '🌿 Growing';
      case 'flowering':
        return '🌸 Flowering';
      case 'fruiting':
        return '🍎 Fruiting';
      default:
        return '🌱 Growing';
    }
  }

  void _showSearchDialog() {
    // Implement search functionality
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(tr('Search feature coming soon!'))));
  }

  void _showSortDialog() {
    showModalBottomSheet(
      context: context,
      builder: (context) => Container(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              tr('Sort By'),
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            ListTile(
              leading: const Icon(Icons.calendar_today),
              title: Text(tr('Date Added')),
              onTap: () => Navigator.pop(context),
            ),
            ListTile(
              leading: const Icon(Icons.sort_by_alpha),
              title: Text(tr('Name')),
              onTap: () => Navigator.pop(context),
            ),
            ListTile(
              leading: const Icon(Icons.favorite),
              title: Text(tr('Health Status')),
              onTap: () => Navigator.pop(context),
            ),
          ],
        ),
      ),
    );
  }

  void _showAllTasks() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.7,
        minChildSize: 0.5,
        maxChildSize: 0.95,
        builder: (context, scrollController) => Container(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                tr('All Tasks'),
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 16),
              Expanded(
                child: ListView.builder(
                  controller: scrollController,
                  itemCount: _todayTasks.length,
                  itemBuilder: (context, i) => _buildTaskCard(_todayTasks[i]),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showPlantDetails(Map<String, dynamic> plant) async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => PlantDetailsScreen(plant: plant)),
    );

    // Refresh data after returning (plant may have been edited or deleted)
    await _loadData();

    // If plant was deleted (result == true), show appropriate message
    if (result == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('🌱 Garden: ${_plants.length} plant(s)'),
          backgroundColor: Colors.green,
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  Widget _buildClearDataDialog() {
    return AlertDialog(
      title: Text(tr('Clear All Plants?')),
      content: Text(
        tr(
          'This will delete ALL plants from Firebase and local storage.\n\nThis action cannot be undone!',
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: Text(tr('Cancel')),
        ),
        ElevatedButton(
          onPressed: () async {
            Navigator.pop(context, false);
            _clearAllData();
          },
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.red,
            foregroundColor: Colors.white,
          ),
          child: Text(tr('Delete All')),
        ),
      ],
    );
  }

  Future<void> _clearAllData() async {
    try {
      // Show loading
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => const Center(
          child: Card(
            child: Padding(
              padding: EdgeInsets.all(20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CircularProgressIndicator(color: Colors.red),
                  SizedBox(height: 16),
                  Text('Clearing all data...'),
                ],
              ),
            ),
          ),
        ),
      );

      // Delete all plants from Firebase (user's subcollection)
      final userId = _auth.currentUser?.uid;
      if (userId != null) {
        final snapshot = await _firestore
            .collection('gardeners')
            .doc(userId)
            .collection('my_garden_plants')
            .get();
        for (final doc in snapshot.docs) {
          await doc.reference.delete();
        }
      }

      // Clear local storage
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_localStorageKey);

      if (!mounted) return;
      Navigator.pop(context); // Close loading

      setState(() {
        _plants.clear();
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(tr('✅ All plants cleared')),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      debugPrint('❌ Error clearing data: $e');
      if (!mounted) return;
      Navigator.pop(context); // Close loading

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            tr(
              'Error clearing data: {error}',
            ).replaceAll('{error}', e.toString()),
          ),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  void _completeTask(Map<String, dynamic> task) async {
    try {
      final userId = _auth.currentUser?.uid;
      if (userId == null) return;

      final plantId = task['plantId'];
      final plantRef = _firestore
          .collection('gardeners')
          .doc(userId)
          .collection('my_garden_plants')
          .doc(plantId);

      if (task['type'] == 'water') {
        // Update last watered date
        await plantRef.update({'lastWatered': FieldValue.serverTimestamp()});

        // Create care log in user's subcollection
        await _firestore
            .collection('gardeners')
            .doc(userId)
            .collection('care_logs')
            .add({
              'plantId': plantId,
              'plantName': task['plant'],
              'action': 'water',
              'notes': 'Watered plant',
              'timestamp': FieldValue.serverTimestamp(),
              'userId': userId,
            });
      } else if (task['type'] == 'fertilize') {
        await plantRef.update({'lastFertilized': FieldValue.serverTimestamp()});

        await _firestore
            .collection('gardeners')
            .doc(userId)
            .collection('care_logs')
            .add({
              'plantId': plantId,
              'plantName': task['plant'],
              'action': 'fertilize',
              'notes': 'Applied fertilizer',
              'timestamp': FieldValue.serverTimestamp(),
              'userId': userId,
            });
      } else if (task['type'] == 'harvest') {
        // Increment harvest count
        await plantRef.update({'harvestCount': FieldValue.increment(1)});

        await _firestore
            .collection('gardeners')
            .doc(userId)
            .collection('care_logs')
            .add({
              'plantId': plantId,
              'plantName': task['plant'],
              'action': 'harvest',
              'notes': 'Harvested produce',
              'timestamp': FieldValue.serverTimestamp(),
              'userId': userId,
            });
      }

      setState(() {
        _todayTasks.remove(task);
      });

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(tr('✅ Task completed!')),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            tr(
              'Error completing task: {error}',
            ).replaceAll('{error}', e.toString()),
          ),
          backgroundColor: Colors.red,
        ),
      );
    }
  }
}

// Plant Details Screen
class PlantDetailsScreen extends StatefulWidget {
  final Map<String, dynamic> plant;

  const PlantDetailsScreen({super.key, required this.plant});

  @override
  State<PlantDetailsScreen> createState() => _PlantDetailsScreenState();
}

class _PlantDetailsScreenState extends State<PlantDetailsScreen>
    with TranslationMixin {
  late Map<String, dynamic> _plant;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  // Role-based subcollection paths - data stored under gardeners/{userId}/
  String get _plantsCollection =>
      'gardeners/${_auth.currentUser?.uid ?? "anonymous"}/my_garden_plants';

  final List<Map<String, dynamic>> _careLogs = [];
  bool _loadingLogs = true;

  @override
  void initState() {
    super.initState();
    _plant = Map.from(widget.plant);
    _loadCareLogs();
  }

  void _loadCareLogs() {
    final userId = _auth.currentUser?.uid;
    if (userId == null) {
      setState(() => _loadingLogs = false);
      return;
    }

    _firestore
        .collection('gardeners')
        .doc(userId)
        .collection('care_logs')
        .where('plantId', isEqualTo: _plant['id'])
        .limit(10)
        .snapshots()
        .listen(
          (snapshot) {
            debugPrint('📊 Loaded ${snapshot.docs.length} care logs');

            setState(() {
              _careLogs.clear();
              for (final doc in snapshot.docs) {
                final data = doc.data();
                data['id'] = doc.id;
                _careLogs.add(data);
              }
              // Sort locally by timestamp
              _careLogs.sort((a, b) {
                try {
                  DateTime? dateA;
                  DateTime? dateB;

                  if (a['timestamp'] is Timestamp) {
                    dateA = (a['timestamp'] as Timestamp).toDate();
                  } else if (a['timestamp'] is String) {
                    dateA = DateTime.parse(a['timestamp']);
                  }

                  if (b['timestamp'] is Timestamp) {
                    dateB = (b['timestamp'] as Timestamp).toDate();
                  } else if (b['timestamp'] is String) {
                    dateB = DateTime.parse(b['timestamp']);
                  }
                  if (dateA == null && dateB == null) return 0;
                  if (dateA == null) return 1;
                  if (dateB == null) return -1;
                  return dateB.compareTo(dateA); // Descending order
                } catch (e) {
                  return 0;
                }
              });

              _loadingLogs = false;
            });
          },
          onError: (error) {
            debugPrint('❌ Error loading care logs: $error');
            setState(() => _loadingLogs = false);
          },
        );
  }

  @override
  Widget build(BuildContext context) {
    int daysGrowing = 0;
    if (_plant['plantedDate'] != null) {
      try {
        DateTime? plantedDate;
        if (_plant['plantedDate'] is Timestamp) {
          plantedDate = (_plant['plantedDate'] as Timestamp).toDate();
        } else if (_plant['plantedDate'] is String) {
          plantedDate = DateTime.parse(_plant['plantedDate']);
        }
        if (plantedDate != null) {
          daysGrowing = DateTime.now().difference(plantedDate).inDays;
        }
      } catch (e) {
        debugPrint('Error parsing plantedDate in details: $e');
      }
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF5F9F5),
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 200,
            pinned: true,
            flexibleSpace: FlexibleSpaceBar(
              title: Text(_plant['name'] ?? tr('Plant Details')),
              background: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [const Color(0xFF2E7D32), const Color(0xFF1B5E20)],
                  ),
                ),
                child: Center(
                  child: Text(
                    _plant['emoji'] ?? '🌱',
                    style: const TextStyle(fontSize: 80),
                  ),
                ),
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildInfoCard('Growth Timeline', [
                    _buildInfoRow(
                      'Planted',
                      _plant['plantedDate'] != null
                          ? DateFormat.yMMMd().format(
                              _plant['plantedDate'] is Timestamp
                                  ? (_plant['plantedDate'] as Timestamp)
                                        .toDate()
                                  : DateTime.parse(_plant['plantedDate']),
                            )
                          : 'Unknown',
                    ),
                    _buildInfoRow('Days Growing', '$daysGrowing days'),
                    _buildInfoRow(
                      'Growth Stage',
                      _getGrowthStageLabel(
                        _plant['growthStage'] ?? 'vegetative',
                      ),
                    ),
                    _buildInfoRow(
                      'Health Status',
                      _getHealthStatusLabel(
                        _plant['healthStatus'] ?? 'healthy',
                      ),
                    ),
                  ]),
                  const SizedBox(height: 16),

                  // AI Analysis Section
                  if (_plant['aiAnalysis'] != null ||
                      (_plant['diseases'] as List?)?.isNotEmpty == true ||
                      (_plant['pests'] as List?)?.isNotEmpty == true) ...[
                    _buildAIAnalysisCard(),
                    const SizedBox(height: 16),
                  ],

                  _buildInfoCard('Care Schedule', [
                    _buildInfoRow(
                      'Watering',
                      'Every ${_plant['intervalDays'] ?? 7} days',
                    ),
                    _buildInfoRow(
                      'Last Watered',
                      _plant['lastWatered'] != null
                          ? DateFormat.yMMMd().format(
                              _plant['lastWatered'] is Timestamp
                                  ? (_plant['lastWatered'] as Timestamp)
                                        .toDate()
                                  : DateTime.parse(_plant['lastWatered']),
                            )
                          : 'Never',
                    ),
                    _buildInfoRow('Fertilization', 'Every 14 days'),
                    _buildInfoRow(
                      'Last Fertilized',
                      _plant['lastFertilized'] != null
                          ? DateFormat.yMMMd().format(
                              _plant['lastFertilized'] is Timestamp
                                  ? (_plant['lastFertilized'] as Timestamp)
                                        .toDate()
                                  : DateTime.parse(_plant['lastFertilized']),
                            )
                          : 'Never',
                    ),
                  ]),
                  const SizedBox(height: 16),
                  _buildInfoCard('Notes', [
                    Text(_plant['notes'] ?? 'No notes added yet'),
                  ]),
                  const SizedBox(height: 16),
                  _buildCareHistoryCard(),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: () => _waterPlant(),
                          icon: const Icon(Icons.water_drop),
                          label: const Text('Water Now'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.blue,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.all(16),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: () => _fertilizePlant(),
                          icon: const Icon(Icons.eco),
                          label: const Text('Fertilize'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.green,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.all(16),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        flex: 2,
                        child: OutlinedButton.icon(
                          onPressed: () => _editPlant(),
                          icon: const Icon(Icons.edit),
                          label: const Text('Edit Plant'),
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.all(16),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => _deletePlant(),
                          icon: const Icon(Icons.delete),
                          label: const Text('Delete'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.red,
                            padding: const EdgeInsets.all(16),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoCard(String title, List<Widget> children) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Color(0xFF1B5E20),
            ),
          ),
          const SizedBox(height: 12),
          ...children,
        ],
      ),
    );
  }

  Widget _buildCareHistoryCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            tr('Care History'),
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Color(0xFF1B5E20),
            ),
          ),
          const SizedBox(height: 12),
          if (_loadingLogs)
            const Center(child: CircularProgressIndicator())
          else if (_careLogs.isEmpty)
            Text(tr('No care history yet'))
          else
            ...List.generate(
              _careLogs.length > 5 ? 5 : _careLogs.length,
              (i) => _buildCareLogItem(_careLogs[i]),
            ),
        ],
      ),
    );
  }

  Widget _buildCareLogItem(Map<String, dynamic> log) {
    IconData icon;
    Color color;

    switch (log['action']) {
      case 'water':
        icon = Icons.water_drop;
        color = Colors.blue;
        break;
      case 'fertilize':
        icon = Icons.eco;
        color = Colors.green;
        break;
      case 'harvest':
        icon = Icons.agriculture;
        color = Colors.orange;
        break;
      case 'prune':
        icon = Icons.content_cut;
        color = Colors.brown;
        break;
      default:
        icon = Icons.info;
        color = Colors.grey;
    }

    String timeAgo = 'Unknown';
    if (log['timestamp'] != null) {
      try {
        DateTime? timestamp;
        if (log['timestamp'] is Timestamp) {
          timestamp = (log['timestamp'] as Timestamp).toDate();
        } else if (log['timestamp'] is String) {
          timestamp = DateTime.parse(log['timestamp']);
        }
        if (timestamp != null) {
          final difference = DateTime.now().difference(timestamp);
          if (difference.inDays > 0) {
            timeAgo = '${difference.inDays}d ago';
          } else if (difference.inHours > 0) {
            timeAgo = '${difference.inHours}h ago';
          } else if (difference.inMinutes > 0) {
            timeAgo = '${difference.inMinutes}m ago';
          } else {
            timeAgo = 'Just now';
          }
        }
      } catch (e) {
        debugPrint('Error parsing timestamp in care log: $e');
      }
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: color, size: 16),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  log['notes'] ?? log['action'],
                  style: const TextStyle(fontWeight: FontWeight.w500),
                ),
                Text(
                  timeAgo,
                  style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: TextStyle(color: Colors.grey[600])),
          Text(value, style: const TextStyle(fontWeight: FontWeight.w500)),
        ],
      ),
    );
  }

  String _getGrowthStageLabel(String stage) {
    switch (stage) {
      case 'seedling':
        return '🌱 Seedling';
      case 'vegetative':
        return '🌿 Growing';
      case 'flowering':
        return '🌸 Flowering';
      case 'fruiting':
        return '🍎 Fruiting';
      default:
        return '🌱 Growing';
    }
  }

  String _getHealthStatusLabel(String status) {
    switch (status) {
      case 'healthy':
        return '❤️ Healthy';
      case 'needs_attention':
        return '⚠️ Needs Attention';
      case 'critical':
        return '🚨 Critical';
      default:
        return '❤️ Healthy';
    }
  }

  void _waterPlant() async {
    try {
      final userId = _auth.currentUser?.uid;
      if (userId == null) return;

      final plantId = _plant['id'];
      await _firestore
          .collection('gardeners')
          .doc(userId)
          .collection('my_garden_plants')
          .doc(plantId)
          .update({'lastWatered': FieldValue.serverTimestamp()});

      await _firestore
          .collection('gardeners')
          .doc(userId)
          .collection('care_logs')
          .add({
            'plantId': plantId,
            'plantName': _plant['name'],
            'action': 'water',
            'notes': 'Watered plant',
            'timestamp': FieldValue.serverTimestamp(),
            'userId': userId,
          });

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(tr('💧 Plant watered successfully!')),
          backgroundColor: Colors.blue,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            tr('Error: {error}').replaceAll('{error}', e.toString()),
          ),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  void _fertilizePlant() async {
    try {
      final userId = _auth.currentUser?.uid;
      if (userId == null) return;

      final plantId = _plant['id'];
      await _firestore
          .collection('gardeners')
          .doc(userId)
          .collection('my_garden_plants')
          .doc(plantId)
          .update({'lastFertilized': FieldValue.serverTimestamp()});

      await _firestore
          .collection('gardeners')
          .doc(userId)
          .collection('care_logs')
          .add({
            'plantId': plantId,
            'plantName': _plant['name'],
            'action': 'fertilize',
            'notes': 'Applied fertilizer',
            'timestamp': FieldValue.serverTimestamp(),
            'userId': userId,
          });

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(tr('🌿 Plant fertilized successfully!')),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            tr('Error: {error}').replaceAll('{error}', e.toString()),
          ),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Widget _buildAIAnalysisCard() {
    final aiAnalysis = _plant['aiAnalysis'] as Map<String, dynamic>?;
    final diseases = (_plant['diseases'] as List?)?.cast<String>() ?? [];
    final pests = (_plant['pests'] as List?)?.cast<String>() ?? [];
    final symptoms = (_plant['symptoms'] as List?)?.cast<String>() ?? [];
    final careAdvice = (_plant['careAdvice'] as List?)?.cast<String>() ?? [];

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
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
                  gradient: LinearGradient(
                    colors: [
                      const Color(0xFF7A3FFF).withValues(alpha: 0.2),
                      const Color(0xFF00C2FF).withValues(alpha: 0.1),
                    ],
                  ),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.auto_awesome,
                  color: Color(0xFF7A3FFF),
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              const Text(
                'AI Analysis',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF1B5E20),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Health Issues
          if (diseases.isNotEmpty ||
              pests.isNotEmpty ||
              symptoms.isNotEmpty) ...[
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.red.withValues(alpha: 0.05),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.red.withValues(alpha: 0.2)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.warning_amber,
                        color: Colors.red.shade700,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      const Text(
                        'Issues Detected',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                  if (diseases.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text(
                      'Diseases:',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: Colors.red.shade700,
                        fontSize: 13,
                      ),
                    ),
                    ...diseases.map(
                      (d) => Padding(
                        padding: const EdgeInsets.only(left: 12, top: 4),
                        child: Row(
                          children: [
                            Icon(
                              Icons.circle,
                              size: 6,
                              color: Colors.red.shade700,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                d,
                                style: const TextStyle(fontSize: 13),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                  if (pests.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text(
                      'Pests:',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: Colors.orange.shade700,
                        fontSize: 13,
                      ),
                    ),
                    ...pests.map(
                      (p) => Padding(
                        padding: const EdgeInsets.only(left: 12, top: 4),
                        child: Row(
                          children: [
                            Icon(
                              Icons.circle,
                              size: 6,
                              color: Colors.orange.shade700,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                p,
                                style: const TextStyle(fontSize: 13),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                  if (symptoms.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text(
                      'Symptoms:',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: Colors.amber.shade700,
                        fontSize: 13,
                      ),
                    ),
                    ...symptoms.map(
                      (s) => Padding(
                        padding: const EdgeInsets.only(left: 12, top: 4),
                        child: Row(
                          children: [
                            Icon(
                              Icons.circle,
                              size: 6,
                              color: Colors.amber.shade700,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                s,
                                style: const TextStyle(fontSize: 13),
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
            const SizedBox(height: 12),
          ],

          // Care Advice
          if (careAdvice.isNotEmpty) ...[
            const Text(
              'Care Recommendations:',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 14,
                color: Color(0xFF2E7D32),
              ),
            ),
            const SizedBox(height: 8),
            ...careAdvice.map(
              (advice) => Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.check_circle,
                      color: Color(0xFF2E7D32),
                      size: 16,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(advice, style: const TextStyle(fontSize: 13)),
                    ),
                  ],
                ),
              ),
            ),
          ],

          if (aiAnalysis?['confidence'] != null) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                Icon(Icons.psychology, size: 14, color: Colors.grey[600]),
                const SizedBox(width: 6),
                Text(
                  'AI Confidence: ${aiAnalysis!['confidence']}',
                  style: TextStyle(
                    fontSize: 11,
                    color: Colors.grey[600],
                    fontStyle: FontStyle.italic,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  void _editPlant() async {
    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (context) => EditPlantDialog(plant: _plant),
    );

    if (result != null && mounted) {
      setState(() {
        _plant.addAll(result);
      });

      // Update in Firebase
      try {
        await _firestore.collection(_plantsCollection).doc(_plant['id']).update(
          {...result, 'updatedAt': FieldValue.serverTimestamp()},
        );

        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(tr('✅ Plant updated successfully!')),
            backgroundColor: Colors.green,
          ),
        );
      } catch (e) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              tr(
                'Error updating plant: {error}',
              ).replaceAll('{error}', e.toString()),
            ),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  void _deletePlant() async {
    // Show confirmation dialog
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(tr('Delete Plant?')),
        content: Text(
          tr(
            'Are you sure you want to remove "{name}" from your garden?\n\nThis action cannot be undone.',
          ).replaceAll('{name}', _plant['name']),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(tr('Cancel')),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            child: Text(tr('Delete')),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    // Show loading
    if (!mounted) return;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const Center(
        child: Card(
          child: Padding(
            padding: EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircularProgressIndicator(color: Colors.red),
                SizedBox(height: 16),
                Text('Deleting plant...'),
              ],
            ),
          ),
        ),
      ),
    );

    try {
      // Delete from Firebase
      if (_plant['id'] != null) {
        await _firestore
            .collection(_plantsCollection)
            .doc(_plant['id'])
            .delete();
        debugPrint('✅ Plant deleted from Firebase');
      }

      // Delete from local storage
      try {
        final sp = await SharedPreferences.getInstance();
        final list = sp.getStringList('garden_my_favorites_v1') ?? [];
        list.removeWhere((item) {
          try {
            final plantData = jsonDecode(item);
            return plantData['id'] == _plant['id'];
          } catch (e) {
            return false;
          }
        });
        await sp.setStringList('garden_my_favorites_v1', list);
        debugPrint('✅ Plant deleted from local storage');
      } catch (e) {
        debugPrint('⚠️ Error deleting from local storage: $e');
      }

      // Close loading dialog
      if (mounted) Navigator.of(context).pop();

      if (!mounted) return;

      // Show success and go back
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            tr(
              '✅ {name} removed from garden',
            ).replaceAll('{name}', _plant['name']),
          ),
          backgroundColor: Colors.green,
          duration: const Duration(seconds: 2),
        ),
      );

      // Pop back to garden screen
      Navigator.of(context).pop(true); // Return true to indicate deletion
    } catch (e) {
      debugPrint('❌ Error deleting plant: $e');

      // Close loading dialog
      if (mounted) Navigator.of(context).pop();

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            tr(
              'Error deleting plant: {error}',
            ).replaceAll('{error}', e.toString()),
          ),
          backgroundColor: Colors.red,
          duration: const Duration(seconds: 4),
        ),
      );
    }
  }
}

// Edit Plant Dialog
class EditPlantDialog extends StatefulWidget {
  final Map<String, dynamic> plant;

  const EditPlantDialog({super.key, required this.plant});

  @override
  State<EditPlantDialog> createState() => _EditPlantDialogState();
}

class _EditPlantDialogState extends State<EditPlantDialog>
    with TranslationMixin {
  late TextEditingController _nameController;
  late TextEditingController _notesController;
  late String _healthStatus;
  late String _growthStage;
  late int _intervalDays;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.plant['name']);
    _notesController = TextEditingController(text: widget.plant['notes'] ?? '');
    _healthStatus = widget.plant['healthStatus'] ?? 'healthy';
    _growthStage = widget.plant['growthStage'] ?? 'vegetative';
    _intervalDays = widget.plant['intervalDays'] ?? 7;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.edit, color: Color(0xFF2E7D32)),
                  const SizedBox(width: 12),
                  const Text(
                    'Edit Plant',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF1B5E20),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),

              TextField(
                controller: _nameController,
                decoration: const InputDecoration(
                  labelText: 'Plant Name',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.yard),
                ),
              ),
              const SizedBox(height: 16),

              DropdownButtonFormField<String>(
                initialValue: _healthStatus,
                decoration: const InputDecoration(
                  labelText: 'Health Status',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.favorite),
                ),
                items: const [
                  DropdownMenuItem(value: 'healthy', child: Text('❤️ Healthy')),
                  DropdownMenuItem(
                    value: 'needs_attention',
                    child: Text('⚠️ Needs Attention'),
                  ),
                  DropdownMenuItem(
                    value: 'critical',
                    child: Text('🚨 Critical'),
                  ),
                ],
                onChanged: (value) => setState(() => _healthStatus = value!),
              ),
              const SizedBox(height: 16),

              DropdownButtonFormField<String>(
                initialValue: _growthStage,
                decoration: const InputDecoration(
                  labelText: 'Growth Stage',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.trending_up),
                ),
                items: const [
                  DropdownMenuItem(
                    value: 'seedling',
                    child: Text('🌱 Seedling'),
                  ),
                  DropdownMenuItem(
                    value: 'vegetative',
                    child: Text('🌿 Growing'),
                  ),
                  DropdownMenuItem(
                    value: 'flowering',
                    child: Text('🌸 Flowering'),
                  ),
                  DropdownMenuItem(
                    value: 'fruiting',
                    child: Text('🍎 Fruiting'),
                  ),
                ],
                onChanged: (value) => setState(() => _growthStage = value!),
              ),
              const SizedBox(height: 16),

              DropdownButtonFormField<int>(
                initialValue: _intervalDays,
                decoration: const InputDecoration(
                  labelText: 'Watering Interval',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.water_drop),
                ),
                items: const [
                  DropdownMenuItem(value: 1, child: Text('Daily')),
                  DropdownMenuItem(value: 2, child: Text('Every 2 days')),
                  DropdownMenuItem(value: 3, child: Text('Every 3 days')),
                  DropdownMenuItem(value: 7, child: Text('Weekly')),
                  DropdownMenuItem(value: 10, child: Text('Every 10 days')),
                  DropdownMenuItem(value: 14, child: Text('Biweekly')),
                ],
                onChanged: (value) => setState(() => _intervalDays = value!),
              ),
              const SizedBox(height: 16),

              TextField(
                controller: _notesController,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Notes',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.notes),
                ),
              ),
              const SizedBox(height: 24),

              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('Cancel'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () {
                        final updates = {
                          'name': _nameController.text.trim(),
                          'healthStatus': _healthStatus,
                          'growthStage': _growthStage,
                          'intervalDays': _intervalDays,
                          'notes': _notesController.text.trim(),
                        };
                        Navigator.pop(context, updates);
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF2E7D32),
                        foregroundColor: Colors.white,
                      ),
                      child: const Text('Save'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
