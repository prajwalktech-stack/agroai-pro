import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:io';
import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '/services/translation/translation_mixin.dart';
import '/services/garden_journal_ai_service.dart';
import '/services/cost/cost_controls.dart';

/// Garden Journal Screen
/// Photo diary with notes, observations, growth tracking charts,
/// timeline view, and PDF export capability
class GardenJournalScreen extends StatefulWidget {
  const GardenJournalScreen({super.key});

  @override
  State<GardenJournalScreen> createState() => _GardenJournalScreenState();
}

class _GardenJournalScreenState extends State<GardenJournalScreen>
    with SingleTickerProviderStateMixin, TranslationMixin {
  late TabController _tabController;

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseStorage _storage = FirebaseStorage.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  static const String _entriesCollection = 'garden_journal_entries';
  static const String _entriesLocalKey = 'garden_journal_entries_local';
  static const String _plantsLocalKey = 'my_garden_plants_local';

  String? _userId;
  List<Map<String, dynamic>> _entries = [];
  List<Map<String, dynamic>> _plants = [];
  String _filterPlant = 'All';
  bool _loading = true;

  // AI Features
  Map<String, dynamic> _aiAnalysis = {};
  List<Map<String, dynamic>> _aiSuggestions = [];
  List<Map<String, dynamic>> _careReminders = [];
  List<Map<String, dynamic>> _milestones = [];
  bool _loadingAI = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _loadFromLocalStorage(); // Load immediately from local storage
    _setupAuthListener();
    _loadCurrentUser();
    // Plants will be loaded via real-time stream in _setupRealtimeStreams
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  /// Load data from local storage immediately for offline support
  Future<void> _loadFromLocalStorage() async {
    try {
      final prefs = await SharedPreferences.getInstance();

      // Load journal entries
      final entriesJson = prefs.getString(_entriesLocalKey);
      if (entriesJson != null) {
        final List<dynamic> entriesData = json.decode(entriesJson);
        setState(() {
          _entries = entriesData.map((e) {
            // Convert ISO strings back to DateTime for display
            if (e['date'] != null && e['date'] is String) {
              e['timestamp'] = DateTime.parse(e['date']);
            }
            return Map<String, dynamic>.from(e);
          }).toList();
          _loading = false;
        });
        debugPrint(
          '✅ Loaded ${_entries.length} journal entries from local storage',
        );
      }

      // Load plants
      final plantsJson = prefs.getString(_plantsLocalKey);
      if (plantsJson != null) {
        final List<dynamic> plantsData = json.decode(plantsJson);
        setState(() {
          _plants = plantsData
              .map((p) => Map<String, dynamic>.from(p))
              .toList();
        });
        debugPrint('✅ Loaded ${_plants.length} plants from local storage');
      }
    } catch (e) {
      debugPrint('⚠️ Error loading from local storage: $e');
    }
  }

  /// Save journal entries to local storage
  Future<void> _saveEntriesToLocal() async {
    try {
      final prefs = await SharedPreferences.getInstance();

      // Convert Timestamps to ISO strings for JSON compatibility
      final entriesData = _entries.map((entry) {
        final e = Map<String, dynamic>.from(entry);
        if (e['timestamp'] is Timestamp) {
          e['date'] = (e['timestamp'] as Timestamp).toDate().toIso8601String();
          e.remove('timestamp');
        } else if (e['timestamp'] is DateTime) {
          e['date'] = (e['timestamp'] as DateTime).toIso8601String();
          e.remove('timestamp');
        }
        return e;
      }).toList();

      await prefs.setString(_entriesLocalKey, json.encode(entriesData));
      debugPrint(
        '💾 Saved ${_entries.length} journal entries to local storage',
      );
    } catch (e) {
      debugPrint('⚠️ Error saving entries to local storage: $e');
    }
  }

  /// Save plants to local storage
  Future<void> _savePlantsToLocal() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_plantsLocalKey, json.encode(_plants));
      debugPrint('💾 Saved ${_plants.length} plants to local storage');
    } catch (e) {
      debugPrint('⚠️ Error saving plants to local storage: $e');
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

  void _setupRealtimeStreams() {
    if (_userId == null) return;

    // Real-time listener for plants from My Garden
    // This syncs directly with the My Garden screen's plant collection
    _firestore
        .collection('my_garden_plants')
        .orderBy('createdAt', descending: true)
        .limit(100)
        .snapshots()
        .listen(
          (snapshot) {
            if (mounted && snapshot.docs.isNotEmpty) {
              setState(() {
                _plants = snapshot.docs
                    .map((doc) => {'id': doc.id, ...doc.data()})
                    .toList();
              });

              // Save to local storage
              _savePlantsToLocal();

              debugPrint(
                '🌱 Garden Journal: Loaded ${_plants.length} plants from My Garden',
              );
              if (_plants.isNotEmpty) {
                debugPrint(
                  '📋 Available plants: ${_plants.map((p) => p['name']).join(', ')}',
                );
              }
            } else if (mounted && snapshot.docs.isEmpty) {
              debugPrint(
                'ℹ️ No plants in Firebase, keeping local data (${_plants.length} plants)',
              );
            }
          },
          onError: (error) {
            debugPrint('❌ Error loading plants: $error');
            if (mounted) {
              setState(() => _loading = false);
            }
          },
        );

    // Real-time listener for journal entries
    _firestore
        .collection(_entriesCollection)
        .where('userId', isEqualTo: _userId!)
        .orderBy('timestamp', descending: true)
        .limit(50) // Limit to recent 50 entries to improve performance
        .snapshots()
        .listen(
          (snapshot) {
            if (mounted && snapshot.docs.isNotEmpty) {
              setState(() {
                _entries = snapshot.docs.map((doc) {
                  final data = doc.data();
                  data['id'] = doc.id;
                  return data;
                }).toList();
                _loading = false;
              });

              // Save to local storage
              _saveEntriesToLocal();

              // Only load AI analysis if we have entries (debounced)
              if (_entries.isNotEmpty && !_loadingAI) {
                Future.delayed(const Duration(milliseconds: 500), () {
                  if (mounted && _entries.isNotEmpty) {
                    _loadAIAnalysis();
                  }
                });
              }
            } else if (mounted && snapshot.docs.isEmpty) {
              setState(() => _loading = false);
              debugPrint(
                'ℹ️ No journal entries in Firebase, keeping local data (${_entries.length} entries)',
              );
            }
          },
          onError: (error) {
            debugPrint('❌ Error loading journal entries: $error');
            if (mounted) {
              setState(() => _loading = false);
            }
          },
        );
  }

  /// Load AI-powered growth analysis
  Future<void> _loadAIAnalysis() async {
    if (_entries.isEmpty || _loadingAI) return;

    setState(() => _loadingAI = true);

    try {
      final plantNames = _plants
          .map((p) => p['name'] as String? ?? '')
          .where((n) => n.isNotEmpty)
          .toList();

      // Convert entries with proper date handling
      final entriesForAI = _entries.take(20).map((e) {
        final timestamp = e['timestamp'];
        DateTime date;
        if (timestamp is Timestamp) {
          date = timestamp.toDate();
        } else if (e['date'] != null) {
          date = DateTime.tryParse(e['date']) ?? DateTime.now();
        } else {
          date = DateTime.now();
        }

        return {
          'plantName': e['plantName'] ?? '',
          'notes': e['notes'] ?? '',
          'date': date.toString(),
        };
      }).toList();

      final analysis = await GardenJournalAIService.analyzeGrowthProgress(
        entries: entriesForAI,
        plantNames: plantNames,
      );

      if (mounted) {
        setState(() {
          _aiAnalysis = analysis;
          _loadingAI = false;
        });

        // Load other AI features in background (non-blocking)
        Future.microtask(() {
          if (mounted) {
            _loadAISuggestions();
            _loadCareReminders();
            _loadMilestones();
          }
        });
      }
    } catch (e) {
      setState(() => _loadingAI = false);
      debugPrint('AI Analysis Error: $e');
    }
  }

  /// Load AI suggestions for new entries
  Future<void> _loadAISuggestions() async {
    try {
      final plantNames = _plants
          .map((p) => p['name'] as String? ?? '')
          .where((n) => n.isNotEmpty)
          .toList();

      final recentEntries = _entries.take(5).map((e) {
        return {'plantName': e['plantName'] ?? '', 'notes': e['notes'] ?? ''};
      }).toList();

      final suggestions = await GardenJournalAIService.getJournalingSuggestions(
        plantNames: plantNames,
        recentEntries: recentEntries,
      );

      setState(() {
        _aiSuggestions = suggestions;
      });
    } catch (e) {
      debugPrint('AI Suggestions Error: $e');
    }
  }

  /// Load care reminders
  Future<void> _loadCareReminders() async {
    try {
      final plantNames = _plants
          .map((p) => p['name'] as String? ?? '')
          .where((n) => n.isNotEmpty)
          .toList();

      final entriesForReminders = _entries.take(10).map((e) {
        final timestamp = e['timestamp'];
        DateTime date;
        if (timestamp is Timestamp) {
          date = timestamp.toDate();
        } else if (e['date'] != null) {
          date = DateTime.tryParse(e['date']) ?? DateTime.now();
        } else {
          date = DateTime.now();
        }

        return {
          'plantName': e['plantName'] ?? '',
          'notes': e['notes'] ?? '',
          'date': date.toString(),
        };
      }).toList();

      final reminders = await GardenJournalAIService.getCareReminders(
        entries: entriesForReminders,
        plantNames: plantNames,
      );

      setState(() {
        _careReminders = reminders;
      });
    } catch (e) {
      debugPrint('Care Reminders Error: $e');
    }
  }

  /// Load milestones
  Future<void> _loadMilestones() async {
    try {
      if (_plants.isEmpty) return;

      final firstPlant = _plants.first['name'] as String? ?? '';
      final plantEntries = _entries
          .where((e) => e['plantName'] == firstPlant)
          .take(5)
          .map((e) {
            return {'notes': e['notes'] ?? ''};
          })
          .toList();

      final milestones = await GardenJournalAIService.getMilestoneSuggestions(
        plantName: firstPlant,
        entries: plantEntries,
      );

      setState(() {
        _milestones = milestones;
      });
    } catch (e) {
      debugPrint('Milestones Error: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F9F5),
      body: CustomScrollView(
        slivers: [
          _buildAppBar(),
          SliverToBoxAdapter(child: _buildStatsBar()),
          SliverToBoxAdapter(child: _buildFilterBar()),
          SliverToBoxAdapter(child: _buildTabBar()),
          _buildTabContent(),
        ],
      ),
      floatingActionButton: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          FloatingActionButton(
            heroTag: 'ai_assistant',
            onPressed: _showAIAssistant,
            backgroundColor: const Color(0xFF6A1B9A),
            child: const Icon(Icons.psychology),
          ),
          const SizedBox(height: 12),
          FloatingActionButton(
            heroTag: 'smart_entry',
            onPressed: _showSmartEntryDialog,
            backgroundColor: const Color(0xFF4A148C),
            child: const Icon(Icons.auto_awesome),
          ),
          const SizedBox(height: 12),
          FloatingActionButton.extended(
            heroTag: 'add_entry',
            onPressed: () => _showAddEntryDialog(),
            backgroundColor: const Color(0xFF00897B),
            icon: const Icon(Icons.add),
            label: Text(tr('New Entry')),
          ),
        ],
      ),
    );
  }

  Widget _buildAppBar() {
    return SliverAppBar(
      expandedHeight: 140,
      floating: false,
      pinned: true,
      backgroundColor: const Color(0xFF00897B),
      flexibleSpace: FlexibleSpaceBar(
        title: Text(
          tr('📔 Garden Journal'),
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
        background: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF00897B), Color(0xFF00695C)],
            ),
          ),
          child: Stack(
            children: [
              Positioned(
                right: -30,
                bottom: -30,
                child: Icon(
                  Icons.auto_stories,
                  size: 140,
                  color: Colors.white.withValues(alpha: 0.1),
                ),
              ),
              Positioned(
                left: 16,
                bottom: 50,
                child: Text(
                  tr('Track Your Garden Journey'),
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 14,
                    fontWeight: FontWeight.w400,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        IconButton(
          icon: const Icon(Icons.picture_as_pdf),
          tooltip: tr('Export to PDF'),
          onPressed: _exportToPDF,
        ),
      ],
    );
  }

  Widget _buildStatsBar() {
    final totalEntries = _entries.length;
    final plantsTracked = _entries.map((e) => e['plantName']).toSet().length;
    final photosCount = _entries
        .where((e) => (e['photoUrl'] as String?)?.isNotEmpty ?? false)
        .length;

    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(20),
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
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _buildStatItem(
            Icons.edit_note,
            totalEntries.toString(),
            tr('Entries'),
          ),
          Container(width: 1, height: 40, color: Colors.grey.shade300),
          _buildStatItem(Icons.eco, plantsTracked.toString(), tr('Plants')),
          Container(width: 1, height: 40, color: Colors.grey.shade300),
          _buildStatItem(
            Icons.photo_camera,
            photosCount.toString(),
            tr('Photos'),
          ),
        ],
      ),
    );
  }

  Widget _buildStatItem(IconData icon, String value, String label) {
    return Column(
      children: [
        Icon(icon, color: const Color(0xFF00897B), size: 28),
        const SizedBox(height: 8),
        Text(
          value,
          style: const TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: Color(0xFF00897B),
          ),
        ),
        Text(label, style: TextStyle(fontSize: 12, color: Colors.grey[600])),
      ],
    );
  }

  Widget _buildFilterBar() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      color: Colors.white,
      child: Row(
        children: [
          const Icon(Icons.filter_list, color: Color(0xFF00897B), size: 20),
          const SizedBox(width: 12),
          Text(
            tr('Filter:'),
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _buildFilterChip(tr('All')),
                  ..._plants.map((p) => _buildFilterChip(p['name'] ?? '')),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChip(String plant) {
    final isSelected = _filterPlant == plant;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: FilterChip(
        label: Text(plant),
        selected: isSelected,
        onSelected: (selected) {
          setState(() => _filterPlant = plant);
        },
        selectedColor: const Color(0xFF00897B),
        checkmarkColor: Colors.white,
        labelStyle: TextStyle(
          color: isSelected ? Colors.white : Colors.black87,
          fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
          fontSize: 12,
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
          Tab(icon: const Icon(Icons.view_timeline), text: tr('Timeline')),
          Tab(icon: const Icon(Icons.photo_library), text: tr('Gallery')),
          Tab(icon: const Icon(Icons.insights), text: tr('Insights')),
        ],
      ),
    );
  }

  Widget _buildTabContent() {
    if (_loading) {
      return const SliverFillRemaining(
        child: Center(
          child: CircularProgressIndicator(color: Color(0xFF00897B)),
        ),
      );
    }

    return SliverFillRemaining(
      child: TabBarView(
        controller: _tabController,
        children: [
          _buildTimelineTab(),
          _buildGalleryTab(),
          _buildInsightsTab(),
        ],
      ),
    );
  }

  // TIMELINE TAB
  Widget _buildTimelineTab() {
    final filteredEntries = _getFilteredEntries();

    if (filteredEntries.isEmpty) {
      return _buildEmptyState(
        tr('No Journal Entries'),
        tr('Start documenting your garden journey with photos and notes'),
        Icons.auto_stories,
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: filteredEntries.length,
      itemBuilder: (context, i) => _buildTimelineCard(filteredEntries[i], i),
    );
  }

  Widget _buildTimelineCard(Map<String, dynamic> entry, int index) {
    final plantName = entry['plantName'] ?? 'Unknown Plant';

    // Handle Firestore Timestamp
    final timestamp = entry['timestamp'];
    DateTime date;
    if (timestamp is Timestamp) {
      date = timestamp.toDate();
    } else if (entry['date'] != null) {
      date = DateTime.tryParse(entry['date']) ?? DateTime.now();
    } else {
      date = DateTime.now();
    }

    final notes = entry['notes'] ?? '';
    final photoUrl = entry['photoUrl'] as String?;
    final tags = entry['tags'] as List? ?? [];
    final weather = entry['weather'] ?? '';

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      elevation: 2,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header with date and plant
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  const Color(0xFF00897B).withValues(alpha: 0.1),
                  const Color(0xFF00897B).withValues(alpha: 0.05),
                ],
              ),
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(16),
              ),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: const Color(0xFF00897B),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.eco, color: Colors.white, size: 20),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        plantName,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Icon(
                            Icons.calendar_today,
                            size: 12,
                            color: Colors.grey[600],
                          ),
                          const SizedBox(width: 4),
                          Text(
                            DateFormat.yMMMd().format(date),
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.grey[600],
                            ),
                          ),
                          if (weather.isNotEmpty) ...[
                            const SizedBox(width: 12),
                            Icon(
                              _getWeatherIcon(weather),
                              size: 12,
                              color: Colors.grey[600],
                            ),
                            const SizedBox(width: 4),
                            Text(
                              weather,
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.grey[600],
                              ),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
                PopupMenuButton(
                  icon: const Icon(Icons.more_vert),
                  itemBuilder: (context) => [
                    PopupMenuItem(value: 'edit', child: Text(tr('Edit'))),
                    PopupMenuItem(value: 'delete', child: Text(tr('Delete'))),
                  ],
                  onSelected: (value) {
                    if (value == 'delete') _deleteEntry(index);
                  },
                ),
              ],
            ),
          ),

          // Photo if available
          if (photoUrl != null && photoUrl.isNotEmpty)
            ClipRRect(
              borderRadius: const BorderRadius.vertical(
                bottom: Radius.circular(16),
              ),
              child: Image.network(
                photoUrl,
                width: double.infinity,
                height: 200,
                fit: BoxFit.cover,
                loadingBuilder: (context, child, loadingProgress) {
                  if (loadingProgress == null) return child;
                  return Container(
                    height: 200,
                    color: Colors.grey.shade200,
                    child: Center(
                      child: CircularProgressIndicator(
                        value: loadingProgress.expectedTotalBytes != null
                            ? loadingProgress.cumulativeBytesLoaded /
                                  loadingProgress.expectedTotalBytes!
                            : null,
                      ),
                    ),
                  );
                },
                errorBuilder: (context, error, stack) => Container(
                  height: 200,
                  color: Colors.grey.shade200,
                  child: const Center(
                    child: Icon(
                      Icons.broken_image,
                      size: 50,
                      color: Colors.grey,
                    ),
                  ),
                ),
              ),
            ),

          // Notes
          if (notes.isNotEmpty)
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                notes,
                style: const TextStyle(fontSize: 14, height: 1.5),
              ),
            ),

          // Tags
          if (tags.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: tags
                    .map(
                      (tag) => Chip(
                        label: Text(
                          tag.toString(),
                          style: const TextStyle(fontSize: 11),
                        ),
                        backgroundColor: Colors.teal.shade50,
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                      ),
                    )
                    .toList(),
              ),
            ),
        ],
      ),
    );
  }

  // GALLERY TAB
  Widget _buildGalleryTab() {
    final entriesWithPhotos = _entries
        .where((e) => (e['photoUrl'] as String?)?.isNotEmpty ?? false)
        .toList();

    if (_filterPlant != 'All') {
      entriesWithPhotos.retainWhere((e) => e['plantName'] == _filterPlant);
    }

    if (entriesWithPhotos.isEmpty) {
      return _buildEmptyState(
        tr('No Photos Yet'),
        tr('Add photos to your journal entries to build your garden gallery'),
        Icons.photo_library,
      );
    }

    return GridView.builder(
      padding: const EdgeInsets.all(16),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        childAspectRatio: 0.85,
      ),
      itemCount: entriesWithPhotos.length,
      itemBuilder: (context, i) => _buildGalleryCard(entriesWithPhotos[i]),
    );
  }

  Widget _buildGalleryCard(Map<String, dynamic> entry) {
    final photoUrl = entry['photoUrl'] as String;
    final plantName = entry['plantName'] ?? '';

    // Handle Firestore Timestamp
    final timestamp = entry['timestamp'];
    DateTime date;
    if (timestamp is Timestamp) {
      date = timestamp.toDate();
    } else if (entry['date'] != null) {
      date = DateTime.tryParse(entry['date']) ?? DateTime.now();
    } else {
      date = DateTime.now();
    }

    return GestureDetector(
      onTap: () => _showPhotoViewer(entry),
      child: Card(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image.network(
              photoUrl,
              fit: BoxFit.cover,
              loadingBuilder: (context, child, loadingProgress) {
                if (loadingProgress == null) return child;
                return Container(
                  color: Colors.grey.shade200,
                  child: Center(
                    child: CircularProgressIndicator(
                      value: loadingProgress.expectedTotalBytes != null
                          ? loadingProgress.cumulativeBytesLoaded /
                                loadingProgress.expectedTotalBytes!
                          : null,
                    ),
                  ),
                );
              },
              errorBuilder: (context, error, stack) => Container(
                color: Colors.grey.shade200,
                child: const Icon(
                  Icons.broken_image,
                  size: 40,
                  color: Colors.grey,
                ),
              ),
            ),
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.transparent,
                      Colors.black.withValues(alpha: 0.7),
                    ],
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      plantName,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      DateFormat.MMMd().format(date),
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // INSIGHTS TAB
  Widget _buildInsightsTab() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // AI Analysis Banner
        if (_aiAnalysis.isNotEmpty) _buildAIAnalysisBanner(),
        if (_aiAnalysis.isNotEmpty) const SizedBox(height: 16),

        // Care Reminders
        if (_careReminders.isNotEmpty) ...[
          _buildCareRemindersSection(),
          const SizedBox(height: 16),
        ],

        // AI Suggestions
        if (_aiSuggestions.isNotEmpty) ...[
          _buildAISuggestionsSection(),
          const SizedBox(height: 16),
        ],

        // Milestones
        if (_milestones.isNotEmpty) ...[
          _buildMilestonesSection(),
          const SizedBox(height: 16),
        ],

        _buildEntriesChart(),
        const SizedBox(height: 16),
        _buildPlantsActivityCard(),
        const SizedBox(height: 16),
        _buildRecentActivityCard(),
      ],
    );
  }

  Widget _buildAIAnalysisBanner() {
    final health = _aiAnalysis['overallHealth'] ?? 'good';
    final trend = _aiAnalysis['growthTrend'] ?? 'steady';
    final observation =
        _aiAnalysis['keyObservation'] ?? 'Your garden is progressing well';
    final recommendation =
        _aiAnalysis['recommendation'] ?? 'Keep up the good work!';

    Color healthColor;
    IconData healthIcon;
    switch (health.toLowerCase()) {
      case 'excellent':
        healthColor = Colors.green;
        healthIcon = Icons.check_circle;
        break;
      case 'needs attention':
        healthColor = Colors.orange;
        healthIcon = Icons.warning;
        break;
      default:
        healthColor = Colors.blue;
        healthIcon = Icons.info;
    }

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [const Color(0xFF00897B), const Color(0xFF00695C)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF00897B).withValues(alpha: 0.3),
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
                  Icons.psychology,
                  color: Colors.white,
                  size: 24,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  tr('🤖 AI Garden Analysis'),
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
              ),
              if (_loadingAI)
                const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Column(
                    children: [
                      Icon(healthIcon, color: healthColor, size: 28),
                      const SizedBox(height: 8),
                      Text(
                        health,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      Text(
                        tr('Health'),
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Column(
                    children: [
                      Icon(
                        trend == 'thriving'
                            ? Icons.trending_up
                            : trend == 'declining'
                            ? Icons.trending_down
                            : Icons.trending_flat,
                        color: Colors.white,
                        size: 28,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        trend,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      Text(
                        tr('Trend'),
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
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
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.insights, color: Colors.white, size: 18),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        observation,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    const Icon(Icons.lightbulb, color: Colors.white, size: 18),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        recommendation,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 14,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          if (_aiAnalysis['plantsNeedingAttention'] != null &&
              (_aiAnalysis['plantsNeedingAttention'] as List).isNotEmpty) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.orange.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.orange.withValues(alpha: 0.3)),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.priority_high,
                    color: Colors.white,
                    size: 18,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      tr('Needs attention: {plants}').replaceAll(
                        '{plants}',
                        (_aiAnalysis['plantsNeedingAttention'] as List).join(
                          ', ',
                        ),
                      ),
                      style: const TextStyle(color: Colors.white, fontSize: 13),
                    ),
                  ),
                ],
              ),
            ),
          ],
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
            const Icon(Icons.lightbulb_outline, color: Color(0xFF00897B)),
            const SizedBox(width: 8),
            Text(
              tr('What to Document Next'),
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Color(0xFF00897B),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        ..._aiSuggestions.map(
          (suggestion) => _buildAISuggestionCard(suggestion),
        ),
      ],
    );
  }

  Widget _buildAISuggestionCard(Map<String, dynamic> suggestion) {
    final title = suggestion['title'] ?? '';
    final description = suggestion['description'] ?? '';
    final iconName = suggestion['icon'] ?? 'search';

    IconData icon;
    switch (iconName) {
      case 'camera':
        icon = Icons.camera_alt;
        break;
      case 'edit':
        icon = Icons.edit_note;
        break;
      case 'science':
        icon = Icons.science;
        break;
      default:
        icon = Icons.search;
    }

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: const Color(0xFF00897B).withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(icon, color: const Color(0xFF00897B), size: 24),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    description,
                    style: TextStyle(
                      fontSize: 13,
                      color: Colors.grey[600],
                      height: 1.3,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEntriesChart() {
    final last7Days = List.generate(7, (i) {
      return DateTime.now().subtract(Duration(days: 6 - i));
    });

    final entriesByDay = <DateTime, int>{};
    for (final day in last7Days) {
      entriesByDay[day] = 0;
    }

    for (final entry in _entries) {
      // Handle Firestore Timestamp
      final timestamp = entry['timestamp'];
      DateTime? date;
      if (timestamp is Timestamp) {
        date = timestamp.toDate();
      } else if (entry['date'] != null) {
        date = DateTime.tryParse(entry['date']);
      }

      if (date != null) {
        final dayKey = DateTime(date.year, date.month, date.day);
        if (entriesByDay.containsKey(dayKey)) {
          entriesByDay[dayKey] = entriesByDay[dayKey]! + 1;
        }
      }
    }

    final maxCount = entriesByDay.values.isEmpty
        ? 1
        : entriesByDay.values.reduce((a, b) => a > b ? a : b);

    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              tr('Journal Activity (Last 7 Days)'),
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: last7Days.map((day) {
                final count = entriesByDay[day] ?? 0;
                final height = maxCount == 0 ? 0.0 : (count / maxCount) * 100;

                return Column(
                  children: [
                    Container(
                      width: 30,
                      height: height < 10 && count > 0 ? 10 : height,
                      decoration: BoxDecoration(
                        color: const Color(0xFF00897B),
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      DateFormat.E().format(day)[0],
                      style: TextStyle(fontSize: 11, color: Colors.grey[600]),
                    ),
                  ],
                );
              }).toList(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPlantsActivityCard() {
    final plantCounts = <String, int>{};
    for (final entry in _entries) {
      final plant = entry['plantName'] ?? 'Unknown';
      plantCounts[plant] = (plantCounts[plant] ?? 0) + 1;
    }

    final sortedPlants = plantCounts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              tr('Most Documented Plants'),
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            ...sortedPlants.take(5).map((entry) {
              final percentage = _entries.isEmpty
                  ? 0
                  : (entry.value / _entries.length * 100).round();
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(entry.key, style: const TextStyle(fontSize: 13)),
                        Text(
                          tr(
                            '{count} entries',
                          ).replaceAll('{count}', entry.value.toString()),
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey[600],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: percentage / 100,
                        backgroundColor: Colors.grey.shade200,
                        color: const Color(0xFF00897B),
                        minHeight: 8,
                      ),
                    ),
                  ],
                ),
              );
            }),
          ],
        ),
      ),
    );
  }

  Widget _buildRecentActivityCard() {
    final recentEntries = _entries.take(3).toList();

    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              tr('Recent Activity'),
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            ...recentEntries.map((entry) {
              // Handle Firestore Timestamp
              final timestamp = entry['timestamp'];
              DateTime date;
              if (timestamp is Timestamp) {
                date = timestamp.toDate();
              } else if (entry['date'] != null) {
                date = DateTime.tryParse(entry['date']) ?? DateTime.now();
              } else {
                date = DateTime.now();
              }

              final plant = entry['plantName'] ?? '';

              return ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const CircleAvatar(
                  backgroundColor: Color(0xFFE0F2F1),
                  child: Icon(Icons.eco, color: Color(0xFF00897B), size: 20),
                ),
                title: Text(plant),
                subtitle: Text(DateFormat.yMMMd().add_jm().format(date)),
                trailing: const Icon(Icons.chevron_right, size: 20),
              );
            }),
          ],
        ),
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

  // HELPER METHODS
  List<Map<String, dynamic>> _getFilteredEntries() {
    if (_filterPlant == 'All') {
      return _entries;
    }
    return _entries.where((e) => e['plantName'] == _filterPlant).toList();
  }

  IconData _getWeatherIcon(String weather) {
    switch (weather.toLowerCase()) {
      case 'sunny':
        return Icons.wb_sunny;
      case 'cloudy':
        return Icons.cloud;
      case 'rainy':
        return Icons.water_drop;
      default:
        return Icons.wb_sunny;
    }
  }

  // ACTIONS
  void _showAddEntryDialog() {
    if (_plants.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            tr('Add plants to My Garden first to create journal entries'),
          ),
          backgroundColor: Colors.orange,
          duration: const Duration(seconds: 3),
        ),
      );
      return;
    }

    // Filter out plants with empty or null names and remove duplicates
    final validPlants = _plants
        .where((p) => (p['name'] as String?)?.isNotEmpty ?? false)
        .toList();

    if (validPlants.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            tr(
              'No valid plants found. Please add plants with names in My Garden.',
            ),
          ),
          backgroundColor: Colors.orange,
          duration: const Duration(seconds: 3),
        ),
      );
      return;
    }

    // Create unique plant names list
    final plantNames = <String>{};
    final uniquePlants = <Map<String, dynamic>>[];
    for (final plant in validPlants) {
      final name = plant['name'] as String;
      if (!plantNames.contains(name)) {
        plantNames.add(name);
        uniquePlants.add(plant);
      }
    }

    String selectedPlant = uniquePlants.first['name'] as String;
    final notesController = TextEditingController();
    final tagsController = TextEditingController();
    String selectedWeather = 'Sunny';
    String? photoPath;

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(tr('New Journal Entry')),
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
                  items: uniquePlants
                      .map(
                        (p) => DropdownMenuItem<String>(
                          value: p['name'] as String,
                          child: Text(p['name'] as String),
                        ),
                      )
                      .toList(),
                  onChanged: (val) {
                    if (val != null) {
                      setDialogState(() => selectedPlant = val);
                    }
                  },
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: notesController,
                  decoration: InputDecoration(
                    labelText: tr('Notes & Observations'),
                    border: const OutlineInputBorder(),
                    hintText: tr('What did you notice today?'),
                  ),
                  maxLines: 4,
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: tagsController,
                  decoration: InputDecoration(
                    labelText: tr('Tags (comma-separated)'),
                    border: const OutlineInputBorder(),
                    hintText: tr('flowering, watered, fertilized'),
                  ),
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  initialValue: selectedWeather,
                  decoration: InputDecoration(
                    labelText: tr('Weather'),
                    border: const OutlineInputBorder(),
                  ),
                  items: ['Sunny', 'Cloudy', 'Rainy', 'Windy']
                      .map(
                        (w) => DropdownMenuItem(value: w, child: Text(tr(w))),
                      )
                      .toList(),
                  onChanged: (val) {
                    setDialogState(() => selectedWeather = val ?? 'Sunny');
                  },
                ),
                const SizedBox(height: 16),
                ElevatedButton.icon(
                  onPressed: () async {
                    final picker = ImagePicker();
                    final image = await picker.pickImage(
                      source: ImageSource.camera,
                    );
                    if (image != null) {
                      setDialogState(() => photoPath = image.path);
                    }
                  },
                  icon: const Icon(Icons.camera_alt),
                  label: Text(
                    photoPath == null ? tr('Add Photo') : tr('Photo Added'),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: photoPath == null ? null : Colors.green,
                  ),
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
              onPressed: () => _addEntry(
                selectedPlant,
                notesController.text,
                tagsController.text,
                selectedWeather,
                photoPath,
              ),
              child: Text(tr('Save')),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _addEntry(
    String plantName,
    String notes,
    String tagsStr,
    String weather,
    String? photoPath,
  ) async {
    if (_userId == null) return;

    try {
      final tags = tagsStr
          .split(',')
          .map((t) => t.trim())
          .where((t) => t.isNotEmpty)
          .toList();

      String? photoUrl;

      // Upload photo to Firebase Storage if provided
      if (photoPath != null &&
          photoPath.isNotEmpty &&
          CostControls.cloudStorageEnabled) {
        final file = File(photoPath);
        final fileName = 'journal_${DateTime.now().millisecondsSinceEpoch}.jpg';
        final ref = _storage.ref().child('journal_photos/$fileName');

        await ref.putFile(file);
        photoUrl = await ref.getDownloadURL();
      } else if (photoPath != null && photoPath.isNotEmpty) {
        photoUrl = photoPath;
      }

      // Create new entry
      final newEntry = {
        'plantName': plantName,
        'notes': notes,
        'tags': tags,
        'weather': weather,
        'photoUrl': photoUrl ?? '',
        'timestamp': Timestamp.now(),
        'userId': _userId!,
      };

      // Add to local list immediately for instant UI update
      setState(() {
        _entries.insert(0, newEntry);
      });

      // Save to local storage immediately
      await _saveEntriesToLocal();

      // Add entry to Firestore
      final docRef = await _firestore.collection(_entriesCollection).add({
        'plantName': plantName,
        'notes': notes,
        'tags': tags,
        'weather': weather,
        'photoUrl': photoUrl ?? '',
        'timestamp': FieldValue.serverTimestamp(),
        'userId': _userId!,
      });

      // Update local entry with Firebase ID
      setState(() {
        _entries[0]['id'] = docRef.id;
      });

      if (!mounted) return;
      Navigator.pop(context);

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(tr('✅ Journal entry added successfully!')),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      debugPrint('Error adding journal entry: $e');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            tr(
              '❌ Error adding entry: {error}',
            ).replaceAll('{error}', e.toString()),
          ),
        ),
      );
    }
  }

  Future<void> _deleteEntry(int index) async {
    final entry = _entries[index];
    final entryId = entry['id'] as String?;

    if (entryId == null) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(tr('Delete Entry')),
        content: Text(
          tr('Are you sure you want to delete this journal entry?'),
        ),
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
      // Delete photo from Storage if exists
      final photoUrl = entry['photoUrl'] as String?;
      if (CostControls.cloudStorageEnabled &&
          photoUrl != null &&
          photoUrl.isNotEmpty &&
          photoUrl.startsWith('http')) {
        try {
          final ref = _storage.refFromURL(photoUrl);
          await ref.delete();
        } catch (e) {
          debugPrint('Error deleting photo: $e');
        }
      }

      // Remove from local list immediately
      setState(() {
        _entries.removeAt(index);
      });

      // Save to local storage immediately
      await _saveEntriesToLocal();

      // Delete Firestore document
      await _firestore.collection(_entriesCollection).doc(entryId).delete();

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(tr('🗑️ Entry deleted')),
          duration: const Duration(seconds: 2),
        ),
      );
    } catch (e) {
      debugPrint('Error deleting entry: $e');
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('❌ Error deleting entry: $e')));
    }
  }

  void _showPhotoViewer(Map<String, dynamic> entry) {
    final photoUrl = entry['photoUrl'] as String?;

    if (photoUrl == null || photoUrl.isEmpty) return;

    showDialog(
      context: context,
      builder: (context) => Dialog(
        backgroundColor: Colors.black,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AppBar(
              title: Text(entry['plantName'] ?? ''),
              backgroundColor: Colors.black,
              leading: IconButton(
                icon: const Icon(Icons.close),
                onPressed: () => Navigator.pop(context),
              ),
            ),
            Expanded(
              child: InteractiveViewer(
                child: Image.network(
                  photoUrl,
                  fit: BoxFit.contain,
                  loadingBuilder: (context, child, loadingProgress) {
                    if (loadingProgress == null) return child;
                    return Center(
                      child: CircularProgressIndicator(
                        value: loadingProgress.expectedTotalBytes != null
                            ? loadingProgress.cumulativeBytesLoaded /
                                  loadingProgress.expectedTotalBytes!
                            : null,
                      ),
                    );
                  },
                  errorBuilder: (context, error, stack) => const Center(
                    child: Icon(
                      Icons.broken_image,
                      color: Colors.white,
                      size: 50,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _exportToPDF() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('PDF export feature coming soon!'),
        duration: Duration(seconds: 2),
      ),
    );
  }

  // AI WIDGETS

  Widget _buildCareRemindersSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(Icons.notification_important, color: Color(0xFF00897B)),
            const SizedBox(width: 8),
            Text(
              tr('Care Reminders'),
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Color(0xFF00897B),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        ..._careReminders.map((reminder) => _buildCareReminderCard(reminder)),
      ],
    );
  }

  Widget _buildCareReminderCard(Map<String, dynamic> reminder) {
    final task = reminder['task'] ?? '';
    final plant = reminder['plant'] ?? 'All plants';
    final urgency = reminder['urgency'] ?? 'routine';
    final reason = reminder['reason'] ?? '';
    final instructions = reminder['instructions'] ?? '';
    final iconName = reminder['icon'] ?? 'eco';

    IconData icon;
    switch (iconName) {
      case 'water_drop':
        icon = Icons.water_drop;
        break;
      case 'science':
        icon = Icons.science;
        break;
      case 'bug_report':
        icon = Icons.bug_report;
        break;
      case 'content_cut':
        icon = Icons.content_cut;
        break;
      case 'wb_sunny':
        icon = Icons.wb_sunny;
        break;
      default:
        icon = Icons.eco;
    }

    Color urgencyColor;
    switch (urgency) {
      case 'urgent':
        urgencyColor = Colors.red;
        break;
      case 'soon':
        urgencyColor = Colors.orange;
        break;
      default:
        urgencyColor = Colors.blue;
    }

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: urgencyColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(icon, color: urgencyColor, size: 20),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        task,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        plant,
                        style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: urgencyColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: urgencyColor.withValues(alpha: 0.3),
                    ),
                  ),
                  child: Text(
                    urgency.toUpperCase(),
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      color: urgencyColor,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              reason,
              style: TextStyle(fontSize: 13, color: Colors.grey[700]),
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.green.withValues(alpha: 0.05),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.green.withValues(alpha: 0.1)),
              ),
              child: Text(instructions, style: const TextStyle(fontSize: 13)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMilestonesSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(Icons.emoji_events, color: Color(0xFF00897B)),
            const SizedBox(width: 8),
            Text(
              tr('Garden Milestones'),
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Color(0xFF00897B),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        ..._milestones.map((milestone) => _buildMilestoneCard(milestone)),
      ],
    );
  }

  Widget _buildMilestoneCard(Map<String, dynamic> milestone) {
    final name = milestone['milestone'] ?? '';
    final description = milestone['description'] ?? '';
    final significance = milestone['significance'] ?? '';
    final achieved = milestone['achieved'] ?? false;
    final iconName = milestone['icon'] ?? 'celebration';

    IconData icon;
    switch (iconName) {
      case 'local_florist':
        icon = Icons.local_florist;
        break;
      case 'agriculture':
        icon = Icons.agriculture;
        break;
      case 'star':
        icon = Icons.star;
        break;
      case 'emoji_events':
        icon = Icons.emoji_events;
        break;
      default:
        icon = Icons.celebration;
    }

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: achieved
                    ? Colors.amber.withValues(alpha: 0.2)
                    : Colors.grey.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                icon,
                color: achieved ? Colors.amber : Colors.grey,
                size: 28,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      decoration: achieved ? TextDecoration.lineThrough : null,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    description,
                    style: TextStyle(fontSize: 13, color: Colors.grey[600]),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    significance,
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.grey[500],
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // AI DIALOGS

  void _showAIAssistant() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => AIJournalAssistantDialog(
        entries: _entries,
        plantNames: _plants.map((p) => p['name'] as String? ?? '').toList(),
      ),
    );
  }

  void _showSmartEntryDialog() {
    if (_plants.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Add plants to My Garden first to use AI Smart Entry'),
          backgroundColor: Colors.orange,
          duration: Duration(seconds: 3),
        ),
      );
      return;
    }

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => AISmartEntryDialog(
        plants: _plants,
        onEntrySaved: (entry) {
          _addEntry(
            entry['plantName'] as String,
            entry['notes'] as String,
            (entry['tags'] as List).join(','),
            entry['weather'] as String,
            entry['photoPath'] as String?,
          );
        },
      ),
    );
  }
}

