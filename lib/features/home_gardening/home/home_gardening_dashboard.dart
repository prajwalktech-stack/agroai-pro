import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:async';
import 'dart:convert';
import 'package:google_generative_ai/google_generative_ai.dart';
import '/services/youtube_service.dart';
import 'package:youtube_player_flutter/youtube_player_flutter.dart';
import '/app/app_routes.dart';
import '/app/local_store.dart';
import '/app/gardening_root_scaffold.dart';
import '/l10n/app_localizations.dart';
import '/services/translation/translation_mixin.dart';
import '/widgets/slogan_rotator.dart';
import '/widgets/profile_button.dart';
import '../weather/gardening_weather_widget.dart';
import '/services/config.dart';
import '../watering/watering_planner_screen.dart';
import '../recipe_garden/recipe_garden_screen.dart';
import '../guides/growing_guides_screen.dart';
import '../journal/garden_journal_screen.dart';
import '../reminders/smart_reminders_screen.dart';
import '../calculators/resource_calculator_screen.dart';
import '../harvest/harvest_management_screen.dart';
import '../library/plant_library_screen.dart';
import '../beginner/beginner_wizard_screen.dart';
import '../shopping/shopping_assistant_screen.dart';
import '../offline/offline_mode_screen.dart';
import '../advanced/advanced_techniques_screen.dart';
import '../integrations/garden_integrations_screen.dart';
import '../home_gardening_features_hub.dart';
import '../chatbot/gardening_ai_chatbot_screen.dart';

class HomeGardeningDashboard extends StatefulWidget {
  const HomeGardeningDashboard({super.key});

  @override
  State<HomeGardeningDashboard> createState() => _HomeGardeningDashboardState();
}

