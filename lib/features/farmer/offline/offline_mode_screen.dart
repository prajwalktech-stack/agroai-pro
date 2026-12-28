// Three-tier translation: Google Translation API → Azure Translation API → Offline Static Translations

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '/services/translation/translation_mixin.dart';
import '/config/role_features_config.dart';
import '/services/offline/role_based_offline_storage.dart';
import '/app/local_store.dart';

class OfflineModeScreen extends StatefulWidget {
  const OfflineModeScreen({
    super.key,
    this.debugForceOnline = false,
    this.successDecider,
  });

  // Test-only hooks (safe defaults for prod)
  final bool debugForceOnline; // if true, treats device as online for sync
  final bool Function(String id)? successDecider; // decide success by item id

  @override
  State<OfflineModeScreen> createState() => _OfflineModeScreenState();
}

class _OfflineModeScreenState extends State<OfflineModeScreen>
    with TranslationMixin {
  // Live status
  bool _checking = false;
  bool _online = false;
  bool _syncing = false;

  // Settings
  bool _autoSyncWifi = true;
  bool _allowCellular = false;
  bool _backgroundSync = true;

  // State
  DateTime? _lastSync;
  double _cacheMb = 0.0;
  String _currentRole = 'farmer';
  CacheStatistics? _cacheStats;

  final List<_SyncItem> _queue = <_SyncItem>[];
  final List<_SyncItem> _failed = <_SyncItem>[];

  // Keys for testability
  static const kSyncNowKey = Key('offline_sync_now');
  static const kRetryFailedKey = Key('offline_retry_failed');
  static const kAddSampleKey = Key('offline_add_sample');
  static const kClearCacheKey = Key('offline_clear_cache');
  static const kCheckKey = Key('offline_check_status');
  static const kScrollKey = Key('offline_scroll');
  static const kWifiOnlyKey = Key('offline_toggle_auto_wifi');
  static const kAllowCellularKey = Key('offline_toggle_allow_cellular');
  static const kBackgroundSyncKey = Key('offline_toggle_background_sync');

  @override
  void initState() {
    super.initState();
    _loadUserRole();
    _preloadOfflineModeTranslations();
    _load();
    _loadCacheStats();
    // Fire-and-forget initial connectivity check
    unawaited(_checkConnectivity());
    if (widget.debugForceOnline) {
      // Allow tests to bypass real DNS lookups
      _online = true;
    }
  }

  void _preloadOfflineModeTranslations() {
    preloadTranslations([
      // Screen title & main actions
      'Offline Mode', 'Offline', 'Offline Settings', 'Sync Settings',
      'Sync Now', 'Sync now', 'Start Sync', 'Synchronize',
      'Sync', 'Syncing', 'Sync Data', 'Upload Data',

      // Status card
      'Status:', 'Status', 'Connection Status', 'Network Status',
      'Check', 'Check Status', 'Refresh Status', 'Update Status',
      'Last sync:', 'Last Sync', 'Last Synchronization', 'Previous Sync',
      'Local cache:', 'Cache Size', 'Storage Used', 'Data Cached',
      'Online', 'Connected', 'Internet Available', 'Network On',
      'Offline', 'Disconnected', 'No Internet', 'Network Off',
      'Checking…', 'Checking Status', 'Verifying Connection', 'Testing Network',

      // Sync states
      'Syncing…', 'Synchronizing', 'Uploading', 'Processing',
      'Done', 'Complete', 'Finished', 'Success',
      'Failed', 'Error', 'Not Synced', 'Sync Error',

      // Queue & items
      'Queue', 'Sync Queue', 'Pending Items', 'Items to Sync',
      'Failed Items', 'Failed Queue', 'Error Items', 'Not Synced',
      'Pending queue', 'Pending items', 'Queued items', 'Waiting to sync',
      'Failed items', 'Failed to sync', 'Sync errors', 'Upload errors',
      'No pending items', 'Queue is empty', 'Nothing to sync', 'All synced',
      'No failed items', 'No errors', 'No failures', 'All successful',

      // Actions
      'Retry failed', 'Retry Failed Items', 'Try Again', 'Retry Errors',
      'Add sample work', 'Add Test Data', 'Add Sample', 'Create Sample',
      'Clear cache', 'Clear Cache', 'Delete Cache', 'Remove Cached Data',

      // Settings section
      'Settings', 'Sync Settings', 'Preferences', 'Options',
      'Auto-sync on Wi‑Fi', 'WiFi Auto-sync', 'Auto Sync WiFi', 'WiFi Sync',
      'Sync queued items automatically when on Wi‑Fi',
      'Auto sync when connected to WiFi',
      'Automatically upload when on WiFi',
      'Allow cellular data',
      'Use Mobile Data',
      'Cellular Sync',
      'Mobile Network',
      'Permit sync over mobile networks',
      'Allow sync using mobile data',
      'Use cellular network for sync',
      'Background sync',
      'Background Sync',
      'Auto Background Sync',
      'Background Upload',
      'Run periodic sync in background when permitted',
      'Sync automatically in background',
      'Enable background synchronization',

      // Messages & notifications
      'You are offline. Connect to sync.',
      'No internet connection. Connect to start sync.',
      'Cannot sync without internet connection',
      'Sync complete. All items',
      'Synchronization completed',
      'Sync finished successfully',
      'pending', 'queued', 'waiting', 'in queue',
      'failed', 'errors', 'not synced', 'failed items',
      'Moved failed items back to queue.',
      'Failed items moved to queue',
      'Retry queue updated',
      'Local cache cleared.',
      'Cache deleted successfully',
      'All cached data removed',

      // Sample work types
      'Upload photo', 'Photo Upload', 'Image Upload', 'Upload Image',
      'Save field note', 'Field Note', 'Save Note', 'Note Entry',
      'Sync analytics', 'Analytics Sync', 'Data Analytics', 'Upload Analytics',

      // Units & measurements
      'MB', 'megabytes', 'MiB', 'size',
      'KB', 'kilobytes', 'KiB',
      'GB', 'gigabytes', 'GiB',
      'bytes', 'B',

      // Time references
      'just now', 'now', 'moments ago', 'right now',
      'min ago', 'minutes ago', 'm ago', 'mins ago',
      'h ago', 'hours ago', 'hr ago', 'hrs ago',
      'd ago', 'days ago', 'day ago',
      'Never', 'Not synced', 'No sync yet', 'Not synchronized',

      // More indicators
      '…and more', 'and more', 'more items', 'additional items',

      // Offline features section
      'Available Offline Features', 'Offline Features', 'Works Offline',
      'Offline Capabilities', 'Features Available Offline',
      '✓ Full Offline Support', 'Full Offline', 'Completely Offline',
      'Works Without Internet', 'No Internet Required',
      '⚡ Requires Internet Connection', 'Needs Internet', 'Online Only',
      'Internet Required', 'Connection Required',

      // Feature categories & descriptions
      'Crop Database', 'Crop Information', 'Crop Data', 'Plant Database',
      'Browse 94 crops with NPK calculator, growth stages, diseases & farming tips',
      '94 crops with complete farming information',
      'Full crop encyclopedia available offline',

      'Weather Cache', 'Cached Weather', 'Weather Data', 'Saved Weather',
      'View previously loaded weather data when offline',
      'Access saved weather information',
      'Previously loaded weather available',

      'Local Data Storage', 'Local Storage', 'Device Storage', 'Cached Data',
      'Access SharedPreferences & locally cached information',
      'Access saved preferences and data',
      'Local data available offline',

      'Fertilizer Calculator', 'NPK Calculator', 'Fertilizer Tool', 'NPK Tool',
      'NPK calculations for 94 crops, acre/gunta conversions - fully offline',
      'Complete fertilizer calculations offline',
      'NPK calculator works without internet',

      'Government Resources', 'Govt Schemes', 'Government Info', 'Schemes Info',
      'Browse schemes, facilities & machinery info completely offline',
      'Government schemes available offline',
      'Browse government resources without internet',

      'Finance & Insurance Info',
      'Finance Info',
      'Insurance Details',
      'Financial Info',
      'Browse schemes, EMI calculator & insurance plans offline',
      'Finance and insurance information offline',
      'Financial tools available without internet',

      'Pests & Diseases (AI)',
      'Pest Info (AI)',
      'Disease Database (AI)',
      'AI Pest Info',
      'Stage-wise disease info for 94 crops - uses Gemini AI, needs internet',
      'AI-powered pest and disease information',
      'Requires internet for AI analysis',

      'Pest Forecasting',
      'Pest Prediction',
      'Pest Forecast',
      'AI Pest Forecast',
      'AI pest predictions with weather data - uses Gemini & OpenWeather API',
      'AI predictions require internet connection',
      'Weather-based pest forecasting',

      'Soil Health', 'Soil Analysis', 'Soil Testing', 'Soil Quality',
      'AI soil analysis & recommendations - uses Gemini AI, save to Firestore',
      'AI soil health analysis requires internet',
      'Soil recommendations with AI',

      'AI Chatbot', 'Chatbot', 'AI Assistant', 'Chat Helper',
      'View chat history offline, new queries need Gemini AI',
      'Chat history available offline',
      'New conversations require internet',

      'Voice Assistant (Hey Agro AI)',
      'Voice Assistant',
      'Hey Agro AI',
      'Voice Helper',
      'Speech recognition & Gemini AI responses - needs internet for Q&A',
      'Voice assistant requires internet',
      'Speech recognition needs connection',

      'AI Disease Detection',
      'Disease Detection',
      'Image Detection',
      'AI Detection',
      'Camera works offline, but image analysis requires Gemini API',
      'Take photos offline, analysis needs internet',
      'Image analysis requires connection',

      'AI Detection Analysis',
      'Detection Results',
      'Analysis Results',
      'Past Results',
      'View past results offline, new detections require internet',
      'Previous results available offline',
      'New detection needs internet',

      'AI Crop Search', 'Crop Search', 'Find Crops', 'Search Crops',
      'Database mode works offline (94 crops), AI generation needs internet',
      'Database search offline, AI needs internet',
      '94 crops searchable offline',

      'Cultivation Tips', 'Farming Tips', 'Growing Guide', 'Cultivation Guide',
      'Generate stage-wise plans with Gemini AI, save to Firestore - needs internet',
      'AI-generated tips require internet',
      'Stage-wise cultivation plans',

      'Community Posts', 'Community', 'Social Feed', 'Farmer Community',
      'Draft posts offline, view/publish requires Firestore',
      'Create drafts offline, publish online',
      'Community features need internet',

      'Weather Intelligence',
      'Weather Updates',
      'Weather Forecast',
      'Live Weather',
      'Real-time weather from OpenWeather API - needs connection',
      'Live weather requires internet',
      'Real-time weather data online only',

      'Crop Management', 'Field Management', 'Manage Crops', 'My Fields',
      'View local fields offline, sync with Firebase needs internet',
      'Local field data available offline',
      'Sync with cloud requires internet',

      'Agri Store (Product Catalog)',
      'Agricultural Store',
      'Product Catalog',
      'Agri Products',
      'Browse 200+ products offline, place orders needs internet',
      '200+ products available offline',
      'Orders require internet connection',

      'Nearby Stores & Map', 'Store Locator', 'Find Stores', 'Store Map',
      'Google Maps & Places API for real-time store locations - needs internet',
      'Maps require internet connection',
      'Real-time locations need internet',

      // Tips & hints
      'Tip: All data entered offline will automatically sync when connection is restored',
      'Offline data syncs automatically when online',
      'Data saved offline uploads when connected',
      'Core features work fully offline. When internet is available, background sync will upload drafts and fetch recommendations.',
      'Many features work without internet',
      'Automatic sync when connected',

      // Cache statistics
      'Cached Features',
      'Features Cached',
      'Stored Features',
      'Available Features',
      'features', 'items', 'entries', 'records',
      'Total Size', 'Cache Size', 'Storage Used', 'Data Size',

      // Feature status badges
      'Online', 'Needs Internet', 'Internet Only', 'Connection Required',
      'Offline', 'Works Offline', 'No Internet Needed', 'Available Offline',

      // Actions & buttons
      'Refresh', 'Update', 'Reload', 'Check Again',
      'Cancel', 'Close', 'Dismiss', 'Back',
      'Save', 'Apply', 'Confirm', 'OK',
      'Delete', 'Remove', 'Clear', 'Erase',
      'Retry', 'Try Again', 'Attempt Again', 'Reattempt',

      // Connection types
      'WiFi', 'Wi-Fi', 'Wireless', 'WLAN',
      'Cellular', 'Mobile Data', 'Mobile Network', '4G/5G',
      '4G', '5G', '3G', 'LTE',

      // Sync types
      'Auto Sync', 'Automatic Sync', 'Auto Upload', 'Auto Synchronization',
      'Manual Sync', 'Manual Upload', 'Manual Synchronization',
      'Periodic Sync', 'Scheduled Sync', 'Regular Sync',
      'One-time Sync', 'Single Sync', 'Sync Once',

      // Status messages
      'Connected', 'Connection Active', 'Network Available', 'Internet Active',
      'Disconnected', 'No Connection', 'Network Unavailable', 'No Internet',
      'Connecting', 'Establishing Connection', 'Verifying Network',
      'Synced', 'Synchronized', 'Up to Date', 'All Synced',
      'Not Synced', 'Out of Sync', 'Needs Sync', 'Pending Sync',

      // Error messages
      'Connection Error', 'Network Error', 'Sync Error', 'Upload Error',
      'Timeout', 'Request Timeout', 'Connection Timeout', 'Sync Timeout',
      'Server Error', 'API Error', 'Backend Error', 'Service Error',
      'No Response', 'Server Not Responding', 'Cannot Reach Server',

      // Progress indicators
      'Loading', 'Loading...', 'Please wait', 'Processing',
      'Uploading', 'Uploading...', 'Sending Data', 'Transferring',
      'Downloading', 'Downloading...', 'Receiving Data', 'Fetching',
      'Preparing', 'Preparing...', 'Getting Ready', 'Initializing',

      // Queue operations
      'Add to Queue', 'Queue Item', 'Enqueue', 'Add to Sync',
      'Remove from Queue', 'Dequeue', 'Delete from Queue', 'Cancel Sync',
      'Clear Queue', 'Empty Queue', 'Delete All Queued', 'Remove All',
      'Requeue', 'Add Back to Queue', 'Try Again', 'Retry Upload',

      // Data types
      'Photo', 'Image', 'Picture', 'Media',
      'Note', 'Text', 'Entry', 'Record',
      'Analytics', 'Data', 'Statistics', 'Metrics',
      'Document', 'File', 'Attachment', 'Upload',

      // Permissions & access
      'Permission Required', 'Access Needed', 'Grant Permission',
      'Network Permission', 'Storage Permission', 'Access Permission',
      'Allow', 'Grant', 'Permit', 'Enable',
      'Deny', 'Refuse', 'Block', 'Disable',

      // Storage info
      'Storage', 'Cache', 'Local Storage', 'Device Storage',
      'Available Space', 'Free Space', 'Storage Available', 'Space Left',
      'Used Space', 'Storage Used', 'Cache Used', 'Data Stored',
      'Total Space', 'Total Storage', 'Storage Capacity', 'Maximum Storage',

      // Battery & performance
      'Battery Saver',
      'Low Battery Mode',
      'Power Saving',
      'Battery Optimization',
      'Performance', 'Speed', 'Efficiency', 'Optimization',
      'Data Saver', 'Save Data', 'Reduce Data', 'Minimize Data Usage',

      // Notifications
      'Sync Complete', 'Upload Complete', 'Sync Finished', 'All Done',
      'Sync Failed', 'Upload Failed', 'Sync Error', 'Upload Error',
      'Sync Started', 'Upload Started', 'Sync Beginning', 'Starting Upload',

      // Help & info
      'Help', 'Info', 'Information', 'About',
      'Learn More', 'Details', 'More Info', 'Read More',
      'FAQ', 'Questions', 'Support', 'Assistance',
      'Guide', 'Tutorial', 'How To', 'Instructions',

      // Common phrases
      'Yes', 'No', 'OK', 'Cancel', 'Confirm',
      'Save', 'Delete', 'Edit', 'Update', 'Add',
      'Remove', 'Clear', 'Reset', 'Undo',
      'Next', 'Previous', 'Continue', 'Skip',
      'Done', 'Finish', 'Complete', 'Submit',

      // Feature availability
      'Available', 'Ready', 'Accessible', 'Working',
      'Unavailable', 'Not Available', 'Not Ready', 'Not Working',
      'Limited', 'Partial', 'Restricted', 'Reduced Functionality',
      'Full', 'Complete', 'Unrestricted', 'Full Access',

      // Sync strategies
      'Immediate', 'Instant', 'Right Now', 'Right Away',
      'Delayed', 'Later', 'Scheduled', 'Postponed',
      'Smart Sync', 'Intelligent Sync', 'Optimized Sync', 'Efficient Sync',
      'Force Sync', 'Force Upload', 'Override Sync', 'Manual Override',

      // Network conditions
      'Good Connection', 'Strong Signal', 'Stable Connection', 'Fast Network',
      'Weak Connection', 'Poor Signal', 'Unstable Connection', 'Slow Network',
      'No Signal', 'No Network', 'Network Unavailable', 'No Connection',

      // Recommendations
      'Recommended', 'Suggested', 'Best Practice', 'Advised',
      'Not Recommended', 'Not Advised', 'Avoid', 'Not Suggested',
      'Optional', 'Your Choice', 'As Needed', 'If Desired',
    ]);
    debugPrint('✅ Offline Mode Screen: All translations preloaded');
  }

  Future<void> _loadUserRole() async {
    final role = await LocalStore.getUserRole();
    if (mounted) {
      setState(() {
        _currentRole = role ?? 'farmer';
      });
    }
  }

  Future<void> _loadCacheStats() async {
    final stats = await RoleBasedOfflineStorage.getCacheStatistics(
      _currentRole,
    );
    if (mounted) {
      setState(() {
        _cacheStats = stats;
        _cacheMb = stats.totalSizeMb;
        _lastSync = stats.lastSync;
      });
    }
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _autoSyncWifi = prefs.getBool(_Prefs.autoSyncWifi) ?? true;
      _allowCellular = prefs.getBool(_Prefs.allowCellular) ?? false;
      _backgroundSync = prefs.getBool(_Prefs.backgroundSync) ?? true;
      final lastSyncMillis = prefs.getInt(_Prefs.lastSyncMillis);
      _lastSync = lastSyncMillis != null && lastSyncMillis > 0
          ? DateTime.fromMillisecondsSinceEpoch(lastSyncMillis)
          : null;
      _cacheMb = prefs.getDouble(_Prefs.cacheMb) ?? 0.0;

      final q = prefs.getString(_Prefs.queueJson);
      final f = prefs.getString(_Prefs.failedJson);
      _queue
        ..clear()
        ..addAll(_decodeItems(q));
      _failed
        ..clear()
        ..addAll(_decodeItems(f));
    });
  }

  List<_SyncItem> _decodeItems(String? jsonStr) {
    if (jsonStr == null || jsonStr.isEmpty) return const <_SyncItem>[];
    try {
      final arr = jsonDecode(jsonStr) as List<dynamic>;
      return arr
          .whereType<Map<String, dynamic>>()
          .map((e) => _SyncItem.fromJson(e))
          .toList(growable: false);
    } catch (_) {
      return const <_SyncItem>[];
    }
  }

  Future<void> _persist() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_Prefs.autoSyncWifi, _autoSyncWifi);
    await prefs.setBool(_Prefs.allowCellular, _allowCellular);
    await prefs.setBool(_Prefs.backgroundSync, _backgroundSync);
    await prefs.setInt(
      _Prefs.lastSyncMillis,
      _lastSync?.millisecondsSinceEpoch ?? 0,
    );
    await prefs.setDouble(_Prefs.cacheMb, _cacheMb);
    await prefs.setString(
      _Prefs.queueJson,
      jsonEncode(_queue.map((e) => e.toJson()).toList()),
    );
    await prefs.setString(
      _Prefs.failedJson,
      jsonEncode(_failed.map((e) => e.toJson()).toList()),
    );
  }

  Future<void> _checkConnectivity() async {
    setState(() => _checking = true);
    try {
      final result = await InternetAddress.lookup(
        'example.com',
      ).timeout(const Duration(seconds: 3));
      final ok = result.isNotEmpty && result.first.rawAddress.isNotEmpty;
      if (!mounted) return;
      setState(() {
        _online = ok;
        _checking = false;
      });
    } on SocketException {
      if (!mounted) return;
      setState(() {
        _online = false;
        _checking = false;
      });
    } on TimeoutException {
      if (!mounted) return;
      setState(() {
        _online = false;
        _checking = false;
      });
    } catch (e) {
      // Catch-all to avoid crashes on unsupported platforms or unexpected errors.
      if (!mounted) return;
      setState(() {
        _online = false;
        _checking = false;
      });
    }
  }

  Future<void> _runSync() async {
    if (_syncing) return;
    if (!_online) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(tr('You are offline. Connect to sync.'))),
      );
      return;
    }
    setState(() => _syncing = true);

    // Demo: process queue with pseudo results
    await Future.delayed(const Duration(milliseconds: 200));
    final List<_SyncItem> stillQueued = <_SyncItem>[];
    for (final item in _queue) {
      await Future.delayed(const Duration(milliseconds: 80));
      final decide =
          widget.successDecider ?? ((String id) => (id.hashCode % 9) != 0);
      final success = decide(item.id); // default ~89% success
      if (success) {
        _cacheMb = (_cacheMb + 0.03).clamp(0.0, 2048.0);
      } else {
        _failed.add(item.copyWith(error: 'Timeout'));
        stillQueued.add(item);
      }
    }
    setState(() {
      _queue
        ..clear()
        ..addAll(stillQueued);
      _lastSync = DateTime.now();
      _syncing = false;
    });
    await _persist();

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          '${tr('Sync complete. All items')} ${stillQueued.isEmpty ? '' : '${_queue.length} ${tr('pending')}'}, ${_failed.length} ${tr('failed')}.',
        ),
      ),
    );
  }

  Future<void> _retryFailed() async {
    if (_failed.isEmpty) return;
    setState(() {
      _queue.addAll(_failed.map((e) => e.copyWith(error: null)));
      _failed.clear();
    });
    await _persist();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(tr('Moved failed items back to queue.'))),
    );
  }

  Future<void> _clearCache() async {
    final success = await RoleBasedOfflineStorage.clearAllDataForRole(
      _currentRole,
    );
    if (success) {
      await _loadCacheStats();
      await _persist();
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(tr('Local cache cleared.'))));
    }
  }

  Future<void> _addSampleWork() async {
    final now = DateTime.now();
    setState(() {
      _queue.addAll([
        _SyncItem(
          id: 'upload-${now.millisecondsSinceEpoch}',
          kind: tr('Upload photo'),
          sizeKb: 420,
        ),
        _SyncItem(
          id: 'note-${now.millisecondsSinceEpoch + 1}',
          kind: tr('Save field note'),
          sizeKb: 5,
        ),
        _SyncItem(
          id: 'sync-${now.millisecondsSinceEpoch + 2}',
          kind: tr('Sync analytics'),
          sizeKb: 80,
        ),
      ]);
    });
    await _persist();
  }

  // no-op

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: Text(tr('Offline Mode'))),
      body: RefreshIndicator(
        key: _Prefs.refreshKey, // not persisted; used for tests if needed
        onRefresh: () async {
          await _checkConnectivity();
        },
        child: SingleChildScrollView(
          key: kScrollKey,
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _StatusCard(
                checking: _checking,
                online: _online,
                lastSync: _lastSync,
                cacheMb: _cacheMb,
                onCheck: _checkConnectivity,
              ),
              const SizedBox(height: 12),
              _ActionsCard(
                syncing: _syncing,
                canRetry: _failed.isNotEmpty,
                onSync: _runSync,
                onRetryFailed: _retryFailed,
                onAddSample: _addSampleWork,
                onClearCache: _clearCache,
              ),
              const SizedBox(height: 12),
              _QueueCard(
                title: tr('Pending queue'),
                items: _queue,
                emptyHint: tr('No pending items'),
              ),
              const SizedBox(height: 12),
              _QueueCard(
                title: tr('Failed items'),
                items: _failed,
                emptyHint: tr('No failed items'),
                isFailed: true,
              ),
              const SizedBox(height: 12),
              _SettingsCard(
                autoSyncWifi: _autoSyncWifi,
                allowCellular: _allowCellular,
                backgroundSync: _backgroundSync,
                onChanged: (wifiOnly, cellular, bg) async {
                  setState(() {
                    _autoSyncWifi = wifiOnly;
                    _allowCellular = cellular;
                    _backgroundSync = bg;
                  });
                  await _persist();
                },
              ),
              const SizedBox(height: 12),
              _OfflineFeaturesCard(role: _currentRole, cacheStats: _cacheStats),
              const SizedBox(height: 12),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.offline_bolt_outlined,
                        color: cs.primary,
                        size: 28,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          tr(
                            'Core features work fully offline. When internet is available, background sync will upload drafts and fetch recommendations.',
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
      ),
    );
  }
}

