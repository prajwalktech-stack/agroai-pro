// Three-tier translation: Google Translation API → Azure Translation API → Offline Static Translations

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '/app/local_store.dart';
import '/services/translation/translation_mixin.dart';
import '../user_profiles/user_profiles_screen.dart';
import '../chatbot/services/gemini_service.dart';
import 'dart:async';
import 'dart:developer' as developer;

// Data model for alerts and severity
enum _Severity { critical, high, medium, low }

class _Alert {
  const _Alert({
    required this.category,
    required this.title,
    required this.message,
    required this.time,
    required this.severity,
    required this.color,
  });
  final String category;
  final String title;
  final String message;
  final String time;
  final _Severity severity;
  final Color color;

  String tr(String text) => text;
}

/// Smart Notifications — AgroAI Pro
/// Mobile-first, scroll-down screen with sections:
/// - Summary strip
/// - Quick toggles
/// - Subscriptions (per-crop, weather, market)
/// - Channels & Location
/// - Quiet Hours & Daily Digest
/// - Recent alerts feed
class SmartNotificationsScreen extends StatefulWidget {
  const SmartNotificationsScreen({super.key});
  @override
  State<SmartNotificationsScreen> createState() =>
      _SmartNotificationsScreenState();
}

class _SmartNotificationsScreenState extends State<SmartNotificationsScreen>
    with TranslationMixin {
  // Preferences
  bool _notificationsOn = true;
  bool _aiGrouping = false;
  bool _criticalOnly = false;
  bool _hideFeedWhenOff = false;
  final Set<String> _selectedCategories = <String>{};

  // Subscription toggles
  bool _cropHealthAlerts = true;
  bool _weatherAlerts = true;
  bool _marketPriceAlerts = true;
  bool _taskReminders = true;

  // Channel toggles
  bool _pushNotifications = true;
  bool _smsNotifications = false;
  bool _emailNotifications = true;

  // Real-time alerts data
  List<_Alert> _allAlerts = <_Alert>[];
  bool _loading = true;
  String _userId = 'guest';
  StreamSubscription<QuerySnapshot>? _alertsSubscription;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  static const _kPrefNotificationsOn = 'pref_notifications_on';
  static const _kPrefAiGrouping = 'pref_ai_grouping';
  static const _kPrefCriticalOnly = 'pref_critical_only';
  static const _kPrefSelectedCategories = 'pref_selected_categories';
  static const _kPrefHideFeedWhenOff = 'pref_hide_feed_when_off';
  static const _kPrefCropHealthAlerts = 'pref_crop_health_alerts';
  static const _kPrefWeatherAlerts = 'pref_weather_alerts';
  static const _kPrefMarketPriceAlerts = 'pref_market_price_alerts';
  static const _kPrefTaskReminders = 'pref_task_reminders';
  static const _kPrefPushNotifications = 'pref_push_notifications';
  static const _kPrefSmsNotifications = 'pref_sms_notifications';
  static const _kPrefEmailNotifications = 'pref_email_notifications';

  @override
  void initState() {
    super.initState();
    _preloadSmartNotificationsTranslations();
    _loadUserInfo();
    _loadPrefs();
    _listenToRealTimeAlerts();
  }

  void _preloadSmartNotificationsTranslations() {
    preloadTranslations([
      // Screen title & actions
      'Smart Notifications', 'Notifications', 'Alerts', 'Updates',
      'Refresh alerts', 'Refresh', 'Reload', 'Update alerts',

      // Summary strip (3 metrics)
      'Unread', 'Unread Alerts', 'New Alerts', 'Not Read',
      'Critical', 'Critical Alerts', 'Urgent', 'High Priority',
      'Price', 'Price Alerts', 'Market Alerts', 'Price Updates',

      // Quick toggles (3 main toggles)
      'Notifications On', 'Turn On Notifications', 'Enable Notifications',
      'Notify', 'Enable', 'On', 'Active',
      'AI Grouping', 'Group Alerts', 'Smart Grouping', 'Auto Group',
      'Group', 'Grouped', 'Smart Group', 'AI Group',
      'Critical Only', 'Only Critical', 'Urgent Only', 'High Priority Only',
      'Critical', 'Urgent', 'Important', 'Priority',

      // Alert subscriptions (4 subscription types)
      'Alert Subscriptions',
      'Subscriptions',
      'Subscribe to',
      'Manage Subscriptions',
      'Crop Health Alerts', 'Crop Health', 'Plant Health', 'Crop Alerts',
      'Pests, diseases, nutrient issues', 'Pest alerts', 'Disease alerts',
      'Weather Alerts',
      'Weather Updates',
      'Climate Alerts',
      'Weather Notifications',
      'Rain, heatwave, frost, wind', 'Weather conditions', 'Climate warnings',
      'Market Price Alerts', 'Price Alerts', 'Market Updates', 'Price Changes',
      'Price surges/dips and Mandi prices', 'Price movements', 'Market prices',
      'Task Reminders', 'Reminders', 'Farm Tasks', 'Activity Reminders',
      'Sowing, irrigation, fertilization',
      'Farm activities',
      'Agricultural tasks',

      // Subscription categories
      'Pests', 'Diseases', 'Nutrient Issues', 'Deficiencies',
      'Rain', 'Rainfall', 'Heatwave', 'Heat', 'Frost', 'Cold', 'Wind', 'Storm',
      'Price Surge', 'Price Dip', 'Price Drop', 'Price Rise',
      'Mandi Prices', 'Market Prices', 'Wholesale Prices',
      'Sowing',
      'Planting',
      'Irrigation',
      'Watering',
      'Fertilization',
      'Fertilizer',

      // Channels (3 channel types)
      'Channels', 'Notification Channels', 'Delivery Channels', 'How to notify',
      'Push', 'Push Notifications', 'App Notifications', 'Mobile Notifications',
      'SMS', 'Text Messages', 'SMS Alerts', 'Mobile SMS',
      'Email', 'Email Notifications', 'Email Alerts', 'E-mail',

      // Location & Fields
      'Location & Fields', 'Location', 'Fields', 'Farm Location',
      'Farm/Location', 'Farm', 'Location', 'Farm Area',
      'All Farms', 'All Locations', 'Every Farm', 'All Areas',
      'Farm A', 'Farm B', 'Farm C', 'Farm 1', 'Farm 2',
      'Field', 'Fields', 'Plot', 'Land',
      'All Fields', 'All Plots', 'Every Field', 'All Land',
      'Field 1', 'Field 2', 'Field 3', 'Plot 1', 'Plot 2',

      // Quiet hours & DND
      'Quiet Hours', 'Do Not Disturb', 'Silent Hours', 'Mute Hours',
      'Start', 'Start Time', 'Begin', 'From',
      'End', 'End Time', 'Until', 'To',
      'Mute non-critical', 'Mute Normal', 'Silence non-urgent',
      'Allow alarms', 'Allow Critical', 'Allow Urgent', 'Critical Allowed',

      // Daily/Weekly Digest
      'Daily/Weekly Digest', 'Digest', 'Summary', 'Report',
      'Frequency', 'How Often', 'Schedule', 'Period',
      'Daily', 'Every Day', 'Each Day', 'Per Day',
      'Weekly', 'Every Week', 'Each Week', 'Per Week',
      'Delivery time', 'Send Time', 'Time', 'When to send',
      'Preview', 'Sample', 'Example', 'Demo',
      'Today: 2 weather alerts, 1 crop health alert, 1 market price spike.',
      'Summary of today', 'Daily summary', 'Digest preview',

      // Recent alerts section
      'Recent Alerts', 'Recent Notifications', 'Latest Alerts', 'New Alerts',
      'Reset filters', 'Clear filters', 'Remove filters', 'Reset',
      'Grouped alerts', 'Alert groups', 'Grouped by category',
      '…and', 'and', 'plus', 'with',
      'more', 'more alerts', 'additional', 'others',
      'Mark all read', 'Read all', 'Mark all as read', 'Clear all',
      'Snooze group', 'Snooze all', 'Delay group', 'Postpone',

      // Alert actions
      'Mark read', 'Mark as read', 'Read', 'Acknowledge',
      'Snooze 1h', 'Snooze', 'Delay', 'Remind later',
      'Dismiss', 'Delete', 'Remove', 'Clear',
      'Read', 'Viewed', 'Seen', 'Acknowledged',
      '1h', '1 hour', 'one hour', 'hour',

      // Notifications off state
      'Notifications are turned off. Turn them on to view and interact with alerts.',
      'Notifications disabled',
      'Alerts are off',
      'Enable notifications to see alerts',
      'Turn on', 'Enable', 'Turn On Notifications', 'Activate',
      'Hide feed when notifications are off', 'Hide when disabled',
      'Hide feed', 'Hide alerts', 'Don\'t show alerts when off',

      // Dropdowns & filters
      'Crop', 'Crop Type', 'Select Crop', 'Choose Crop',
      'All Crops', 'Every Crop', 'All Plants', 'All Types',
      'Tomato', 'Rice', 'Cotton', 'Wheat', 'Onion', 'Potato',
      'Severity', 'Priority', 'Importance', 'Level',
      'Medium', 'Medium Priority', 'Normal', 'Moderate',
      'High', 'High Priority', 'Important', 'Urgent',
      'Low', 'Low Priority', 'Minor', 'Less Important',
      'Price (₹)', 'Price', 'Cost', 'Rate',
      'Mandi Price', 'Market Price', 'Wholesale Price',
      'Weather based', 'Weather Alert', 'Climate Alert',

      // Alert categories
      'General', 'General Alerts', 'Miscellaneous', 'Other',
      'Alert', 'Notification', 'Update', 'Message',
      'Weather', 'Climate', 'Weather Update', 'Weather Alert',
      'Market', 'Market Update', 'Price Update', 'Market Alert',
      'Crop Health', 'Plant Health', 'Crop Alert', 'Health Alert',
      'Pest Alert', 'Disease Alert', 'Nutrient Alert',
      'Task', 'Reminder', 'Activity', 'To Do',

      // Time references
      'Alert snoozed for', 'Snoozed for', 'Delayed for', 'Remind in',
      'hour', 'hours', 'hr', 'hrs', 'h',
      'minute', 'minutes', 'min', 'mins', 'm',
      'day', 'days', 'd',
      'week', 'weeks', 'wk', 'wks',
      'Alert dismissed', 'Alert deleted', 'Alert removed', 'Dismissed',
      'Just now', 'Now', 'Right now', 'Moments ago',
      'ago', 'back', 'earlier', 'before',

      // Snackbar & toast messages
      'Opened in', 'Opening', 'Launched', 'Redirecting to',
      'Success', 'Done', 'Complete', 'Completed',
      'Error', 'Failed', 'Could not', 'Unable to',

      // Status messages
      'Loading...', 'Please wait...', 'Loading alerts',
      'Refreshing...', 'Updating...', 'Syncing...',
      'No alerts', 'No notifications', 'All clear', 'No new alerts',
      'All caught up', 'No new updates', 'Everything is up to date',

      // Subscription card details
      'Subscribe', 'Unsubscribe', 'Enable', 'Disable',
      'Enabled', 'Disabled', 'On', 'Off', 'Active', 'Inactive',
      'Get alerts for', 'Receive notifications', 'Be notified about',

      // Weather alert types
      'Heavy Rain', 'Light Rain', 'Drizzle', 'Shower',
      'Thunderstorm', 'Lightning', 'Storm', 'Cyclone',
      'Heat Wave', 'Hot Weather', 'High Temperature', 'Extreme Heat',
      'Cold Wave', 'Frost', 'Freezing', 'Cold',
      'Strong Wind', 'High Wind', 'Gale', 'Windy',
      'Fog', 'Mist', 'Haze', 'Poor Visibility',
      'Drought', 'Dry Spell', 'Water Shortage',
      'Flood', 'Heavy Flooding', 'Waterlogging',

      // Crop health alert types
      'Aphids', 'Whiteflies', 'Caterpillars', 'Beetles',
      'Leaf Spot', 'Blight', 'Rust', 'Mildew', 'Wilt',
      'Nitrogen Deficiency', 'Phosphorus Deficiency', 'Potassium Deficiency',
      'Iron Deficiency', 'Magnesium Deficiency', 'Calcium Deficiency',
      'Yellowing', 'Wilting', 'Browning', 'Leaf Drop',

      // Market alert types
      'Price Increase', 'Price Decrease', 'Price Change',
      'High Demand', 'Low Demand', 'Supply Shortage', 'Surplus',
      'Best Time to Sell', 'Good Price', 'Fair Price',
      'Market Open', 'Market Closed', 'Trading Hours',

      // Task reminder types
      'Sowing Due', 'Planting Time', 'Time to Sow',
      'Irrigation Due', 'Watering Required', 'Time to Water',
      'Fertilization Due', 'Apply Fertilizer', 'Feed Crops',
      'Harvest Ready', 'Time to Harvest', 'Harvest Soon',
      'Pest Control', 'Apply Pesticide', 'Spray Required',
      'Pruning', 'Trimming', 'Cut Back',
      'Weeding', 'Remove Weeds', 'Weed Control',

      // Alert severity levels
      'Critical Alert', 'Urgent Alert', 'Emergency',
      'High Priority Alert', 'Important Alert', 'Warning',
      'Medium Priority Alert', 'Normal Alert', 'Information',
      'Low Priority Alert', 'Minor Alert', 'Notice',

      // Actions & buttons
      'View', 'View Details', 'See More', 'Details',
      'Open', 'Open Alert', 'Read Alert', 'Check',
      'Ignore', 'Skip', 'Cancel', 'Close',
      'Save', 'Apply', 'Confirm', 'OK',
      'Settings', 'Preferences', 'Configure', 'Manage',
      'Filter', 'Sort', 'Search', 'Find',

      // Settings & preferences
      'Notification Settings', 'Alert Settings', 'Preferences',
      'Sound', 'Vibration', 'LED', 'Banner',
      'Lock Screen', 'Home Screen', 'Status Bar',
      'Badge', 'Count', 'Icon Badge', 'App Badge',

      // Grouping & organization
      'Group by Category', 'Group by Time', 'Group by Priority',
      'Sort by Time', 'Sort by Priority', 'Sort by Category',
      'Newest First', 'Oldest First', 'Most Important First',

      // Delivery options
      'Instant', 'Immediately', 'Real-time', 'Right Away',
      'Batched', 'Grouped', 'Combined', 'Bundled',
      'Scheduled', 'At Specific Time', 'Timed', 'Set Time',

      // Notification format
      'Summary', 'Detailed', 'Brief', 'Complete',
      'Title Only', 'Full Message', 'Compact', 'Expanded',

      // Privacy & data
      'Private', 'Public', 'Shared', 'Personal',
      'Sensitive', 'Confidential', 'Hidden', 'Visible',
      'Synced', 'Local Only', 'Cloud Backup', 'Offline',

      // Advanced options
      'Advanced', 'Expert', 'More Options', 'Additional Settings',
      'Custom', 'Customize', 'Personalize', 'Configure',
      'Automation', 'Auto', 'Smart', 'AI-Powered',

      // Help & support
      'Help', 'Support', 'Guide', 'Tutorial',
      'FAQ', 'Tips', 'Learn More', 'How To',
      'Troubleshoot', 'Problem', 'Issue', 'Contact Support',

      // Analytics & insights
      'Statistics', 'Stats', 'Analytics', 'Insights',
      'Trends', 'Patterns', 'History', 'Past Alerts',
      'Report', 'Summary Report', 'Analysis', 'Overview',

      // Connectivity & sync
      'Online', 'Offline', 'Connected', 'Disconnected',
      'Syncing', 'Sync Complete', 'Sync Failed', 'Retry Sync',
      'Network Error', 'Connection Lost', 'No Internet',

      // Permissions
      'Permission Required', 'Grant Permission', 'Allow Access',
      'Notification Permission', 'Location Permission', 'Storage Permission',
      'Denied', 'Granted', 'Allowed', 'Blocked',

      // Batch operations
      'Select All', 'Deselect All', 'Select Multiple',
      'Bulk Action', 'Apply to All', 'Mass Update',
      'Delete All', 'Archive All', 'Mark All',

      // Archive & history
      'Archive', 'Archived', 'Archived Alerts', 'Old Alerts',
      'History', 'Past Notifications', 'Previous Alerts',
      'Restore', 'Unarchive', 'Bring Back',

      // Export & share
      'Export', 'Download', 'Save As', 'Export Data',
      'Share', 'Send', 'Forward', 'Share Alerts',
      'PDF', 'CSV', 'Excel', 'Report',

      // Mute & unmute
      'Mute', 'Muted', 'Unmute', 'Sound Off', 'Sound On',
      'Silence', 'Silenced', 'Quiet', 'Do Not Disturb',

      // Badge & indicators
      'New', 'Unread', 'Updated', 'Changed',
      'Read', 'Seen', 'Viewed', 'Opened',
      'Pending', 'In Progress', 'Processing', 'Waiting',

      // Common phrases
      'Yes', 'No', 'OK', 'Cancel', 'Confirm',
      'Save', 'Delete', 'Edit', 'Update', 'Add',
      'Remove', 'Clear', 'Reset', 'Undo',
      'Next', 'Previous', 'Continue', 'Skip',
      'Done', 'Finish', 'Complete', 'Submit',

      // Units & measurements
      '°C', '°F', 'Celsius', 'Fahrenheit',
      'mm', 'cm', 'inch', 'millimeter',
      'km/h', 'mph', 'speed', 'wind speed',
      '%', 'percent', 'percentage',

      // Currency
      '₹', 'Rs', 'Rupees', 'INR',
      'Price', 'Cost', 'Value', 'Amount',

      // Date & time formats
      'AM', 'PM', 'Morning', 'Afternoon', 'Evening', 'Night',
      'Today', 'Yesterday', 'Tomorrow',
      'This Week', 'Last Week', 'Next Week',
      'This Month', 'Last Month', 'Next Month',
      'Monday',
      'Tuesday',
      'Wednesday',
      'Thursday',
      'Friday',
      'Saturday',
      'Sunday',
      'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun',

      // Navigation
      'Home', 'Back', 'Menu', 'More', 'Options',
      'Profile', 'Settings', 'About', 'Info',
    ]);
    debugPrint('✅ Smart Notifications Screen: All translations preloaded');
  }

  void _loadUserInfo() {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      _userId = user.uid;
    } else {
      _userId = 'guest_${DateTime.now().millisecondsSinceEpoch}';
    }
  }

  @override
  void dispose() {
    _alertsSubscription?.cancel();
    super.dispose();
  }

  // Listen to real-time alerts from Firebase
  void _listenToRealTimeAlerts() {
    developer.log('📡 Starting real-time alerts listener for user: $_userId');

    setState(() => _loading = true);

    _alertsSubscription = _firestore
        .collection('notifications')
        .doc(_userId)
        .collection('alerts')
        .orderBy('timestamp', descending: true)
        .limit(50)
        .snapshots()
        .listen(
          (snapshot) {
            developer.log(
              '✅ Received ${snapshot.docs.length} alerts from Firebase',
            );

            final alerts = <_Alert>[];
            for (final doc in snapshot.docs) {
              try {
                final data = doc.data();
                alerts.add(
                  _Alert(
                    category: data['category'] as String? ?? tr('General'),
                    title: data['title'] as String? ?? tr('Alert'),
                    message: data['message'] as String? ?? '',
                    time: _formatTime(data['timestamp'] as Timestamp?),
                    severity: _severityFromString(
                      data['severity'] as String? ?? 'low',
                    ),
                    color: Color(data['color'] as int? ?? 0xFF66BB6A),
                  ),
                );
              } catch (e) {
                developer.log('❌ Error parsing alert: $e');
              }
            }

            setState(() {
              _allAlerts = alerts;
              _loading = false;
            });

            // Generate AI alerts if enabled and no alerts exist
            if (alerts.isEmpty) {
              _generateSampleAlerts();
            }
          },
          onError: (error) {
            developer.log('❌ Error listening to alerts: $error');
            setState(() => _loading = false);
            // Fallback to sample data
            _generateSampleAlerts();
          },
        );
  }

  String _formatTime(Timestamp? timestamp) {
    if (timestamp == null) return 'Just now';

    final now = DateTime.now();
    final date = timestamp.toDate();
    final diff = now.difference(date);

    if (diff.inMinutes < 1) return tr('Just now');
    if (diff.inMinutes < 60) return '${diff.inMinutes} ${tr('min')}';
    if (diff.inHours < 24) return '${diff.inHours} ${tr('hr')}';
    if (diff.inDays < 7) return '${diff.inDays} ${tr('days')}';
    return '${date.day}/${date.month}';
  }

  // Generate sample alerts using AI and save to Firebase
  Future<void> _generateSampleAlerts() async {
    developer.log('🤖 Generating AI-powered sample alerts');

    try {
      final profileJson = await LocalStore.loadProfile();
      String location = 'your area';

      if (profileJson != null) {
        final profile = UserProfile.fromJson(profileJson);
        location = '${profile.village}, ${profile.district}';
      }

      final geminiService = GeminiService();

      // Load and set user language
      try {
        final prefs = await SharedPreferences.getInstance();
        final languageCode = prefs.getString('selected_language') ?? 'en';
        geminiService.setLanguage(languageCode);
        debugPrint(
          '🌐 SMART NOTIFICATIONS: GeminiService language set to: $languageCode',
        );
      } catch (e) {
        debugPrint('⚠️ SMART NOTIFICATIONS: Failed to set language: $e');
      }

      geminiService.startNewChat();

      final aiResponse = await geminiService.sendChatMessage(
        'Generate 5 realistic agricultural alerts for a farmer in $location. '
        'Include: 1 weather alert, 1 crop health alert, 1 market price alert, 1 pest alert, 1 task reminder. '
        'Format each as: CATEGORY|TITLE|MESSAGE|SEVERITY(critical/high/medium/low). '
        'Keep messages practical and actionable.',
      );

      developer.log('📝 AI generated alerts: $aiResponse');

      // Parse AI response and create alerts
      final lines = aiResponse
          .split('\n')
          .where((l) => l.contains('|'))
          .toList();
      final batch = _firestore.batch();

      for (int i = 0; i < lines.length && i < 5; i++) {
        final parts = lines[i].split('|');
        if (parts.length >= 4) {
          final docRef = _firestore
              .collection('notifications')
              .doc(_userId)
              .collection('alerts')
              .doc();

          final alertData = {
            'category': parts[0].trim(),
            'title': parts[1].trim(),
            'message': parts[2].trim(),
            'severity': parts[3].trim().toLowerCase(),
            'timestamp': FieldValue.serverTimestamp(),
            'color': _getColorForCategory(parts[0].trim()),
            'read': false,
          };

          batch.set(docRef, alertData);
        }
      }

      await batch.commit();
      developer.log('✅ Sample alerts saved to Firebase');
    } catch (e) {
      developer.log('❌ Error generating AI alerts: $e');
      // Fallback to hardcoded alerts
      _createHardcodedAlerts();
    }
  }

  int _getColorForCategory(String category) {
    final lowerCategory = category.toLowerCase();
    if (lowerCategory.contains('weather')) return 0xFFFFA726; // orange
    if (lowerCategory.contains('market')) return 0xFF66BB6A; // green
    if (lowerCategory.contains('crop') || lowerCategory.contains('health')) {
      return 0xFFEF5350; // red
    }
    if (lowerCategory.contains('pest')) return 0xFFFF7043; // deep orange
    return 0xFF42A5F5; // blue
  }

  Future<void> _createHardcodedAlerts() async {
    final alerts = [
      {
        'category': 'Weather',
        'title': 'Heatwave warning in your area',
        'message':
            'Temperature expected to reach 41°C. Irrigate early morning and apply mulch.',
        'severity': 'critical',
        'color': 0xFFFFA726,
      },
      {
        'category': 'Market',
        'title': 'Price increase detected',
        'message':
            'Tomato prices up 12% in nearby mandi. Good time to sell mature crops.',
        'severity': 'high',
        'color': 0xFF66BB6A,
      },
      {
        'category': 'Crop Health',
        'title': 'Pest alert for your region',
        'message':
            'Increased aphid activity reported. Inspect crops and apply neem oil if needed.',
        'severity': 'medium',
        'color': 0xFFEF5350,
      },
    ];

    final batch = _firestore.batch();
    for (final alert in alerts) {
      final docRef = _firestore
          .collection('notifications')
          .doc(_userId)
          .collection('alerts')
          .doc();

      batch.set(docRef, {
        ...alert,
        'timestamp': FieldValue.serverTimestamp(),
        'read': false,
      });
    }

    await batch.commit();
  }

  Future<void> _loadPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _notificationsOn = prefs.getBool(_kPrefNotificationsOn) ?? true;
      _aiGrouping = prefs.getBool(_kPrefAiGrouping) ?? false;
      _criticalOnly = prefs.getBool(_kPrefCriticalOnly) ?? false;
      _hideFeedWhenOff = prefs.getBool(_kPrefHideFeedWhenOff) ?? false;
      final cats = prefs.getStringList(_kPrefSelectedCategories) ?? <String>[];
      _selectedCategories
        ..clear()
        ..addAll(cats);
      _cropHealthAlerts = prefs.getBool(_kPrefCropHealthAlerts) ?? true;
      _weatherAlerts = prefs.getBool(_kPrefWeatherAlerts) ?? true;
      _marketPriceAlerts = prefs.getBool(_kPrefMarketPriceAlerts) ?? true;
      _taskReminders = prefs.getBool(_kPrefTaskReminders) ?? true;
      _pushNotifications = prefs.getBool(_kPrefPushNotifications) ?? true;
      _smsNotifications = prefs.getBool(_kPrefSmsNotifications) ?? false;
      _emailNotifications = prefs.getBool(_kPrefEmailNotifications) ?? true;
    });
  }

  Future<void> _savePrefs() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kPrefNotificationsOn, _notificationsOn);
    await prefs.setBool(_kPrefAiGrouping, _aiGrouping);
    await prefs.setBool(_kPrefCriticalOnly, _criticalOnly);
    await prefs.setBool(_kPrefHideFeedWhenOff, _hideFeedWhenOff);
    await prefs.setStringList(
      _kPrefSelectedCategories,
      _selectedCategories.toList(),
    );
    await prefs.setBool(_kPrefCropHealthAlerts, _cropHealthAlerts);
    await prefs.setBool(_kPrefWeatherAlerts, _weatherAlerts);
    await prefs.setBool(_kPrefMarketPriceAlerts, _marketPriceAlerts);
    await prefs.setBool(_kPrefTaskReminders, _taskReminders);
    await prefs.setBool(_kPrefPushNotifications, _pushNotifications);
    await prefs.setBool(_kPrefSmsNotifications, _smsNotifications);
    await prefs.setBool(_kPrefEmailNotifications, _emailNotifications);
  }

  void _toggleNotifications() {
    setState(() => _notificationsOn = !_notificationsOn);
    _savePrefs();
  }

  void _toggleAiGrouping() {
    setState(() => _aiGrouping = !_aiGrouping);
    _savePrefs();
  }

  void _toggleCriticalOnly() {
    setState(() => _criticalOnly = !_criticalOnly);
    _savePrefs();
  }

  void _toggleHideFeedWhenOff(bool v) {
    setState(() => _hideFeedWhenOff = v);
    _savePrefs();
  }

  void _toggleCropHealthAlerts(bool value) {
    setState(() => _cropHealthAlerts = value);
    _savePrefs();
  }

  void _toggleWeatherAlerts(bool value) {
    setState(() => _weatherAlerts = value);
    _savePrefs();
  }

  void _toggleMarketPriceAlerts(bool value) {
    setState(() => _marketPriceAlerts = value);
    _savePrefs();
  }

  void _toggleTaskReminders(bool value) {
    setState(() => _taskReminders = value);
    _savePrefs();
  }

  void _togglePushNotifications(bool value) {
    setState(() => _pushNotifications = value);
    _savePrefs();
  }

  void _toggleSmsNotifications(bool value) {
    setState(() => _smsNotifications = value);
    _savePrefs();
  }

  void _toggleEmailNotifications(bool value) {
    setState(() => _emailNotifications = value);
    _savePrefs();
  }

  void _toggleCategory(String category) {
    setState(() {
      if (_selectedCategories.contains(category)) {
        _selectedCategories.remove(category);
      } else {
        _selectedCategories.add(category);
      }
    });
    _savePrefs();
  }

  List<_Alert> _filteredAlerts() {
    Iterable<_Alert> alerts = _allAlerts;
    // Filter by categories if any selected
    if (_selectedCategories.isNotEmpty) {
      alerts = alerts.where((a) => _selectedCategories.contains(a.category));
    }
    // Filter by severity if critical only
    if (_criticalOnly) {
      alerts = alerts.where((a) => a.severity == _Severity.critical);
    }
    return alerts.toList();
  }

  // Mark alert as read
  Future<void> _markAlertAsRead(String category, String title) async {
    try {
      final querySnapshot = await _firestore
          .collection('notifications')
          .doc(_userId)
          .collection('alerts')
          .where('category', isEqualTo: category)
          .where('title', isEqualTo: title)
          .limit(1)
          .get();

      if (querySnapshot.docs.isNotEmpty) {
        await querySnapshot.docs.first.reference.update({'read': true});
        developer.log('✅ Marked alert as read: $title');
      }
    } catch (e) {
      developer.log('❌ Error marking alert as read: $e');
    }
  }

  // Snooze alert (delete for now, can implement snooze logic later)
  Future<void> _snoozeAlert(
    String category,
    String title,
    Duration duration,
  ) async {
    try {
      final querySnapshot = await _firestore
          .collection('notifications')
          .doc(_userId)
          .collection('alerts')
          .where('category', isEqualTo: category)
          .where('title', isEqualTo: title)
          .limit(1)
          .get();

      if (querySnapshot.docs.isNotEmpty) {
        await querySnapshot.docs.first.reference.update({
          'snoozedUntil': Timestamp.fromDate(DateTime.now().add(duration)),
        });
        developer.log('⏰ Snoozed alert for ${duration.inHours}h: $title');

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                '${tr('Alert snoozed for')} ${duration.inHours} ${duration.inHours > 1 ? tr('hours') : tr('hour')}',
              ),
              duration: const Duration(seconds: 2),
            ),
          );
        }
      }
    } catch (e) {
      developer.log('❌ Error snoozing alert: $e');
    }
  }

  // Delete/mute alert
  Future<void> _deleteAlert(String category, String title) async {
    try {
      final querySnapshot = await _firestore
          .collection('notifications')
          .doc(_userId)
          .collection('alerts')
          .where('category', isEqualTo: category)
          .where('title', isEqualTo: title)
          .limit(1)
          .get();

      if (querySnapshot.docs.isNotEmpty) {
        await querySnapshot.docs.first.reference.delete();
        developer.log('🗑️ Deleted alert: $title');

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(tr('Alert dismissed')),
              duration: Duration(seconds: 2),
            ),
          );
        }
      }
    } catch (e) {
      developer.log('❌ Error deleting alert: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final filtered = _filteredAlerts();
    final categories = {for (final a in _allAlerts) a.category: a.color};

    // Group if AI grouping is enabled
    final List<Widget> alertsWidgets;
    if (_aiGrouping) {
      final Map<String, List<_Alert>> byCat = {};
      for (final a in filtered) {
        byCat.putIfAbsent(a.category, () => <_Alert>[]).add(a);
      }
      alertsWidgets = [
        for (final entry in byCat.entries)
          _GroupedAlertCard(
            category: entry.key,
            time: entry.value.first.time,
            color: entry.value.first.color,
            count: entry.value.length,
            titles: entry.value.map((e) => e.title).toList(),
          ),
      ];
    } else {
      alertsWidgets = [
        for (final a in filtered)
          _AlertCard(
            category: a.category,
            title: a.title,
            message: a.message,
            time: a.time,
            color: a.color,
          ),
      ];
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(tr('Smart Notifications')),
        actions: [
          // Refresh button
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: tr('Refresh alerts'),
            onPressed: () {
              // Trigger refresh by canceling and restarting subscription
              final state = context
                  .findAncestorStateOfType<_SmartNotificationsScreenState>();
              state?._listenToRealTimeAlerts();
            },
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          // Reload alerts
          _listenToRealTimeAlerts();
          await Future.delayed(const Duration(milliseconds: 500));
        },
        child: SingleChildScrollView(
          key: const ValueKey('smart_notifications_scroll'),
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.all(
            MediaQuery.of(context).size.width < 600 ? 8 : 12,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const _SummaryStrip(),
              const SizedBox(height: 12),
              _QuickToggles(
                notificationsOn: _notificationsOn,
                aiGrouping: _aiGrouping,
                criticalOnly: _criticalOnly,
                onToggleNotifications: _toggleNotifications,
                onToggleAiGrouping: _toggleAiGrouping,
                onToggleCriticalOnly: _toggleCriticalOnly,
              ),
              const SizedBox(height: 16),
              _SubscriptionsSection(
                key: const ValueKey('subscriptions_section'),
              ),
              const SizedBox(height: 16),
              _ChannelsAndLocationSection(
                key: const ValueKey('channels_section'),
              ),
              const SizedBox(height: 16),
              const _QuietHoursDigestSection(),
              const SizedBox(height: 16),
              // Hide/dim preference switch
              _HideFeedPrefSwitch(
                value: _hideFeedWhenOff,
                onChanged: _toggleHideFeedWhenOff,
              ),
              const SizedBox(height: 16),
              // Recent alerts header with optional Reset button
              Row(
                children: [
                  _SectionHeader(
                    tr('Recent Alerts'),
                    icon: Icons.notifications_outlined,
                  ),
                  const Spacer(),
                  if (_selectedCategories.isNotEmpty)
                    TextButton(
                      onPressed: () {
                        setState(() => _selectedCategories.clear());
                        _savePrefs();
                      },
                      child: Text(tr('Reset filters')),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              if (_loading)
                const Center(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: CircularProgressIndicator(),
                  ),
                )
              else if (!_notificationsOn && _hideFeedWhenOff)
                _NotificationsOffCard(onTurnOn: _toggleNotifications)
              else ...[
                // Category filter chips (dim/disable if notifications off)
                Opacity(
                  opacity: _notificationsOn ? 1 : .5,
                  child: IgnorePointer(
                    ignoring: !_notificationsOn,
                    child: _CategoryChips(
                      categories: categories,
                      selected: _selectedCategories,
                      onToggle: _toggleCategory,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                // Alerts list (dim/disable if notifications off)
                Opacity(
                  opacity: _notificationsOn ? 1 : .5,
                  child: IgnorePointer(
                    ignoring: !_notificationsOn,
                    child: Column(children: _withSpacing(alertsWidgets)),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
      backgroundColor: theme.colorScheme.surface,
    );
  }
}

class _NotificationsOffCard extends StatefulWidget {
  const _NotificationsOffCard({required this.onTurnOn});
  final VoidCallback onTurnOn;
  @override
  State<_NotificationsOffCard> createState() => _NotificationsOffCardState();
}

class _NotificationsOffCardState extends State<_NotificationsOffCard>
    with TranslationMixin {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          const Icon(Icons.notifications_off_outlined),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              tr(
                'Notifications are turned off. Turn them on to view and interact with alerts.',
              ),
            ),
          ),
          const SizedBox(width: 8),
          FilledButton(onPressed: widget.onTurnOn, child: Text(tr('Turn on'))),
        ],
      ),
    );
  }
}

class _HideFeedPrefSwitch extends StatefulWidget {
  const _HideFeedPrefSwitch({required this.value, required this.onChanged});
  final bool value;
  final ValueChanged<bool> onChanged;
  @override
  State<_HideFeedPrefSwitch> createState() => _HideFeedPrefSwitchState();
}

class _HideFeedPrefSwitchState extends State<_HideFeedPrefSwitch>
    with TranslationMixin {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: theme.colorScheme.outlineVariant.withValues(alpha: .5),
        ),
      ),
      child: Row(
        children: [
          const Icon(Icons.visibility_off_outlined, size: 18),
          const SizedBox(width: 8),
          Expanded(child: Text(tr('Hide feed when notifications are off'))),
          Switch(value: widget.value, onChanged: widget.onChanged),
        ],
      ),
    );
  }
}