// AI DIALOG WIDGETS

class AIJournalAssistantDialog extends StatefulWidget {
  final List<Map<String, dynamic>> entries;
  final List<String> plantNames;

  const AIJournalAssistantDialog({
    super.key,
    required this.entries,
    required this.plantNames,
  });

  @override
  State<AIJournalAssistantDialog> createState() =>
      _AIJournalAssistantDialogState();
}

class _AIJournalAssistantDialogState extends State<AIJournalAssistantDialog>
    with TranslationMixin {
  final TextEditingController _controller = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final List<Map<String, String>> _conversation = [];
  bool _isLoading = false;

  final List<String> _quickQuestions = [
    'How is my garden progressing?',
    'What should I focus on next?',
    'Any plants need attention?',
    'Best time to water today?',
    'Compare growth over time',
  ];

  void _askQuestion(String question) async {
    if (question.trim().isEmpty) return;

    setState(() {
      _conversation.add({'role': 'user', 'message': question});
      _isLoading = true;
    });

    try {
      final response = await GardenJournalAIService.askQuestion(
        question: question,
        entries: widget.entries,
        plantNames: widget.plantNames,
      );

      setState(() {
        _conversation.add({'role': 'assistant', 'message': response});
        _isLoading = false;
      });

      Future.delayed(const Duration(milliseconds: 100), () {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      });
    } catch (e) {
      setState(() {
        _conversation.add({
          'role': 'assistant',
          'message': tr('Sorry, I encountered an error. Please try again.'),
        });
        _isLoading = false;
      });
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
                        tr('AI Journal Assistant'),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        tr('Ask me anything about your garden journal'),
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
                      hintText: tr('Ask about your garden...'),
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

class AISmartEntryDialog extends StatefulWidget {
  final List<Map<String, dynamic>> plants;
  final Function(Map<String, dynamic>) onEntrySaved;

  const AISmartEntryDialog({
    super.key,
    required this.plants,
    required this.onEntrySaved,
  });

  @override
  State<AISmartEntryDialog> createState() => _AISmartEntryDialogState();
}

class _AISmartEntryDialogState extends State<AISmartEntryDialog>
    with TranslationMixin {
  String selectedPlant = '';
  final List<String> observations = [];
  final TextEditingController _obsController = TextEditingController();
  Map<String, dynamic>? _draft;
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    selectedPlant = widget.plants.first['name'] as String? ?? '';
  }

  void _addObservation() {
    if (_obsController.text.trim().isNotEmpty) {
      setState(() {
        observations.add(_obsController.text.trim());
        _obsController.clear();
      });
    }
  }

  void _generateDraft() async {
    if (observations.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(tr('Add at least one observation'))),
      );
      return;
    }

    setState(() => _loading = true);

    try {
      final draft = await GardenJournalAIService.generateEntryDraft(
        plantName: selectedPlant,
        observations: observations,
      );

      setState(() {
        _draft = draft;
        _loading = false;
      });
    } catch (e) {
      setState(() => _loading = false);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            tr('Error: {error}').replaceAll('{error}', e.toString()),
          ),
        ),
      );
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
                const Icon(Icons.auto_awesome, color: Colors.white, size: 32),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        tr('AI Smart Entry'),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        tr('AI will help create your journal entry'),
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
            child: _draft == null
                ? _buildObservationForm()
                : _buildDraftPreview(),
          ),
        ],
      ),
    );
  }

  Widget _buildObservationForm() {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        DropdownButtonFormField<String>(
          initialValue: selectedPlant,
          decoration: InputDecoration(
            labelText: tr('Plant'),
            border: const OutlineInputBorder(),
          ),
          items: widget.plants
              .map(
                (p) => DropdownMenuItem<String>(
                  value: p['name'] as String?,
                  child: Text(p['name'] ?? ''),
                ),
              )
              .toList(),
          onChanged: (val) => setState(() => selectedPlant = val ?? ''),
        ),
        const SizedBox(height: 20),
        Text(
          tr('Add Observations'),
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _obsController,
                decoration: InputDecoration(
                  hintText: tr('e.g., New leaves appeared'),
                  border: const OutlineInputBorder(),
                ),
                onSubmitted: (_) => _addObservation(),
              ),
            ),
            const SizedBox(width: 8),
            IconButton(
              onPressed: _addObservation,
              icon: const Icon(Icons.add_circle),
              color: const Color(0xFF00897B),
            ),
          ],
        ),
        const SizedBox(height: 16),
        ...observations.asMap().entries.map((entry) {
          final index = entry.key;
          final obs = entry.value;
          return Card(
            margin: const EdgeInsets.only(bottom: 8),
            child: ListTile(
              leading: const Icon(Icons.check_circle, color: Color(0xFF00897B)),
              title: Text(obs),
              trailing: IconButton(
                icon: const Icon(Icons.delete, color: Colors.red),
                onPressed: () {
                  setState(() => observations.removeAt(index));
                },
              ),
            ),
          );
        }),
        const SizedBox(height: 20),
        ElevatedButton.icon(
          onPressed: _loading ? null : _generateDraft,
          icon: _loading
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.auto_awesome),
          label: Text(
            _loading ? tr('Generating...') : tr('Generate Entry with AI'),
          ),
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF6A1B9A),
            foregroundColor: Colors.white,
            padding: const EdgeInsets.all(16),
          ),
        ),
      ],
    );
  }

  Widget _buildDraftPreview() {
    final title = _draft!['title'] ?? '';
    final notes = _draft!['notes'] ?? '';
    final tags = _draft!['suggestedTags'] as List? ?? [];

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Row(
          children: [
            const Icon(Icons.auto_awesome, color: Color(0xFF6A1B9A)),
            const SizedBox(width: 8),
            Text(
              tr('AI Generated Entry'),
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Color(0xFF6A1B9A),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Text(
          title,
          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 16),
        Text(notes, style: const TextStyle(fontSize: 14, height: 1.6)),
        const SizedBox(height: 16),
        Text(
          tr('Suggested Tags:'),
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          children: tags
              .map(
                (tag) => Chip(
                  label: Text(tag.toString()),
                  backgroundColor: Colors.teal.shade50,
                ),
              )
              .toList(),
        ),
        const SizedBox(height: 24),
        Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: () {
                  setState(() {
                    _draft = null;
                    observations.clear();
                  });
                },
                child: Text(tr('Start Over')),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: ElevatedButton(
                onPressed: () {
                  widget.onEntrySaved({
                    'plantName': selectedPlant,
                    'notes': notes,
                    'tags': tags,
                    'weather': 'Sunny',
                    'photoPath': null,
                  });
                  Navigator.pop(context);
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF00897B),
                  foregroundColor: Colors.white,
                ),
                child: Text(tr('Save Entry')),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