class _OfflineFeaturesCard extends StatefulWidget {
  final String role;
  final CacheStatistics? cacheStats;

  const _OfflineFeaturesCard({required this.role, this.cacheStats});

  @override
  State<_OfflineFeaturesCard> createState() => _OfflineFeaturesCardState();
}

class _OfflineFeaturesCardState extends State<_OfflineFeaturesCard>
    with TranslationMixin {
  IconData _getIconForFeature(String featureKey) {
    final iconMap = <String, IconData>{
      'home_dashboard': Icons.home_outlined,
      'ai_chatbot': Icons.smart_toy_outlined,
      'ai_disease_detection': Icons.camera_alt_outlined,
      'voice_assistant': Icons.record_voice_over_outlined,
      'crop_advisory': Icons.eco_outlined,
      'crop_selection': Icons.grass_outlined,
      'cultivation_tips': Icons.local_florist_outlined,
      'pests_and_diseases': Icons.bug_report_outlined,
      'pests_diseases_alerts': Icons.warning_amber_outlined,
      'field_management': Icons.agriculture_outlined,
      'add_field': Icons.add_location_outlined,
      'field_detail': Icons.map_outlined,
      'fertilizer_calculator': Icons.calculate_outlined,
      'profit_estimator': Icons.attach_money_outlined,
      'growth_dashboard': Icons.trending_up_outlined,
      'soil_health': Icons.terrain_outlined,
      'pest_forecasting': Icons.pest_control_outlined,
      'weather_intelligence': Icons.wb_sunny_outlined,
      'marketplace': Icons.storefront_outlined,
      'agri_store': Icons.shopping_bag_outlined,
      'finance_insurance': Icons.account_balance_outlined,
      'govt_schemes': Icons.account_balance_wallet_outlined,
      'market_map': Icons.location_on_outlined,
      'community': Icons.forum_outlined,
      'smart_notifications': Icons.notifications_active_outlined,
      'user_profiles': Icons.person_outlined,
      'video_library': Icons.video_library_outlined,
      'diagnosis_history': Icons.history_outlined,
      'knowledge_hub': Icons.menu_book_outlined,
      'plant_doctor': Icons.local_hospital_outlined,
      'plant_encyclopedia': Icons.library_books_outlined,
      'study_groups': Icons.group_outlined,
      'pest_disease_database': Icons.science_outlined,
      'internships': Icons.work_outline,
      'scholarships': Icons.school_outlined,
      'student_profile': Icons.badge_outlined,
      'my_garden': Icons.yard_outlined,
      'gardening_profile': Icons.account_circle_outlined,
      'gardening_crops_selection': Icons.park_outlined,
    };
    return iconMap[featureKey] ?? Icons.widgets_outlined;
  }

  Color _getColorForCategory(FeatureCategory category) {
    switch (category) {
      case FeatureCategory.core:
        return Colors.blue;
      case FeatureCategory.aiAssistant:
        return Colors.purple;
      case FeatureCategory.cropManagement:
        return Colors.green;
      case FeatureCategory.fieldManagement:
        return Colors.brown;
      case FeatureCategory.analytics:
        return Colors.teal;
      case FeatureCategory.marketplace:
        return Colors.orange;
      case FeatureCategory.community:
        return Colors.pink;
      case FeatureCategory.education:
        return Colors.indigo;
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    // Get features for current role
    final allFeatures = RoleFeatures.getFeaturesForRole(widget.role);
    final fullyOfflineFeatures = allFeatures.entries
        .where((e) => e.value.offlineSupport == OfflineSupport.full)
        .toList();
    final partialOfflineFeatures = allFeatures.entries
        .where((e) => e.value.offlineSupport == OfflineSupport.partial)
        .toList();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.featured_play_list, color: cs.primary),
                const SizedBox(width: 8),
                Text(
                  tr('Available Offline Features'),
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Cache Statistics
            if (widget.cacheStats != null) ...[
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: cs.secondaryContainer.withValues(alpha: 0.3),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          tr('Cached Features'),
                          style: Theme.of(context).textTheme.bodyMedium
                              ?.copyWith(fontWeight: FontWeight.w600),
                        ),
                        Text(
                          '${widget.cacheStats!.featureCount} features',
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          tr('Total Size'),
                          style: Theme.of(context).textTheme.bodyMedium
                              ?.copyWith(fontWeight: FontWeight.w600),
                        ),
                        Text(
                          widget.cacheStats!.getFormattedSize(),
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
            ],

            // Full Offline Support Section
            Text(
              tr('✓ Full Offline Support'),
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                color: Colors.green.shade700,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            ...fullyOfflineFeatures.map(
              (entry) => _FeatureItem(
                icon: _getIconForFeature(entry.key),
                title: entry.value.name,
                subtitle: entry.value.description ?? 'Works completely offline',
                color: _getColorForCategory(entry.value.category),
              ),
            ),

            const SizedBox(height: 16),
            const Divider(),
            const SizedBox(height: 8),

            // Partial Offline Support Section
            Text(
              tr('⚡ Requires Internet Connection'),
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                color: Colors.orange.shade700,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            ...partialOfflineFeatures.map(
              (entry) => _FeatureItem(
                icon: _getIconForFeature(entry.key),
                title: entry.value.name,
                subtitle: entry.value.description ?? 'Limited offline support',
                color: _getColorForCategory(entry.value.category),
                isLimited: true,
              ),
            ),

            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: cs.primaryContainer.withValues(alpha: 0.3),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  Icon(Icons.tips_and_updates, color: cs.primary, size: 20),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      tr(
                        'Tip: All data entered offline will automatically sync when connection is restored',
                      ),
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: cs.onPrimaryContainer,
                      ),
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
}

class _FeatureItem extends StatefulWidget {
  const _FeatureItem({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.color,
    this.isLimited = false,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final Color color;
  final bool isLimited;

  @override
  State<_FeatureItem> createState() => _FeatureItemState();
}

class _FeatureItemState extends State<_FeatureItem> with TranslationMixin {
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: widget.color.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(widget.icon, color: widget.color, size: 20),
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
                        tr(widget.title),
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    if (widget.isLimited)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.orange.shade100,
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          tr('Online'),
                          style: TextStyle(
                            fontSize: 10,
                            color: Colors.orange.shade900,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  tr(widget.subtitle),
                  style: Theme.of(
                    context,
                  ).textTheme.bodySmall?.copyWith(color: Colors.grey.shade600),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusCard extends StatefulWidget {
  const _StatusCard({
    required this.checking,
    required this.online,
    required this.lastSync,
    required this.cacheMb,
    required this.onCheck,
  });
  final bool checking;
  final bool online;
  final DateTime? lastSync;
  final double cacheMb;
  final Future<void> Function() onCheck;

  @override
  State<_StatusCard> createState() => _StatusCardState();
}

class _StatusCardState extends State<_StatusCard> with TranslationMixin {
  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final statusColor = widget.checking
        ? cs.tertiary
        : widget.online
        ? Colors.green
        : Colors.red;
    final statusText = widget.checking
        ? tr('Checking…')
        : widget.online
        ? tr('Online')
        : tr('Offline');
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  widget.online ? Icons.wifi : Icons.wifi_off,
                  color: statusColor,
                ),
                const SizedBox(width: 8),
                Text('${tr('Status:')} $statusText'),
                const Spacer(),
                OutlinedButton.icon(
                  key: _OfflineModeScreenState.kCheckKey,
                  onPressed: widget.checking ? null : widget.onCheck,
                  icon: const Icon(Icons.refresh),
                  label: Text(tr('Check')),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text('${tr('Last sync:')} ${_formatLast(widget.lastSync)}'),
            const SizedBox(height: 8),
            LinearProgressIndicator(
              value: (widget.cacheMb / 256.0).clamp(0.0, 1.0),
              minHeight: 6,
            ),
            const SizedBox(height: 4),
            Text(
              '${tr('Local cache:')} ${widget.cacheMb.toStringAsFixed(2)} ${tr('MB')}',
            ),
          ],
        ),
      ),
    );
  }

  String _formatLast(DateTime? ts) {
    if (ts == null) return '—';
    final d = DateTime.now().difference(ts);
    if (d.inMinutes < 1) return tr('just now');
    if (d.inMinutes < 60) return '${d.inMinutes} ${tr('min ago')}';
    if (d.inHours < 24) return '${d.inHours} ${tr('h ago')}';
    return '${d.inDays} ${tr('d ago')}';
  }
}

class _ActionsCard extends StatefulWidget {
  const _ActionsCard({
    required this.syncing,
    required this.canRetry,
    required this.onSync,
    required this.onRetryFailed,
    required this.onAddSample,
    required this.onClearCache,
  });
  final bool syncing;
  final bool canRetry;
  final Future<void> Function() onSync;
  final Future<void> Function() onRetryFailed;
  final Future<void> Function() onAddSample;
  final Future<void> Function() onClearCache;

  @override
  State<_ActionsCard> createState() => _ActionsCardState();
}

class _ActionsCardState extends State<_ActionsCard> with TranslationMixin {
  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            FilledButton.icon(
              key: _OfflineModeScreenState.kSyncNowKey,
              onPressed: widget.syncing ? null : widget.onSync,
              icon: const Icon(Icons.sync),
              label: Text(widget.syncing ? tr('Syncing…') : tr('Sync now')),
            ),
            OutlinedButton.icon(
              key: _OfflineModeScreenState.kRetryFailedKey,
              onPressed: widget.canRetry ? widget.onRetryFailed : null,
              icon: const Icon(Icons.restart_alt),
              label: Text(tr('Retry failed')),
            ),
            OutlinedButton.icon(
              key: _OfflineModeScreenState.kAddSampleKey,
              onPressed: widget.onAddSample,
              icon: const Icon(Icons.cloud_upload_outlined),
              label: Text(tr('Add sample work')),
            ),
            OutlinedButton.icon(
              key: _OfflineModeScreenState.kClearCacheKey,
              onPressed: widget.onClearCache,
              icon: const Icon(Icons.delete_outline),
              label: Text(tr('Clear cache')),
            ),
          ],
        ),
      ),
    );
  }
}