class _HomeGardeningDashboardState extends State<HomeGardeningDashboard>
    with
        WidgetsBindingObserver,
        AutomaticKeepAliveClientMixin,
        TranslationMixin {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  // User ID for user-specific collections
  String? get _userId => _auth.currentUser?.uid;

  // User-specific collection paths
  String get _userPlantsCollection =>
      'gardeners/${_userId ?? "anonymous"}/my_garden_plants';
  String get _userRemindersCollection =>
      'gardeners/${_userId ?? "anonymous"}/my_garden_reminders';

  // State variables for Firebase data
  StreamSubscription? _plantsSubscription;
  StreamSubscription? _remindersSubscription;
  StreamSubscription? _notificationsSubscription;

  @override
  bool get wantKeepAlive => true;

  // Quick stats
  int _plantsNeedingWater = 0;
  int _remindersDue = 0;
  int _harvestsReady = 0;

  // Real-time dashboard
  int _totalPlants = 0;
  int _activeReminders = 0;
  int _pendingTasks = 0;
  int _weeklyJournalEntries = 0;

  // Notifications
  List<Map<String, dynamic>> _notifications = [];

  // Progress tracking
  final double _journalProgress = 0.0;
  final double _waterScheduleAdherence = 0.0;
  final int _plantStagesCompleted = 0;
  final int _totalPlantStages = 0;

  @override
  void initState() {
    super.initState();
    _preloadHomeGardeningTranslations();
    WidgetsBinding.instance.addObserver(this);
    _setupRealtimeListeners();
    _loadDashboardData();

    // Force reload after a short delay to ensure data is fresh
    Future.delayed(const Duration(milliseconds: 500), () {
      if (mounted) _loadDashboardData();
    });
  }

  /// Preload all translations for home gardening dashboard
  /// Three-tier system: Google Translation API → Azure Translation API → Offline Static Translations
  void _preloadHomeGardeningTranslations() {
    // Feature titles
    tr('Quick Actions');
    tr('Watering Planner');
    tr('Garden Journal');
    tr('Recipe Garden');
    tr('Growing Guides');
    tr('Smart Reminders');
    tr('Resource Calculator');
    tr('Harvest Manager');
    tr('Plant Library');
    tr('Beginner Guide');
    tr('Shopping Assistant');
    tr('Offline Mode');
    tr('Advanced Techniques');
    tr('Garden Analytics');
    tr('Profile');
    tr('View All Features');

    // Feature subtitles
    tr('Set reminders and schedules');
    tr('Track growth with photos & notes');
    tr('Grow what you cook');
    tr('Learn how to grow herbs & vegetables');
    tr('Never miss a garden task');
    tr('Soil, water & fertilizer calculator');
    tr('Track yields & storage tips');
    tr('50+ herbs & vegetables database');
    tr('Start your first garden step-by-step');
    tr('Seeds, tools & supplies marketplace');
    tr('Garden without internet access');
    tr('pH testing, hydroponics & more');
    tr('Track expenses, savings & impact');
    tr('Manage your garden settings');

    // Get Started Card
    tr('Start Your Garden');
    tr(
      'Select the herbs and vegetables you want to grow in your kitchen garden',
    );
    tr('Select Plants');

    // Dashboard texts
    tr('AgroAI Pro');
    tr('Refresh Dashboard');
    tr('AI Assistant');
    tr('Notification dismissed');
    tr('Check weather widget below');

    debugPrint('✅ Home Gardening Dashboard: All translations preloaded');
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _plantsSubscription?.cancel();
    _remindersSubscription?.cancel();
    _notificationsSubscription?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      // Refresh data when app comes to foreground
      debugPrint('🔄 App resumed, refreshing dashboard data...');
      _loadDashboardData();
    }
  }

  void _setupRealtimeListeners() {
    // Load user's plants from BOTH LocalStore AND user-specific Firebase collection
    _loadUserPlantsFromLocal();
    _setupUserPlantsListener();
    _setupUserRemindersListener();

    // Notifications listener (global - for all gardeners)
    _notificationsSubscription = _firestore
        .collection('garden_dashboard')
        .doc('notifications')
        .collection('active')
        .orderBy('timestamp', descending: true)
        .snapshots()
        .listen((snapshot) {
          if (mounted) {
            setState(() {
              _notifications = snapshot.docs.map((doc) {
                final data = doc.data();
                return {...data, 'id': doc.id};
              }).toList();
            });
          }
        });
  }

  /// Setup real-time listener for user-specific plants collection
  void _setupUserPlantsListener() {
    if (_userId == null) {
      debugPrint('⚠️ No user ID - skipping Firebase plants listener');
      return;
    }

    debugPrint('🔗 Setting up plants listener: $_userPlantsCollection');

    _plantsSubscription = _firestore
        .collection(_userPlantsCollection)
        .snapshots()
        .listen(
          (snapshot) {
            if (!mounted) return;

            final firebasePlantCount = snapshot.docs.length;
            debugPrint(
              '🔄 User plants from Firebase: $firebasePlantCount plants',
            );

            // Calculate plants needing water from Firebase data
            int plantsNeedingWater = 0;
            final now = DateTime.now();
            for (final doc in snapshot.docs) {
              final data = doc.data();
              final lastWatered = data['lastWatered'];
              if (lastWatered is Timestamp) {
                final daysSinceWatered = now
                    .difference(lastWatered.toDate())
                    .inDays;
                // Needs water if more than 2 days since last watering
                if (daysSinceWatered >= 2) {
                  plantsNeedingWater++;
                }
              } else {
                // No watering record - needs water
                plantsNeedingWater++;
              }
            }

            // ALWAYS use Firebase count (My Garden is the source of truth)
            if (mounted) {
              setState(() {
                _totalPlants = firebasePlantCount;
                _plantsNeedingWater = plantsNeedingWater;
                _pendingTasks = _plantsNeedingWater + _remindersDue;
              });
            }
          },
          onError: (error) {
            debugPrint('❌ Error in plants listener: $error');
          },
        );
  }

  /// Setup real-time listener for user-specific reminders collection
  void _setupUserRemindersListener() {
    if (_userId == null) {
      debugPrint('⚠️ No user ID - skipping Firebase reminders listener');
      return;
    }

    debugPrint('🔗 Setting up reminders listener: $_userRemindersCollection');

    _remindersSubscription = _firestore
        .collection(_userRemindersCollection)
        .snapshots()
        .listen(
          (snapshot) {
            if (!mounted) return;

            debugPrint(
              '🔄 User reminders updated: ${snapshot.docs.length} reminders',
            );

            // Update reminders count immediately
            final activeReminders = snapshot.docs
                .where((doc) => doc.data()['enabled'] == true)
                .length;

            // Calculate reminders due today
            final today = DateTime.now();
            final startOfDay = DateTime(today.year, today.month, today.day);
            final endOfDay = startOfDay.add(const Duration(days: 1));

            int remindersDue = 0;
            for (final doc in snapshot.docs) {
              final data = doc.data();
              if (data['enabled'] != true) continue;

              final nextDate = data['nextDate'];
              if (nextDate is Timestamp) {
                final date = nextDate.toDate();
                if (date.isAfter(startOfDay) && date.isBefore(endOfDay)) {
                  remindersDue++;
                }
              }
            }

            setState(() {
              _activeReminders = activeReminders;
              _remindersDue = remindersDue;
              _pendingTasks = _plantsNeedingWater + remindersDue;
            });

            debugPrint(
              '✅ Updated: $_activeReminders reminders, $_remindersDue due today',
            );
          },
          onError: (error) {
            debugPrint('❌ Error in reminders listener: $error');
          },
        );
  }

  /// Load user's selected crops from LocalStore (gardeningPlants - just a preference/wishlist)
  /// NOTE: This does NOT set _totalPlants - the actual garden plant count comes from Firebase
  Future<void> _loadUserPlantsFromLocal() async {
    try {
      final profile = await LocalStore.loadProfile();
      final selectedCrops =
          (profile?['gardeningPlants'] as List?)
              ?.whereType<String>()
              .toList() ??
          [];

      debugPrint(
        '🌱 LocalStore: ${selectedCrops.length} selected crops (preference only)',
      );
      // Note: _totalPlants is set from Firebase in _setupUserPlantsListener and _loadDashboardData
      // LocalStore 'gardeningPlants' is just the user's crop preference/wishlist, not actual My Garden plants
    } catch (e) {
      debugPrint('❌ Error loading crops from LocalStore: $e');
    }
  }

  Future<void> _loadDashboardData() async {
    // Load data from user-specific Firebase collections (My Garden is source of truth)
    debugPrint('📊 Loading dashboard data for user: $_userId');
    try {
      // 1. Get plant count from Firebase (My Garden - source of truth)
      int totalPlants = 0;
      int plantsNeedingWater = 0;

      if (_userId != null) {
        try {
          final firebasePlantsSnapshot = await _firestore
              .collection(_userPlantsCollection)
              .get(const GetOptions(source: Source.serverAndCache));

          // ALWAYS use Firebase count (even if 0) - My Garden is the source of truth
          totalPlants = firebasePlantsSnapshot.docs.length;
          debugPrint('📊 Firebase: $totalPlants plants in My Garden');

          // Calculate plants needing water from Firebase data
          if (firebasePlantsSnapshot.docs.isNotEmpty) {
            final now = DateTime.now();
            for (final doc in firebasePlantsSnapshot.docs) {
              final data = doc.data();
              final lastWatered = data['lastWatered'];
              if (lastWatered is Timestamp) {
                final daysSinceWatered = now
                    .difference(lastWatered.toDate())
                    .inDays;
                if (daysSinceWatered >= 2) {
                  plantsNeedingWater++;
                }
              } else {
                plantsNeedingWater++;
              }
            }
          }
        } catch (e) {
          debugPrint('⚠️ Could not fetch Firebase plants: $e');
        }
      }

      // 3. Get reminders from user-specific Firebase collection
      int activeReminders = 0;
      int remindersDue = 0;
      if (_userId != null) {
        try {
          final remindersSnapshot = await _firestore
              .collection(_userRemindersCollection)
              .get(const GetOptions(source: Source.serverAndCache));

          activeReminders = remindersSnapshot.docs
              .where((doc) => doc.data()['enabled'] == true)
              .length;

          // Calculate reminders due today
          final today = DateTime.now();
          final startOfDay = DateTime(today.year, today.month, today.day);
          final endOfDay = startOfDay.add(const Duration(days: 1));

          for (final doc in remindersSnapshot.docs) {
            final data = doc.data();
            if (data['enabled'] != true) continue;

            final nextDate = data['nextDate'];
            if (nextDate is Timestamp) {
              final date = nextDate.toDate();
              if (date.isAfter(startOfDay) && date.isBefore(endOfDay)) {
                remindersDue++;
              }
            }
          }
          debugPrint(
            '📊 Firebase: $activeReminders reminders, $remindersDue due today',
          );
        } catch (e) {
          debugPrint('⚠️ Could not fetch Firebase reminders: $e');
        }
      }

      // 4. Get journal entries count (last 7 days) - user-specific if possible
      int weeklyJournalEntries = 0;
      try {
        final sevenDaysAgo = DateTime.now().subtract(const Duration(days: 7));
        final journalSnapshot = await _firestore
            .collection('garden_journal_entries')
            .where('userId', isEqualTo: _userId)
            .where('timestamp', isGreaterThan: Timestamp.fromDate(sevenDaysAgo))
            .get(const GetOptions(source: Source.serverAndCache));
        weeklyJournalEntries = journalSnapshot.docs.length;
        debugPrint(
          '📊 Found $weeklyJournalEntries journal entries in last 7 days',
        );
      } catch (e) {
        debugPrint('⚠️ Could not fetch journal entries: $e');
      }

      if (mounted) {
        setState(() {
          _totalPlants = totalPlants;
          _activeReminders = activeReminders;
          _plantsNeedingWater = plantsNeedingWater;
          _remindersDue = remindersDue;
          _weeklyJournalEntries = weeklyJournalEntries;
          _pendingTasks = plantsNeedingWater + remindersDue;
          _harvestsReady = 0; // Can be calculated from plant growth stages
        });

        debugPrint('📊 Dashboard stats loaded:');
        debugPrint('  Total plants: $totalPlants');
        debugPrint('  Active reminders: $activeReminders');
        debugPrint('  Plants needing water: $plantsNeedingWater');
        debugPrint('  Reminders due: $remindersDue');
        debugPrint('  Weekly journal entries: $weeklyJournalEntries');
      }
    } catch (e) {
      debugPrint('❌ Error loading dashboard data: $e');
      // Keep existing values instead of resetting to zero
      debugPrint('⚠️ Keeping cached values - Current plants: $_totalPlants');
    }
  }

  Future<void> _dismissNotification(String notificationId) async {
    try {
      await _firestore
          .collection('garden_dashboard')
          .doc('notifications')
          .collection('active')
          .doc(notificationId)
          .delete();

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(tr('Notification dismissed')),
          duration: const Duration(seconds: 2),
        ),
      );
    } catch (e) {
      debugPrint('Error dismissing notification: $e');
    }
  }

  void _handleNotificationAction(String action) {
    switch (action) {
      case 'watering':
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const WateringPlannerScreen()),
        );
        break;
      case 'weather':
        // Weather widget is already on dashboard, scroll to it
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(tr('Check weather widget below'))),
        );
        break;
      case 'harvest':
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const HarvestManagementScreen()),
        );
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context); // Required for AutomaticKeepAliveClientMixin
    return Scaffold(
      key: _scaffoldKey,
      appBar: AppBar(
        centerTitle: false,
        leading: IconButton(
          icon: const Icon(Icons.menu),
          onPressed: () => gardeningScaffoldKey.currentState?.openDrawer(),
        ),
        title: Text(tr('AgroAI Pro')),
        actions: [
          // Refresh button
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: tr('Refresh Dashboard'),
            onPressed: () async {
              final messenger = ScaffoldMessenger.of(context);
              debugPrint('🔄 Manual refresh triggered by user');
              await _loadDashboardData();
              if (!mounted) return;
              messenger.showSnackBar(
                SnackBar(
                  content: Text(
                    tr(
                      '✅ Dashboard refreshed: {count} plants',
                    ).replaceAll('{count}', '$_totalPlants'),
                  ),
                  duration: const Duration(seconds: 2),
                  backgroundColor: Colors.green,
                ),
              );
            },
          ),
          // Notification badge
          if (_notifications.isNotEmpty)
            Stack(
              children: [
                IconButton(
                  icon: const Icon(Icons.notifications_outlined),
                  onPressed: () {
                    // Scroll to notifications section
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(tr('Check alerts below')),
                        duration: const Duration(seconds: 2),
                      ),
                    );
                  },
                ),
                Positioned(
                  right: 8,
                  top: 8,
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: const BoxDecoration(
                      color: Colors.red,
                      shape: BoxShape.circle,
                    ),
                    child: Text(
                      '${_notifications.length}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ProfileButton(
            onPressed: () =>
                Navigator.of(context).pushNamed(AppRoutes.gardeningProfile),
            showName: false,
          ),
        ],
      ),
      floatingActionButton: Container(
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFF2E7D32), Color(0xFF00BCD4)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF2E7D32).withValues(alpha: 0.3),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: FloatingActionButton.extended(
          onPressed: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => const GardeningAiChatbotScreen(),
              ),
            );
          },
          backgroundColor: Colors.transparent,
          elevation: 0,
          icon: const Icon(Icons.chat_bubble_outline, color: Colors.white),
          label: Text(
            tr('AI Assistant'),
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          await _loadDashboardData();
          if (mounted) {
            setState(() {});
          }
        },
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            const SliverToBoxAdapter(child: _HeroSection()),
            const SliverToBoxAdapter(child: SizedBox(height: 12)),

            // Notifications Banner
            if (_notifications.isNotEmpty)
              SliverToBoxAdapter(
                child: _NotificationsBanner(
                  notifications: _notifications,
                  onDismiss: _dismissNotification,
                  onAction: _handleNotificationAction,
                  tr: tr,
                ),
              ),

            const SliverToBoxAdapter(child: _SelectedPlantsStrip()),
            const SliverToBoxAdapter(child: SizedBox(height: 16)),

            // Quick Stats Card
            SliverToBoxAdapter(
              child: _QuickStatsCard(
                plantsNeedingWater: _plantsNeedingWater,
                remindersDue: _remindersDue,
                harvestsReady: _harvestsReady,
                tr: tr,
              ),
            ),
            const SliverToBoxAdapter(child: SizedBox(height: 16)),

            // Firebase Real-time Dashboard
            SliverToBoxAdapter(
              child: _RealtimeDashboard(
                totalPlants: _totalPlants,
                activeReminders: _activeReminders,
                pendingTasks: _pendingTasks,
                weeklyJournalEntries: _weeklyJournalEntries,
                tr: tr,
              ),
            ),
            const SliverToBoxAdapter(child: SizedBox(height: 16)),

            // Progress Tracking Widget
            SliverToBoxAdapter(
              child: _ProgressTrackingWidget(
                journalProgress: _journalProgress,
                waterScheduleAdherence: _waterScheduleAdherence,
                plantStagesCompleted: _plantStagesCompleted,
                totalPlantStages: _totalPlantStages,
                tr: tr,
              ),
            ),
            const SliverToBoxAdapter(child: SizedBox(height: 16)),

            const SliverToBoxAdapter(child: GardeningWeatherWidget()),
            const SliverToBoxAdapter(child: SizedBox(height: 16)),

            // Gardening Videos Section
            const SliverToBoxAdapter(child: _GardeningVideosSection()),
            const SliverToBoxAdapter(child: SizedBox(height: 16)),

            // Personalized Recommendations
            const SliverToBoxAdapter(child: _PersonalizedRecommendations()),
            const SliverToBoxAdapter(child: SizedBox(height: 16)),

            // Seasonal Tips Card
            const SliverToBoxAdapter(child: _SeasonalTipsCard()),
            const SliverToBoxAdapter(child: SizedBox(height: 16)),

            const SliverToBoxAdapter(child: _FeatureCardsSection()),
            const SliverToBoxAdapter(child: SizedBox(height: 24)),
          ],
        ),
      ),
    );
  }
}

