import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'dart:async';
import '/services/translation/translation_mixin.dart';
import 'watering/watering_planner_screen.dart';
import 'recipe_garden/recipe_garden_screen.dart';
import 'guides/growing_guides_screen.dart';
import 'journal/garden_journal_screen.dart';
import 'reminders/smart_reminders_screen.dart';
import 'calculators/resource_calculator_screen.dart';
import 'harvest/harvest_management_screen.dart';
import 'library/plant_library_screen.dart';
import 'beginner/beginner_wizard_screen.dart';
import 'shopping/shopping_assistant_screen.dart';
import 'offline/offline_mode_screen.dart';
import 'advanced/advanced_techniques_screen.dart';
import 'integrations/garden_integrations_screen.dart';

/// Home Gardening Features Hub
/// Central navigation for all home gardening features with real-time Firebase integration
class HomeGardeningFeaturesHub extends StatefulWidget {
  const HomeGardeningFeaturesHub({super.key});

  @override
  State<HomeGardeningFeaturesHub> createState() =>
      _HomeGardeningFeaturesHubState();
}

class _HomeGardeningFeaturesHubState extends State<HomeGardeningFeaturesHub>
    with TranslationMixin {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  String? _userId;

  // Real-time state variables
  Map<String, dynamic> _activityStats = {};
  List<Map<String, dynamic>> _communityActivity = [];
  Map<String, int> _featureBadges = {};
  Map<String, dynamic> _weatherAlert = {};
  Map<String, dynamic> _userPresence = {};
  Map<String, double> _featureProgress = {};

  // Stream subscriptions
  final List<StreamSubscription> _subscriptions = [];

  @override
  void initState() {
    super.initState();
    _userId = _auth.currentUser?.uid ?? 'user_001';
    _setupRealtimeStreams();
    _updateUserPresence();
  }

  @override
  void dispose() {
    for (var subscription in _subscriptions) {
      subscription.cancel();
    }
    super.dispose();
  }

  /// Set up all real-time Firebase streams
  void _setupRealtimeStreams() {
    // 1. Activity Dashboard Stats - Load from REAL collections
    _loadActivityStats(); // Initial load

    // Listen to my_garden_plants changes
    _subscriptions.add(
      _firestore
          .collection('gardeners')
          .doc(_userId!)
          .collection('my_garden_plants')
          .snapshots()
          .listen((snapshot) {
            if (mounted) {
              _loadActivityStats();
            }
          }),
    );

    // Listen to reminders changes
    _subscriptions.add(
      _firestore
          .collection('gardeners')
          .doc(_userId!)
          .collection('my_garden_reminders')
          .snapshots()
          .listen((snapshot) {
            if (mounted) {
              _loadActivityStats();
            }
          }),
    );

    // 2. Community Activity Feed
    _subscriptions.add(
      _firestore
          .collection('home_gardening')
          .doc('hub')
          .collection('community_activity')
          .orderBy('timestamp', descending: true)
          .limit(10)
          .snapshots()
          .listen((snapshot) {
            if (mounted) {
              setState(() {
                _communityActivity = snapshot.docs
                    .map((doc) => {'id': doc.id, ...doc.data()})
                    .toList();
              });
            }
          }),
    );

    // 3. Feature Badges (notifications per feature)
    _subscriptions.add(
      _firestore
          .collection('home_gardening')
          .doc('hub')
          .collection('data')
          .doc(_userId)
          .snapshots()
          .listen((snapshot) {
            if (snapshot.exists && mounted) {
              final data = snapshot.data() ?? {};
              setState(() {
                _featureBadges = {
                  'watering': data['plantsNeedWater'] ?? 0,
                  'recipes': data['newCommunityRecipes'] ?? 0,
                  'harvest': data['cropsReadyToHarvest'] ?? 0,
                  'reminders': data['activeReminders'] ?? 0,
                  'journal': data['newEntriesThisWeek'] ?? 0,
                  'library': data['plantsToLearnAbout'] ?? 0,
                };
                _featureProgress = {
                  'library': (data['libraryProgress'] ?? 0.0).toDouble(),
                  'journal': (data['journalStreak'] ?? 0.0).toDouble(),
                  'harvest': (data['harvestProgress'] ?? 0.0).toDouble(),
                };
              });
            }
          }),
    );

    // 4. Weather Alerts
    _subscriptions.add(
      _firestore
          .collection('home_gardening')
          .doc('weather')
          .collection('alerts')
          .where('dismissed', isEqualTo: false)
          .orderBy('createdAt', descending: true)
          .limit(1)
          .snapshots()
          .listen((snapshot) {
            if (snapshot.docs.isNotEmpty && mounted) {
              setState(() {
                _weatherAlert = snapshot.docs.first.data();
                _weatherAlert['id'] = snapshot.docs.first.id;
              });
            } else if (mounted) {
              setState(() {
                _weatherAlert = {};
              });
            }
          }),
    );

    // 5. User Presence & Community Stats
    _subscriptions.add(
      _firestore
          .collection('home_gardening')
          .doc('hub')
          .collection('statistics')
          .doc('presence_stats')
          .snapshots()
          .listen((snapshot) {
            if (snapshot.exists && mounted) {
              setState(() {
                _userPresence = snapshot.data() ?? {};
              });
            }
          }),
    );
  }

  /// Load activity statistics from REAL collections
  Future<void> _loadActivityStats() async {
    try {
      // Get actual plant count from my_garden_plants with cache support
      final plantsSnapshot = await _firestore
          .collection('gardeners')
          .doc(_userId!)
          .collection('my_garden_plants')
          .get(const GetOptions(source: Source.serverAndCache));
      final totalPlants = plantsSnapshot.docs.length;
      debugPrint(
        '📊 Features Hub: Found $totalPlants plants (source: ${plantsSnapshot.metadata.isFromCache ? "cache" : "server"})',
      );

      // Get active reminders count with cache support
      final remindersSnapshot = await _firestore
          .collection('gardeners')
          .doc(_userId!)
          .collection('my_garden_reminders')
          .get(const GetOptions(source: Source.serverAndCache));
      final activeReminders = remindersSnapshot.docs
          .where((doc) => doc.data()['enabled'] == true)
          .length;

      // Get pending tasks (reminders due today + plants needing water)
      final now = DateTime.now();
      final startOfDay = DateTime(now.year, now.month, now.day);
      final endOfDay = startOfDay.add(const Duration(days: 1));

      int remindersDue = 0;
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

      int plantsNeedingWater = 0;
      for (final doc in plantsSnapshot.docs) {
        final data = doc.data();
        final intervalDays = data['intervalDays'] ?? 7;
        final lastWatered = data['lastWatered'];

        if (lastWatered == null) {
          plantsNeedingWater++;
        } else if (lastWatered is Timestamp) {
          final lastWateredDate = lastWatered.toDate();
          final daysSince = now.difference(lastWateredDate).inDays;
          if (daysSince >= intervalDays) {
            plantsNeedingWater++;
          }
        }
      }

      final pendingTasks = remindersDue + plantsNeedingWater;

      if (mounted) {
        setState(() {
          _activityStats = {
            'totalPlants': totalPlants,
            'activeReminders': activeReminders,
            'pendingTasks': pendingTasks,
          };
        });

        debugPrint('📊 Features Hub stats loaded:');
        debugPrint('  Total plants: $totalPlants');
        debugPrint('  Active reminders: $activeReminders');
        debugPrint('  Pending tasks: $pendingTasks');
      }
    } catch (e) {
      debugPrint('❌ Error loading activity stats: $e');
      // Keep existing cached values instead of resetting to zero
      final currentPlants = _activityStats['totalPlants'] ?? 0;
      debugPrint('⚠️ Keeping cached values - Current plants: $currentPlants');
    }
  }

  /// Update user presence in Firebase
  Future<void> _updateUserPresence() async {
    try {
      await _firestore
          .collection('home_gardening')
          .doc('hub')
          .collection('presence')
          .doc(_userId)
          .set({
            'userId': _userId,
            'lastActive': FieldValue.serverTimestamp(),
            'isOnline': true,
          }, SetOptions(merge: true));

      // Update presence stats
      await _firestore
          .collection('home_gardening')
          .doc('hub')
          .collection('statistics')
          .doc('presence_stats')
          .set({
            'activeToday': FieldValue.increment(1),
            'lastUpdated': FieldValue.serverTimestamp(),
          }, SetOptions(merge: true));
    } catch (e) {
      debugPrint('Error updating presence: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(tr('🌱 Gardening Tools')),
        backgroundColor: const Color(0xFF2E7D32),
        actions: [
          // User Presence Indicator
          if (_userPresence.isNotEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Center(
                child: Row(
                  children: [
                    Icon(Icons.people, size: 20, color: Colors.white70),
                    const SizedBox(width: 4),
                    Text(
                      '${_userPresence['activeToday'] ?? 0}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          await _loadActivityStats();
          await _updateUserPresence();
        },
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // Weather Alert Banner
            if (_weatherAlert.isNotEmpty) _buildWeatherAlertBanner(),
            if (_weatherAlert.isNotEmpty) const SizedBox(height: 16),

            // Live Activity Dashboard
            _buildActivityDashboard(),
            const SizedBox(height: 16),

            // Community Activity Feed
            if (_communityActivity.isNotEmpty) ...[
              _buildCommunityActivityFeed(),
              const SizedBox(height: 16),
            ],

            // Features Grid
            GridView.count(
              crossAxisCount: 2,
              childAspectRatio: 0.95, // Slightly taller than square
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 16,
              crossAxisSpacing: 16,
              children: [
                _buildFeatureCard(
                  context,
                  tr('Watering Planner'),
                  Icons.water_drop, // Solid filled water drop
                  const Color(0xFF2E7D32),
                  badge: _featureBadges['watering'],
                  progress: null,
                  () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const WateringPlannerScreen(),
                    ),
                  ),
                ),
                _buildFeatureCard(
                  context,
                  tr('Recipe Garden'),
                  Icons.restaurant, // Solid filled restaurant
                  const Color(0xFFFF6F00),
                  badge: _featureBadges['recipes'],
                  progress: null,
                  () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const RecipeGardenScreen(),
                    ),
                  ),
                ),
                _buildFeatureCard(
                  context,
                  tr('Growing Guides'),
                  Icons.book, // Solid filled book
                  const Color(0xFF6A1B9A),
                  () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const GrowingGuidesScreen(),
                    ),
                  ),
                ),
                _buildFeatureCard(
                  context,
                  tr('Garden Journal'),
                  Icons.note, // Solid filled note/document
                  const Color(0xFF00897B),
                  badge: _featureBadges['journal'],
                  progress: _featureProgress['journal'],
                  () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const GardenJournalScreen(),
                    ),
                  ),
                ),
                _buildFeatureCard(
                  context,
                  tr('Smart Reminders'),
                  Icons.notifications_active,
                  const Color(0xFFF57C00),
                  badge: _featureBadges['reminders'],
                  progress: null,
                  () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const SmartRemindersScreen(),
                    ),
                  ),
                ),
                _buildFeatureCard(
                  context,
                  tr('Calculators'),
                  Icons.calculate,
                  const Color(0xFF5E35B1),
                  () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const ResourceCalculatorScreen(),
                    ),
                  ),
                ),
                _buildFeatureCard(
                  context,
                  tr('Harvest Manager'),
                  Icons.agriculture,
                  Colors.amber[700]!,
                  badge: _featureBadges['harvest'],
                  progress: _featureProgress['harvest'],
                  () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const HarvestManagementScreen(),
                    ),
                  ),
                ),
                _buildFeatureCard(
                  context,
                  tr('Plant Library'),
                  Icons.library_books, // More filled library icon
                  const Color(0xFF388E3C),
                  badge: _featureBadges['library'],
                  progress: _featureProgress['library'],
                  () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const PlantLibraryScreen(),
                    ),
                  ),
                ),
                _buildFeatureCard(
                  context,
                  tr('Beginner Guide'),
                  Icons.school,
                  const Color(0xFF689F38),
                  () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const BeginnerWizardScreen(),
                    ),
                  ),
                ),
                _buildFeatureCard(
                  context,
                  tr('Shopping'),
                  Icons.shopping_cart,
                  const Color(0xFF00ACC1),
                  () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const ShoppingAssistantScreen(),
                    ),
                  ),
                ),
                _buildFeatureCard(
                  context,
                  tr('Offline Mode'),
                  Icons.cloud_off,
                  const Color(0xFF546E7A),
                  () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const OfflineModeScreen(),
                    ),
                  ),
                ),
                _buildFeatureCard(
                  context,
                  tr('Advanced'),
                  Icons.science,
                  const Color(0xFF7E57C2),
                  () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const AdvancedTechniquesScreen(),
                    ),
                  ),
                ),
                _buildFeatureCard(
                  context,
                  tr('Analytics'),
                  Icons.analytics,
                  const Color(0xFF0097A7),
                  () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const GardenIntegrationsScreen(),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  /// Build Weather Alert Banner
  Widget _buildWeatherAlertBanner() {
    final alertType = _weatherAlert['type'] ?? '';
    final message = _weatherAlert['message'] ?? '';
    final severity = _weatherAlert['severity'] ?? 'medium';

    Color backgroundColor;
    IconData icon;

    switch (alertType) {
      case 'frost':
        backgroundColor = Colors.blue[700]!;
        icon = Icons.ac_unit;
        break;
      case 'heat':
        backgroundColor = Colors.orange[700]!;
        icon = Icons.wb_sunny;
        break;
      case 'rain':
        backgroundColor = Colors.indigo[700]!;
        icon = Icons.water_drop;
        break;
      case 'wind':
        backgroundColor = Colors.teal[700]!;
        icon = Icons.air;
        break;
      default:
        backgroundColor = Colors.grey[700]!;
        icon = Icons.info;
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: backgroundColor.withValues(alpha: 0.3),
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Icon(icon, color: Colors.white, size: 32),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      tr(
                        '{type} ALERT',
                      ).replaceAll('{type}', alertType.toUpperCase()),
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                    if (severity == 'high') ...[
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.red,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          tr('HIGH'),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  message,
                  style: const TextStyle(color: Colors.white, fontSize: 13),
                ),
              ],
            ),
          ),
          IconButton(
            icon: const Icon(Icons.close, color: Colors.white),
            onPressed: () => _dismissWeatherAlert(),
          ),
        ],
      ),
    );
  }

  /// Build Live Activity Dashboard
  Widget _buildActivityDashboard() {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.dashboard, color: Color(0xFF2E7D32)),
                const SizedBox(width: 8),
                Text(
                  tr('Live Activity'),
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
                _buildStatItem(
                  tr('Plants'),
                  _activityStats['totalPlants'] ?? 0,
                  Icons.eco, // Changed from local_florist to eco (more filled)
                  const Color(0xFF2E7D32),
                ),
                _buildStatItem(
                  tr('Active'),
                  _activityStats['activeReminders'] ?? 0,
                  Icons
                      .notifications_active, // Changed from notifications to notifications_active (more filled)
                  const Color(0xFFF57C00),
                ),
                _buildStatItem(
                  tr('Pending'),
                  _activityStats['pendingTasks'] ?? 0,
                  Icons
                      .schedule, // Changed from pending_actions to schedule (more filled)
                  const Color(0xFF6A1B9A),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  /// Build Stat Item
  Widget _buildStatItem(String label, int value, IconData icon, Color color) {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: color, size: 28),
        ),
        const SizedBox(height: 8),
        Text(
          '$value',
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
        Text(label, style: TextStyle(fontSize: 12, color: Colors.grey[600])),
      ],
    );
  }

  /// Build Community Activity Feed
  Widget _buildCommunityActivityFeed() {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.people, color: Color(0xFF00897B)),
                const SizedBox(width: 8),
                Text(
                  tr('Community Activity'),
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            ...(_communityActivity.take(3).map((activity) {
              final icon = _getActivityIcon(activity['type'] ?? '');
              final message = activity['message'] ?? '';
              final timestamp = activity['timestamp'];
              final timeAgo = timestamp != null
                  ? _getTimeAgo((timestamp as Timestamp).toDate())
                  : '';

              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  children: [
                    Icon(icon, size: 20, color: Colors.grey[600]),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        message,
                        style: const TextStyle(fontSize: 13),
                      ),
                    ),
                    Text(
                      timeAgo,
                      style: TextStyle(fontSize: 11, color: Colors.grey[500]),
                    ),
                  ],
                ),
              );
            }).toList()),
          ],
        ),
      ),
    );
  }

  /// Get Activity Icon
  IconData _getActivityIcon(String type) {
    switch (type) {
      case 'harvest':
        return Icons.agriculture;
      case 'recipe':
        return Icons.restaurant_menu;
      case 'watering':
        return Icons.water_drop;
      case 'journal':
        return Icons.auto_stories;
      default:
        return Icons.circle;
    }
  }

  /// Get Time Ago
  String _getTimeAgo(DateTime dateTime) {
    final now = DateTime.now();
    final difference = now.difference(dateTime);

    if (difference.inMinutes < 1) {
      return tr('Just now');
    } else if (difference.inMinutes < 60) {
      return tr(
        '{minutes}m ago',
      ).replaceAll('{minutes}', difference.inMinutes.toString());
    } else if (difference.inHours < 24) {
      return tr(
        '{hours}h ago',
      ).replaceAll('{hours}', difference.inHours.toString());
    } else {
      return tr(
        '{days}d ago',
      ).replaceAll('{days}', difference.inDays.toString());
    }
  }

  /// Dismiss Weather Alert
  Future<void> _dismissWeatherAlert() async {
    if (_weatherAlert['id'] != null) {
      try {
        await _firestore
            .collection('home_gardening')
            .doc('weather')
            .collection('alerts')
            .doc(_weatherAlert['id'])
            .update({
              'dismissed': true,
              'dismissedAt': FieldValue.serverTimestamp(),
            });
      } catch (e) {
        debugPrint('Error dismissing alert: $e');
      }
    }
  }

  Widget _buildFeatureCard(
    BuildContext context,
    String title,
    IconData icon,
    Color color,
    VoidCallback onTap, {
    int? badge,
    double? progress,
  }) {
    return Card(
      elevation: 4,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Stack(
          children: [
            Positioned.fill(
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [color, color.withValues(alpha: 0.7)],
                  ),
                ),
              ),
            ),
            Positioned.fill(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Icon(icon, size: 64, color: Colors.white),
                    const SizedBox(height: 12),
                    Text(
                      title,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    // Progress indicator
                    if (progress != null && progress > 0) ...[
                      const SizedBox(height: 8),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 24),
                        child: Column(
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(4),
                              child: LinearProgressIndicator(
                                value: progress / 100,
                                backgroundColor: Colors.white30,
                                valueColor: const AlwaysStoppedAnimation<Color>(
                                  Colors.white,
                                ),
                                minHeight: 4,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${progress.toInt()}%',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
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
            // Badge indicator
            if (badge != null && badge > 0)
              Positioned(
                top: 8,
                right: 8,
                child: Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: Colors.red,
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.3),
                        blurRadius: 4,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  constraints: const BoxConstraints(
                    minWidth: 24,
                    minHeight: 24,
                  ),
                  child: Center(
                    child: Text(
                      badge > 99 ? '99+' : '$badge',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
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
}