class _QueueCard extends StatefulWidget {
  const _QueueCard({
    required this.title,
    required this.items,
    required this.emptyHint,
    this.isFailed = false,
  });
  final String title;
  final List<_SyncItem> items;
  final String emptyHint;
  final bool isFailed;

  @override
  State<_QueueCard> createState() => _QueueCardState();
}

class _QueueCardState extends State<_QueueCard> with TranslationMixin {
  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  widget.isFailed ? Icons.error_outline : Icons.pending_actions,
                  color: widget.isFailed ? cs.error : cs.primary,
                ),
                const SizedBox(width: 8),
                Text(
                  '${widget.title} (${widget.items.length})',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ],
            ),
            const SizedBox(height: 8),
            if (widget.items.isEmpty)
              Text(widget.emptyHint)
            else
              ...widget.items
                  .take(5)
                  .map(
                    (e) => ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(
                        e.kind.contains('Upload')
                            ? Icons.cloud_upload
                            : Icons.task_alt,
                        color: cs.primary,
                      ),
                      title: Text(e.kind),
                      subtitle: Text(
                        '${(e.sizeKb / 1024).toStringAsFixed(2)} ${tr('MB')} • ${e.id}',
                      ),
                      trailing: widget.isFailed && e.error != null
                          ? Tooltip(
                              message: e.error!,
                              child: const Icon(Icons.info_outline),
                            )
                          : null,
                    ),
                  ),
            if (widget.items.length > 5)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(tr('…and more')),
              ),
          ],
        ),
      ),
    );
  }
}