_Severity _severityFromString(String s) {
  switch (s.toLowerCase()) {
    case 'critical':
      return _Severity.critical;
    case 'high':
      return _Severity.high;
    case 'medium':
      return _Severity.medium;
    case 'low':
    default:
      return _Severity.low;
  }
}

// ————————————————————————————————————————————————
// Small shared widgets
// ————————————————————————————————————————————————

class _SectionHeader extends StatelessWidget {
  const _SectionHeader(this.title, {this.icon});
  final String title;
  final IconData? icon;

  String tr(String text) => text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    // Note: title is already translated before passing to this widget
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          if (icon != null) ...[
            Icon(icon, size: 18, color: theme.colorScheme.primary),
            const SizedBox(width: 6),
          ],
          Text(
            title,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge(this.text, {this.color});
  final String text;
  final Color? color;

  String tr(String text) => text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color ?? theme.colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(text, style: theme.textTheme.bodySmall),
    );
  }
}

// ————————————————————————————————————————————————
// Summary strip
// ————————————————————————————————————————————————

class _SummaryStrip extends StatefulWidget {
  const _SummaryStrip();
  @override
  State<_SummaryStrip> createState() => _SummaryStripState();
}

class _SummaryStripState extends State<_SummaryStrip> with TranslationMixin {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final state = context
        .findAncestorStateOfType<_SmartNotificationsScreenState>();