// Hero section with welcome message and rotating slogans
class _HeroSection extends StatefulWidget {
  const _HeroSection();

  @override
  State<_HeroSection> createState() => _HeroSectionState();
}

class _HeroSectionState extends State<_HeroSection> with TranslationMixin {
  // Fallback translations for gardening slogans
  static const Map<String, List<String>> _fallbackGardeningSlogans = {
    'en': [
      '🌱 Grow your own food, grow your health',
      '🌻 Every garden begins with a single seed',
      '🥕 Fresh from garden to table',
      '🌿 Cultivate nature, harvest happiness',
      '🍅 Plant today, feast tomorrow',
    ],
    'hi': [
      '🌱 अपना भोजन उगाएं, अपना स्वास्थ्य बढ़ाएं',
      '🌻 हर बगीचा एक बीज से शुरू होता है',
      '🥕 बगीचे से सीधे मेज तक ताजा',
      '🌿 प्रकृति को संवारें, खुशी को उगाएं',
      '🍅 आज पौधा लगाएं, कल दावत करें',
    ],
    'kn': [
      '🌱 ನಿಮ್ಮ ಸ್ವಂತ ಆಹಾರವನ್ನು ಬೆಳೆಸಿ, ನಿಮ್ಮ ಆರೋಗ್ಯವನ್ನು ಬೆಳೆಸಿ',
      '🌻 ಪ್ರತಿ ತೋಟವು ಒಂದು ಬೀಜದಿಂದ ಪ್ರಾರಂಭವಾಗುತ್ತದೆ',
      '🥕 ತೋಟದಿಂದ ಮೇಜಿಗೆ ತಾಜಾ',
      '🌿 ಪ್ರಕೃತಿಯನ್ನು ಬೆಳೆಸಿ, ಸಂತೋಷವನ್ನು ಕೊಯ್ಲು ಮಾಡಿ',
      '🍅 ಇಂದು ನೆಡಿ, ನಾಳೆ ಔತಣ ಮಾಡಿ',
    ],
    'te': [
      '🌱 మీ స్వంత ఆహారాన్ని పెంచండి, మీ ఆరోగ్యాన్ని పెంచండి',
      '🌻 ప్రతి తోట ఒక్క విత్తనంతో ప్రారంభమవుతుంది',
      '🥕 తోట నుండి టేబుల్ వరకు తాజా',
      '🌿 ప్రకృతిని పెంచండి, ఆనందాన్ని కోయండి',
      '🍅 ఈరోజు నాటండి, రేపు విందు చేయండి',
    ],
    'ta': [
      '🌱 உங்கள் சொந்த உணவை வளர்க்கவும், உங்கள் ஆரோக்கியத்தை வளர்க்கவும்',
      '🌻 ஒவ்வொரு தோட்டமும் ஒரு விதையுடன் தொடங்குகிறது',
      '🥕 தோட்டத்திலிருந்து மேசை வரை புதியது',
      '🌿 இயற்கையை வளர்க்கவும், மகிழ்ச்சியை அறுவடை செய்யவும்',
      '🍅 இன்று நடவும், நாளை விருந்து',
    ],
  };

  static const Map<String, List<String>> _fallbackRoleLines = {
    'en': [
      '🏡 Transform your space into a green paradise',
      '💚 Join the home gardening revolution',
      '🌺 Create your own botanical sanctuary',
      '🌼 Where passion meets gardening',
      '🪴 Your journey to sustainable living starts here',
    ],
    'hi': [
      '🏡 अपने स्थान को हरे-भरे स्वर्ग में बदलें',
      '💚 घरेलू बागवानी क्रांति में शामिल हों',
      '🌺 अपना खुद का वानस्पतिक अभयारण्य बनाएं',
      '🌼 जहां जुनून बागवानी से मिलता है',
      '🪴 स्थायी जीवन की आपकी यात्रा यहां से शुरू होती है',
    ],
    'kn': [
      '🏡 ನಿಮ್ಮ ಜಾಗವನ್ನು ಹಸಿರು ಸ್ವರ್ಗವಾಗಿ ಪರಿವರ್ತಿಸಿ',
      '💚 ಗೃಹ ತೋಟಗಾರಿಕೆ ಕ್ರಾಂತಿಗೆ ಸೇರಿ',
      '🌺 ನಿಮ್ಮ ಸ್ವಂತ ಸಸ್ಯಶಾಸ್ತ್ರೀಯ ಅಭಯಾರಣ್ಯವನ್ನು ರಚಿಸಿ',
      '🌼 ಉತ್ಸಾಹ ತೋಟಗಾರಿಕೆಯನ್ನು ಭೇಟಿಯಾಗುವ ಸ್ಥಳ',
      '🪴 ಸುಸ್ಥಿರ ಜೀವನಕ್ಕೆ ನಿಮ್ಮ ಪ್ರಯಾಣ ಇಲ್ಲಿ ಪ್ರಾರಂಭವಾಗುತ್ತದೆ',
    ],
    'te': [
      '🏡 మీ స్థలాన్ని ఆకుపచ్చ స్వర్గంగా మార్చండి',
      '💚 గృహ తోటపని విప్లవంలో చేరండి',
      '🌺 మీ స్వంత వృక్షశాస్త్ర అభయారణ్యాన్ని సృష్టించండి',
      '🌼 అభిరుచి తోటపనిని కలిసే చోటు',
      '🪴 స్థిరమైన జీవనానికి మీ ప్రయాణం ఇక్కడ ప్రారంభమవుతుంది',
    ],
    'ta': [
      '🏡 உங்கள் இடத்தை பசுமையான சொர்க்கமாக மாற்றுங்கள்',
      '💚 வீட்டுத் தோட்டக் கலை புரட்சியில் சேருங்கள்',
      '🌺 உங்கள் சொந்த தாவரவியல் சரணாலயத்தை உருவாக்குங்கள்',
      '🌼 பேரார்வம் தோட்டக்கலையை சந்திக்கும் இடம்',
      '🪴 நிலையான வாழ்க்கைக்கான உங்கள் பயணம் இங்கே தொடங்குகிறது',
    ],
  };