class _SettingsCard extends StatefulWidget {
  const _SettingsCard({
    required this.autoSyncWifi,
    required this.allowCellular,
    required this.backgroundSync,
    required this.onChanged,
  });
  final bool autoSyncWifi;
  final bool allowCellular;
  final bool backgroundSync;
  final Future<void> Function(bool wifiOnly, bool cellular, bool bg) onChanged;

  @override
  State<_SettingsCard> createState() => _SettingsCardState();
}

class _SettingsCardState extends State<_SettingsCard> with TranslationMixin {
  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              tr('Settings'),
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            SwitchListTile(
              key: _OfflineModeScreenState.kWifiOnlyKey,
              value: widget.autoSyncWifi,
              onChanged: (v) => widget.onChanged(
                v,
                widget.allowCellular,
                widget.backgroundSync,
              ),
              title: Text(tr('Auto-sync on Wi‑Fi')),
              subtitle: Text(
                tr('Sync queued items automatically when on Wi‑Fi'),
              ),
            ),
            SwitchListTile(
              key: _OfflineModeScreenState.kAllowCellularKey,
              value: widget.allowCellular,
              onChanged: (v) => widget.onChanged(
                widget.autoSyncWifi,
                v,
                widget.backgroundSync,
              ),
              title: Text(tr('Allow cellular data')),
              subtitle: Text(tr('Permit sync over mobile networks')),
            ),
            SwitchListTile(
              key: _OfflineModeScreenState.kBackgroundSyncKey,
              value: widget.backgroundSync,
              onChanged: (v) => widget.onChanged(
                widget.autoSyncWifi,
                widget.allowCellular,
                v,
              ),
              title: Text(tr('Background sync')),
              subtitle: Text(
                tr('Run periodic sync in background when permitted'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SyncItem {
  final String id;
  final String kind;
  final int sizeKb;
  final String? error;

  String tr(String text) => text;

  const _SyncItem({
    required this.id,
    required this.kind,
    required this.sizeKb,
    this.error,
  });

  _SyncItem copyWith({String? id, String? kind, int? sizeKb, String? error}) =>
      _SyncItem(
        id: id ?? this.id,
        kind: kind ?? this.kind,
        sizeKb: sizeKb ?? this.sizeKb,
        error: error,
      );

  Map<String, dynamic> toJson() => {
    'id': id,
    'kind': kind,
    'sizeKb': sizeKb,
    'error': error,
  };
  factory _SyncItem.fromJson(Map<String, dynamic> json) => _SyncItem(
    id: json['id'] as String,
    kind: json['kind'] as String,
    sizeKb: (json['sizeKb'] as num).toInt(),
    error: json['error'] as String?,
  );
}

class _Prefs {
  static const autoSyncWifi = 'offline_auto_sync_wifi';
  static const allowCellular = 'offline_allow_cellular';
  static const backgroundSync = 'offline_background_sync';
  static const lastSyncMillis = 'offline_last_sync';
  static const cacheMb = 'offline_cache_mb';
  static const queueJson = 'offline_queue_json';
  static const failedJson = 'offline_failed_json';
  static final refreshKey = GlobalKey<RefreshIndicatorState>();
}

// Allow "unawaited(future)" without analyzer complaining in this file.
void unawaited(Future<void> future) {}