    // Calculate real-time stats
    final allAlerts = state?._allAlerts ?? [];
    final unreadCount = allAlerts.length;
    final criticalCount = allAlerts
        .where(
          (a) =>
              a.severity == _Severity.critical || a.severity == _Severity.high,
        )
        .length;
    final priceAlerts = allAlerts
        .where(
          (a) =>
              a.category.toLowerCase().contains('market') ||
              a.category.toLowerCase().contains('price'),
        )
        .length;

    Widget tile(IconData icon, String value, String label, Color c) => Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
        decoration: BoxDecoration(
          color: c.withValues(alpha: .08),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: theme.colorScheme.outlineVariant.withValues(alpha: .5),
          ),
        ),
        child: Column(
          children: [
            Icon(icon, color: c, size: 20),
            const SizedBox(height: 4),
            Text(
              value,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            Text(
              label,
              style: theme.textTheme.bodySmall?.copyWith(fontSize: 10),
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        return Row(
          children: [
            tile(
              Icons.mark_email_unread_outlined,
              '$unreadCount',
              tr('Unread'),
              Colors.blue,
            ),
            const SizedBox(width: 4),
            tile(
              Icons.warning_amber_outlined,
              '$criticalCount',
              tr('Critical'),
              Colors.red,
            ),
            const SizedBox(width: 4),
            tile(Icons.trending_up, '$priceAlerts', tr('Price'), Colors.green),
          ],
        );
      },
    );
  }
}

