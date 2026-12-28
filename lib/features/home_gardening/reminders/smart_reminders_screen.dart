import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:intl/intl.dart';
import 'package:google_generative_ai/google_generative_ai.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'dart:async';
import 'dart:convert';
import '/services/translation/translation_mixin.dart';
import '/config/api_keys.dart';

/// Smart Reminders System with AI
/// AI-powered notification service for watering, fertilizing, harvesting,
/// with smart scheduling based on plant needs and weather conditions
class SmartRemindersScreen extends StatefulWidget {
  const SmartRemindersScreen({super.key});

  @override
  State<SmartRemindersScreen> createState() => _SmartRemindersScreenState();
}

class _SmartRemindersScreenState extends State<SmartRemindersScreen>
    with SingleTickerProviderStateMixin, TranslationMixin {
  late TabController _tabController;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  String? _userId; // Real-time user ID from Firebase Auth

  final FlutterLocalNotificationsPlugin _notificationsPlugin =
      FlutterLocalNotificationsPlugin();

  List<Map<String, dynamic>> _reminders = [];
  List<Map<String, dynamic>> _plants = [];
  Map<String, dynamic> _reminderStats = {};
  List<Map<String, dynamic>> _aiSuggestions = [];
  List<Map<String, dynamic>> _completionHistory = [];
  Map<String, dynamic> _weatherData = {};
  bool _loading = true;
  bool _loadingAI = false;
  bool _notificationsEnabled = true;

  // Stream subscriptions for real-time updates
  final List<StreamSubscription> _streamSubscriptions = [];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _loadCurrentUser();
    _setupAuthListener();
    _initNotifications();
    _setupRealtimeStreams();
    _loadWeatherData();
    _loadAISuggestions();
  }

  @override
  void dispose() {
    _tabController.dispose();
    for (var subscription in _streamSubscriptions) {
      subscription.cancel();
    }
    super.dispose();
  }

  Future<void> _initNotifications() async {
    const androidSettings = AndroidInitializationSettings(
      '@mipmap/ic_launcher',
    );
    const iosSettings = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );
    const initSettings = InitializationSettings(
      android: androidSettings,
      iOS: iosSettings,
    );

    await _notificationsPlugin.initialize(
      initSettings,
      onDidReceiveNotificationResponse: _onNotificationTap,
    );

    // Request permissions
    await _notificationsPlugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.requestNotificationsPermission();
  }

  void _onNotificationTap(NotificationResponse response) {
    // Handle notification tap - mark reminder as completed
    debugPrint('🔔 Notification tapped: ${response.payload}');
  }

  /// Load current user from Firebase Auth
  void _loadCurrentUser() {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      setState(() {
        _userId = user.uid;
        _loading = false;
      });
    } else {
      setState(() => _loading = false);
      debugPrint('⚠️ No authenticated user found');
    }
  }

  /// Listen for auth state changes
  void _setupAuthListener() {
    FirebaseAuth.instance.authStateChanges().listen((user) {
      if (mounted) {
        setState(() {
          _userId = user?.uid;
          if (user != null) {
            // Reload data when user logs in
            _setupRealtimeStreams();
            _loadWeatherData();
            _loadAISuggestions();
          }
        });
      }
    });
  }

  /// Load AI-powered reminder suggestions
  Future<void> _loadAISuggestions() async {
    if (_loadingAI || _userId == null) return;

    setState(() => _loadingAI = true);

    try {
      final apiKey = ApiKeys.gemini;
      final model = GenerativeModel(
        model: 'gemini-2.0-flash-exp',
        apiKey: apiKey,
        generationConfig: GenerationConfig(
          temperature: 0.7,
          topK: 40,
          topP: 0.95,
          maxOutputTokens: 2048,
        ),
      );

      // Wait for plants to load
      await Future.delayed(const Duration(milliseconds: 500));

      // Gather context for AI
      final plantNames = _plants
          .map((p) => p['name'] as String?)
          .where((n) => n != null)
          .toList();
      final existingReminders = _reminders
          .map((r) => '${r['type']}: ${r['title']}')
          .toList();
      final weatherCondition = _weatherData['condition'] ?? 'unknown';
      final temperature = _weatherData['temperature'] ?? 'unknown';

      String gardenContext = '';
      if (plantNames.isEmpty) {
        gardenContext = '''User's Garden: Empty (new gardener starting out)
Suggest beginner-friendly reminders for starting a garden:
- Prepare soil or pots
- Choose starter plants (herbs like basil, mint, or easy vegetables)
- Set up watering schedule
- Learn about sunlight needs
- Basic garden maintenance''';
      } else {
        gardenContext = '''User's Plants: ${plantNames.join(', ')}
Suggest plant-specific care reminders:
- Watering frequency for each plant type
- Fertilizing schedules
- Seasonal tasks (pruning, pest checks, harvesting)
- Weather-dependent tasks''';
      }

      // Load user language for AI response
      String languageInstruction = '';
      try {
        final prefs = await SharedPreferences.getInstance();
        final userLanguage = prefs.getString('selected_language') ?? 'en';
        const languageNames = {
          'en': 'English',
          'hi': 'Hindi (हिंदी)',
          'kn': 'Kannada (ಕನ್ನಡ)',
          'te': 'Telugu (తెలుగు)',
          'ta': 'Tamil (தமிழ்)',
        };
        final userLanguageName = languageNames[userLanguage] ?? 'English';
        if (userLanguage != 'en') {
          languageInstruction =
              '\n\nIMPORTANT: Reminder titles and reasons must be in $userLanguageName language.\n';
        }
      } catch (e) {
        debugPrint('⚠️ Failed to load language: $e');
      }

      final prompt =
          '''
You are a smart gardening assistant. Suggest 5 practical reminders.

$gardenContext

Existing Reminders: ${existingReminders.isEmpty ? 'none' : existingReminders.join(', ')}
Weather: $weatherCondition, Temperature: $temperature°C
$languageInstruction
Return ONLY a JSON array with this exact format:
[
  {
    "title": "Prepare soil for planting",
    "type": "Other",
    "frequency": "Weekly",
    "reason": "Good soil is foundation for healthy plants",
    "priority": "high",
    "plantName": "Garden setup"
  }
]

Types: Watering, Fertilizing, Harvesting, Pruning, Pest Check, Other
Frequency: Daily, Every 2 days, Every 3 days, Weekly, Monthly
Priority: high, medium, low

Return ONLY valid JSON, no explanations.''';

      final response = await model.generateContent([Content.text(prompt)]);
      final text = response.text?.trim() ?? '[]';

      debugPrint(
        '🤖 AI Suggestions response (first 200 chars): ${text.substring(0, text.length > 200 ? 200 : text.length)}',
      );

      // Parse JSON response
      final jsonMatch = RegExp(r'\[[\s\S]*\]').firstMatch(text);
      if (jsonMatch != null) {
        final jsonStr = jsonMatch.group(0)!;
        final List<dynamic> suggestions = jsonDecode(jsonStr);

        if (mounted) {
          setState(() {
            _aiSuggestions = suggestions.cast<Map<String, dynamic>>();
            _loadingAI = false;
          });
        }

        debugPrint('✅ Loaded ${_aiSuggestions.length} AI suggestions');
      } else {
        throw Exception('Invalid JSON format in AI response');
      }
    } catch (e) {
      debugPrint('❌ AI suggestions error: $e');
      if (mounted) {
        setState(() {
          _loadingAI = false;
          // Fallback suggestions based on garden state
          if (_plants.isEmpty) {
            _aiSuggestions = [
              {
                'title': 'Set up your garden space',
                'type': 'Other',
                'frequency': 'Weekly',
                'reason': 'Prepare pots or beds for planting',
                'priority': 'high',
                'plantName': 'Garden setup',
              },
              {
                'title': 'Choose starter plants',
                'type': 'Other',
                'frequency': 'Weekly',
                'reason': 'Herbs like basil and mint are beginner-friendly',
                'priority': 'high',
                'plantName': 'Planning',
              },
              {
                'title': 'Learn about sunlight needs',
                'type': 'Other',
                'frequency': 'Weekly',
                'reason': 'Understanding light requirements is crucial',
                'priority': 'medium',
                'plantName': 'Education',
              },
            ];
          } else {
            _aiSuggestions = [
              {
                'title': 'Morning watering routine',
                'type': 'Watering',
                'frequency': 'Daily',
                'reason': 'Best time for plant absorption',
                'priority': 'high',
                'plantName': 'All plants',
              },
              {
                'title': 'Check for pests and diseases',
                'type': 'Pest Check',
                'frequency': 'Weekly',
                'reason': 'Early detection prevents damage',
                'priority': 'medium',
                'plantName': 'All plants',
              },
              {
                'title': 'Fertilize growing plants',
                'type': 'Fertilizing',
                'frequency': 'Monthly',
                'reason': 'Replenish nutrients for healthy growth',
                'priority': 'medium',
                'plantName': 'All plants',
              },
            ];
          }
        });
      }
    }
  }

  /// Setup real-time Firestore listeners
  void _setupRealtimeStreams() {
    if (_userId == null) return;

    setState(() => _loading = true);

    // Cancel existing subscriptions
    for (var subscription in _streamSubscriptions) {
      subscription.cancel();
    }
    _streamSubscriptions.clear();

    // 1. Listen to user's reminders with real-time updates
    _streamSubscriptions.add(
      _firestore
          .collection('gardeners')
          .doc(_userId!)
          .collection('my_garden_reminders')
          .snapshots()
          .listen(
            (snapshot) {
              if (mounted) {
                // Sort by nextDate in memory to avoid index requirement
                final reminders = snapshot.docs
                    .map((doc) => {'id': doc.id, ...doc.data()})
                    .toList();

                reminders.sort((a, b) {
                  final aDate = a['nextDate'];
                  final bDate = b['nextDate'];

                  DateTime? aDateTime;
                  DateTime? bDateTime;

                  if (aDate is Timestamp) aDateTime = aDate.toDate();
                  if (bDate is Timestamp) bDateTime = bDate.toDate();

                  if (aDateTime == null && bDateTime == null) return 0;
                  if (aDateTime == null) return 1;
                  if (bDateTime == null) return -1;

                  return aDateTime.compareTo(bDateTime);
                });

                setState(() {
                  _reminders = reminders;
                });
                debugPrint('📋 Loaded ${_reminders.length} reminders');
              }
            },
            onError: (error) {
              debugPrint('❌ Error loading reminders: $error');
              if (mounted) {
                setState(() {
                  _reminders = [];
                });
              }
            },
          ),
    );

    // 2. Listen to user's plants from My Garden
    _streamSubscriptions.add(
      _firestore
          .collection('gardeners')
          .doc(_userId!)
          .collection('my_garden_plants')
          .orderBy('createdAt', descending: true)
          .limit(100)
          .snapshots()
          .listen(
            (snapshot) {
              if (mounted) {
                setState(() {
                  _plants = snapshot.docs
                      .map((doc) => {'id': doc.id, ...doc.data()})
                      .toList();
                  _loading = false;
                });
                debugPrint('🌱 Loaded ${_plants.length} plants');

                // Reload AI suggestions when plants change
                if (_plants.isNotEmpty && _aiSuggestions.isEmpty) {
                  _loadAISuggestions();
                }
              }
            },
            onError: (error) {
              debugPrint('❌ Error loading plants: $error');
              if (mounted) {
                setState(() {
                  _loading = false;
                  _plants = [];
                });
              }
            },
          ),
    );

    // 3. Listen to reminder statistics
    _streamSubscriptions.add(
      _firestore
          .collection('reminder_statistics')
          .doc('global_stats')
          .snapshots()
          .listen((snapshot) {
            if (snapshot.exists && mounted) {
              setState(() {
                _reminderStats = snapshot.data() ?? {};
              });
            }
          }),
    );

    // 4. Listen to user notification settings
    _streamSubscriptions.add(
      _firestore.collection('gardeners').doc(_userId!).snapshots().listen((
        snapshot,
      ) {
        if (snapshot.exists && mounted) {
          setState(() {
            _notificationsEnabled =
                snapshot.data()?['notificationsEnabled'] ?? true;
          });
        }
      }),
    );

    // 5. Listen to completion history for streaks
    _streamSubscriptions.add(
      _firestore
          .collection('gardeners')
          .doc(_userId!)
          .collection('reminder_completions')
          .orderBy('completedAt', descending: true)
          .limit(20)
          .snapshots()
          .listen((snapshot) {
            if (mounted) {
              setState(() {
                _completionHistory = snapshot.docs
                    .map((doc) => {'id': doc.id, ...doc.data()})
                    .toList();
              });
              debugPrint('✅ Loaded ${_completionHistory.length} completions');
            }
          }),
    );
  }

  /// Load weather data for smart scheduling
  Future<void> _loadWeatherData() async {
    try {
      final weatherDoc = await _firestore
          .collection('gardeners')
          .doc(_userId!)
          .collection('weather_data')
          .doc('current')
          .get();

      if (weatherDoc.exists && mounted) {
        setState(() {
          _weatherData = weatherDoc.data() ?? {};
        });
        debugPrint('🌤️ Weather data loaded: ${_weatherData['condition']}');
      } else {
        // Set default weather data if not available
        if (mounted) {
          setState(() {
            _weatherData = {
              'condition': 'Clear',
              'temperature': 25,
              'humidity': 60,
            };
          });
          debugPrint('🌤️ Using default weather data');
        }
      }
    } catch (e) {
      debugPrint('❌ Error loading weather: $e');
      // Set default weather on error
      if (mounted) {
        setState(() {
          _weatherData = {
            'condition': 'Clear',
            'temperature': 25,
            'humidity': 60,
          };
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F9F5),
      body: CustomScrollView(
        slivers: [
          _buildAppBar(),
          SliverToBoxAdapter(child: _buildNotificationToggle()),
          if (_aiSuggestions.isNotEmpty)
            SliverToBoxAdapter(child: _buildAISuggestions()),
          SliverToBoxAdapter(child: _buildQuickStats()),
          if (_completionHistory.isNotEmpty)
            SliverToBoxAdapter(child: _buildStreakBanner()),
          SliverToBoxAdapter(child: _buildTabBar()),
          _buildTabContent(),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showAddReminderDialog(),
        backgroundColor: const Color(0xFFF57C00),
        icon: const Icon(Icons.add_alert),
        label: Text(tr('New Reminder')),
      ),
    );
  }

  Widget _buildAppBar() {
    return SliverAppBar(
      expandedHeight: 140,
      floating: false,
      pinned: true,
      backgroundColor: const Color(0xFFF57C00),
      flexibleSpace: FlexibleSpaceBar(
        title: Text(
          tr('⏰ Smart Reminders'),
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
              colors: [Color(0xFFF57C00), Color(0xFFE65100)],
            ),
          ),
          child: Stack(
            children: [
              Positioned(
                right: -30,
                bottom: -30,
                child: Icon(
                  Icons.notifications_active,
                  size: 140,
                  color: Colors.white.withValues(alpha: 0.1),
                ),
              ),
              Positioned(
                left: 16,
                bottom: 50,
                child: Text(
                  tr('Never Miss a Garden Task'),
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
    );
  }

  Widget _buildNotificationToggle() {
    return Container(
      margin: const EdgeInsets.all(16),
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
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: _notificationsEnabled
                  ? const Color(0xFFF57C00).withValues(alpha: 0.2)
                  : Colors.grey.withValues(alpha: 0.2),
              shape: BoxShape.circle,
            ),
            child: Icon(
              _notificationsEnabled
                  ? Icons.notifications_active
                  : Icons.notifications_off,
              color: _notificationsEnabled
                  ? const Color(0xFFF57C00)
                  : Colors.grey,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  tr('Push Notifications'),
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  _notificationsEnabled ? tr('Enabled') : tr('Disabled'),
                  style: TextStyle(fontSize: 13, color: Colors.grey[600]),
                ),
              ],
            ),
          ),
          Switch(
            value: _notificationsEnabled,
            onChanged: _toggleNotifications,
            activeThumbColor: const Color(0xFFF57C00),
          ),
        ],
      ),
    );
  }

  Widget _buildAISuggestions() {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [Colors.deepPurple[400]!, Colors.purple[600]!],
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.purple.withValues(alpha: 0.3),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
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
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        tr('AI Smart Suggestions'),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        tr('Personalized care recommendations'),
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: _loadingAI
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.refresh, color: Colors.white),
                  onPressed: _loadingAI ? null : _loadAISuggestions,
                  tooltip: 'Refresh suggestions',
                ),
              ],
            ),
          ),
          Container(
            constraints: const BoxConstraints(maxHeight: 200),
            child: ListView.builder(
              padding: const EdgeInsets.only(bottom: 16),
              itemCount: _aiSuggestions.length,
              itemBuilder: (context, index) {
                final suggestion = _aiSuggestions[index];
                return InkWell(
                  onTap: () => _addReminderFromSuggestion(suggestion),
                  child: Container(
                    margin: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 4,
                    ),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.3),
                      ),
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: _getPriorityColor(
                              suggestion['priority'],
                            ).withValues(alpha: 0.3),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Icon(
                            _getTypeIcon(suggestion['type'] ?? 'Other'),
                            color: Colors.white,
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                suggestion['title'] ?? '',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 14,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                suggestion['reason'] ?? '',
                                style: const TextStyle(
                                  color: Colors.white70,
                                  fontSize: 11,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                        const Icon(
                          Icons.add_circle_outline,
                          color: Colors.white,
                          size: 24,
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStreakBanner() {
    // Calculate current streak
    int currentStreak = 0;
    if (_completionHistory.isNotEmpty) {
      final today = DateTime.now();
      for (var completion in _completionHistory) {
        final completedAt = completion['completedAt'];
        DateTime? date;
        if (completedAt is Timestamp) {
          date = completedAt.toDate();
        }
        if (date != null) {
          final diff = today.difference(date).inDays;
          if (diff <= currentStreak + 1) {
            currentStreak++;
          } else {
            break;
          }
        }
      }
    }

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [Colors.green[400]!, Colors.teal[600]!],
        ),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.2),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.local_fire_department,
              color: Colors.white,
              size: 28,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  tr(
                    '{count} Day Streak!',
                  ).replaceAll('{count}', currentStreak.toString()),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  tr('Keep up the great gardening!'),
                  style: const TextStyle(color: Colors.white70, fontSize: 13),
                ),
              ],
            ),
          ),
          Text('🎉', style: const TextStyle(fontSize: 32)),
        ],
      ),
    );
  }

  Widget _buildQuickStats() {
    final activeReminders = _reminders
        .where((r) => r['enabled'] ?? true)
        .length;
    final todayReminders = _reminders.where((r) {
      final nextDate = r['nextDate'];
      DateTime? dateTime;

      if (nextDate is Timestamp) {
        dateTime = nextDate.toDate();
      } else if (nextDate is String) {
        dateTime = DateTime.tryParse(nextDate);
      }

      if (dateTime == null) return false;
      final today = DateTime.now();
      return dateTime.year == today.year &&
          dateTime.month == today.month &&
          dateTime.day == today.day;
    }).length;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFFFF3E0), Color(0xFFFFE0B2)],
        ),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _buildStatColumn(
            Icons.notifications_active,
            '$activeReminders',
            tr('Active'),
          ),
          Container(width: 1, height: 40, color: Colors.orange.shade300),
          _buildStatColumn(Icons.today, '$todayReminders', tr('Today')),
          Container(width: 1, height: 40, color: Colors.orange.shade300),
          _buildStatColumn(Icons.list_alt, '${_reminders.length}', tr('Total')),
        ],
      ),
    );
  }

  Widget _buildStatColumn(IconData icon, String value, String label) {
    return Column(
      children: [
        Icon(icon, color: const Color(0xFFF57C00), size: 24),
        const SizedBox(height: 8),
        Text(
          value,
          style: const TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: Color(0xFFF57C00),
          ),
        ),
        Text(label, style: TextStyle(fontSize: 12, color: Colors.grey[700])),
      ],
    );
  }

  Widget _buildTabBar() {
    return Container(
      margin: const EdgeInsets.only(top: 16),
      color: Colors.white,
      child: TabBar(
        controller: _tabController,
        labelColor: const Color(0xFFF57C00),
        unselectedLabelColor: Colors.grey,
        indicatorColor: const Color(0xFFF57C00),
        tabs: [
          Tab(icon: const Icon(Icons.list), text: tr('All Reminders')),
          Tab(icon: const Icon(Icons.settings), text: tr('Settings')),
        ],
      ),
    );
  }

  Widget _buildTabContent() {
    if (_loading) {
      return const SliverFillRemaining(
        child: Center(
          child: CircularProgressIndicator(color: Color(0xFFF57C00)),
        ),
      );
    }

    return SliverFillRemaining(
      child: TabBarView(
        controller: _tabController,
        children: [_buildRemindersTab(), _buildSettingsTab()],
      ),
    );
  }

  // REMINDERS TAB
  Widget _buildRemindersTab() {
    if (_reminders.isEmpty) {
      return _buildEmptyState(
        tr('No Reminders Set'),
        tr(
          'Create reminders for watering, fertilizing, and other garden tasks',
        ),
        Icons.notifications_none,
      );
    }

    // Group by type
    final groups = <String, List<Map<String, dynamic>>>{};
    for (final reminder in _reminders) {
      final type = reminder['type'] ?? 'Other';
      if (!groups.containsKey(type)) {
        groups[type] = [];
      }
      groups[type]!.add(reminder);
    }

    return ListView(
      padding: const EdgeInsets.all(16),
      children: groups.entries.map((entry) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Row(
                children: [
                  Icon(
                    _getTypeIcon(entry.key),
                    size: 20,
                    color: const Color(0xFFF57C00),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    entry.key,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFFF57C00),
                    ),
                  ),
                ],
              ),
            ),
            ...entry.value.asMap().entries.map((e) {
              final globalIndex = _reminders.indexOf(e.value);
              return _buildReminderCard(e.value, globalIndex);
            }),
            const SizedBox(height: 8),
          ],
        );
      }).toList(),
    );
  }

  Widget _buildReminderCard(Map<String, dynamic> reminder, int index) {
    final title = reminder['title'] ?? 'Reminder';
    final plantName = reminder['plantName'] ?? '';
    final type = reminder['type'] ?? 'Other';
    final frequency = reminder['frequency'] ?? 'Daily';
    final enabled = reminder['enabled'] ?? true;

    // Handle both Firestore Timestamp and String dates
    DateTime? nextDate;
    final nextDateValue = reminder['nextDate'];
    if (nextDateValue is Timestamp) {
      nextDate = nextDateValue.toDate();
    } else if (nextDateValue is String) {
      nextDate = DateTime.tryParse(nextDateValue);
    }

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          gradient: enabled
              ? LinearGradient(
                  colors: [
                    _getTypeColor(type).withValues(alpha: 0.1),
                    _getTypeColor(type).withValues(alpha: 0.05),
                  ],
                )
              : null,
        ),
        child: ListTile(
          contentPadding: const EdgeInsets.all(16),
          leading: Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: enabled
                  ? _getTypeColor(type).withValues(alpha: 0.2)
                  : Colors.grey.withValues(alpha: 0.2),
              shape: BoxShape.circle,
            ),
            child: Icon(
              _getTypeIcon(type),
              color: enabled ? _getTypeColor(type) : Colors.grey,
              size: 24,
            ),
          ),
          title: Text(
            title,
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          subtitle: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (plantName.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(tr('Plant: {name}').replaceAll('{name}', plantName)),
              ],
              const SizedBox(height: 4),
              Row(
                children: [
                  Icon(Icons.repeat, size: 14, color: Colors.grey[600]),
                  const SizedBox(width: 4),
                  Text(frequency),
                  if (nextDate != null) ...[
                    const SizedBox(width: 12),
                    Icon(Icons.schedule, size: 14, color: Colors.grey[600]),
                    const SizedBox(width: 4),
                    Text(DateFormat.MMMd().format(nextDate)),
                  ],
                ],
              ),
            ],
          ),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                icon: const Icon(Icons.check_circle_outline),
                color: Colors.green,
                onPressed: () => _completeReminder(reminder),
                tooltip: tr('Mark as complete'),
              ),
              Switch(
                value: enabled,
                onChanged: (val) => _toggleReminder(index, val),
                activeThumbColor: _getTypeColor(type),
              ),
              PopupMenuButton(
                itemBuilder: (context) => [
                  PopupMenuItem(value: 'edit', child: Text(tr('Edit'))),
                  PopupMenuItem(value: 'delete', child: Text(tr('Delete'))),
                ],
                onSelected: (value) {
                  if (value == 'delete') {
                    _deleteReminder(index);
                  } else if (value == 'edit') {
                    _editReminder(reminder);
                  }
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  // SETTINGS TAB
  Widget _buildSettingsTab() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Statistics Section
        if (_reminderStats.isNotEmpty) ...[
          _buildStatisticsCard(),
          const SizedBox(height: 24),
        ],

        _buildSettingsSection(tr('Reminder Types'), [
          _buildReminderTypeCard(tr('Watering'), Icons.water_drop, Colors.blue),
          _buildReminderTypeCard(tr('Fertilizing'), Icons.grass, Colors.green),
          _buildReminderTypeCard(
            tr('Harvesting'),
            Icons.agriculture,
            Colors.purple,
          ),
          _buildReminderTypeCard(tr('Pruning'), Icons.cut, Colors.orange),
          _buildReminderTypeCard(
            tr('Pest Check'),
            Icons.bug_report,
            Colors.red,
          ),
        ]),
        const SizedBox(height: 24),
        _buildSettingsSection(tr('Notification Settings'), [
          ListTile(
            leading: const Icon(Icons.volume_up, color: Color(0xFFF57C00)),
            title: Text(tr('Sound')),
            trailing: Switch(
              value: true,
              onChanged: (val) {},
              activeThumbColor: const Color(0xFFF57C00),
            ),
          ),
          ListTile(
            leading: const Icon(Icons.vibration, color: Color(0xFFF57C00)),
            title: Text(tr('Vibration')),
            trailing: Switch(
              value: true,
              onChanged: (val) {},
              activeThumbColor: const Color(0xFFF57C00),
            ),
          ),
        ]),
      ],
    );
  }

  Widget _buildStatisticsCard() {
    final totalReminders = _reminderStats['totalReminders'] ?? 0;
    final activeReminders = _reminderStats['activeReminders'] ?? 0;
    final remindersByType = _reminderStats['remindersByType'] as Map? ?? {};

    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.bar_chart, color: Color(0xFFF57C00)),
                const SizedBox(width: 8),
                Text(
                  tr('Reminder Statistics'),
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildStatColumn(
                  Icons.notifications,
                  '$totalReminders',
                  'Total',
                ),
                _buildStatColumn(
                  Icons.check_circle,
                  '$activeReminders',
                  'Active',
                ),
              ],
            ),
            if (remindersByType.isNotEmpty) ...[
              const SizedBox(height: 16),
              const Divider(),
              const SizedBox(height: 8),
              const Text(
                'By Type:',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              ...remindersByType.entries.map(
                (entry) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          Icon(
                            _getTypeIcon(entry.key),
                            size: 16,
                            color: _getTypeColor(entry.key),
                          ),
                          const SizedBox(width: 8),
                          Text(entry.key),
                        ],
                      ),
                      Text(
                        '${entry.value}',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildSettingsSection(String title, List<Widget> children) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        Card(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(children: children),
        ),
      ],
    );
  }

  Widget _buildReminderTypeCard(String title, IconData icon, Color color) {
    return ListTile(
      leading: Icon(icon, color: color),
      title: Text(title),
      trailing: const Icon(Icons.chevron_right),
      onTap: () {
        // Show type-specific settings
      },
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
  IconData _getTypeIcon(String type) {
    switch (type) {
      case 'Watering':
        return Icons.water_drop;
      case 'Fertilizing':
        return Icons.grass;
      case 'Harvesting':
        return Icons.agriculture;
      case 'Pruning':
        return Icons.cut;
      case 'Pest Check':
        return Icons.bug_report;
      default:
        return Icons.notification_important;
    }
  }

  Color _getTypeColor(String type) {
    switch (type) {
      case 'Watering':
        return Colors.blue;
      case 'Fertilizing':
        return Colors.green;
      case 'Harvesting':
        return Colors.purple;
      case 'Pruning':
        return Colors.orange;
      case 'Pest Check':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  Color _getPriorityColor(String? priority) {
    switch (priority) {
      case 'high':
        return Colors.red;
      case 'medium':
        return Colors.orange;
      case 'low':
        return Colors.green;
      default:
        return Colors.grey;
    }
  }

  /// Add reminder from AI suggestion
  Future<void> _addReminderFromSuggestion(
    Map<String, dynamic> suggestion,
  ) async {
    final title = suggestion['title'] ?? 'Reminder';
    final type = suggestion['type'] ?? 'Other';
    final frequency = suggestion['frequency'] ?? 'Daily';
    final plantName = suggestion['plantName'] ?? 'All plants';

    // Use smart scheduling based on type and weather
    final nextDate = _calculateSmartNextDate(type, frequency);

    final reminder = {
      'title': title,
      'plantName': plantName,
      'type': type,
      'frequency': frequency,
      'time': '08:00', // Default morning time
      'nextDate': Timestamp.fromDate(nextDate),
      'enabled': true,
      'createdAt': FieldValue.serverTimestamp(),
      'userId': _userId!,
      'source': 'ai_suggestion',
      'aiReason': suggestion['reason'],
    };

    try {
      // Add to Firestore
      await _firestore
          .collection('gardeners')
          .doc(_userId!)
          .collection('my_garden_reminders')
          .add(reminder);

      // Update statistics
      await _firestore
          .collection('gardeners')
          .doc(_userId!)
          .collection('reminder_statistics')
          .doc('stats')
          .set({
            'totalReminders': FieldValue.increment(1),
            'activeReminders': FieldValue.increment(1),
            'aiSuggestionsAccepted': FieldValue.increment(1),
            'remindersByType.$type': FieldValue.increment(1),
            'lastUpdated': FieldValue.serverTimestamp(),
          }, SetOptions(merge: true));

      // Schedule notification
      await _scheduleNotification(
        title: title,
        body: tr(
          'Time to {type} for {plant}',
        ).replaceAll('{type}', type).replaceAll('{plant}', plantName),
        scheduledDate: nextDate,
      );

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(tr('✅ Added: {title}').replaceAll('{title}', title)),
          backgroundColor: Colors.green,
          action: SnackBarAction(
            label: tr('View'),
            textColor: Colors.white,
            onPressed: () => _tabController.animateTo(0),
          ),
        ),
      );

      // Remove from suggestions
      setState(() {
        _aiSuggestions.remove(suggestion);
      });
    } catch (e) {
      debugPrint('❌ Error adding reminder: $e');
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

  /// Smart scheduling based on plant type and weather
  DateTime _calculateSmartNextDate(String type, String frequency) {
    final now = DateTime.now();
    DateTime baseDate;

    // Calculate base date from frequency
    switch (frequency) {
      case 'Daily':
        baseDate = now.add(const Duration(days: 1));
        break;
      case 'Every 2 days':
        baseDate = now.add(const Duration(days: 2));
        break;
      case 'Every 3 days':
        baseDate = now.add(const Duration(days: 3));
        break;
      case 'Weekly':
        baseDate = now.add(const Duration(days: 7));
        break;
      case 'Monthly':
        baseDate = DateTime(now.year, now.month + 1, now.day);
        break;
      default:
        baseDate = now.add(const Duration(days: 1));
    }

    // Adjust based on weather if available
    if (_weatherData.isNotEmpty) {
      final condition =
          _weatherData['condition']?.toString().toLowerCase() ?? '';
      final temperature = _weatherData['temperature'] ?? 25;

      if (type == 'Watering') {
        // Water less frequently in rain
        if (condition.contains('rain')) {
          baseDate = baseDate.add(const Duration(days: 1));
        }
        // Water more frequently in heat
        if (temperature > 30) {
          baseDate = baseDate.subtract(const Duration(hours: 12));
        }
      }
    }

    // Set optimal time based on task type
    if (type == 'Watering') {
      // Early morning (6-8 AM)
      baseDate = DateTime(baseDate.year, baseDate.month, baseDate.day, 7, 0);
    } else if (type == 'Fertilizing') {
      // Morning (8-10 AM)
      baseDate = DateTime(baseDate.year, baseDate.month, baseDate.day, 9, 0);
    } else if (type == 'Pest Check') {
      // Evening (5-7 PM)
      baseDate = DateTime(baseDate.year, baseDate.month, baseDate.day, 18, 0);
    }

    return baseDate;
  }

  // ACTIONS
  void _showAddReminderDialog() {
    final titleController = TextEditingController();

    // Allow general garden reminders even without plants
    String selectedPlant = _plants.isEmpty
        ? 'General Garden'
        : (_plants.first['name'] ?? 'General Garden');
    String selectedType = 'Watering';
    String selectedFrequency = 'Daily';
    TimeOfDay selectedTime = const TimeOfDay(hour: 8, minute: 0);

    // If no plants, show helpful hint
    if (_plants.isEmpty) {
      titleController.text = 'Prepare garden for planting';
      selectedType = 'Other';
      selectedFrequency = 'Weekly';
    }

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(tr('New Reminder')),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: titleController,
                  decoration: InputDecoration(
                    labelText: tr('Reminder Title'),
                    border: const OutlineInputBorder(),
                    hintText: tr('e.g., Water tomatoes'),
                  ),
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  initialValue: selectedPlant,
                  decoration: InputDecoration(
                    labelText: tr('Plant'),
                    border: const OutlineInputBorder(),
                    hintText: tr('Select plant or general garden task'),
                  ),
                  items: _plants.isEmpty
                      ? [
                          DropdownMenuItem(
                            value: 'General Garden',
                            child: Text(tr('General Garden')),
                          ),
                        ]
                      : [
                          DropdownMenuItem(
                            value: 'General Garden',
                            child: Text(tr('General Garden')),
                          ),
                          ..._plants.map(
                            (p) => DropdownMenuItem<String>(
                              value: p['name'] as String?,
                              child: Text(p['name'] ?? ''),
                            ),
                          ),
                        ],
                  onChanged: (val) {
                    setDialogState(
                      () => selectedPlant = val ?? 'General Garden',
                    );
                  },
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  initialValue: selectedType,
                  decoration: InputDecoration(
                    labelText: tr('Type'),
                    border: const OutlineInputBorder(),
                  ),
                  items:
                      [
                            tr('Watering'),
                            tr('Fertilizing'),
                            tr('Harvesting'),
                            tr('Pruning'),
                            tr('Pest Check'),
                            tr('Other'),
                          ]
                          .map(
                            (t) => DropdownMenuItem(value: t, child: Text(t)),
                          )
                          .toList(),
                  onChanged: (val) {
                    setDialogState(() => selectedType = val ?? tr('Watering'));
                  },
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  initialValue: selectedFrequency,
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
                            tr('Monthly'),
                          ]
                          .map(
                            (f) => DropdownMenuItem(value: f, child: Text(f)),
                          )
                          .toList(),
                  onChanged: (val) {
                    setDialogState(
                      () => selectedFrequency = val ?? tr('Daily'),
                    );
                  },
                ),
                const SizedBox(height: 16),
                ListTile(
                  title: Text(tr('Time')),
                  subtitle: Text(selectedTime.format(context)),
                  trailing: const Icon(Icons.access_time),
                  onTap: () async {
                    final picked = await showTimePicker(
                      context: context,
                      initialTime: selectedTime,
                    );
                    if (picked != null) {
                      setDialogState(() => selectedTime = picked);
                    }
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
              onPressed: () => _addReminder(
                titleController.text,
                selectedPlant,
                selectedType,
                selectedFrequency,
                selectedTime,
              ),
              child: Text(tr('Add')),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _addReminder(
    String title,
    String plantName,
    String type,
    String frequency,
    TimeOfDay time,
  ) async {
    if (title.isEmpty) return;

    final nextDate = _calculateNextDate(frequency);

    final reminder = {
      'title': title,
      'plantName': plantName,
      'type': type,
      'frequency': frequency,
      'time':
          '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}',
      'nextDate': Timestamp.fromDate(nextDate),
      'enabled': true,
      'createdAt': FieldValue.serverTimestamp(),
      'userId': _userId!,
    };

    try {
      // Add reminder to Firestore
      await _firestore
          .collection('gardeners')
          .doc(_userId!)
          .collection('my_garden_reminders')
          .add(reminder);

      // Update statistics
      await _firestore
          .collection('gardeners')
          .doc(_userId!)
          .collection('reminder_statistics')
          .doc('stats')
          .set({
            'totalReminders': FieldValue.increment(1),
            'activeReminders': FieldValue.increment(1),
            'remindersByType.$type': FieldValue.increment(1),
            'lastUpdated': FieldValue.serverTimestamp(),
          }, SetOptions(merge: true));

      // Schedule local notification
      await _scheduleNotification(
        title: title,
        body: 'Time to $type for $plantName',
        scheduledDate: nextDate,
      );

      if (!mounted) return;
      Navigator.pop(context);

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Reminder created!'),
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
              'Error creating reminder: {error}',
            ).replaceAll('{error}', e.toString()),
          ),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _scheduleNotification({
    required String title,
    required String body,
    required DateTime scheduledDate,
  }) async {
    const androidDetails = AndroidNotificationDetails(
      'garden_reminders',
      'Garden Reminders',
      channelDescription: 'Notifications for garden tasks',
      importance: Importance.high,
      priority: Priority.high,
    );
    const iosDetails = DarwinNotificationDetails();
    const notificationDetails = NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
    );

    // Show immediate notification (for demo purposes)
    // In production, you'd use timezone package for proper scheduling
    await _notificationsPlugin.show(
      scheduledDate.hashCode,
      title,
      body,
      notificationDetails,
    );
  }

  DateTime _calculateNextDate(String frequency) {
    final now = DateTime.now();
    switch (frequency) {
      case 'Daily':
        return now.add(const Duration(days: 1));
      case 'Every 2 days':
        return now.add(const Duration(days: 2));
      case 'Every 3 days':
        return now.add(const Duration(days: 3));
      case 'Weekly':
        return now.add(const Duration(days: 7));
      case 'Monthly':
        return DateTime(now.year, now.month + 1, now.day);
      default:
        return now.add(const Duration(days: 1));
    }
  }

  Future<void> _toggleNotifications(bool enabled) async {
    if (_userId == null) return;

    try {
      await _firestore.collection('gardeners').doc(_userId!).set({
        'notificationsEnabled': enabled,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      setState(() => _notificationsEnabled = enabled);

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            enabled ? 'Notifications enabled' : 'Notifications disabled',
          ),
          backgroundColor: enabled ? Colors.green : Colors.orange,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            tr(
              'Error updating settings: {error}',
            ).replaceAll('{error}', e.toString()),
          ),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _toggleReminder(int index, bool enabled) async {
    final reminderId = _reminders[index]['id'];
    if (reminderId == null) return;

    try {
      await _firestore
          .collection('gardeners')
          .doc(_userId!)
          .collection('my_garden_reminders')
          .doc(reminderId)
          .update({
            'enabled': enabled,
            'updatedAt': FieldValue.serverTimestamp(),
          });

      // Update statistics
      await _firestore
          .collection('gardeners')
          .doc(_userId!)
          .collection('reminder_statistics')
          .doc('stats')
          .set({
            'activeReminders': FieldValue.increment(enabled ? 1 : -1),
            'lastUpdated': FieldValue.serverTimestamp(),
          }, SetOptions(merge: true));

      // Cancel or reschedule notification
      if (!enabled) {
        await _notificationsPlugin.cancel(
          _reminders[index]['nextDate'].hashCode,
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            tr(
              'Error updating reminder: {error}',
            ).replaceAll('{error}', e.toString()),
          ),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _completeReminder(Map<String, dynamic> reminder) async {
    if (_userId == null) return;

    final reminderId = reminder['id'];
    if (reminderId == null) return;

    try {
      // Record completion
      await _firestore
          .collection('gardeners')
          .doc(_userId!)
          .collection('reminder_completions')
          .add({
            'reminderId': reminderId,
            'userId': _userId!,
            'reminderTitle': reminder['title'],
            'reminderType': reminder['type'],
            'plantName': reminder['plantName'],
            'completedAt': FieldValue.serverTimestamp(),
          });

      // Calculate next occurrence
      final nextDate = _calculateSmartNextDate(
        reminder['type'] ?? 'Other',
        reminder['frequency'] ?? 'Daily',
      );

      // Update reminder with next date
      await _firestore
          .collection('gardeners')
          .doc(_userId!)
          .collection('my_garden_reminders')
          .doc(reminderId)
          .update({
            'nextDate': Timestamp.fromDate(nextDate),
            'lastCompleted': FieldValue.serverTimestamp(),
            'completionCount': FieldValue.increment(1),
          });

      // Update statistics
      await _firestore
          .collection('reminder_statistics')
          .doc('global_stats')
          .set({
            'totalCompletions': FieldValue.increment(1),
            'lastUpdated': FieldValue.serverTimestamp(),
          }, SetOptions(merge: true));

      // Schedule next notification
      await _scheduleNotification(
        title: reminder['title'] ?? 'Reminder',
        body: 'Time to ${reminder['type']} for ${reminder['plantName']}',
        scheduledDate: nextDate,
      );

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '✅ Completed! Next: ${DateFormat.MMMd().format(nextDate)}',
          ),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      debugPrint('❌ Error completing reminder: $e');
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

  Future<void> _editReminder(Map<String, dynamic> reminder) async {
    // Show edit dialog (similar to add dialog but pre-filled)
    final reminderId = reminder['id'];
    if (reminderId == null) return;

    final titleController = TextEditingController(text: reminder['title']);
    String selectedPlant =
        reminder['plantName'] ??
        (_plants.isNotEmpty ? _plants.first['name'] : '');
    String selectedType = reminder['type'] ?? 'Watering';
    String selectedFrequency = reminder['frequency'] ?? 'Daily';

    // Parse time from reminder
    TimeOfDay selectedTime = const TimeOfDay(hour: 8, minute: 0);
    if (reminder['time'] != null) {
      final timeParts = reminder['time'].toString().split(':');
      if (timeParts.length == 2) {
        selectedTime = TimeOfDay(
          hour: int.tryParse(timeParts[0]) ?? 8,
          minute: int.tryParse(timeParts[1]) ?? 0,
        );
      }
    }

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(tr('Edit Reminder')),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: titleController,
                  decoration: InputDecoration(
                    labelText: tr('Reminder Title'),
                    border: const OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  initialValue: selectedPlant.isEmpty ? null : selectedPlant,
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
                  initialValue: selectedType,
                  decoration: InputDecoration(
                    labelText: tr('Type'),
                    border: const OutlineInputBorder(),
                  ),
                  items:
                      [
                            tr('Watering'),
                            tr('Fertilizing'),
                            tr('Harvesting'),
                            tr('Pruning'),
                            tr('Pest Check'),
                            tr('Other'),
                          ]
                          .map(
                            (t) => DropdownMenuItem(value: t, child: Text(t)),
                          )
                          .toList(),
                  onChanged: (val) {
                    setDialogState(() => selectedType = val ?? tr('Watering'));
                  },
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  initialValue: selectedFrequency,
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
                            tr('Monthly'),
                          ]
                          .map(
                            (f) => DropdownMenuItem(value: f, child: Text(f)),
                          )
                          .toList(),
                  onChanged: (val) {
                    setDialogState(
                      () => selectedFrequency = val ?? tr('Daily'),
                    );
                  },
                ),
                const SizedBox(height: 16),
                ListTile(
                  title: Text(tr('Time')),
                  subtitle: Text(selectedTime.format(context)),
                  trailing: const Icon(Icons.access_time),
                  onTap: () async {
                    final picked = await showTimePicker(
                      context: context,
                      initialTime: selectedTime,
                    );
                    if (picked != null) {
                      setDialogState(() => selectedTime = picked);
                    }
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
              onPressed: () async {
                if (titleController.text.isEmpty) return;

                try {
                  final nextDate = _calculateSmartNextDate(
                    selectedType,
                    selectedFrequency,
                  );

                  await _firestore
                      .collection('my_garden_reminders')
                      .doc(reminderId)
                      .update({
                        'title': titleController.text,
                        'plantName': selectedPlant,
                        'type': selectedType,
                        'frequency': selectedFrequency,
                        'time':
                            '${selectedTime.hour.toString().padLeft(2, '0')}:${selectedTime.minute.toString().padLeft(2, '0')}',
                        'nextDate': Timestamp.fromDate(nextDate),
                        'updatedAt': FieldValue.serverTimestamp(),
                      });

                  if (!context.mounted) return;
                  Navigator.pop(context);

                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(tr('✅ Reminder updated!')),
                      backgroundColor: Colors.green,
                    ),
                  );
                } catch (e) {
                  if (!context.mounted) return;
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        tr(
                          'Error: {error}',
                        ).replaceAll('{error}', e.toString()),
                      ),
                      backgroundColor: Colors.red,
                    ),
                  );
                }
              },
              child: Text(tr('Save')),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _deleteReminder(int index) async {
    final reminderId = _reminders[index]['id'];
    final reminderType = _reminders[index]['type'] ?? 'Other';

    if (reminderId == null) return;

    try {
      // Delete from Firestore
      await _firestore
          .collection('gardeners')
          .doc(_userId!)
          .collection('my_garden_reminders')
          .doc(reminderId)
          .delete();

      // Update statistics
      await _firestore
          .collection('gardeners')
          .doc(_userId!)
          .collection('reminder_statistics')
          .doc('stats')
          .set({
            'totalReminders': FieldValue.increment(-1),
            'activeReminders': FieldValue.increment(
              _reminders[index]['enabled'] == true ? -1 : 0,
            ),
            'remindersByType.$reminderType': FieldValue.increment(-1),
            'lastUpdated': FieldValue.serverTimestamp(),
          }, SetOptions(merge: true));

      // Cancel notification
      await _notificationsPlugin.cancel(_reminders[index]['nextDate'].hashCode);

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(tr('Reminder deleted')),
          backgroundColor: Colors.orange,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            tr(
              'Error deleting reminder: {error}',
            ).replaceAll('{error}', e.toString()),
          ),
          backgroundColor: Colors.red,
        ),
      );
    }
  }
}
