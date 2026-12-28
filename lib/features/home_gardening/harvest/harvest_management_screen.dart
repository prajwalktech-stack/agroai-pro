import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_generative_ai/google_generative_ai.dart';
import '/services/harvest_ai_service.dart';
import '/app/local_store.dart';
import '/services/translation/translation_mixin.dart';
import '/config/api_keys.dart';

/// Harvest Management Screen
/// Track harvest yield, storage tips, preservation guides, and analytics
class HarvestManagementScreen extends StatefulWidget {
  const HarvestManagementScreen({super.key});

  @override
  State<HarvestManagementScreen> createState() =>
      _HarvestManagementScreenState();
}

class _HarvestManagementScreenState extends State<HarvestManagementScreen>
    with
        SingleTickerProviderStateMixin,
        WidgetsBindingObserver,
        TranslationMixin {
  late TabController _tabController;

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  static const String _harvestsCollection = 'harvest_records';
  static const String _storageTipsCollection = 'harvest_storage_tips';

  String? _userId;
  List<Map<String, dynamic>> _harvests = [];
  List<Map<String, dynamic>> _plants = [];
  List<Map<String, dynamic>> _storageTips = [];
  bool _loading = true;

  // Local storage keys
  static const String _harvestsLocalKey = 'harvest_records_local';
  static const String _storageTipsLocalKey = 'harvest_storage_tips_local';

  // AI Features
  GenerativeModel? _aiModel;
  Map<String, dynamic> _aiAnalytics = {};
  List<Map<String, dynamic>> _aiPredictions = [];
  Map<String, dynamic> _aiStorageAdvice = {};
  bool _loadingAI = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    WidgetsBinding.instance.addObserver(this);
    _initializeAI();
    _loadFromLocalStorage(); // Load local data first
    _loadCurrentUser();
    _setupAuthListener();
    _loadPlants();
    _initializeDefaultData();

    // Set loading timeout to prevent infinite loading
    Future.delayed(const Duration(seconds: 3), () {
      if (mounted && _loading) {
        setState(() {
          _loading = false;
        });
      }
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      // Reload plants when app resumes
      _loadPlants();
    }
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
      return '\n\nIMPORTANT: Respond in $userLanguageName language only. Provide all analytics, predictions, and tips in $userLanguageName. Keep JSON keys in English.\n';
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
      _setupRealtimeListeners();
    } else {
      // No user found, stop loading
      setState(() {
        _loading = false;
      });
    }
  }

  /// Load data from local storage immediately (fast display)
  Future<void> _loadFromLocalStorage() async {
    try {
      final sp = await SharedPreferences.getInstance();

      // Load harvests from local storage
      final harvestsJson = sp.getString(_harvestsLocalKey);
      if (harvestsJson != null && harvestsJson.isNotEmpty) {
        final List<dynamic> decoded = jsonDecode(harvestsJson);
        final localHarvests = decoded
            .map((item) => Map<String, dynamic>.from(item as Map))
            .toList();

        if (mounted && localHarvests.isNotEmpty) {
          setState(() {
            _harvests = localHarvests;
            _loading = false;
          });
          debugPrint(
            '✅ Loaded ${_harvests.length} harvests from local storage',
          );

          // Load AI analytics for local data
          if (_harvests.isNotEmpty) {
            _loadAIAnalytics();
          }
        }
      }

      // Load storage tips from local storage
      final tipsJson = sp.getString(_storageTipsLocalKey);
      if (tipsJson != null && tipsJson.isNotEmpty) {
        final List<dynamic> decoded = jsonDecode(tipsJson);
        final localTips = decoded
            .map((item) => Map<String, dynamic>.from(item as Map))
            .toList();

        if (mounted && localTips.isNotEmpty) {
          setState(() {
            _storageTips = localTips;
          });
          debugPrint(
            '✅ Loaded ${_storageTips.length} storage tips from local storage',
          );
        }
      }
    } catch (e) {
      debugPrint('⚠️ Error loading from local storage: $e');
    }
  }

  /// Save harvests to local storage
  Future<void> _saveHarvestsToLocal() async {
    try {
      final sp = await SharedPreferences.getInstance();

      // Convert harvests to JSON-safe format
      final harvestsForStorage = _harvests.map((harvest) {
        final harvestCopy = Map<String, dynamic>.from(harvest);

        // Convert Timestamp to ISO string
        if (harvestCopy['timestamp'] is Timestamp) {
          harvestCopy['timestamp'] = (harvestCopy['timestamp'] as Timestamp)
              .toDate()
              .toIso8601String();
        }

        return harvestCopy;
      }).toList();

      final harvestsJson = jsonEncode(harvestsForStorage);
      await sp.setString(_harvestsLocalKey, harvestsJson);
      debugPrint('✅ Saved ${_harvests.length} harvests to local storage');
    } catch (e) {
      debugPrint('❌ Error saving harvests to local storage: $e');
    }
  }

  /// Save storage tips to local storage
  Future<void> _saveStorageTipsToLocal() async {
    try {
      final sp = await SharedPreferences.getInstance();
      final tipsJson = jsonEncode(_storageTips);
      await sp.setString(_storageTipsLocalKey, tipsJson);
      debugPrint(
        '✅ Saved ${_storageTips.length} storage tips to local storage',
      );
    } catch (e) {
      debugPrint('❌ Error saving storage tips to local storage: $e');
    }
  }

  /// Setup auth state listener
  void _setupAuthListener() {
    _auth.authStateChanges().listen((User? user) {
      if (mounted) {
        setState(() {
          _userId = user?.uid;
          // If no user, stop loading
          if (_userId == null) {
            _loading = false;
          }
        });
        if (user != null) {
          _setupRealtimeListeners();
        } else {
          // No user authenticated, keep local data but stop loading
          setState(() {
            _loading = false;
          });
        }
      }
    });
  }

  void _setupRealtimeListeners() {
    if (_userId == null) {
      setState(() => _loading = false);
      return;
    }

    // Real-time listener for harvests with error handling
    _firestore
        .collection(_harvestsCollection)
        .where('userId', isEqualTo: _userId!)
        .orderBy('timestamp', descending: true)
        .limit(100)
        .snapshots()
        .listen(
          (snapshot) {
            if (mounted) {
              // Only update if we have data from Firebase
              if (snapshot.docs.isNotEmpty) {
                final firebaseHarvests = snapshot.docs.map((doc) {
                  final data = doc.data();
                  data['id'] = doc.id;
                  return data;
                }).toList();

                setState(() {
                  _harvests = firebaseHarvests;
                  _loading = false;
                });

                // Save to local storage for offline access
                _saveHarvestsToLocal();

                debugPrint(
                  '✅ Loaded ${_harvests.length} harvests from Firebase',
                );
              } else {
                // Firebase is empty, keep local data but stop loading
                setState(() {
                  _loading = false;
                });
                debugPrint(
                  'ℹ️ No harvests in Firebase, keeping local data (${_harvests.length} harvests)',
                );
              }

              // Load AI analytics if we have harvests
              if (_harvests.isNotEmpty) {
                _loadAIAnalytics();
              }
            }
          },
          onError: (error) {
            debugPrint('⚠️ Firestore harvests error: $error');
            if (mounted) {
              // On error, keep existing data and stop loading
              setState(() {
                _loading = false;
              });
              debugPrint(
                'ℹ️ Firestore error, keeping existing data (${_harvests.length} harvests)',
              );
            }
          },
        );

    // Real-time listener for storage tips with error handling
    _firestore
        .collection(_storageTipsCollection)
        .orderBy('likes', descending: true)
        .limit(50)
        .snapshots()
        .listen(
          (snapshot) {
            if (mounted) {
              // Only update if we have data from Firebase
              if (snapshot.docs.isNotEmpty) {
                final firebaseTips = snapshot.docs.map((doc) {
                  final data = doc.data();
                  data['id'] = doc.id;
                  return data;
                }).toList();

                setState(() {
                  _storageTips = firebaseTips;
                });

                // Save to local storage
                _saveStorageTipsToLocal();

                debugPrint(
                  '✅ Loaded ${_storageTips.length} storage tips from Firebase',
                );
              } else {
                // Keep local data if Firebase is empty
                debugPrint(
                  'ℹ️ No storage tips in Firebase, keeping local data (${_storageTips.length} tips)',
                );
              }
            }
          },
          onError: (error) {
            debugPrint('⚠️ Firestore storage tips error: $error');
            // Keep existing data on error
          },
        );

    // Real-time listener for plants from My Garden (auto-sync)
    // NOTE: my_garden_plants collection doesn't use userId filter (matches My Garden Enhanced)
    _firestore
        .collection('my_garden_plants')
        .orderBy('createdAt', descending: true)
        .limit(100)
        .snapshots()
        .listen(
          (snapshot) {
            if (mounted) {
              // Only update if Firebase has plants
              if (snapshot.docs.isNotEmpty) {
                final plantNames = snapshot.docs
                    .map((doc) {
                      final data = doc.data();
                      return data['name']?.toString() ?? '';
                    })
                    .where((name) => name.isNotEmpty)
                    .toList();

                setState(() {
                  _plants = plantNames
                      .map((name) => {'name': name, 'id': name})
                      .toList();
                });

                debugPrint(
                  '✅ Plants synced from Firebase: ${_plants.length} plants',
                );
              } else {
                // Firebase empty, keep plants loaded from _loadPlants()
                debugPrint(
                  'ℹ️ No plants in Firebase, keeping loaded plants (${_plants.length} plants)',
                );
              }
            }
          },
          onError: (error) {
            debugPrint('⚠️ Firestore plants sync error: $error');
            // Keep existing plants on error
            debugPrint('ℹ️ Keeping existing plants (${_plants.length} plants)');
          },
        );
  }

  /// Load AI-powered harvest analytics
  Future<void> _loadAIAnalytics() async {
    if (_aiModel == null || _harvests.isEmpty) return;

    setState(() => _loadingAI = true);

    try {
      final harvestSummary = _harvests
          .take(20)
          .map((h) {
            final date = h['timestamp'] is Timestamp
                ? (h['timestamp'] as Timestamp).toDate()
                : DateTime.now();
            return '${h['plantName']}: ${h['amount']} ${h['unit']} (${h['quality']}) on ${DateFormat.yMMMd().format(date)}';
          })
          .join(', ');

      final languageInstruction = await _getLanguageInstruction();
      final prompt =
          '''
Analyze these harvest records: $harvestSummary$languageInstruction

Provide comprehensive harvest analytics in JSON format:
{
  "totalYield": "summary of total harvest yield",
  "bestPerformer": "plant with highest yield",
  "qualityTrend": "improving/stable/declining",
  "seasonalInsight": "key seasonal observation",
  "recommendations": ["tip1", "tip2", "tip3"],
  "yieldForecast": "prediction for next harvest period",
  "optimizationTips": ["optimization1", "optimization2"]
}

Return only valid JSON, no markdown.
''';

      final response = await _aiModel!.generateContent([Content.text(prompt)]);
      final text = response.text ?? '';

      final cleanText = text
          .replaceAll('```json', '')
          .replaceAll('```', '')
          .trim();
      final analytics = jsonDecode(cleanText) as Map<String, dynamic>;

      setState(() {
        _aiAnalytics = analytics;
        _loadingAI = false;
      });

      _loadAIPredictions();
      _loadAIStorageAdvice();
    } catch (e) {
      setState(() => _loadingAI = false);
      debugPrint('AI Analytics Error: $e');
    }
  }

  /// Load AI harvest predictions
  Future<void> _loadAIPredictions() async {
    if (_aiModel == null || _plants.isEmpty) return;

    try {
      final plantList = _plants.map((p) => p['name']).join(', ');
      final prompt =
          '''
You are a harvest prediction assistant. For these plants: $plantList

Predict when these plants will be ready for harvest in JSON format:
[
  {
    "plant": "plant name",
    "readyIn": "time estimate (e.g., 2-3 weeks)",
    "signs": "signs that indicate readiness",
    "tip": "harvesting tip"
  }
]

Provide 3-4 predictions. Return only valid JSON array, no markdown.
''';

      final response = await _aiModel!.generateContent([Content.text(prompt)]);
      final text = response.text ?? '';

      final cleanText = text
          .replaceAll('```json', '')
          .replaceAll('```', '')
          .trim();
      final predictions = List<Map<String, dynamic>>.from(
        (jsonDecode(cleanText) as List).map(
          (item) => Map<String, dynamic>.from(item),
        ),
      );

      setState(() {
        _aiPredictions = predictions;
      });
    } catch (e) {
      debugPrint('AI Predictions Error: $e');
    }
  }

  /// Load AI storage advice
  Future<void> _loadAIStorageAdvice() async {
    if (_aiModel == null || _harvests.isEmpty) return;

    try {
      final recentHarvests = _harvests
          .take(5)
          .map((h) => '${h['plantName']}: ${h['amount']} ${h['unit']}')
          .join(', ');
      final prompt =
          '''
Based on these recent harvests: $recentHarvests

Provide storage recommendations in JSON format:
{
  "priority": "high/medium/low",
  "mainAdvice": "primary storage recommendation",
  "preservationMethods": ["method1", "method2", "method3"],
  "shelfLife": "estimated storage duration",
  "warning": "important warning or tip"
}

Return only valid JSON, no markdown.
''';

      final response = await _aiModel!.generateContent([Content.text(prompt)]);
      final text = response.text ?? '';

      final cleanText = text
          .replaceAll('```json', '')
          .replaceAll('```', '')
          .trim();
      final advice = jsonDecode(cleanText) as Map<String, dynamic>;

      setState(() {
        _aiStorageAdvice = advice;
      });
    } catch (e) {
      debugPrint('AI Storage Advice Error: $e');
    }
  }

  Future<void> _initializeDefaultData() async {
    // Initialize default storage tips if empty
    final tipsSnapshot = await _firestore
        .collection(_storageTipsCollection)
        .get();

    if (tipsSnapshot.docs.isEmpty) {
      final defaultTips = [
        {
          'plant': 'Tomatoes',
          'tip': '3-5 days at room temp, 1 week in fridge',
          'icon': 'eco',
          'color': 'red',
          'likes': 15,
          'timestamp': FieldValue.serverTimestamp(),
        },
        {
          'plant': 'Lettuce',
          'tip': '1-2 weeks in crisper drawer',
          'icon': 'eco',
          'color': 'green',
          'likes': 12,
          'timestamp': FieldValue.serverTimestamp(),
        },
        {
          'plant': 'Carrots',
          'tip': '3-4 weeks in fridge in plastic bag',
          'icon': 'eco',
          'color': 'orange',
          'likes': 18,
          'timestamp': FieldValue.serverTimestamp(),
        },
        {
          'plant': 'Herbs',
          'tip': '1 week in water or wrapped in damp towel',
          'icon': 'eco',
          'color': 'teal',
          'likes': 10,
          'timestamp': FieldValue.serverTimestamp(),
        },
        {
          'plant': 'Peppers',
          'tip': '1-2 weeks in fridge, freeze for long-term',
          'icon': 'eco',
          'color': 'red',
          'likes': 8,
          'timestamp': FieldValue.serverTimestamp(),
        },
        {
          'plant': 'Beans',
          'tip': '3-5 days fresh, blanch and freeze for months',
          'icon': 'eco',
          'color': 'green',
          'likes': 14,
          'timestamp': FieldValue.serverTimestamp(),
        },
      ];

      for (var tip in defaultTips) {
        await _firestore.collection(_storageTipsCollection).add(tip);
      }
    }
  }

  Future<void> _loadPlants() async {
    try {
      // Load plants from My Garden (Firebase + local backup)
      // This matches the data source in my_garden_screen_enhanced.dart

      List<String> plantNames = [];

      // Try loading from local storage first (fast)
      final sp = await SharedPreferences.getInstance();
      const localStorageKey = 'my_garden_plants_local';
      final plantsJson = sp.getString(localStorageKey);

      if (plantsJson != null && plantsJson.isNotEmpty) {
        try {
          final List<dynamic> decoded = jsonDecode(plantsJson);
          plantNames = decoded
              .map((item) {
                if (item is Map) {
                  return item['name']?.toString() ?? '';
                }
                return '';
              })
              .where((name) => name.isNotEmpty)
              .toList();
          debugPrint('✅ Loaded ${plantNames.length} plants from local storage');
        } catch (e) {
          debugPrint('⚠️ Error parsing local plants: $e');
        }
      }

      // If local storage empty, try Firebase
      // NOTE: my_garden_plants doesn't use userId filter (matches My Garden Enhanced)
      if (plantNames.isEmpty) {
        try {
          final snapshot = await _firestore
              .collection('my_garden_plants')
              .orderBy('createdAt', descending: true)
              .limit(100)
              .get()
              .timeout(const Duration(seconds: 3));

          plantNames = snapshot.docs
              .map((doc) {
                final data = doc.data();
                return data['name']?.toString() ?? '';
              })
              .where((name) => name.isNotEmpty)
              .toList();

          debugPrint(
            '✅ Loaded ${plantNames.length} plants from Firebase (My Garden)',
          );
        } catch (e) {
          debugPrint('⚠️ Firebase plants load error: $e');
        }
      }

      // Fallback: Try old gardening crops selection format
      if (plantNames.isEmpty) {
        final profile = await LocalStore.loadProfile();
        if (profile != null) {
          plantNames =
              (profile['gardeningPlants'] as List?)
                  ?.whereType<String>()
                  .toList() ??
              [];
          if (plantNames.isNotEmpty) {
            debugPrint(
              '✅ Loaded ${plantNames.length} plants from crops selection',
            );
          }
        }
      }

      // If still no plants, provide common garden plants as suggestions
      if (plantNames.isEmpty) {
        plantNames = [
          'Tomato',
          'Lettuce',
          'Carrot',
          'Cucumber',
          'Pepper',
          'Spinach',
          'Beans',
          'Herbs',
        ];
        debugPrint('ℹ️ No plants found, using default suggestions');
      }

      if (mounted) {
        setState(() {
          // Convert plant names to Map format expected by the UI
          _plants = plantNames
              .map((name) => {'name': name, 'id': name})
              .toList();
        });
      }

      debugPrint(
        '✅ Harvest: Ready with ${_plants.length} plants: ${plantNames.take(5).join(", ")}${plantNames.length > 5 ? "..." : ""}',
      );
    } catch (e) {
      debugPrint('⚠️ Error loading plants: $e');
      if (mounted) {
        setState(() {
          // Fallback to common plants on error
          _plants = [
            {'name': 'Tomato', 'id': 'Tomato'},
            {'name': 'Lettuce', 'id': 'Lettuce'},
            {'name': 'Carrot', 'id': 'Carrot'},
          ];
        });
      }
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F9F5),
      body: CustomScrollView(
        slivers: [
          _buildAppBar(),
          SliverToBoxAdapter(child: _buildStatsBar()),
          SliverToBoxAdapter(child: _buildTabBar()),
          _buildTabContent(),
        ],
      ),
      floatingActionButton: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          FloatingActionButton(
            onPressed: () => _showAIAssistant(),
            backgroundColor: const Color(0xFF6A1B9A),
            heroTag: 'ai_assistant',
            child: const Icon(Icons.psychology),
          ),
          const SizedBox(height: 12),
          FloatingActionButton(
            onPressed: () => _showPreservationGuide(),
            backgroundColor: Colors.teal[700],
            heroTag: 'preservation',
            child: const Icon(Icons.storage),
          ),
          const SizedBox(height: 12),
          FloatingActionButton.extended(
            onPressed: () => _showLogHarvestDialog(),
            backgroundColor: Colors.amber[700],
            heroTag: 'log_harvest',
            icon: const Icon(Icons.agriculture),
            label: Text(tr('Log Harvest')),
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
      backgroundColor: Colors.amber[700],
      flexibleSpace: FlexibleSpaceBar(
        title: Text(
          tr('🌾 Harvest Management'),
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
              colors: [Colors.amber[700]!, Colors.orange[800]!],
            ),
          ),
          child: Stack(
            children: [
              Positioned(
                right: -30,
                bottom: -30,
                child: Icon(
                  Icons.agriculture,
                  size: 140,
                  color: Colors.white.withValues(alpha: 0.1),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatsBar() {
    final totalHarvests = _harvests.length;
    final totalWeight = _harvests.fold<double>(
      0,
      (total, h) => total + (double.tryParse(h['amount'].toString()) ?? 0),
    );
    final varietiesHarvested = _harvests
        .map((h) => h['plantName'])
        .toSet()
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
            Icons.inventory,
            totalHarvests.toString(),
            tr('Harvests'),
          ),
          Container(width: 1, height: 40, color: Colors.grey.shade300),
          _buildStatItem(
            Icons.scale,
            totalWeight.toStringAsFixed(1),
            tr('lbs'),
          ),
          Container(width: 1, height: 40, color: Colors.grey.shade300),
          _buildStatItem(
            Icons.eco,
            varietiesHarvested.toString(),
            tr('Varieties'),
          ),
        ],
      ),
    );
  }

  Widget _buildStatItem(IconData icon, String value, String label) {
    return Column(
      children: [
        Icon(icon, color: Colors.amber[700], size: 28),
        const SizedBox(height: 8),
        Text(
          value,
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: Colors.amber[700],
          ),
        ),
        Text(label, style: TextStyle(fontSize: 12, color: Colors.grey[600])),
      ],
    );
  }

  Widget _buildTabBar() {
    return Container(
      color: Colors.white,
      child: TabBar(
        controller: _tabController,
        labelColor: Colors.amber[700],
        unselectedLabelColor: Colors.grey,
        indicatorColor: Colors.amber[700],
        tabs: [
          Tab(icon: const Icon(Icons.history), text: tr('History')),
          Tab(icon: const Icon(Icons.storage), text: tr('Storage Tips')),
          Tab(icon: const Icon(Icons.analytics), text: tr('Analytics')),
        ],
      ),
    );
  }

  Widget _buildTabContent() {
    if (_loading) {
      return SliverFillRemaining(
        child: Center(
          child: CircularProgressIndicator(color: Colors.amber[700]),
        ),
      );
    }

    return SliverFillRemaining(
      child: TabBarView(
        controller: _tabController,
        children: [
          _buildHistoryTab(),
          _buildStorageTab(),
          _buildAnalyticsTab(),
        ],
      ),
    );
  }

  Widget _buildHistoryTab() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Info Banner
        Card(
          color: _plants.length <= 8 ? Colors.orange[50] : Colors.green[50],
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Icon(
                  _plants.length <= 8
                      ? Icons.warning_amber_outlined
                      : Icons.check_circle_outline,
                  color: _plants.length <= 8
                      ? Colors.orange[700]
                      : Colors.green[700],
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _plants.length <= 8
                            ? tr('Add Your Plants')
                            : tr(
                                '{count} Plants Synced',
                              ).replaceAll('{count}', '${_plants.length}'),
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: _plants.length <= 8
                              ? Colors.orange[900]
                              : Colors.green[900],
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _plants.length <= 8
                            ? tr(
                                'Using default plants. Go to Home Gardening → My Garden → Add Plant to sync your actual garden plants.',
                              )
                            : tr(
                                'Plants auto-sync from My Garden: {plants}',
                              ).replaceAll(
                                '{plants}',
                                '${_plants.map((p) => p['name']).take(3).join(", ")}${_plants.length > 3 ? "..." : ""}',
                              ),
                        style: const TextStyle(fontSize: 12),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.refresh),
                  onPressed: _loadPlants,
                  tooltip: tr('Reload plants'),
                  color: _plants.length <= 8
                      ? Colors.orange[700]
                      : Colors.green[700],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),

        // AI Quick Actions
        if (_harvests.isNotEmpty) ...[
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: _showQualityAnalysis,
                  icon: const Icon(Icons.analytics, size: 18),
                  label: Text(
                    tr('Quality Analysis'),
                    style: const TextStyle(fontSize: 12),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.amber[700],
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: _showSoilHealthAdvice,
                  icon: const Icon(Icons.landscape, size: 18),
                  label: Text(
                    tr('Soil Health'),
                    style: const TextStyle(fontSize: 12),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.brown[700],
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
        ],

        // AI Predictions Banner
        if (_aiPredictions.isNotEmpty) ...[
          _buildAIPredictionsBanner(),
          const SizedBox(height: 16),
        ],

        // Harvests List
        if (_harvests.isEmpty)
          _buildEmptyState(
            tr('No Harvests Logged'),
            tr('Start tracking your harvest yields'),
            Icons.agriculture,
          )
        else
          ..._harvests.map((h) => _buildHarvestCard(h, _harvests.indexOf(h))),
      ],
    );
  }

  Widget _buildAIPredictionsBanner() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [Colors.amber[700]!, Colors.orange[700]!],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.amber.withValues(alpha: 0.3),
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
                  Icons.auto_awesome,
                  color: Colors.white,
                  size: 24,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  tr('🤖 AI Harvest Predictions'),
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
          ..._aiPredictions.take(3).map((prediction) {
            final plant = prediction['plant'] ?? '';
            final readyIn = prediction['readyIn'] ?? '';
            final signs = prediction['signs'] ?? '';

            return Container(
              margin: const EdgeInsets.only(bottom: 12),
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
                      const Icon(Icons.eco, color: Colors.white, size: 18),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          plant,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.3),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          readyIn,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    tr('Signs: {signs}').replaceAll('{signs}', signs),
                    style: const TextStyle(color: Colors.white, fontSize: 13),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildHarvestCard(Map<String, dynamic> harvest, int index) {
    final plantName = harvest['plantName'] ?? 'Unknown';

    // Handle Firestore Timestamp
    final timestamp = harvest['timestamp'];
    DateTime date;
    if (timestamp is Timestamp) {
      date = timestamp.toDate();
    } else if (harvest['date'] != null) {
      date = DateTime.tryParse(harvest['date']) ?? DateTime.now();
    } else {
      date = DateTime.now();
    }

    final amount = harvest['amount'] ?? '0';
    final unit = harvest['unit'] ?? 'lbs';
    final quality = harvest['quality'] ?? 'Good';

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: Colors.amber.shade100,
          child: Icon(Icons.agriculture, color: Colors.amber[700]),
        ),
        title: Text(
          plantName,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Text(DateFormat.yMMMd().format(date)),
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              '$amount $unit',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: Colors.amber[700],
              ),
            ),
            Text(
              quality,
              style: TextStyle(fontSize: 11, color: Colors.grey[600]),
            ),
          ],
        ),
        onLongPress: () => _deleteHarvest(harvest),
      ),
    );
  }

  Widget _buildStorageTab() {
    if (_storageTips.isEmpty) {
      return const Center(
        child: CircularProgressIndicator(color: Colors.amber),
      );
    }

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // AI Storage Advice
        if (_aiStorageAdvice.isNotEmpty) ...[
          _buildAIStorageAdviceBanner(),
          const SizedBox(height: 16),
        ],

        // Storage Tips
        ..._storageTips.map((tip) => _buildStorageTipCard(tip)),
      ],
    );
  }

  Widget _buildAIStorageAdviceBanner() {
    final priority = _aiStorageAdvice['priority'] ?? 'medium';
    final advice = _aiStorageAdvice['mainAdvice'] ?? 'Store in cool, dry place';
    final methods = _aiStorageAdvice['preservationMethods'] as List? ?? [];
    final shelfLife = _aiStorageAdvice['shelfLife'] ?? 'Varies by item';

    Color priorityColor;
    switch (priority) {
      case 'high':
        priorityColor = Colors.red;
        break;
      case 'low':
        priorityColor = Colors.green;
        break;
      default:
        priorityColor = Colors.orange;
    }

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF00897B), Color(0xFF00695C)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.teal.withValues(alpha: 0.3),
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
                child: const Icon(Icons.storage, color: Colors.white, size: 24),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  tr('🤖 AI Storage Advice'),
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: priorityColor,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  priority.toUpperCase(),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              children: [
                const Icon(Icons.lightbulb, color: Colors.white, size: 18),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    advice,
                    style: const TextStyle(color: Colors.white, fontSize: 14),
                  ),
                ),
              ],
            ),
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
                    const Icon(
                      Icons.access_time,
                      color: Colors.white,
                      size: 16,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Shelf life: $shelfLife',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
                if (methods.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  const Text(
                    'Preservation methods:',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 4),
                  ...methods
                      .take(3)
                      .map(
                        (method) => Padding(
                          padding: const EdgeInsets.only(left: 8, top: 4),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.check_circle,
                                color: Colors.white,
                                size: 12,
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  method.toString(),
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 12,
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
        ],
      ),
    );
  }

  Widget _buildStorageTipCard(Map<String, dynamic> tip) {
    final plant = tip['plant'] ?? 'Unknown';
    final tipText = tip['tip'] ?? '';
    final colorName = tip['color'] ?? 'grey';
    final likes = tip['likes'] ?? 0;

    Color color;
    switch (colorName) {
      case 'red':
        color = Colors.red;
        break;
      case 'green':
        color = Colors.green;
        break;
      case 'orange':
        color = Colors.orange;
        break;
      case 'teal':
        color = Colors.teal;
        break;
      case 'blue':
        color = Colors.blue;
        break;
      default:
        color = Colors.grey;
    }

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: color.withValues(alpha: 0.2),
          child: Icon(Icons.eco, color: color),
        ),
        title: Text(plant, style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Text(tipText),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              icon: const Icon(Icons.thumb_up_outlined, size: 20),
              onPressed: () => _likeTip(tip),
              color: Colors.amber[700],
            ),
            Text(
              '$likes',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: Colors.amber[700],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAnalyticsTab() {
    if (_harvests.isEmpty) {
      return _buildEmptyState(
        tr('No Analytics Yet'),
        tr('Log harvests to see AI-powered insights and trends'),
        Icons.analytics,
      );
    }

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // AI Analytics Banner
        if (_aiAnalytics.isNotEmpty) _buildAIAnalyticsBanner(),
        if (_aiAnalytics.isNotEmpty) const SizedBox(height: 16),

        // Yield by Plant Chart
        _buildYieldByPlantCard(),
        const SizedBox(height: 16),

        // Quality Distribution
        _buildQualityDistributionCard(),
        const SizedBox(height: 16),

        // Monthly Trends
        _buildMonthlyTrendsCard(),
      ],
    );
  }

  Widget _buildAIAnalyticsBanner() {
    final bestPerformer = _aiAnalytics['bestPerformer'] ?? 'Unknown';
    final qualityTrend = _aiAnalytics['qualityTrend'] ?? 'stable';
    final seasonalInsight = _aiAnalytics['seasonalInsight'] ?? '';
    final recommendations = _aiAnalytics['recommendations'] as List? ?? [];
    final forecast = _aiAnalytics['yieldForecast'] ?? '';

    Color trendColor;
    IconData trendIcon;
    switch (qualityTrend.toLowerCase()) {
      case 'improving':
        trendColor = Colors.green;
        trendIcon = Icons.trending_up;
        break;
      case 'declining':
        trendColor = Colors.red;
        trendIcon = Icons.trending_down;
        break;
      default:
        trendColor = Colors.blue;
        trendIcon = Icons.trending_flat;
    }

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [Colors.amber[700]!, Colors.orange[700]!],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.amber.withValues(alpha: 0.3),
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
                  tr('🤖 AI Harvest Analytics'),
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
                      const Icon(Icons.star, color: Colors.white, size: 24),
                      const SizedBox(height: 8),
                      Text(
                        bestPerformer,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const Text(
                        'Best Performer',
                        style: TextStyle(color: Colors.white70, fontSize: 11),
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
                      Icon(trendIcon, color: trendColor, size: 24),
                      const SizedBox(height: 8),
                      Text(
                        qualityTrend,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      Text(
                        tr('Quality Trend'),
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
          if (seasonalInsight.isNotEmpty)
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  const Icon(Icons.wb_sunny, color: Colors.white, size: 18),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      seasonalInsight,
                      style: const TextStyle(color: Colors.white, fontSize: 13),
                    ),
                  ),
                ],
              ),
            ),
          if (forecast.isNotEmpty) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  const Icon(Icons.auto_graph, color: Colors.white, size: 18),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      tr(
                        'Forecast: {forecast}',
                      ).replaceAll('{forecast}', forecast),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          if (recommendations.isNotEmpty) ...[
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
                      const Icon(
                        Icons.lightbulb,
                        color: Colors.white,
                        size: 16,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        tr('Recommendations:'),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ...recommendations
                      .take(3)
                      .map(
                        (rec) => Padding(
                          padding: const EdgeInsets.only(left: 8, top: 4),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Icon(
                                Icons.check,
                                color: Colors.white,
                                size: 12,
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  rec.toString(),
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 12,
                                  ),
                                ),
                              ),
                            ],
                          ),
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

  Widget _buildYieldByPlantCard() {
    final plantYields = <String, double>{};
    for (final harvest in _harvests) {
      final plant = harvest['plantName'] ?? 'Unknown';
      final amount = double.tryParse(harvest['amount'].toString()) ?? 0;
      plantYields[plant] = (plantYields[plant] ?? 0) + amount;
    }

    final sortedPlants = plantYields.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    final maxYield = sortedPlants.isEmpty ? 1.0 : sortedPlants.first.value;

    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              tr('Yield by Plant'),
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: Colors.amber[700],
              ),
            ),
            const SizedBox(height: 16),
            ...sortedPlants.take(5).map((entry) {
              final percentage = (entry.value / maxYield * 100).round();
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
                          tr('{amount} lbs').replaceAll(
                            '{amount}',
                            entry.value.toStringAsFixed(1),
                          ),
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: Colors.amber[700],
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
                        color: Colors.amber[700],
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

  Widget _buildQualityDistributionCard() {
    final qualityCounts = <String, int>{};
    for (final harvest in _harvests) {
      final quality = harvest['quality'] ?? 'Good';
      qualityCounts[quality] = (qualityCounts[quality] ?? 0) + 1;
    }

    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              tr('Quality Distribution'),
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: Colors.amber[700],
              ),
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildQualityBadge(
                  tr('Excellent'),
                  qualityCounts['Excellent'] ?? 0,
                  Colors.green,
                ),
                _buildQualityBadge(
                  tr('Good'),
                  qualityCounts['Good'] ?? 0,
                  Colors.blue,
                ),
                _buildQualityBadge(
                  tr('Fair'),
                  qualityCounts['Fair'] ?? 0,
                  Colors.orange,
                ),
                _buildQualityBadge(
                  tr('Poor'),
                  qualityCounts['Poor'] ?? 0,
                  Colors.red,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQualityBadge(String label, int count, Color color) {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.1),
            shape: BoxShape.circle,
          ),
          child: Text(
            '$count',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
        ),
        const SizedBox(height: 6),
        Text(label, style: const TextStyle(fontSize: 11)),
      ],
    );
  }

  Widget _buildMonthlyTrendsCard() {
    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              tr('Recent Activity'),
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: Colors.amber[700],
              ),
            ),
            const SizedBox(height: 16),
            Text(
              tr(
                'Total harvests: {count}',
              ).replaceAll('{count}', '${_harvests.length}'),
              style: const TextStyle(fontSize: 14),
            ),
            const SizedBox(height: 8),
            Text(
              tr('Varieties: {count}').replaceAll(
                '{count}',
                '${_harvests.map((h) => h['plantName']).toSet().length}',
              ),
              style: const TextStyle(fontSize: 14),
            ),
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

  void _showLogHarvestDialog() {
    if (_plants.isEmpty) {
      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          icon: Icon(Icons.yard, color: Colors.green[700], size: 48),
          title: const Text('Add Plants First'),
          content: const Text(
            'To log harvests, first add your plants in My Garden.\n\n'
            '📍 Go to: Home Gardening → My Garden → Tap "+" Button\n\n'
            'You can add plants by:\n'
            '• Taking a photo (AI will identify it)\n'
            '• Choosing from gallery\n'
            '• Selecting from a list of 50+ plants\n\n'
            'Your plants will automatically sync to this screen!',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('OK'),
            ),
          ],
        ),
      );
      return;
    }

    String selectedPlant = _plants.first['name'] ?? '';
    final amountController = TextEditingController();
    String unit = 'lbs';
    String quality = 'Good';

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(tr('Log Harvest')),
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
                  onChanged: (val) =>
                      setDialogState(() => selectedPlant = val ?? ''),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: amountController,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: tr('Amount'),
                    border: const OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  initialValue: unit,
                  decoration: InputDecoration(
                    labelText: tr('Unit'),
                    border: const OutlineInputBorder(),
                  ),
                  items: ['lbs', 'kg', 'oz', 'pieces']
                      .map((u) => DropdownMenuItem(value: u, child: Text(u)))
                      .toList(),
                  onChanged: (val) => setDialogState(() => unit = val ?? 'lbs'),
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  initialValue: quality,
                  decoration: InputDecoration(
                    labelText: tr('Quality'),
                    border: const OutlineInputBorder(),
                  ),
                  items: [tr('Excellent'), tr('Good'), tr('Fair'), tr('Poor')]
                      .map((q) => DropdownMenuItem(value: q, child: Text(q)))
                      .toList(),
                  onChanged: (val) =>
                      setDialogState(() => quality = val ?? tr('Good')),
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
              onPressed: () => _logHarvest(
                selectedPlant,
                amountController.text,
                unit,
                quality,
              ),
              child: Text(tr('Save')),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _logHarvest(
    String plantName,
    String amount,
    String unit,
    String quality,
  ) async {
    if (amount.isEmpty || _userId == null) return;

    try {
      // Get current user name from SharedPreferences
      final sp = await SharedPreferences.getInstance();
      final userName = sp.getString('user_name') ?? 'Gardener';

      final newHarvest = {
        'plantName': plantName,
        'amount': amount,
        'unit': unit,
        'quality': quality,
        'user': userName,
        'userId': _userId!,
        'timestamp': FieldValue.serverTimestamp(),
      };

      // Add harvest to Firestore
      final docRef = await _firestore
          .collection(_harvestsCollection)
          .add(newHarvest);

      // Add to local list immediately with the new ID
      if (mounted) {
        final localHarvest = Map<String, dynamic>.from(newHarvest);
        localHarvest['id'] = docRef.id;
        localHarvest['timestamp'] = DateTime.now().toIso8601String();

        setState(() {
          _harvests.insert(0, localHarvest);
        });

        // Save to local storage
        _saveHarvestsToLocal();

        debugPrint('✅ Harvest added: $plantName - $amount $unit');
      }

      if (!mounted) return;
      Navigator.pop(context);

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(tr('✅ Harvest logged successfully!')),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      debugPrint('Error logging harvest: $e');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            tr('❌ Error logging harvest: {error}').replaceAll('{error}', '$e'),
          ),
        ),
      );
    }
  }

  Future<void> _deleteHarvest(Map<String, dynamic> harvest) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(tr('Delete Harvest')),
        content: Text(
          tr('Are you sure you want to delete this harvest record?'),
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
      final harvestId = harvest['id'] as String?;
      if (harvestId != null) {
        // Delete from Firestore
        await _firestore
            .collection(_harvestsCollection)
            .doc(harvestId)
            .delete();

        // Remove from local list immediately
        if (mounted) {
          setState(() {
            _harvests.removeWhere((h) => h['id'] == harvestId);
          });

          // Update local storage
          _saveHarvestsToLocal();

          debugPrint('🗑️ Harvest deleted: $harvestId');
        }

        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(tr('🗑️ Harvest deleted')),
            duration: const Duration(seconds: 2),
          ),
        );
      }
    } catch (e) {
      debugPrint('Error deleting harvest: $e');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            tr('❌ Error deleting harvest: {error}').replaceAll('{error}', '$e'),
          ),
        ),
      );
    }
  }

  Future<void> _likeTip(Map<String, dynamic> tip) async {
    try {
      final tipId = tip['id'] as String?;
      if (tipId == null) return;

      await _firestore.collection(_storageTipsCollection).doc(tipId).update({
        'likes': FieldValue.increment(1),
      });

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(tr('👍 Helpful!')),
          duration: const Duration(seconds: 1),
        ),
      );
    } catch (e) {
      debugPrint('Error liking tip: $e');
    }
  }

  // AI FEATURES METHODS

  void _showAIAssistant() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => const AIHarvestAssistantDialog(),
    );
  }

  void _showPreservationGuide() {
    if (_harvests.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            tr('Log some harvests first to get preservation guides'),
          ),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => AIPreservationGuideDialog(harvests: _harvests),
    );
  }

  void _showQualityAnalysis() {
    if (_harvests.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(tr('Log some harvests first to see quality analysis')),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => AIQualityAnalysisDialog(harvests: _harvests),
    );
  }

  void _showSoilHealthAdvice() {
    if (_harvests.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            tr('Log some harvests first to get soil health advice'),
          ),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => AISoilHealthDialog(harvests: _harvests),
    );
  }
}