// ————————————————————————————————————————————————
// Quick toggles
// ————————————————————————————————————————————————

class _QuickToggles extends StatefulWidget {
  const _QuickToggles({
    required this.notificationsOn,
    required this.aiGrouping,
    required this.criticalOnly,
    required this.onToggleNotifications,
    required this.onToggleAiGrouping,
    required this.onToggleCriticalOnly,
  });
  final bool notificationsOn;
  final bool aiGrouping;
  final bool criticalOnly;
  final VoidCallback onToggleNotifications;
  final VoidCallback onToggleAiGrouping;
  final VoidCallback onToggleCriticalOnly;
  @override
  State<_QuickToggles> createState() => _QuickTogglesState();
}

class _QuickTogglesState extends State<_QuickToggles> with TranslationMixin {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    Widget pill({
      required IconData icon,
      required String label,
      required bool selected,
      required VoidCallback onTap,
    }) => InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        decoration: BoxDecoration(
          color: selected
              ? theme.colorScheme.primary.withValues(alpha: .12)
              : theme.colorScheme.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected
                ? theme.colorScheme.primary
                : theme.colorScheme.outlineVariant.withValues(alpha: .6),
          ),
        ),
        child: Wrap(
          alignment: WrapAlignment.center,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 8,
          runSpacing: 4,
          children: [
            Icon(
              icon,
              size: 18,
              color: selected
                  ? theme.colorScheme.primary
                  : theme.iconTheme.color,
            ),
            Text(label, overflow: TextOverflow.ellipsis, maxLines: 1),
          ],
        ),
      ),
    );
    return LayoutBuilder(
      builder: (context, c) {
        // Responsive: Use column for very narrow screens
        if (c.maxWidth < 360) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              pill(
                icon: Icons.notifications_active_outlined,
                label: tr('Notifications On'),
                selected: widget.notificationsOn,
                onTap: widget.onToggleNotifications,
              ),
              const SizedBox(height: 8),
              pill(
                icon: Icons.group_work_outlined,
                label: tr('AI Grouping'),
                selected: widget.aiGrouping,
                onTap: widget.onToggleAiGrouping,
              ),
              const SizedBox(height: 8),
              pill(
                icon: Icons.priority_high_outlined,
                label: tr('Critical Only'),
                selected: widget.criticalOnly,
                onTap: widget.onToggleCriticalOnly,
              ),
            ],
          );
        }

        // Calculate safe width constraints
        final availableWidth = c.maxWidth > 0 ? c.maxWidth : 300;
        final itemMinWidth = ((availableWidth - 12) / 3).clamp(80.0, 200.0);
        final itemMaxWidth = c.maxWidth < 600
            ? ((availableWidth - 12) / 3).clamp(80.0, 300.0)
            : 200.0;

        // Use wrap for medium and larger screens
        return Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            ConstrainedBox(
              constraints: BoxConstraints(
                minWidth: itemMinWidth,
                maxWidth: itemMaxWidth,
              ),
              child: pill(
                icon: Icons.notifications_active_outlined,
                label: c.maxWidth < 600 ? tr('Notify') : tr('Notifications On'),
                selected: widget.notificationsOn,
                onTap: widget.onToggleNotifications,
              ),
            ),
            ConstrainedBox(
              constraints: BoxConstraints(
                minWidth: itemMinWidth,
                maxWidth: itemMaxWidth,
              ),
              child: pill(
                icon: Icons.group_work_outlined,
                label: c.maxWidth < 600 ? tr('Group') : tr('AI Grouping'),
                selected: widget.aiGrouping,
                onTap: widget.onToggleAiGrouping,
              ),
            ),
            ConstrainedBox(
              constraints: BoxConstraints(
                minWidth: itemMinWidth,
                maxWidth: itemMaxWidth,
              ),
              child: pill(
                icon: Icons.priority_high_outlined,
                label: c.maxWidth < 600 ? tr('Critical') : tr('Critical Only'),
                selected: widget.criticalOnly,
                onTap: widget.onToggleCriticalOnly,
              ),
            ),
          ],
        );
      },
    );
  }
}