  String _getSelectedLanguage() {
    // Get language from LocaleController or default to 'en'
    try {
      final locale = Localizations.maybeLocaleOf(context);
      return locale?.languageCode ?? 'en';
    } catch (_) {
      return 'en';
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final l10n = AppLocalizations.of(context);

    // Try to get slogans from l10n, fallback to hardcoded translations
    List<String> gardeningSlogans;
    List<String> roleLines;

    try {
      gardeningSlogans = [
        '${l10n.sloganGardeningEmoji1} ${l10n.sloganGardening1}',
        '${l10n.sloganGardeningEmoji2} ${l10n.sloganGardening2}',
        '${l10n.sloganGardeningEmoji3} ${l10n.sloganGardening3}',
        '${l10n.sloganGardeningEmoji4} ${l10n.sloganGardening4}',
        '${l10n.sloganGardeningEmoji5} ${l10n.sloganGardening5}',
      ];

      roleLines = [
        '${l10n.roleGardeningEmoji1} ${l10n.roleGardeningLine1}',
        '${l10n.roleGardeningEmoji2} ${l10n.roleGardeningLine2}',
        '${l10n.roleGardeningEmoji3} ${l10n.roleGardeningLine3}',
        '${l10n.roleGardeningEmoji4} ${l10n.roleGardeningLine4}',
        '${l10n.roleGardeningEmoji5} ${l10n.roleGardeningLine5}',
      ];
    } catch (_) {
      // If l10n fails, use fallback translations
      final lang = _getSelectedLanguage();
      gardeningSlogans =
          _fallbackGardeningSlogans[lang] ?? _fallbackGardeningSlogans['en']!;
      roleLines = _fallbackRoleLines[lang] ?? _fallbackRoleLines['en']!;
    }

    final allSlogans = [...gardeningSlogans, ...roleLines];

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [cs.primary.withValues(alpha: 0.06), Colors.transparent],
        ),
      ),
      padding: const EdgeInsets.fromLTRB(16, 24, 16, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // Green "Welcome to AgroAI Pro" pill at top
          Center(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: cs.primaryContainer.withValues(alpha: 0.4),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                l10n.genericWelcomeApp,
                style: Theme.of(
                  context,
                ).textTheme.labelMedium?.copyWith(color: cs.onPrimaryContainer),
              ),
            ),
          ),
          const SizedBox(height: 16),
          // Big bold heading
          Text(
            l10n.homeGardeningWelcome,
            textAlign: TextAlign.center,
            style: Theme.of(
              context,
            ).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 12),
          // Rotating slogans
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: SizedBox(
              width: double.infinity,
              child: SloganRotator(
                slogans: allSlogans,
                style: Theme.of(
                  context,
                ).textTheme.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// Notifications Banner - Show urgent alerts
class _NotificationsBanner extends StatelessWidget {
  final List<Map<String, dynamic>> notifications;
  final Function(String) onDismiss;
  final Function(String) onAction;
  final String Function(String) tr;

  const _NotificationsBanner({
    required this.notifications,
    required this.onDismiss,
    required this.onAction,
    required this.tr,
  });

  IconData _getIcon(String iconName) {
    switch (iconName) {
      case 'water_drop':
        return Icons.water_drop;
      case 'cloud':
        return Icons.cloud;
      case 'agriculture':
        return Icons.agriculture;
      default:
        return Icons.notifications;
    }
  }

  Color _getColor(String colorName) {
    switch (colorName) {
      case 'blue':
        return Colors.blue;
      case 'orange':
        return Colors.orange;
      case 'green':
        return Colors.green;
      case 'red':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      child: Column(
        children: notifications.map((notification) {
          final color = _getColor(notification['color'] ?? 'grey');
          return Container(
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: color.withValues(alpha: 0.3)),
            ),
            child: Row(
              children: [
                CircleAvatar(
                  backgroundColor: color.withValues(alpha: 0.2),
                  child: Icon(
                    _getIcon(notification['icon'] ?? ''),
                    color: color,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        notification['title'] ?? '',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        notification['description'] ?? '',
                        style: TextStyle(fontSize: 12, color: Colors.grey[700]),
                      ),
                    ],
                  ),
                ),
                TextButton(
                  onPressed: () => onAction(notification['action'] ?? ''),
                  child: Text(tr('View'), style: const TextStyle(fontSize: 12)),
                ),
                if (notification['dismissible'] == true)
                  IconButton(
                    icon: const Icon(Icons.close, size: 18),
                    onPressed: () => onDismiss(notification['id'] ?? ''),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                  ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }
}

// Quick Stats Card
class _QuickStatsCard extends StatelessWidget {
  final int plantsNeedingWater;
  final int remindersDue;
  final int harvestsReady;
  final String Function(String) tr;

  const _QuickStatsCard({
    required this.plantsNeedingWater,
    required this.remindersDue,
    required this.harvestsReady,
    required this.tr,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Card(
        elevation: 3,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.speed, color: Color(0xFF2E7D32), size: 24),
                  const SizedBox(width: 8),
                  Text(
                    tr('Quick Stats'),
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const Spacer(),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.green[100],
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.update, size: 12, color: Colors.green[700]),
                        const SizedBox(width: 4),
                        Text(
                          tr('Live'),
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: Colors.green[700],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: _buildStatItem(
                      context,
                      icon: Icons.water_drop_outlined,
                      count: plantsNeedingWater,
                      label: tr('Need Water'),
                      color: Colors.blue,
                    ),
                  ),
                  Expanded(
                    child: _buildStatItem(
                      context,
                      icon: Icons.notifications_active_outlined,
                      count: remindersDue,
                      label: tr('Reminders'),
                      color: Colors.orange,
                    ),
                  ),
                  Expanded(
                    child: _buildStatItem(
                      context,
                      icon: Icons.agriculture_outlined,
                      count: harvestsReady,
                      label: tr('Ready'),
                      color: Colors.green,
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

  Widget _buildStatItem(
    BuildContext context, {
    required IconData icon,
    required int count,
    required String label,
    required Color color,
  }) {
    return Column(
      children: [
        CircleAvatar(
          radius: 24,
          backgroundColor: color.withValues(alpha: 0.1),
          child: Icon(icon, color: color, size: 24),
        ),
        const SizedBox(height: 8),
        Text(
          '$count',
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
        Text(
          label,
          style: Theme.of(context).textTheme.bodySmall,
          textAlign: TextAlign.center,
        ),
      ],
    );
  }
}

// Real-time Dashboard
class _RealtimeDashboard extends StatelessWidget {
  final int totalPlants;
  final int activeReminders;
  final int pendingTasks;
  final int weeklyJournalEntries;
  final String Function(String) tr;

  const _RealtimeDashboard({
    required this.totalPlants,
    required this.activeReminders,
    required this.pendingTasks,
    required this.weeklyJournalEntries,
    required this.tr,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Card(
        elevation: 3,
        color: const Color(0xFF2E7D32).withValues(alpha: 0.05),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.dashboard_outlined,
                    color: Color(0xFF2E7D32),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    tr('Your Garden Dashboard'),
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: _buildDashboardItem(
                      context,
                      icon: Icons.eco,
                      value: totalPlants,
                      label: tr('Total Plants'),
                      color: Colors.green,
                    ),
                  ),
                  Expanded(
                    child: _buildDashboardItem(
                      context,
                      icon: Icons.notifications_active,
                      value: activeReminders,
                      label: tr('Active Reminders'),
                      color: Colors.orange,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: _buildDashboardItem(
                      context,
                      icon: Icons.task_alt,
                      value: pendingTasks,
                      label: tr('Pending Tasks'),
                      color: Colors.purple,
                    ),
                  ),
                  Expanded(
                    child: _buildDashboardItem(
                      context,
                      icon: Icons.auto_stories,
                      value: weeklyJournalEntries,
                      label: tr('Journal Entries'),
                      color: Colors.teal,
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

  Widget _buildDashboardItem(
    BuildContext context, {
    required IconData icon,
    required int value,
    required String label,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey[200]!),
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 28),
          const SizedBox(height: 8),
          Text(
            '$value',
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          Text(
            label,
            style: Theme.of(context).textTheme.bodySmall,
            textAlign: TextAlign.center,
            maxLines: 2,
          ),
        ],
      ),
    );
  }
}

// Progress Tracking Widget
class _ProgressTrackingWidget extends StatelessWidget {
  final double journalProgress;
  final double waterScheduleAdherence;
  final int plantStagesCompleted;
  final int totalPlantStages;
  final String Function(String) tr;

  const _ProgressTrackingWidget({
    required this.journalProgress,
    required this.waterScheduleAdherence,
    required this.plantStagesCompleted,
    required this.totalPlantStages,
    required this.tr,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Card(
        elevation: 3,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.trending_up, color: Colors.blue),
                  const SizedBox(width: 8),
                  Text(
                    tr('Your Progress'),
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              _buildProgressBar(
                context,
                label: tr('Garden Journal'),
                progress: journalProgress,
                color: Colors.teal,
                subtitle: tr(
                  '{percent}% Complete',
                ).replaceAll('{percent}', '${(journalProgress * 100).toInt()}'),
              ),
              const SizedBox(height: 12),
              _buildProgressBar(
                context,
                label: tr('Water Schedule'),
                progress: waterScheduleAdherence,
                color: Colors.blue,
                subtitle: tr('{percent}% Adherence').replaceAll(
                  '{percent}',
                  '${(waterScheduleAdherence * 100).toInt()}',
                ),
              ),
              const SizedBox(height: 12),
              _buildProgressBar(
                context,
                label: tr('Plant Growth Stages'),
                progress: totalPlantStages > 0
                    ? plantStagesCompleted / totalPlantStages
                    : 0,
                color: Colors.green,
                subtitle: tr('{completed} of {total} stages')
                    .replaceAll('{completed}', '$plantStagesCompleted')
                    .replaceAll('{total}', '$totalPlantStages'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildProgressBar(
    BuildContext context, {
    required String label,
    required double progress,
    required Color color,
    required String subtitle,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              label,
              style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
            ),
            Text(
              subtitle,
              style: TextStyle(fontSize: 12, color: Colors.grey[600]),
            ),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: LinearProgressIndicator(
            value: progress,
            minHeight: 8,
            backgroundColor: Colors.grey[200],
            valueColor: AlwaysStoppedAnimation<Color>(color),
          ),
        ),
      ],
    );
  }
}

// Personalized Recommendations with Gemini AI
class _PersonalizedRecommendations extends StatefulWidget {
  const _PersonalizedRecommendations();

  @override
  State<_PersonalizedRecommendations> createState() =>
      _PersonalizedRecommendationsState();
}

class _PersonalizedRecommendationsState
    extends State<_PersonalizedRecommendations> {
  List<Map<String, dynamic>> _recommendations = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _generateRecommendations();
  }

  Future<void> _generateRecommendations() async {
    if (!AppConfig.hasGenAiKey) {
      setState(() {
        _loading = false;
        _error = 'Gemini API key not configured';
      });
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      // Get user's plants from Firebase
      final firestore = FirebaseFirestore.instance;
      final plantsSnapshot = await firestore
          .collection('my_garden_plants')
          .limit(10)
          .get();

      final plantNames = plantsSnapshot.docs
          .map((doc) => doc.data()['name'] as String?)
          .where((name) => name != null)
          .toList();

      // Get current month for seasonal context
      final now = DateTime.now();
      final month = now.month;
      String season = 'Fall';
      if (month >= 3 && month <= 5) {
        season = 'Spring';
      } else if (month >= 6 && month <= 8) {
        season = 'Summer';
      } else if (month >= 12 || month <= 2) {
        season = 'Winter';
      }

      final model = GenerativeModel(
        model: 'gemini-2.0-flash-exp',
        apiKey: AppConfig.genAiApiKey,
      );

      // Load user's language preference
      final prefs = await SharedPreferences.getInstance();
      final userLanguage = prefs.getString('selected_language') ?? 'en';
      final languageNames = {
        'en': 'English',
        'hi': 'Hindi',
        'kn': 'Kannada',
        'te': 'Telugu',
        'ta': 'Tamil',
      };
      final userLanguageName = languageNames[userLanguage] ?? 'English';
      final languageInstruction = userLanguage != 'en'
          ? '\n\nIMPORTANT: Provide all recommendation texts in $userLanguageName language. Keep JSON keys in English.\n'
          : '';

      final prompt =
          '''
You are a professional gardening assistant. Generate 3 personalized gardening recommendations based on the user's garden.$languageInstruction

User's Plants: ${plantNames.isNotEmpty ? plantNames.join(', ') : 'No plants yet'}
Current Season: $season
Current Month: ${now.month}

Generate exactly 3 short, actionable recommendations (max 60 characters each) in this JSON format:
[
  {"icon": "water_drop", "text": "recommendation 1", "color": "blue"},
  {"icon": "wb_sunny", "text": "recommendation 2", "color": "orange"},
  {"icon": "eco", "text": "recommendation 3", "color": "green"}
]

Icon options: water_drop, wb_sunny, eco, pest_control, agriculture, fertilizer
Color options: blue, orange, green, purple, amber, red

Focus on: watering schedules, seasonal planting, pest prevention, fertilizing, harvesting tips, weather-appropriate care.
Keep recommendations specific, timely, and practical.''';

      final content = [Content.text(prompt)];
      final response = await model.generateContent(content);

      if (response.text != null) {
        // Extract JSON from response
        String jsonText = response.text!.trim();

        // Remove markdown code blocks if present
        if (jsonText.contains('```json')) {
          jsonText = jsonText
              .replaceAll('```json', '')
              .replaceAll('```', '')
              .trim();
        }

        // Parse JSON
        final List<dynamic> recommendations = (jsonDecode(jsonText) as List)
            .cast<Map<String, dynamic>>();

        if (mounted) {
          setState(() {
            _recommendations = recommendations
                .map((r) => Map<String, dynamic>.from(r))
                .toList();
            _loading = false;
          });
        }

        debugPrint('✅ Generated ${_recommendations.length} AI recommendations');
      }
    } catch (e) {
      debugPrint('❌ Error generating recommendations: $e');
      if (mounted) {
        setState(() {
          _loading = false;
          _error = 'Failed to generate recommendations';
          // Fallback recommendations
          _recommendations = [
            {
              'icon': 'water_drop',
              'text': 'Water plants in morning to reduce evaporation',
              'color': 'blue',
            },
            {
              'icon': 'wb_sunny',
              'text': 'Check soil moisture before watering',
              'color': 'orange',
            },
            {
              'icon': 'eco',
              'text': 'Add compost to improve soil health',
              'color': 'green',
            },
          ];
        });
      }
    }
  }

  IconData _getIcon(String iconName) {
    switch (iconName) {
      case 'water_drop':
        return Icons.water_drop;
      case 'wb_sunny':
        return Icons.wb_sunny;
      case 'eco':
        return Icons.eco;
      case 'pest_control':
        return Icons.pest_control;
      case 'agriculture':
        return Icons.agriculture;
      case 'fertilizer':
        return Icons.grass;
      default:
        return Icons.lightbulb_outline;
    }
  }

  Color _getColor(String colorName) {
    switch (colorName) {
      case 'blue':
        return Colors.blue;
      case 'orange':
        return Colors.orange;
      case 'green':
        return Colors.green;
      case 'purple':
        return Colors.purple;
      case 'amber':
        return Colors.amber;
      case 'red':
        return Colors.red;
      default:
        return Colors.blue;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Card(
        elevation: 3,
        color: Colors.blue[50],
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.auto_awesome, color: Colors.blue),
                  const SizedBox(width: 8),
                  Text(
                    'AI Recommendations',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const Spacer(),
                  if (_loading)
                    const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  else
                    IconButton(
                      icon: const Icon(Icons.refresh, size: 20),
                      onPressed: _generateRecommendations,
                      tooltip: 'Refresh recommendations',
                    ),
                ],
              ),
              const SizedBox(height: 12),
              if (_loading && _recommendations.isEmpty)
                const Center(
                  child: Padding(
                    padding: EdgeInsets.all(16),
                    child: Text(
                      '🤖 AI is analyzing your garden...',
                      style: TextStyle(fontSize: 13, color: Colors.grey),
                    ),
                  ),
                )
              else if (_error != null && _recommendations.isEmpty)
                Center(
                  child: Text(
                    _error!,
                    style: const TextStyle(fontSize: 12, color: Colors.red),
                  ),
                )
              else
                ..._recommendations.map((rec) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: _buildRecommendation(
                      icon: _getIcon(rec['icon'] ?? 'lightbulb_outline'),
                      text: rec['text'] ?? '',
                      color: _getColor(rec['color'] ?? 'blue'),
                    ),
                  );
                }),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildRecommendation({
    required IconData icon,
    required String text,
    required Color color,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: color, size: 20),
        const SizedBox(width: 8),
        Expanded(child: Text(text, style: const TextStyle(fontSize: 13))),
      ],
    );
  }
}

// Seasonal Tips Card with Gemini AI
class _SeasonalTipsCard extends StatefulWidget {
  const _SeasonalTipsCard();

  @override
  State<_SeasonalTipsCard> createState() => _SeasonalTipsCardState();
}

class _SeasonalTipsCardState extends State<_SeasonalTipsCard> {
  List<String> _tips = [];
  bool _loading = true;
  String _season = 'Fall';

  @override
  void initState() {
    super.initState();
    _determineSeasonAndGenerateTips();
  }

  Future<void> _determineSeasonAndGenerateTips() async {
    final month = DateTime.now().month;

    if (month >= 3 && month <= 5) {
      _season = 'Spring';
    } else if (month >= 6 && month <= 8) {
      _season = 'Summer';
    } else if (month >= 9 && month <= 11) {
      _season = 'Fall';
    } else {
      _season = 'Winter';
    }

    await _generateSeasonalTips();
  }

  Future<void> _generateSeasonalTips() async {
    if (!AppConfig.hasGenAiKey) {
      // Fallback to static tips
      _setFallbackTips();
      return;
    }

    setState(() {
      _loading = true;
    });

    try {
      // Get user's plants for context
      final firestore = FirebaseFirestore.instance;
      final plantsSnapshot = await firestore
          .collection('my_garden_plants')
          .limit(5)
          .get();

      final plantNames = plantsSnapshot.docs
          .map((doc) => doc.data()['name'] as String?)
          .where((name) => name != null)
          .toList();

      final model = GenerativeModel(
        model: 'gemini-2.0-flash-exp',
        apiKey: AppConfig.genAiApiKey,
      );

      // Load user's language preference
      final prefs = await SharedPreferences.getInstance();
      final userLanguage = prefs.getString('selected_language') ?? 'en';
      final languageNames = {
        'en': 'English',
        'hi': 'Hindi',
        'kn': 'Kannada',
        'te': 'Telugu',
        'ta': 'Tamil',
      };
      final userLanguageName = languageNames[userLanguage] ?? 'English';
      final languageInstruction = userLanguage != 'en'
          ? '\n\nIMPORTANT: Provide all tips in $userLanguageName language.\n'
          : '';

      final prompt =
          '''
You are a professional gardening expert. Generate 3 practical seasonal gardening tips for $_season season.$languageInstruction

User's Garden: ${plantNames.isNotEmpty ? plantNames.join(', ') : 'General home garden'}
Current Season: $_season
Current Month: ${DateTime.now().month}

Generate exactly 3 short, actionable tips (max 70 characters each) in this JSON format:
["tip 1", "tip 2", "tip 3"]

Focus on:
- Season-specific planting activities
- Weather-appropriate care tasks
- Harvest timing for this season
- Soil preparation
- Pest prevention for this season
- Storage and preservation tips

Make tips specific to $_season season and immediately actionable.''';

      final content = [Content.text(prompt)];
      final response = await model.generateContent(content);

      if (response.text != null) {
        // Extract JSON from response
        String jsonText = response.text!.trim();

        // Remove markdown code blocks if present
        if (jsonText.contains('```json')) {
          jsonText = jsonText
              .replaceAll('```json', '')
              .replaceAll('```', '')
              .trim();
        }

        // Parse JSON
        final List<dynamic> tips = jsonDecode(jsonText) as List;

        if (mounted) {
          setState(() {
            _tips = tips.cast<String>();
            _loading = false;
          });
        }

        debugPrint('✅ Generated ${_tips.length} seasonal tips for $_season');
      }
    } catch (e) {
      debugPrint('❌ Error generating seasonal tips: $e');
      if (mounted) {
        _setFallbackTips();
      }
    }
  }

  void _setFallbackTips() {
    List<String> fallbackTips;

    if (_season == 'Spring') {
      fallbackTips = [
        'Start seedlings indoors for summer crops',
        'Prepare soil with compost and organic matter',
        'Begin planting cool-season vegetables',
      ];
    } else if (_season == 'Summer') {
      fallbackTips = [
        'Water deeply in morning to reduce evaporation',
        'Harvest regularly to encourage production',
        'Mulch around plants to retain moisture',
      ];
    } else if (_season == 'Fall') {
      fallbackTips = [
        'Plant cool-season crops like lettuce and spinach',
        'Collect seeds from heirloom varieties',
        'Add fallen leaves to compost',
      ];
    } else {
      fallbackTips = [
        'Plan next season\'s garden layout',
        'Start microgreens indoors',
        'Protect plants with frost covers',
      ];
    }

    setState(() {
      _tips = fallbackTips;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Card(
        elevation: 3,
        color: Colors.green[50],
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.auto_awesome, color: Colors.green),
                  const SizedBox(width: 8),
                  Text(
                    '$_season Tips',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const Spacer(),
                  if (_loading)
                    const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  else
                    IconButton(
                      icon: const Icon(Icons.refresh, size: 20),
                      onPressed: _generateSeasonalTips,
                      tooltip: 'Refresh tips',
                    ),
                ],
              ),
              const SizedBox(height: 12),
              if (_loading && _tips.isEmpty)
                const Center(
                  child: Padding(
                    padding: EdgeInsets.all(16),
                    child: Text(
                      '🤖 AI is generating seasonal tips...',
                      style: TextStyle(fontSize: 13, color: Colors.grey),
                    ),
                  ),
                )
              else
                ..._tips.map(
                  (tip) => Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(
                          Icons.check_circle_outline,
                          size: 16,
                          color: Colors.green,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            tip,
                            style: const TextStyle(fontSize: 13),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

// Selected plants strip (similar to farmer's crop strip)
class _SelectedPlantsStrip extends StatefulWidget {
  const _SelectedPlantsStrip();

  @override
  State<_SelectedPlantsStrip> createState() => _SelectedPlantsStripState();
}

class _SelectedPlantsStripState extends State<_SelectedPlantsStrip> {
  List<String> _selectedPlants = const [];
  bool _loading = true;

  // Common home gardening plants with emojis - matches gardening_crops_selection.dart
  static const Map<String, String> _plantEmojis = {
    // Vegetables
    'Tomato': '🍅',
    'Cucumber': '🥒',
    'Chilli / Capsicum': '�️',
    'Brinjal (Eggplant)': '�',
    'Carrot': '🥕',
    'Lettuce': '🥬',
    'Cauliflower': '🥦',
    'Cabbage': '🥬',
    'Peas': '🫛',
    'Onion': '🧅',
    'Potato': '🥔',
    'Okra (Lady Finger)': '�',
    'Pumpkin': '🎃',
    'Spinach (Palak)': '🥬',
    'Radish': '🥕',
    'Bell Pepper': '🫑',
    'Beans': '🫘',
    'Broccoli': '🥦',
    'Kale': '🥬',
    'Zucchini': '🥒',

    // Herbs
    'Coriander (Cilantro)': '🌿',
    'Mint': '🌿',
    'Tulsi (Holy Basil)': '🌿',
    'Curry Leaf': '🌱',
    'Fenugreek (Methi)': '🌿',
    'Garlic': '🧄',
    'Oregano': '🌿',
    'Rosemary': '🌿',
    'Thyme': '🌿',
    'Basil (Sweet Basil)': '🌿',
    'Parsley': '🌿',

    // Fruits
    'Strawberry': '🍓',
    'Lemon': '🍋',
    'Banana (Dwarf)': '🍌',
    'Orange (Mini)': '🍊',
    'Blueberry': '🫐',
    'Grapes': '🍇',
    'Mango (Dwarf)': '🥭',
    'Muskmelon': '🍈',

    // Flowers
    'Rose': '🌹',
    'Hibiscus': '🌺',
    'Marigold': '🌼',
    'Chrysanthemum': '�',
    'Tulip': '🌷',
    'Sunflower': '🌻',
    'Lavender': '💜',
    'Jasmine': '🌸',

    // Indoor/Balcony
    'Aloe Vera': '🌵',
    'Money Plant (Pothos)': '🌿',
    'Areca Palm': '🌴',
    'Cactus / Succulents': '🌵',
    'Snake Plant': '🪴',
    'Monstera': '🌿',
    'Fern': '🌿',
    'Bamboo': '🎋',

    // Microgreens
    'Fenugreek Microgreens': '🌱',
    'Mustard Microgreens': '🌱',
    'Radish Microgreens': '🌱',
    'Wheatgrass': '🌱',

    // Legacy/Alternative names (backward compatibility)
    'Basil': '🌿',
    'Cilantro': '🌿',
    'Spinach': '�',
    'Chili': '🌶️',
    'Green Onion': '�',
  };

  @override
  void initState() {
    super.initState();
    _loadSelectedPlants();
  }

  Future<void> _loadSelectedPlants() async {
    setState(() => _loading = true);
    // Load from LocalStore (you can add a new key for gardening plants)
    final profile = await LocalStore.loadProfile();
    final plants =
        (profile?['gardeningPlants'] as List?)?.whereType<String>().toList() ??
        [];
    if (!mounted) return;
    setState(() {
      _selectedPlants = plants;
      _loading = false;
    });
  }

  Future<void> _navigateToPlantSelection() async {
    final result = await Navigator.of(
      context,
    ).pushNamed(AppRoutes.gardeningCropsSelection);
    // Reload plants if they were saved
    if (result == true) {
      _loadSelectedPlants();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const SizedBox(
        height: 80,
        child: Center(child: CircularProgressIndicator()),
      );
    }
    // Show "Get Started" card instead if no plants selected
    if (_selectedPlants.isEmpty) {
      return _GetStartedCard(onTap: _navigateToPlantSelection);
    }

    final cs = Theme.of(context).colorScheme;
    return SizedBox(
      height: 100,
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        scrollDirection: Axis.horizontal,
        itemBuilder: (context, i) {
          if (i < _selectedPlants.length) {
            final name = _selectedPlants[i];
            final emoji = _plantEmojis[name] ?? '🌱';
            return SizedBox(
              width: 72,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(
                      color: cs.surface,
                      shape: BoxShape.circle,
                      border: Border.all(color: cs.outlineVariant, width: 1.5),
                    ),
                    child: Center(
                      child: Text(emoji, style: const TextStyle(fontSize: 26)),
                    ),
                  ),
                  const SizedBox(height: 4),
                  SizedBox(
                    height: 32,
                    child: Text(
                      name,
                      style: Theme.of(
                        context,
                      ).textTheme.labelSmall?.copyWith(fontSize: 10),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                    ),
                  ),
                ],
              ),
            );
          } else {
            // "Add more" button
            return SizedBox(
              width: 72,
              child: GestureDetector(
                onTap: _navigateToPlantSelection,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 56,
                      height: 56,
                      decoration: BoxDecoration(
                        color: cs.primaryContainer.withValues(alpha: 0.3),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: cs.primary,
                          width: 1.5,
                          style: BorderStyle.solid,
                        ),
                      ),
                      child: Icon(Icons.add, color: cs.primary, size: 28),
                    ),
                    const SizedBox(height: 4),
                    SizedBox(
                      height: 32,
                      child: Text(
                        'Add',
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: cs.primary,
                          fontSize: 10,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }
        },
        separatorBuilder: (context, index) => const SizedBox(width: 16),
        itemCount: _selectedPlants.length + 1,
      ),
    );
  }
}

// Feature cards section
class _FeatureCardsSection extends StatefulWidget {
  const _FeatureCardsSection();

  @override
  State<_FeatureCardsSection> createState() => _FeatureCardsSectionState();
}

class _FeatureCardsSectionState extends State<_FeatureCardsSection>
    with TranslationMixin {
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            tr('Quick Actions'),
            style: Theme.of(
              context,
            ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          _buildFeatureCard(
            context,
            icon: Icons.water_drop_outlined,
            title: tr('Watering Planner'),
            subtitle: tr('Set reminders and schedules'),
            color: Colors.blue,
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const WateringPlannerScreen(),
                ),
              );
            },
          ),
          const SizedBox(height: 12),
          _buildFeatureCard(
            context,
            icon: Icons.auto_stories_outlined,
            title: tr('Garden Journal'),
            subtitle: tr('Track growth with photos & notes'),
            color: Colors.teal,
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const GardenJournalScreen()),
              );
            },
          ),
          const SizedBox(height: 12),
          _buildFeatureCard(
            context,
            icon: Icons.restaurant_outlined,
            title: tr('Recipe Garden'),
            subtitle: tr('Grow what you cook'),
            color: Colors.orange,
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const RecipeGardenScreen()),
              );
            },
          ),
          const SizedBox(height: 12),
          _buildFeatureCard(
            context,
            icon: Icons.book_outlined,
            title: tr('Growing Guides'),
            subtitle: tr('Learn how to grow herbs & vegetables'),
            color: Colors.purple,
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const GrowingGuidesScreen()),
              );
            },
          ),
          const SizedBox(height: 12),
          _buildFeatureCard(
            context,
            icon: Icons.notifications_active_outlined,
            title: tr('Smart Reminders'),
            subtitle: tr('Never miss a garden task'),
            color: Colors.deepOrange,
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const SmartRemindersScreen()),
              );
            },
          ),
          const SizedBox(height: 12),
          _buildFeatureCard(
            context,
            icon: Icons.calculate_outlined,
            title: tr('Resource Calculator'),
            subtitle: tr('Soil, water & fertilizer calculator'),
            color: Colors.deepPurple,
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const ResourceCalculatorScreen(),
                ),
              );
            },
          ),
          const SizedBox(height: 12),
          _buildFeatureCard(
            context,
            icon: Icons.agriculture_outlined,
            title: tr('Harvest Manager'),
            subtitle: tr('Track yields & storage tips'),
            color: Colors.amber,
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const HarvestManagementScreen(),
                ),
              );
            },
          ),
          const SizedBox(height: 12),
          _buildFeatureCard(
            context,
            icon: Icons.local_library_outlined,
            title: tr('Plant Library'),
            subtitle: tr('50+ herbs & vegetables database'),
            color: Colors.green,
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const PlantLibraryScreen()),
              );
            },
          ),
          const SizedBox(height: 12),
          _buildFeatureCard(
            context,
            icon: Icons.school_outlined,
            title: tr('Beginner Guide'),
            subtitle: tr('Start your first garden step-by-step'),
            color: Colors.lightGreen,
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const BeginnerWizardScreen()),
              );
            },
          ),
          const SizedBox(height: 12),
          _buildFeatureCard(
            context,
            icon: Icons.shopping_cart_outlined,
            title: tr('Shopping Assistant'),
            subtitle: tr('Seeds, tools & supplies marketplace'),
            color: Colors.teal,
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const ShoppingAssistantScreen(),
                ),
              );
            },
          ),
          const SizedBox(height: 12),
          _buildFeatureCard(
            context,
            icon: Icons.cloud_off_outlined,
            title: tr('Offline Mode'),
            subtitle: tr('Garden without internet access'),
            color: Colors.blueGrey,
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const OfflineModeScreen()),
              );
            },
          ),
          const SizedBox(height: 12),
          _buildFeatureCard(
            context,
            icon: Icons.science_outlined,
            title: tr('Advanced Techniques'),
            subtitle: tr('pH testing, hydroponics & more'),
            color: Colors.deepPurple,
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const AdvancedTechniquesScreen(),
                ),
              );
            },
          ),
          const SizedBox(height: 12),
          _buildFeatureCard(
            context,
            icon: Icons.analytics_outlined,
            title: tr('Garden Analytics'),
            subtitle: tr('Track expenses, savings & impact'),
            color: Colors.cyan,
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const GardenIntegrationsScreen(),
                ),
              );
            },
          ),
          const SizedBox(height: 12),
          _buildFeatureCard(
            context,
            icon: Icons.person_outlined,
            title: tr('Profile'),
            subtitle: tr('Manage your garden settings'),
            color: Colors.teal,
            onTap: () {
              Navigator.of(context).pushNamed(AppRoutes.gardeningProfile);
            },
          ),
          const SizedBox(height: 20),
          Center(
            child: OutlinedButton.icon(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const HomeGardeningFeaturesHub(),
                  ),
                );
              },
              icon: const Icon(Icons.apps),
              label: const Text('View All Features'),
              style: OutlinedButton.styleFrom(
                foregroundColor: const Color(0xFF2E7D32),
                side: const BorderSide(color: Color(0xFF2E7D32)),
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 12,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFeatureCard(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String subtitle,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Card(
      elevation: 2,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                width: 52,
                height: 52,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: color, size: 28),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      title,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: Theme.of(
                        context,
                      ).textTheme.bodySmall?.copyWith(color: Colors.grey[600]),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Icon(Icons.arrow_forward_ios, size: 16, color: Colors.grey[400]),
            ],
          ),
        ),
      ),
    );
  }
}