// AI HARVEST ASSISTANT DIALOG
class AIHarvestAssistantDialog extends StatefulWidget {
  const AIHarvestAssistantDialog({super.key});

  @override
  State<AIHarvestAssistantDialog> createState() =>
      _AIHarvestAssistantDialogState();
}

class _AIHarvestAssistantDialogState extends State<AIHarvestAssistantDialog>
    with TranslationMixin {
  final _questionController = TextEditingController();
  String? _answer;
  bool _isLoading = false;

  @override
  void dispose() {
    _questionController.dispose();
    super.dispose();
  }

  Future<void> _askQuestion() async {
    if (_questionController.text.trim().isEmpty) return;

    setState(() {
      _isLoading = true;
      _answer = null;
    });

    final answer = await HarvestAIService.askQuestion(
      question: _questionController.text.trim(),
    );

    setState(() {
      _answer = answer;
      _isLoading = false;
    });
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
            margin: const EdgeInsets.symmetric(vertical: 12),
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.grey[300],
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [Color(0xFF6A1B9A), Color(0xFF4A148C)],
              ),
            ),
            child: Row(
              children: [
                const Icon(Icons.psychology, color: Colors.white, size: 28),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'AI Harvest Assistant',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        'Ask anything about harvesting',
                        style: TextStyle(color: Colors.white70, fontSize: 12),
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
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                Text(
                  tr('Quick Questions:'),
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _buildQuickQuestion(tr('When to harvest tomatoes?')),
                    _buildQuickQuestion(tr('Signs of ripeness?')),
                    _buildQuickQuestion(tr('Best time of day to harvest?')),
                    _buildQuickQuestion(tr('How to store fresh produce?')),
                    _buildQuickQuestion(tr('Extend harvest season?')),
                  ],
                ),
                const SizedBox(height: 20),
                TextField(
                  controller: _questionController,
                  maxLines: 4,
                  decoration: InputDecoration(
                    labelText: tr('Your Question'),
                    hintText: tr('Ask about harvesting, storage, quality...'),
                    border: const OutlineInputBorder(),
                    suffixIcon: IconButton(
                      icon: const Icon(Icons.send),
                      onPressed: _isLoading ? null : _askQuestion,
                    ),
                  ),
                  onSubmitted: (_) => _askQuestion(),
                ),
                if (_isLoading) ...[
                  const SizedBox(height: 24),
                  const Center(
                    child: CircularProgressIndicator(color: Color(0xFF6A1B9A)),
                  ),
                ],
                if (_answer != null) ...[
                  const SizedBox(height: 20),
                  Card(
                    color: Colors.purple.shade50,
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(
                                Icons.lightbulb,
                                color: Color(0xFF6A1B9A),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                tr('AI Answer'),
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF6A1B9A),
                                  fontSize: 16,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Text(
                            _answer!,
                            style: const TextStyle(fontSize: 14, height: 1.6),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickQuestion(String question) {
    return ActionChip(
      label: Text(question, style: const TextStyle(fontSize: 12)),
      onPressed: () {
        _questionController.text = question;
        _askQuestion();
      },
      backgroundColor: Colors.purple.shade100,
    );
  }
}

// AI PRESERVATION GUIDE DIALOG
class AIPreservationGuideDialog extends StatefulWidget {
  final List<Map<String, dynamic>> harvests;

  const AIPreservationGuideDialog({super.key, required this.harvests});

  @override
  State<AIPreservationGuideDialog> createState() =>
      _AIPreservationGuideDialogState();
}

class _AIPreservationGuideDialogState extends State<AIPreservationGuideDialog>
    with TranslationMixin {
  String _selectedPlant = '';
  Map<String, dynamic>? _preservationGuide;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    if (widget.harvests.isNotEmpty) {
      _selectedPlant = widget.harvests.first['plantName'] ?? '';
      if (_selectedPlant.isNotEmpty) {
        _loadPreservationGuide();
      }
    }
  }

  Future<void> _loadPreservationGuide() async {
    if (_selectedPlant.isEmpty) return;

    setState(() => _isLoading = true);

    final harvest = widget.harvests.firstWhere(
      (h) => h['plantName'] == _selectedPlant,
      orElse: () => widget.harvests.first,
    );

    final guide = await HarvestAIService.getPreservationGuide(
      plantName: _selectedPlant,
      amount: harvest['amount']?.toString() ?? '1',
      unit: harvest['unit']?.toString() ?? 'kg',
    );

    setState(() {
      _preservationGuide = guide;
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final uniquePlants = widget.harvests
        .map((h) => h['plantName'] as String?)
        .where((name) => name != null && name.isNotEmpty)
        .toSet()
        .toList();

    return Container(
      height: MediaQuery.of(context).size.height * 0.9,
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Column(
        children: [
          Container(
            margin: const EdgeInsets.symmetric(vertical: 12),
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.grey[300],
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [Colors.teal[700]!, Colors.teal[900]!],
              ),
            ),
            child: Row(
              children: [
                const Icon(Icons.storage, color: Colors.white, size: 28),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        tr('AI Preservation Guide'),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        tr('Keep your harvest fresh longer'),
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
          Padding(
            padding: const EdgeInsets.all(16),
            child: DropdownButtonFormField<String>(
              initialValue: _selectedPlant.isEmpty ? null : _selectedPlant,
              decoration: InputDecoration(
                labelText: tr('Select Plant'),
                border: const OutlineInputBorder(),
                prefixIcon: const Icon(Icons.eco, color: Colors.teal),
              ),
              items: uniquePlants
                  .map(
                    (plant) =>
                        DropdownMenuItem(value: plant, child: Text(plant!)),
                  )
                  .toList(),
              onChanged: (val) {
                setState(() => _selectedPlant = val ?? '');
                _loadPreservationGuide();
              },
            ),
          ),
          Expanded(
            child: _isLoading
                ? const Center(
                    child: CircularProgressIndicator(color: Colors.teal),
                  )
                : _preservationGuide != null
                ? SingleChildScrollView(
                    padding: const EdgeInsets.all(20),
                    child: _buildGuideContent(),
                  )
                : Center(
                    child: Text(tr('Select a plant to see preservation guide')),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildGuideContent() {
    if (_preservationGuide == null ||
        _preservationGuide!.containsKey('error')) {
      return Card(
        color: Colors.orange.shade50,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Text(
            _preservationGuide?['error'] ?? tr('Unable to load guide'),
            style: const TextStyle(color: Colors.orange),
          ),
        ),
      );
    }

    final immediateSteps = _preservationGuide!['immediateSteps'] as List? ?? [];
    final shortTerm =
        _preservationGuide!['shortTermStorage'] as Map<String, dynamic>? ?? {};
    final longTerm = _preservationGuide!['longTermPreservation'] as List? ?? [];
    final recipes = _preservationGuide!['recipes'] as List? ?? [];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (immediateSteps.isNotEmpty) ...[
          _buildSection(
            '⚡ Immediate Steps',
            Colors.orange,
            immediateSteps.map((s) => s.toString()).toList(),
          ),
          const SizedBox(height: 16),
        ],
        if (shortTerm.isNotEmpty) ...[
          Card(
            color: Colors.blue.shade50,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.ac_unit, color: Colors.blue),
                      SizedBox(width: 8),
                      Text(
                        '❄️ Short-term Storage',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Colors.blue,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  _buildInfoRow('Method', shortTerm['method'] ?? ''),
                  _buildInfoRow('Temperature', shortTerm['temperature'] ?? ''),
                  _buildInfoRow('Duration', shortTerm['duration'] ?? ''),
                  _buildInfoRow('Container', shortTerm['container'] ?? ''),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
        ],
        if (longTerm.isNotEmpty) ...[
          const Text(
            '🔒 Long-term Preservation Methods',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Colors.teal,
            ),
          ),
          const SizedBox(height: 12),
          ...longTerm.take(3).map((method) {
            final methodMap = method as Map<String, dynamic>;
            return Card(
              margin: const EdgeInsets.only(bottom: 12),
              child: ExpansionTile(
                leading: Icon(
                  _getMethodIcon(methodMap['method']?.toString() ?? ''),
                  color: Colors.teal,
                ),
                title: Text(
                  methodMap['method']?.toString() ?? 'Preservation Method',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                subtitle: Text(
                  'Shelf life: ${methodMap['shelfLife'] ?? "Varies"} • ${methodMap['difficulty'] ?? "Medium"}',
                  style: const TextStyle(fontSize: 12),
                ),
                children: [
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (methodMap['steps'] != null) ...[
                          const Text(
                            'Steps:',
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: 8),
                          ...(methodMap['steps'] as List).asMap().entries.map(
                            (entry) => Padding(
                              padding: const EdgeInsets.only(bottom: 6),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '${entry.key + 1}. ',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  Expanded(child: Text(entry.value.toString())),
                                ],
                              ),
                            ),
                          ),
                        ],
                        if (methodMap['costEstimate'] != null) ...[
                          const SizedBox(height: 8),
                          Text(
                            '💰 Cost: ${methodMap['costEstimate']}',
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.grey[700],
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            );
          }),
          const SizedBox(height: 16),
        ],
        if (recipes.isNotEmpty) ...[
          const Text(
            '🍽️ Recipe Ideas',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Colors.orange,
            ),
          ),
          const SizedBox(height: 12),
          ...recipes.take(2).map((recipe) {
            final recipeMap = recipe as Map<String, dynamic>;
            return Card(
              color: Colors.orange.shade50,
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                leading: const Icon(Icons.restaurant, color: Colors.orange),
                title: Text(
                  recipeMap['name']?.toString() ?? 'Recipe',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                subtitle: Text(
                  '${recipeMap['type']} • Lasts ${recipeMap['shelfLife']}',
                  style: const TextStyle(fontSize: 12),
                ),
              ),
            );
          }),
        ],
      ],
    );
  }

  Widget _buildSection(String title, Color color, List<String> items) {
    return Card(
      color: color.withValues(alpha: 0.1),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
            const SizedBox(height: 12),
            ...items.map(
              (item) => Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.check_circle, size: 16, color: color),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(item, style: const TextStyle(fontSize: 13)),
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

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        children: [
          Text(
            '$label: ',
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
          ),
          Expanded(child: Text(value, style: const TextStyle(fontSize: 13))),
        ],
      ),
    );
  }

  IconData _getMethodIcon(String method) {
    final methodLower = method.toLowerCase();
    if (methodLower.contains('freez')) return Icons.ac_unit;
    if (methodLower.contains('can')) return Icons.science;
    if (methodLower.contains('dry')) return Icons.wb_sunny;
    if (methodLower.contains('pickle')) return Icons.restaurant;
    return Icons.storage;
  }
}

// AI QUALITY ANALYSIS DIALOG
class AIQualityAnalysisDialog extends StatefulWidget {
  final List<Map<String, dynamic>> harvests;

  const AIQualityAnalysisDialog({super.key, required this.harvests});

  @override
  State<AIQualityAnalysisDialog> createState() =>
      _AIQualityAnalysisDialogState();
}

class _AIQualityAnalysisDialogState extends State<AIQualityAnalysisDialog>
    with TranslationMixin {
  String _selectedPlant = '';
  Map<String, dynamic>? _analysis;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    final uniquePlants = widget.harvests
        .map((h) => h['plantName'] as String?)
        .where((name) => name != null && name.isNotEmpty)
        .toSet()
        .toList();

    if (uniquePlants.isNotEmpty) {
      _selectedPlant = uniquePlants.first!;
      _loadAnalysis();
    }
  }

  Future<void> _loadAnalysis() async {
    if (_selectedPlant.isEmpty) return;

    setState(() => _isLoading = true);

    final plantHarvests = widget.harvests
        .where((h) => h['plantName'] == _selectedPlant)
        .toList();

    final analysis = await HarvestAIService.analyzeQualityFactors(
      plantName: _selectedPlant,
      recentHarvests: plantHarvests,
    );

    setState(() {
      _analysis = analysis;
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final uniquePlants = widget.harvests
        .map((h) => h['plantName'] as String?)
        .where((name) => name != null && name.isNotEmpty)
        .toSet()
        .toList();

    return Container(
      height: MediaQuery.of(context).size.height * 0.9,
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Column(
        children: [
          Container(
            margin: const EdgeInsets.symmetric(vertical: 12),
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.grey[300],
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [Colors.amber[700]!, Colors.orange[700]!],
              ),
            ),
            child: Row(
              children: [
                const Icon(Icons.analytics, color: Colors.white, size: 28),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'AI Quality Analysis',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        'Improve your harvest quality',
                        style: TextStyle(color: Colors.white70, fontSize: 12),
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
          Padding(
            padding: const EdgeInsets.all(16),
            child: DropdownButtonFormField<String>(
              initialValue: _selectedPlant.isEmpty ? null : _selectedPlant,
              decoration: const InputDecoration(
                labelText: 'Select Plant',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.eco, color: Colors.amber),
              ),
              items: uniquePlants
                  .map(
                    (plant) =>
                        DropdownMenuItem(value: plant, child: Text(plant!)),
                  )
                  .toList(),
              onChanged: (val) {
                setState(() => _selectedPlant = val ?? '');
                _loadAnalysis();
              },
            ),
          ),
          Expanded(
            child: _isLoading
                ? const Center(
                    child: CircularProgressIndicator(color: Colors.amber),
                  )
                : _analysis != null
                ? SingleChildScrollView(
                    padding: const EdgeInsets.all(20),
                    child: _buildAnalysisContent(),
                  )
                : const Center(child: Text('Select a plant to see analysis')),
          ),
        ],
      ),
    );
  }

  Widget _buildAnalysisContent() {
    if (_analysis == null || _analysis!.containsKey('error')) {
      return Card(
        color: Colors.orange.shade50,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Text(
            _analysis?['error'] ?? 'Unable to load analysis',
            style: const TextStyle(color: Colors.orange),
          ),
        ),
      );
    }

    final trend = _analysis!['overallTrend'] ?? 'stable';
    final recommendations =
        _analysis!['recommendations'] as Map<String, dynamic>? ?? {};
    final immediate = recommendations['immediate'] as List? ?? [];
    final longTerm = recommendations['longTerm'] as List? ?? [];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Card(
          color: _getTrendColor(trend).withValues(alpha: 0.1),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Icon(
                  _getTrendIcon(trend),
                  color: _getTrendColor(trend),
                  size: 32,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Quality Trend: $trend',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: _getTrendColor(trend),
                        ),
                      ),
                      if (_analysis!['averageQuality'] != null)
                        Text(
                          'Average: ${_analysis!['averageQuality']}',
                          style: const TextStyle(fontSize: 12),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        if (immediate.isNotEmpty) ...[
          _buildRecommendationCard(
            '⚡ Immediate Actions',
            Colors.orange,
            immediate.map((i) => i.toString()).toList(),
          ),
          const SizedBox(height: 12),
        ],
        if (longTerm.isNotEmpty) ...[
          _buildRecommendationCard(
            '🌱 Long-term Strategies',
            Colors.green,
            longTerm.map((l) => l.toString()).toList(),
          ),
          const SizedBox(height: 12),
        ],
        if (_analysis!['soilHealth'] != null) ...[
          _buildInfoCard('🌍 Soil Health', _analysis!['soilHealth'].toString()),
          const SizedBox(height: 12),
        ],
        if (_analysis!['wateringAdjustment'] != null) ...[
          _buildInfoCard(
            '💧 Watering',
            _analysis!['wateringAdjustment'].toString(),
          ),
          const SizedBox(height: 12),
        ],
        if (_analysis!['fertilizingAdvice'] != null) ...[
          _buildInfoCard(
            '🌾 Fertilizing',
            _analysis!['fertilizingAdvice'].toString(),
          ),
        ],
      ],
    );
  }

  Widget _buildRecommendationCard(
    String title,
    Color color,
    List<String> items,
  ) {
    return Card(
      color: color.withValues(alpha: 0.1),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
            const SizedBox(height: 12),
            ...items.map(
              (item) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.check_circle, size: 16, color: color),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(item, style: const TextStyle(fontSize: 13)),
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

  Widget _buildInfoCard(String title, String content) {
    return Card(
      color: Colors.blue.shade50,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: Colors.blue,
              ),
            ),
            const SizedBox(height: 8),
            Text(content, style: const TextStyle(fontSize: 13)),
          ],
        ),
      ),
    );
  }

  Color _getTrendColor(String trend) {
    switch (trend.toLowerCase()) {
      case 'improving':
        return Colors.green;
      case 'declining':
        return Colors.red;
      default:
        return Colors.blue;
    }
  }

  IconData _getTrendIcon(String trend) {
    switch (trend.toLowerCase()) {
      case 'improving':
        return Icons.trending_up;
      case 'declining':
        return Icons.trending_down;
      default:
        return Icons.trending_flat;
    }
  }
}

// AI SOIL HEALTH DIALOG
class AISoilHealthDialog extends StatefulWidget {
  final List<Map<String, dynamic>> harvests;

  const AISoilHealthDialog({super.key, required this.harvests});

  @override
  State<AISoilHealthDialog> createState() => _AISoilHealthDialogState();
}

class _AISoilHealthDialogState extends State<AISoilHealthDialog>
    with TranslationMixin {
  String _selectedPlant = '';
  String? _advice;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    final uniquePlants = widget.harvests
        .map((h) => h['plantName'] as String?)
        .where((name) => name != null && name.isNotEmpty)
        .toSet()
        .toList();

    if (uniquePlants.isNotEmpty) {
      _selectedPlant = uniquePlants.first!;
      _loadAdvice();
    }
  }

  Future<void> _loadAdvice() async {
    if (_selectedPlant.isEmpty) return;

    setState(() => _isLoading = true);

    final plantHarvests = widget.harvests
        .where((h) => h['plantName'] == _selectedPlant)
        .toList();

    final totalYield = plantHarvests.fold<double>(
      0,
      (total, h) =>
          total + (double.tryParse(h['amount']?.toString() ?? '0') ?? 0),
    );

    final qualityTrend = plantHarvests.length > 1 ? 'stable' : 'unknown';

    final advice = await HarvestAIService.getSoilHealthRecommendations(
      plantName: _selectedPlant,
      currentYield: '$totalYield kg',
      qualityTrend: qualityTrend,
    );

    setState(() {
      _advice = advice;
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final uniquePlants = widget.harvests
        .map((h) => h['plantName'] as String?)
        .where((name) => name != null && name.isNotEmpty)
        .toSet()
        .toList();

    return Container(
      height: MediaQuery.of(context).size.height * 0.9,
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Column(
        children: [
          Container(
            margin: const EdgeInsets.symmetric(vertical: 12),
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.grey[300],
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [Colors.brown[700]!, Colors.brown[900]!],
              ),
            ),
            child: Row(
              children: [
                const Icon(Icons.landscape, color: Colors.white, size: 28),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'AI Soil Health Advisor',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        'Optimize your soil health',
                        style: TextStyle(color: Colors.white70, fontSize: 12),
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
          Padding(
            padding: const EdgeInsets.all(16),
            child: DropdownButtonFormField<String>(
              initialValue: _selectedPlant.isEmpty ? null : _selectedPlant,
              decoration: const InputDecoration(
                labelText: 'Select Plant',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.eco, color: Colors.brown),
              ),
              items: uniquePlants
                  .map(
                    (plant) =>
                        DropdownMenuItem(value: plant, child: Text(plant!)),
                  )
                  .toList(),
              onChanged: (val) {
                setState(() => _selectedPlant = val ?? '');
                _loadAdvice();
              },
            ),
          ),
          Expanded(
            child: _isLoading
                ? const Center(
                    child: CircularProgressIndicator(color: Colors.brown),
                  )
                : _advice != null
                ? SingleChildScrollView(
                    padding: const EdgeInsets.all(20),
                    child: Card(
                      color: Colors.brown.shade50,
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Text(
                          _advice!,
                          style: const TextStyle(fontSize: 14, height: 1.6),
                        ),
                      ),
                    ),
                  )
                : const Center(
                    child: Text('Select a plant to see soil health advice'),
                  ),
          ),
        ],
      ),
    );
  }
}