class _CategoryChips extends StatelessWidget {
  const _CategoryChips({
    required this.categories,
    required this.selected,
    required this.onToggle,
  });
  final Map<String, Color> categories;
  final Set<String> selected;
  final void Function(String category) onToggle;

  String tr(String text) => text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final entry in categories.entries)
          FilterChip(
            label: Text(entry.key),
            selected: selected.contains(entry.key),
            onSelected: (_) => onToggle(entry.key),
            avatar: CircleAvatar(radius: 8, backgroundColor: entry.value),
            side: BorderSide(
              color: theme.colorScheme.outlineVariant.withValues(alpha: .5),
            ),
          ),
      ],
    );
  }
}

class _GroupedAlertCard extends StatefulWidget {
  const _GroupedAlertCard({
    required this.category,
    required this.time,
    required this.color,
    required this.count,
    required this.titles,
  });
  final String category;
  final String time;
  final Color color;
  final int count;
  final List<String> titles;
  @override
  State<_GroupedAlertCard> createState() => _GroupedAlertCardState();
}

class _GroupedAlertCardState extends State<_GroupedAlertCard>
    with TranslationMixin {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: theme.colorScheme.outlineVariant.withValues(alpha: .5),
        ),
      ),
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _Badge(
                '${widget.category} · ${widget.count}',
                color: widget.color.withValues(alpha: .12),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  tr('Grouped alerts'),
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Text(widget.time, style: theme.textTheme.bodySmall),
            ],
          ),
          const SizedBox(height: 8),
          ...widget.titles
              .take(4)
              .map(
                (t) => Row(
                  children: [
                    const Text('• '),
                    Expanded(child: Text(t)),
                  ],
                ),
              ),
          if (widget.titles.length > 4)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                '${tr('…and')} ${widget.titles.length - 4} ${tr('more')}',
              ),
            ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: [
              OutlinedButton.icon(
                onPressed: () {},
                icon: const Icon(Icons.checklist_outlined),
                label: Text(tr('Mark all read')),
              ),
              OutlinedButton.icon(
                onPressed: () {},
                icon: const Icon(Icons.snooze_outlined),
                label: Text(tr('Snooze group')),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

List<Widget> _withSpacing(List<Widget> items, {double gap = 8}) {
  final out = <Widget>[];
  for (var i = 0; i < items.length; i++) {
    out.add(items[i]);
    if (i != items.length - 1) out.add(SizedBox(height: gap));
  }
  return out;
}

// ————————————————————————————————————————————————
// Subscriptions
// ————————————————————————————————————————————————

class _SubscriptionsSection extends StatefulWidget {
  const _SubscriptionsSection({super.key});
  @override
  State<_SubscriptionsSection> createState() => _SubscriptionsSectionState();
}

class _SubscriptionsSectionState extends State<_SubscriptionsSection>
    with TranslationMixin {
  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SectionHeader(
          tr('Alert Subscriptions'),
          icon: Icons.subscriptions_outlined,
        ),
        const SizedBox(height: 8),
        _SubscriptionGrid(),
      ],
    );
  }
}