// Get Started Card - shown when no plants are selected
class _GetStartedCard extends StatefulWidget {
  final VoidCallback onTap;

  const _GetStartedCard({required this.onTap});

  @override
  State<_GetStartedCard> createState() => _GetStartedCardState();
}

class _GetStartedCardState extends State<_GetStartedCard>
    with TranslationMixin {
  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Card(
        elevation: 4,
        color: cs.primaryContainer.withValues(alpha: 0.3),
        child: InkWell(
          onTap: widget.onTap,
          borderRadius: BorderRadius.circular(12),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: cs.primary.withValues(alpha: 0.1),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(Icons.eco_outlined, size: 48, color: cs.primary),
                ),
                const SizedBox(height: 16),
                Text(
                  tr('Start Your Garden'),
                  style: Theme.of(
                    context,
                  ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                Text(
                  tr(
                    'Select the herbs and vegetables you want to grow in your kitchen garden',
                  ),
                  style: Theme.of(context).textTheme.bodyMedium,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 20),
                FilledButton.icon(
                  onPressed: widget.onTap,
                  icon: const Icon(Icons.add_circle_outline),
                  label: Text(tr('Select Plants')),
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 12,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Gardening Videos Section Widget
class _GardeningVideosSection extends StatefulWidget {
  const _GardeningVideosSection();

  @override
  State<_GardeningVideosSection> createState() =>
      _GardeningVideosSectionState();
}

class _GardeningVideosSectionState extends State<_GardeningVideosSection>
    with TranslationMixin {
  final YouTubeService _youtubeService = YouTubeService();
  List<Map<String, dynamic>> _videos = [];
  bool _loading = false;
  String _error = '';
  String _userLanguage = 'en';
  String _sortBy = 'relevance';
  String _searchQuery = '';
  final Set<String> _selectedCategories = {};
  Timer? _refreshTimer;

  final List<Map<String, String>> _languageOptions = [
    {'code': 'en', 'name': 'English', 'flag': '🇬🇧'},
    {'code': 'hi', 'name': 'हिंदी', 'flag': '🇮🇳'},
    {'code': 'te', 'name': 'తెలుగు', 'flag': '🇮🇳'},
    {'code': 'ta', 'name': 'தமிழ்', 'flag': '🇮🇳'},
    {'code': 'kn', 'name': 'ಕನ್ನಡ', 'flag': '🇮🇳'},
  ];

  final List<String> _categories = [
    'Home Gardening',
    'Cooking',
    'DIY Garden',
    'Herbs',
    'Vegetables',
    'Composting',
  ];

  @override
  void initState() {
    super.initState();
    _fetchVideos();
    // Auto-refresh every 15 minutes
    _refreshTimer = Timer.periodic(const Duration(minutes: 15), (_) {
      if (mounted) _fetchVideos();
    });
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    super.dispose();
  }

  /// Build gardening-focused query
  String _buildGardeningQuery() {
    final baseQuery = _searchQuery.isNotEmpty ? _searchQuery : '';
    final keywords = {
      'en':
          'home gardening kitchen garden balcony cooking recipes vegetables herbs',
      'hi': 'घरेलू बागवानी किचन गार्डन खाना पकाना सब्जी जड़ी-बूटी',
      'te': 'ఇంటి తోటపని వంటగది తోట వంట వంటకాలు కూరగాయలు మూలికలు',
      'ta': 'வீட்டுத் தோட்டம் சமையலறை தோட்டம் சமையல் காய்கறிகள் மூலிகைகள்',
      'kn': 'ಮನೆ ತೋಟಗಾರಿಕೆ ಅಡಿಗೆ ತೋಟ ಅಡಿಗೆ ತರಕಾರಿಗಳು ಮೂಲಿಕೆಗಳು',
    };
    final langKeyword = keywords[_userLanguage] ?? keywords['en']!;
    return baseQuery.isEmpty ? langKeyword : '$baseQuery $langKeyword';
  }

  Future<void> _fetchVideos() async {
    setState(() {
      _loading = true;
      _error = '';
    });

    try {
      final result = await _youtubeService.searchEducationalVideos(
        query: _buildGardeningQuery(),
        languageCode: _userLanguage,
        maxResults: 20,
        order: _sortBy,
      );

      if (result['success'] == true && mounted) {
        // Convert VideoInfo objects to Map<String, dynamic>
        final videosList = result['videos'] as List;
        var videos = videosList.map((video) {
          if (video is Map<String, dynamic>) {
            return video;
          } else {
            // Convert VideoInfo object to Map
            return {
              'videoId': video.id ?? '',
              'title': video.title ?? 'No Title',
              'thumbnailUrl': video.thumbnailUrl ?? '',
              'channelTitle': video.channelTitle ?? 'Unknown',
              'duration': video.duration ?? '',
              'category': video.category ?? 'General',
              'viewCount': video.viewCount ?? 0,
              'likeCount': video.likeCount ?? 0,
            };
          }
        }).toList();

        // Filter by selected categories if any
        if (_selectedCategories.isNotEmpty) {
          videos = videos.where((v) {
            final category = (v['category'] as String?) ?? 'General';
            return _selectedCategories.contains(category);
          }).toList();
        }

        setState(() {
          _videos = videos;
          _loading = false;
        });
      } else if (mounted) {
        setState(() {
          _error = result['error'] as String? ?? 'Failed to load videos';
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = 'Error: $e';
          _loading = false;
        });
      }
    }
  }

  void _playVideo(Map<String, dynamic> video) {
    final videoId = video['videoId'] as String? ?? '';
    if (videoId.isEmpty) return; // Don't play if no video ID

    final controller = YoutubePlayerController(
      initialVideoId: videoId,
      flags: const YoutubePlayerFlags(autoPlay: true, mute: false),
    );

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.7,
        minChildSize: 0.5,
        maxChildSize: 0.9,
        builder: (context, scrollController) => Container(
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surface,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
          ),
          child: Column(
            children: [
              // Drag handle
              Container(
                margin: const EdgeInsets.symmetric(vertical: 8),
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey[300],
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              // Video player
              YoutubePlayer(
                controller: controller,
                showVideoProgressIndicator: true,
              ),
              // Video info
              Expanded(
                child: ListView(
                  controller: scrollController,
                  padding: const EdgeInsets.all(16),
                  children: [
                    Text(
                      video['title'] as String? ?? 'No Title',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      video['channelTitle'] as String? ?? 'Unknown Channel',
                      style: TextStyle(color: Colors.grey[600], fontSize: 14),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      video['description'] as String? ??
                          'No description available',
                      style: const TextStyle(fontSize: 14),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    ).whenComplete(() => controller.dispose());
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Card(
        elevation: 3,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Section header
              Row(
                children: [
                  Text(
                    tr('📺 Gardening Videos'),
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const Spacer(),
                  // Language selector
                  PopupMenuButton<String>(
                    initialValue: _userLanguage,
                    onSelected: (lang) {
                      setState(() => _userLanguage = lang);
                      _fetchVideos();
                    },
                    itemBuilder: (context) => _languageOptions
                        .map(
                          (lang) => PopupMenuItem(
                            value: lang['code'],
                            child: Row(
                              children: [
                                Text(lang['flag']!),
                                const SizedBox(width: 8),
                                Text(lang['name']!),
                              ],
                            ),
                          ),
                        )
                        .toList(),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        border: Border.all(color: cs.outline),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            _languageOptions.firstWhere(
                              (l) => l['code'] == _userLanguage,
                            )['flag']!,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            _languageOptions.firstWhere(
                              (l) => l['code'] == _userLanguage,
                            )['name']!,
                            style: theme.textTheme.bodySmall,
                          ),
                          const Icon(Icons.arrow_drop_down, size: 20),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  // Sort menu
                  PopupMenuButton<String>(
                    initialValue: _sortBy,
                    onSelected: (sort) {
                      setState(() => _sortBy = sort);
                      _fetchVideos();
                    },
                    itemBuilder: (context) => [
                      PopupMenuItem(
                        value: 'relevance',
                        child: Text(tr('Relevance')),
                      ),
                      PopupMenuItem(value: 'date', child: Text(tr('Latest'))),
                      PopupMenuItem(
                        value: 'viewCount',
                        child: Text(tr('Popular')),
                      ),
                    ],
                    child: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        border: Border.all(color: cs.outline),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Icon(Icons.sort, size: 20),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),

              // Info banner
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: Colors.green[50],
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    Icon(Icons.yard, size: 16, color: Colors.green[700]),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        tr(
                          'Gardening & cooking videos in {lang} • Auto-updates every 15 min',
                        ).replaceAll(
                          '{lang}',
                          _languageOptions.firstWhere(
                            (l) => l['code'] == _userLanguage,
                          )['name']!,
                        ),
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.green[700],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Search bar
              TextField(
                decoration: InputDecoration(
                  hintText: tr('Search gardening videos...'),
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: _searchQuery.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear),
                          onPressed: () {
                            setState(() => _searchQuery = '');
                            _fetchVideos();
                          },
                        )
                      : null,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  filled: true,
                  fillColor: cs.surfaceContainerHighest,
                ),
                onSubmitted: (value) {
                  setState(() => _searchQuery = value);
                  _fetchVideos();
                },
              ),
              const SizedBox(height: 16),

              // Category filters
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: _categories.map((category) {
                    final isSelected = _selectedCategories.contains(category);
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: FilterChip(
                        label: Text(tr(category)),
                        selected: isSelected,
                        onSelected: (selected) {
                          setState(() {
                            if (selected) {
                              _selectedCategories.add(category);
                            } else {
                              _selectedCategories.remove(category);
                            }
                          });
                          _fetchVideos();
                        },
                      ),
                    );
                  }).toList(),
                ),
              ),
              const SizedBox(height: 16),

              // Videos list
              if (_loading)
                const Center(
                  child: Padding(
                    padding: EdgeInsets.all(32.0),
                    child: CircularProgressIndicator(),
                  ),
                )
              else if (_error.isNotEmpty)
                Container(
                  padding: const EdgeInsets.all(24.0),
                  child: Column(
                    children: [
                      Icon(Icons.error_outline, size: 48, color: cs.error),
                      const SizedBox(height: 16),
                      Text(_error, textAlign: TextAlign.center),
                      const SizedBox(height: 16),
                      ElevatedButton.icon(
                        onPressed: _fetchVideos,
                        icon: const Icon(Icons.refresh),
                        label: Text(tr('Retry')),
                      ),
                    ],
                  ),
                )
              else if (_videos.isEmpty)
                Container(
                  padding: const EdgeInsets.all(24.0),
                  child: Center(child: Text(tr('No videos found'))),
                )
              else
                SizedBox(
                  height: 240,
                  child: ListView.builder(
                    scrollDirection: Axis.horizontal,
                    itemCount: _videos.length,
                    itemBuilder: (context, index) {
                      final video = _videos[index];
                      final thumbnail =
                          video['thumbnailUrl'] as String? ??
                          video['thumbnail'] as String? ??
                          '';
                      final title = video['title'] as String? ?? 'No Title';
                      final channel =
                          video['channelTitle'] as String? ?? 'Unknown';
                      final duration = video['duration'] as String?;
                      final viewCount = video['viewCount'] as int?;
                      final category =
                          (video['category'] as String?) ?? 'General';

                      return Container(
                        width: 280,
                        margin: const EdgeInsets.only(right: 16),
                        child: Card(
                          clipBehavior: Clip.antiAlias,
                          child: InkWell(
                            onTap: () => _playVideo(video),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                // Thumbnail with overlay
                                Stack(
                                  children: [
                                    Image.network(
                                      thumbnail,
                                      height: 140,
                                      width: double.infinity,
                                      fit: BoxFit.cover,
                                      errorBuilder: (context, error, stack) =>
                                          Container(
                                            height: 140,
                                            color: Colors.grey[300],
                                            child: const Icon(Icons.error),
                                          ),
                                    ),
                                    // Duration badge
                                    if (duration != null)
                                      Positioned(
                                        bottom: 8,
                                        right: 8,
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 6,
                                            vertical: 2,
                                          ),
                                          decoration: BoxDecoration(
                                            color: Colors.black87,
                                            borderRadius: BorderRadius.circular(
                                              4,
                                            ),
                                          ),
                                          child: Text(
                                            duration,
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontSize: 11,
                                            ),
                                          ),
                                        ),
                                      ),
                                    // Bookmark button
                                    Positioned(
                                      top: 8,
                                      right: 8,
                                      child: Container(
                                        decoration: BoxDecoration(
                                          color: Colors.black54,
                                          shape: BoxShape.circle,
                                        ),
                                        child: IconButton(
                                          icon: const Icon(
                                            Icons.bookmark_border,
                                            color: Colors.white,
                                            size: 20,
                                          ),
                                          onPressed: () {
                                            // Implement bookmark
                                          },
                                        ),
                                      ),
                                    ),
                                    // Play overlay
                                    Center(
                                      child: Container(
                                        margin: const EdgeInsets.only(top: 50),
                                        padding: const EdgeInsets.all(12),
                                        decoration: BoxDecoration(
                                          color: Colors.black54,
                                          shape: BoxShape.circle,
                                        ),
                                        child: const Icon(
                                          Icons.play_arrow,
                                          color: Colors.white,
                                          size: 32,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                // Video info
                                Padding(
                                  padding: const EdgeInsets.all(12),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        title,
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w600,
                                          fontSize: 13,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Row(
                                        children: [
                                          Expanded(
                                            child: Text(
                                              channel,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                fontSize: 11,
                                                color: cs.onSurfaceVariant,
                                              ),
                                            ),
                                          ),
                                          // Category badge
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 6,
                                              vertical: 2,
                                            ),
                                            decoration: BoxDecoration(
                                              color: Colors.green[100],
                                              borderRadius:
                                                  BorderRadius.circular(4),
                                            ),
                                            child: Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                Icon(
                                                  Icons.yard,
                                                  size: 10,
                                                  color: Colors.green[700],
                                                ),
                                                const SizedBox(width: 2),
                                                Text(
                                                  category,
                                                  style: TextStyle(
                                                    fontSize: 9,
                                                    color: Colors.green[700],
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ],
                                      ),
                                      if (viewCount != null &&
                                          viewCount > 50000)
                                        Container(
                                          margin: const EdgeInsets.only(top: 4),
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 6,
                                            vertical: 2,
                                          ),
                                          decoration: BoxDecoration(
                                            color: Colors.orange[100],
                                            borderRadius: BorderRadius.circular(
                                              4,
                                            ),
                                          ),
                                          child: Text(
                                            tr('Popular'),
                                            style: TextStyle(
                                              fontSize: 9,
                                              color: Colors.orange[700],
                                            ),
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
                    },
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