class _SubscriptionGrid extends StatelessWidget {
  const _SubscriptionGrid();

  String tr(String text) => text;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        final two = c.maxWidth >= 900;
        final items = [
          _CropSubscriptionCard(
            key: const ValueKey('card_sub_crop_health'),
            icon: Icons.spa_outlined,
            title: 'Crop Health Alerts',
            subtitle: 'Pests, diseases, nutrient issues',
            value: context
                .findAncestorStateOfType<_SmartNotificationsScreenState>()!
                ._cropHealthAlerts,
            onChanged: context
                .findAncestorStateOfType<_SmartNotificationsScreenState>()!
                ._toggleCropHealthAlerts,
          ),
          _CropSubscriptionCard(
            key: const ValueKey('card_sub_weather'),
            icon: Icons.cloud_outlined,
            title: 'Weather Alerts',
            subtitle: 'Rain, heatwave, frost, wind',
            value: context
                .findAncestorStateOfType<_SmartNotificationsScreenState>()!
                ._weatherAlerts,
            onChanged: context
                .findAncestorStateOfType<_SmartNotificationsScreenState>()!
                ._toggleWeatherAlerts,
          ),
          _CropSubscriptionCard(
            key: const ValueKey('card_sub_market'),
            icon: Icons.currency_rupee_outlined,
            title: 'Market Price Alerts',
            subtitle: 'Price surges/dips and Mandi prices',
            value: context
                .findAncestorStateOfType<_SmartNotificationsScreenState>()!
                ._marketPriceAlerts,
            onChanged: context
                .findAncestorStateOfType<_SmartNotificationsScreenState>()!
                ._toggleMarketPriceAlerts,
          ),
          _CropSubscriptionCard(
            key: const ValueKey('card_sub_tasks'),
            icon: Icons.task_alt_outlined,
            title: 'Task Reminders',
            subtitle: 'Sowing, irrigation, fertilization',
            value: context
                .findAncestorStateOfType<_SmartNotificationsScreenState>()!
                ._taskReminders,
            onChanged: context
                .findAncestorStateOfType<_SmartNotificationsScreenState>()!
                ._toggleTaskReminders,
          ),
        ];
        if (two) {
          // Calculate safe width for two-column layout
          final availableWidth = c.maxWidth > 0 ? c.maxWidth : 600;
          final itemWidth = ((availableWidth - 12) / 2).clamp(200.0, 600.0);
          return Wrap(
            spacing: 12,
            runSpacing: 12,
            children: items
                .map((w) => SizedBox(width: itemWidth, child: w))
                .toList(),
          );
        }
        return Column(
          children: [
            for (final w in items) ...[w, const SizedBox(height: 12)],
          ],
        );
      },
    );
  }
}

class _CropSubscriptionCard extends StatefulWidget {
  const _CropSubscriptionCard({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });
  final IconData icon;
  final String title, subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;
  @override
  State<_CropSubscriptionCard> createState() => _CropSubscriptionCardState();
}

class _CropSubscriptionCardState extends State<_CropSubscriptionCard>
    with TranslationMixin {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        side: BorderSide(
          color: theme.colorScheme.outlineVariant.withValues(alpha: .5),
        ),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(widget.icon, color: theme.colorScheme.primary),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        tr(widget.title),
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        tr(widget.subtitle),
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                Switch(
                  key: widget.title == 'Crop Health Alerts'
                      ? const ValueKey('sub_crop_health')
                      : widget.title == 'Weather Alerts'
                      ? const ValueKey('sub_weather')
                      : widget.title == 'Market Price Alerts'
                      ? const ValueKey('sub_market')
                      : widget.title == 'Task Reminders'
                      ? const ValueKey('sub_tasks')
                      : null,
                  value: widget.value,
                  onChanged: widget.onChanged,
                ),
              ],
            ),
            const SizedBox(height: 8),
            LayoutBuilder(
              builder: (context, constraints) {
                // Responsive layout based on card width
                if (constraints.maxWidth < 350) {
                  // Very narrow: Stack fields vertically
                  return Column(
                    children: [
                      DropdownButtonFormField<String>(
                        initialValue: 'All Crops',
                        items: [
                          DropdownMenuItem(
                            value: 'All Crops',
                            child: Text(tr('All Crops')),
                          ),
                          DropdownMenuItem(
                            value: 'Tomato',
                            child: Text(tr('Tomato')),
                          ),
                          DropdownMenuItem(
                            value: 'Rice',
                            child: Text(tr('Rice')),
                          ),
                          DropdownMenuItem(
                            value: 'Cotton',
                            child: Text(tr('Cotton')),
                          ),
                        ],
                        onChanged: (_) {},
                        isDense: true,
                        isExpanded: true,
                        decoration: InputDecoration(
                          hintText: tr('Crop'),
                          isDense: true,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 8,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: DropdownButtonFormField<String>(
                              initialValue: 'Medium',
                              items: [
                                DropdownMenuItem(
                                  value: 'Critical',
                                  child: Text(tr('Critical')),
                                ),
                                DropdownMenuItem(
                                  value: 'High',
                                  child: Text(tr('High')),
                                ),
                                DropdownMenuItem(
                                  value: 'Medium',
                                  child: Text(tr('Medium')),
                                ),
                                DropdownMenuItem(
                                  value: 'Low',
                                  child: Text(tr('Low')),
                                ),
                              ],
                              onChanged: (_) {},
                              isDense: true,
                              isExpanded: true,
                              decoration: InputDecoration(
                                hintText: tr('Severity'),
                                isDense: true,
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 8,
                                ),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: TextField(
                              keyboardType: TextInputType.number,
                              decoration: InputDecoration(
                                isDense: true,
                                hintText: tr('Price (₹)'),
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 8,
                                ),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          _Badge(tr('Mandi Price')),
                          _Badge(tr('Weather based')),
                        ],
                      ),
                    ],
                  );
                }

                // Default wrap layout for wider screens
                return Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    ConstrainedBox(
                      constraints: const BoxConstraints(
                        minWidth: 120,
                        maxWidth: 160,
                      ),
                      child: DropdownButtonFormField<String>(
                        initialValue: 'All Crops',
                        items: const [
                          DropdownMenuItem(
                            value: 'All Crops',
                            child: Text('All Crops'),
                          ),
                          DropdownMenuItem(
                            value: 'Tomato',
                            child: Text('Tomato'),
                          ),
                          DropdownMenuItem(value: 'Rice', child: Text('Rice')),
                          DropdownMenuItem(
                            value: 'Cotton',
                            child: Text('Cotton'),
                          ),
                        ],
                        onChanged: (_) {},
                        isDense: true,
                        isExpanded: true,
                        decoration: InputDecoration(
                          hintText: 'Crop',
                          isDense: true,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 8,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                    ),
                    ConstrainedBox(
                      constraints: const BoxConstraints(
                        minWidth: 100,
                        maxWidth: 140,
                      ),
                      child: DropdownButtonFormField<String>(
                        initialValue: 'Medium',
                        items: const [
                          DropdownMenuItem(
                            value: 'Critical',
                            child: Text('Critical'),
                          ),
                          DropdownMenuItem(value: 'High', child: Text('High')),
                          DropdownMenuItem(
                            value: 'Medium',
                            child: Text('Medium'),
                          ),
                          DropdownMenuItem(value: 'Low', child: Text('Low')),
                        ],
                        onChanged: (_) {},
                        isDense: true,
                        isExpanded: true,
                        decoration: InputDecoration(
                          hintText: 'Severity',
                          isDense: true,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 8,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                    ),
                    ConstrainedBox(
                      constraints: const BoxConstraints(
                        minWidth: 100,
                        maxWidth: 140,
                      ),
                      child: TextField(
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(
                          isDense: true,
                          hintText: 'Price (₹)',
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 8,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                    ),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: const [
                        _Badge('Mandi Price'),
                        _Badge('Weather based'),
                      ],
                    ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

// ————————————————————————————————————————————————
// Channels & Location
// ————————————————————————————————————————————————

class _ChannelsAndLocationSection extends StatelessWidget {
  const _ChannelsAndLocationSection({super.key});

  String tr(String text) => text;

  @override
  Widget build(BuildContext context) {
    final channels = _ChannelsCard();
    final location = _LocationCard();
    return LayoutBuilder(
      builder: (context, c) {
        final two = c.maxWidth >= 900;
        if (two) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: channels),
              const SizedBox(width: 8),
              Expanded(child: location),
            ],
          );
        }
        return Column(
          children: [channels, const SizedBox(height: 12), location],
        );
      },
    );
  }
}

class _ChannelsCard extends StatefulWidget {
  @override
  State<_ChannelsCard> createState() => _ChannelsCardState();
}

class _ChannelsCardState extends State<_ChannelsCard> with TranslationMixin {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final state = context
        .findAncestorStateOfType<_SmartNotificationsScreenState>()!;

    Widget ch(
      String label,
      IconData icon,
      bool value,
      ValueChanged<bool> onChanged, {
      Key? switchKey,
    }) => Flexible(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
        decoration: BoxDecoration(
          color: theme.colorScheme.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: theme.colorScheme.outlineVariant.withValues(alpha: .5),
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 20),
            const SizedBox(height: 4),
            Text(
              tr(label),
              style: theme.textTheme.bodySmall,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 4),
            Switch(
              key: switchKey,
              value: value,
              onChanged: onChanged,
              materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
          ],
        ),
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SectionHeader(tr('Channels'), icon: Icons.cell_tower),
        Row(
          children: [
            ch(
              'Push',
              Icons.notifications_active_outlined,
              state._pushNotifications,
              state._togglePushNotifications,
              switchKey: const ValueKey('channel_push'),
            ),
            const SizedBox(width: 6),
            ch(
              'SMS',
              Icons.sms_outlined,
              state._smsNotifications,
              state._toggleSmsNotifications,
              switchKey: const ValueKey('channel_sms'),
            ),
            const SizedBox(width: 6),
            ch(
              'Email',
              Icons.email_outlined,
              state._emailNotifications,
              state._toggleEmailNotifications,
              switchKey: const ValueKey('channel_email'),
            ),
          ],
        ),
      ],
    );
  }
}

class _LocationCard extends StatefulWidget {
  @override
  State<_LocationCard> createState() => _LocationCardState();
}

class _LocationCardState extends State<_LocationCard> with TranslationMixin {
  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SectionHeader(tr('Location & Fields'), icon: Icons.place_outlined),
        Row(
          children: [
            Expanded(
              child: DropdownButtonFormField<String>(
                initialValue: 'All Farms',
                items: [
                  DropdownMenuItem(
                    value: 'All Farms',
                    child: Text(tr('All Farms')),
                  ),
                  DropdownMenuItem(value: 'Farm A', child: Text(tr('Farm A'))),
                  DropdownMenuItem(value: 'Farm B', child: Text(tr('Farm B'))),
                ],
                onChanged: (_) {},
                isDense: true,
                isExpanded: true,
                decoration: InputDecoration(
                  labelText: tr('Farm/Location'),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 4),
            Expanded(
              child: DropdownButtonFormField<String>(
                initialValue: 'All Fields',
                items: [
                  DropdownMenuItem(
                    value: 'All Fields',
                    child: Text(tr('All Fields')),
                  ),
                  DropdownMenuItem(
                    value: 'Field 1',
                    child: Text(tr('Field 1')),
                  ),
                  DropdownMenuItem(
                    value: 'Field 2',
                    child: Text(tr('Field 2')),
                  ),
                ],
                onChanged: (_) {},
                isDense: true,
                isExpanded: true,
                decoration: InputDecoration(
                  labelText: tr('Field'),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

// ————————————————————————————————————————————————
// Quiet Hours & Digest
// ————————————————————————————————————————————————

class _QuietHoursDigestSection extends StatelessWidget {
  const _QuietHoursDigestSection();

  String tr(String text) => text;

  @override
  Widget build(BuildContext context) {
    final quiet = _QuietHoursCard();
    final digest = _DigestCard();
    return LayoutBuilder(
      builder: (context, c) {
        final two = c.maxWidth >= 900;
        if (two) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: quiet),
              const SizedBox(width: 8),
              Expanded(child: digest),
            ],
          );
        }
        return Column(children: [quiet, const SizedBox(height: 12), digest]);
      },
    );
  }
}

class _QuietHoursCard extends StatefulWidget {
  @override
  State<_QuietHoursCard> createState() => _QuietHoursCardState();
}

class _QuietHoursCardState extends State<_QuietHoursCard>
    with TranslationMixin {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        side: BorderSide(
          color: theme.colorScheme.outlineVariant.withValues(alpha: .5),
        ),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _SectionHeader(tr('Quiet Hours'), icon: Icons.nights_stay_outlined),
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<String>(
                    initialValue: '22:00',
                    items: const [
                      DropdownMenuItem(value: '22:00', child: Text('22:00')),
                      DropdownMenuItem(value: '21:00', child: Text('21:00')),
                      DropdownMenuItem(value: '23:00', child: Text('23:00')),
                    ],
                    onChanged: (_) {},
                    isDense: true,
                    decoration: InputDecoration(
                      labelText: 'Start',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: DropdownButtonFormField<String>(
                    initialValue: '06:00',
                    items: const [
                      DropdownMenuItem(value: '06:00', child: Text('06:00')),
                      DropdownMenuItem(value: '07:00', child: Text('07:00')),
                      DropdownMenuItem(value: '05:00', child: Text('05:00')),
                    ],
                    onChanged: (_) {},
                    isDense: true,
                    decoration: InputDecoration(
                      labelText: 'End',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: const [
                _Badge('Mute non-critical'),
                SizedBox(width: 6),
                _Badge('Allow alarms'),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _DigestCard extends StatefulWidget {
  @override
  State<_DigestCard> createState() => _DigestCardState();
}

class _DigestCardState extends State<_DigestCard> with TranslationMixin {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        side: BorderSide(
          color: theme.colorScheme.outlineVariant.withValues(alpha: .5),
        ),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _SectionHeader(
              tr('Daily/Weekly Digest'),
              icon: Icons.event_note_outlined,
            ),
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<String>(
                    initialValue: 'Daily',
                    items: const [
                      DropdownMenuItem(value: 'Daily', child: Text('Daily')),
                      DropdownMenuItem(value: 'Weekly', child: Text('Weekly')),
                    ],
                    onChanged: (_) {},
                    isDense: true,
                    decoration: InputDecoration(
                      labelText: 'Frequency',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: DropdownButtonFormField<String>(
                    initialValue: '07:00',
                    items: const [
                      DropdownMenuItem(value: '07:00', child: Text('07:00')),
                      DropdownMenuItem(value: '18:00', child: Text('18:00')),
                    ],
                    onChanged: (_) {},
                    isDense: true,
                    decoration: InputDecoration(
                      labelText: 'Delivery time',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text('Preview', style: theme.textTheme.bodySmall),
            const SizedBox(height: 6),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: theme.colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Text(
                'Today: 2 weather alerts, 1 crop health alert, 1 market price spike.',
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ————————————————————————————————————————————————
// Recent alerts feed cards (single and grouped)
// ————————————————————————————————————————————————

class _AlertCard extends StatefulWidget {
  const _AlertCard({
    required this.category,
    required this.title,
    required this.message,
    required this.time,
    required this.color,
  });
  final String category, title, message, time;
  final Color color;
  @override
  State<_AlertCard> createState() => _AlertCardState();
}

class _AlertCardState extends State<_AlertCard> with TranslationMixin {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: theme.colorScheme.outlineVariant.withValues(alpha: .5),
        ),
      ),
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _Badge(
                widget.category,
                color: widget.color.withValues(alpha: .12),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  widget.title,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Text(widget.time, style: theme.textTheme.bodySmall),
            ],
          ),
          const SizedBox(height: 8),
          Text(widget.message),
          const SizedBox(height: 8),
          LayoutBuilder(
            builder: (context, constraints) {
              // Responsive button layout
              if (constraints.maxWidth < 400) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () {
                              final state = context
                                  .findAncestorStateOfType<
                                    _SmartNotificationsScreenState
                                  >();
                              state?._markAlertAsRead(
                                widget.category,
                                widget.title,
                              );
                            },
                            icon: const Icon(
                              Icons.check_circle_outline,
                              size: 18,
                            ),
                            label: Text(
                              tr('Read'),
                              style: const TextStyle(fontSize: 12),
                            ),
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 8,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () {
                              final state = context
                                  .findAncestorStateOfType<
                                    _SmartNotificationsScreenState
                                  >();
                              state?._snoozeAlert(
                                widget.category,
                                widget.title,
                                const Duration(hours: 1),
                              );
                            },
                            icon: const Icon(Icons.snooze_outlined, size: 18),
                            label: Text(
                              tr('1h'),
                              style: const TextStyle(fontSize: 12),
                            ),
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 8,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: TextButton.icon(
                            onPressed: () {
                              final state = context
                                  .findAncestorStateOfType<
                                    _SmartNotificationsScreenState
                                  >();
                              state?._deleteAlert(
                                widget.category,
                                widget.title,
                              );
                            },
                            icon: const Icon(Icons.delete_outline, size: 18),
                            label: Text(
                              tr('Dismiss'),
                              style: TextStyle(fontSize: 12),
                            ),
                            style: TextButton.styleFrom(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 8,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                );
              }

              return Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  OutlinedButton.icon(
                    onPressed: () {
                      final state = context
                          .findAncestorStateOfType<
                            _SmartNotificationsScreenState
                          >();
                      state?._markAlertAsRead(widget.category, widget.title);
                    },
                    icon: const Icon(Icons.check_circle_outline),
                    label: Text(tr('Mark read')),
                  ),
                  OutlinedButton.icon(
                    onPressed: () {
                      final state = context
                          .findAncestorStateOfType<
                            _SmartNotificationsScreenState
                          >();
                      state?._snoozeAlert(
                        widget.category,
                        widget.title,
                        const Duration(hours: 1),
                      );
                    },
                    icon: const Icon(Icons.snooze_outlined),
                    label: Text(tr('Snooze 1h')),
                  ),
                  TextButton.icon(
                    onPressed: () {
                      final state = context
                          .findAncestorStateOfType<
                            _SmartNotificationsScreenState
                          >();
                      state?._deleteAlert(widget.category, widget.title);
                    },
                    icon: const Icon(Icons.delete_outline),
                    label: Text(tr('Dismiss')),
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}
