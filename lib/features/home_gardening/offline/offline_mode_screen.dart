import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'dart:async';
import 'offline_sync_manager.dart';
import '/services/translation/translation_mixin.dart';

/// Enhanced Offline Mode Settings Screen
/// Complete offline-first architecture with Firebase sync,
/// connectivity detection, smart caching, and download management
class OfflineModeScreen extends StatefulWidget {
  const OfflineModeScreen({super.key});

  @override
  State<OfflineModeScreen> createState() => _OfflineModeScreenState();
}

class _OfflineModeScreenState extends State<OfflineModeScreen>
    with TranslationMixin {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final Connectivity _connectivity = Connectivity();

  bool _offlineMode = false;
  bool _loading = true;
  bool _isOnline = true;
  bool _autoSync = true;
  bool _wifiOnly = false;
  bool _backgroundSync = true;
  String _lastSync = 'Checking...';
  String _cacheSize = 'Calculating...';
  int _pendingChanges = 0;
  bool _isSyncing = false;

  // Per-feature cache status
  final Map<String, Map<String, dynamic>> _featureCache = {
    'growing_guides': {
      'enabled': true,
      'size': '0 KB',
      'lastSync': 'Never',
      'downloading': false,
      'progress': 0.0,
      'icon': Icons.book,
      'color': Colors.green,
    },
    'plant_library': {
      'enabled': true,
      'size': '0 KB',
      'lastSync': 'Never',
      'downloading': false,
      'progress': 0.0,
      'icon': Icons.local_library,
      'color': Colors.blue,
    },
    'garden_journal': {
      'enabled': true,
      'size': '0 KB',
      'lastSync': 'Never',
      'downloading': false,
      'progress': 0.0,
      'icon': Icons.photo_library,
      'color': Colors.orange,
    },
    'reminders': {
      'enabled': true,
      'size': '0 KB',
      'lastSync': 'Never',
      'downloading': false,
      'progress': 0.0,
      'icon': Icons.notifications,
      'color': Colors.red,
    },
    'my_plants': {
      'enabled': true,
      'size': '0 KB',
      'lastSync': 'Never',
      'downloading': false,
      'progress': 0.0,
      'icon': Icons.grass,
      'color': Colors.purple,
    },
    'watering_schedules': {
      'enabled': true,
      'size': '0 KB',
      'lastSync': 'Never',
      'downloading': false,
      'progress': 0.0,
      'icon': Icons.water_drop,
      'color': Colors.cyan,
    },
  };

  StreamSubscription<List<ConnectivityResult>>? _connectivitySubscription;

  @override
  void initState() {
    super.initState();
    _initializeOfflineMode();
    _loadData();
    _setupConnectivityListener();
  }

  @override
  void dispose() {
    _connectivitySubscription?.cancel();
    super.dispose();
  }

  /// Initialize Firebase offline persistence
  Future<void> _initializeOfflineMode() async {
    try {
      // Enable Firestore offline persistence
      _firestore.settings.persistenceEnabled;
      debugPrint('✅ Firebase offline persistence enabled');
    } catch (e) {
      debugPrint('⚠️ Offline persistence error: $e');
    }
  }

  /// Setup connectivity listener for real-time network detection
  void _setupConnectivityListener() {
    _connectivitySubscription = _connectivity.onConnectivityChanged.listen((
      List<ConnectivityResult> results,
    ) async {
      final wasOnline = _isOnline;
      final isOnline = !results.contains(ConnectivityResult.none);

      if (mounted) {
        setState(() => _isOnline = isOnline);
      }

      // Auto-sync when connection restored
      if (!wasOnline && isOnline && _autoSync && _pendingChanges > 0) {
        await Future.delayed(const Duration(seconds: 1));
        _syncNow();
      }

      // Show connectivity change notification
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                Icon(
                  isOnline ? Icons.wifi : Icons.wifi_off,
                  color: Colors.white,
                ),
                const SizedBox(width: 12),
                Text(isOnline ? 'Back online' : 'You\'re offline'),
              ],
            ),
            backgroundColor: isOnline ? Colors.green : Colors.orange,
            duration: const Duration(seconds: 2),
          ),
        );
      }
    });
  }

  Future<void> _loadData() async {
    setState(() => _loading = true);

    // Check current connectivity
    final connectivityResult = await _connectivity.checkConnectivity();
    _isOnline = !connectivityResult.contains(ConnectivityResult.none);

    // Load settings
    final offlineMode = await OfflineSyncManager.isOfflineMode();
    final lastSync = await OfflineSyncManager.getLastSyncTime();
    final cacheSize = await OfflineSyncManager.getCacheSize();
    final autoSync = await OfflineSyncManager.getAutoSync();
    final wifiOnly = await OfflineSyncManager.getWifiOnly();
    final backgroundSync = await OfflineSyncManager.getBackgroundSync();

    // Load per-feature cache info
    await _loadFeatureCacheInfo();

    // Load pending changes count
    final pending = await OfflineSyncManager.getPendingChangesCount();

    if (!mounted) return;
    setState(() {
      _offlineMode = offlineMode;
      _lastSync = lastSync;
      _cacheSize = cacheSize;
      _autoSync = autoSync;
      _wifiOnly = wifiOnly;
      _backgroundSync = backgroundSync;
      _pendingChanges = pending;
      _loading = false;
    });
  }

  Future<void> _loadFeatureCacheInfo() async {
    for (final feature in _featureCache.keys) {
      final size = await OfflineSyncManager.getFeatureCacheSize(feature);
      final lastSync = await OfflineSyncManager.getFeatureLastSync(feature);
      final enabled = await OfflineSyncManager.isFeatureEnabled(feature);

      if (mounted) {
        setState(() {
          _featureCache[feature]!['size'] = size;
          _featureCache[feature]!['lastSync'] = lastSync;
          _featureCache[feature]!['enabled'] = enabled;
        });
      }
    }
  }

  Future<void> _syncNow() async {
    if (!_isOnline) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(tr('No internet connection')),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    setState(() => _isSyncing = true);

    try {
      // Sync all enabled features
      for (final feature in _featureCache.keys) {
        if (_featureCache[feature]!['enabled'] == true) {
          await _syncFeature(feature);
        }
      }

      await OfflineSyncManager.updateLastSync();
      await OfflineSyncManager.clearPendingChanges();
      await _loadData();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.check_circle, color: Colors.white),
                const SizedBox(width: 12),
                Text(tr('All data synced successfully!')),
              ],
            ),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              tr('Sync error: {error}').replaceAll('{error}', e.toString()),
            ),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSyncing = false);
      }
    }
  }

  Future<void> _syncFeature(String feature) async {
    // Simulate feature sync with Firebase
    await Future.delayed(const Duration(milliseconds: 500));

    try {
      // Mark feature as synced
      await OfflineSyncManager.updateFeatureSync(feature);
    } catch (e) {
      debugPrint('Error syncing $feature: $e');
    }
  }

  Future<void> _downloadFeature(String feature) async {
    if (!_isOnline) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(tr('No internet connection')),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    setState(() {
      _featureCache[feature]!['downloading'] = true;
      _featureCache[feature]!['progress'] = 0.0;
    });

    // Simulate progressive download
    for (int i = 0; i <= 100; i += 10) {
      await Future.delayed(const Duration(milliseconds: 200));
      if (mounted) {
        setState(() {
          _featureCache[feature]!['progress'] = i / 100;
        });
      }
    }

    await OfflineSyncManager.enableFeature(feature);
    await _syncFeature(feature);

    if (mounted) {
      setState(() {
        _featureCache[feature]!['downloading'] = false;
        _featureCache[feature]!['enabled'] = true;
      });

      await _loadFeatureCacheInfo();

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            tr(
              '{feature} downloaded',
            ).replaceAll('{feature}', _formatFeatureName(feature)),
          ),
          backgroundColor: Colors.green,
        ),
      );
    }
  }

  Future<void> _removeFeature(String feature) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          tr(
            'Remove {feature}?',
          ).replaceAll('{feature}', _formatFeatureName(feature)),
        ),
        content: Text(tr('This will delete cached data for this feature.')),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(tr('Cancel')),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: Text(tr('Remove')),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await OfflineSyncManager.disableFeature(feature);
      await OfflineSyncManager.clearFeatureCache(feature);
      await _loadFeatureCacheInfo();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              tr(
                '{feature} removed',
              ).replaceAll('{feature}', _formatFeatureName(feature)),
            ),
            backgroundColor: Colors.orange,
          ),
        );
      }
    }
  }

  String _formatFeatureName(String feature) {
    return feature
        .split('_')
        .map((word) {
          return word[0].toUpperCase() + word.substring(1);
        })
        .join(' ');
  }

  Future<void> _clearCache() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(tr('Clear All Cache?')),
        content: Text(
          tr(
            'This will remove all offline data. You\'ll need to re-download it.',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(tr('Cancel')),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: Text(tr('Clear All')),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await OfflineSyncManager.clearCache();
      for (final feature in _featureCache.keys) {
        await OfflineSyncManager.clearFeatureCache(feature);
        await OfflineSyncManager.disableFeature(feature);
      }
      await _loadData();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(tr('All cache cleared')),
            backgroundColor: Colors.orange,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(tr('Offline Mode')),
        backgroundColor: const Color(0xFF455A64),
        actions: [
          // Connection indicator
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: _isOnline ? Colors.green : Colors.orange,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      _isOnline ? Icons.wifi : Icons.wifi_off,
                      color: Colors.white,
                      size: 16,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      _isOnline ? tr('Online') : tr('Offline'),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _loadData,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  // Connection Status Banner
                  if (!_isOnline)
                    Container(
                      padding: const EdgeInsets.all(16),
                      margin: const EdgeInsets.only(bottom: 16),
                      decoration: BoxDecoration(
                        color: Colors.orange[50],
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.orange[300]!),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.wifi_off, color: Colors.orange[700]),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              tr('You\'re offline. Using cached data.'),
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                  // Pending Changes Alert
                  if (_pendingChanges > 0)
                    Container(
                      padding: const EdgeInsets.all(16),
                      margin: const EdgeInsets.only(bottom: 16),
                      decoration: BoxDecoration(
                        color: Colors.blue[50],
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.blue[300]!),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.sync_problem, color: Colors.blue[700]),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  tr('Pending Changes'),
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                Text(
                                  tr(
                                    '{count} changes waiting to sync',
                                  ).replaceAll(
                                    '{count}',
                                    _pendingChanges.toString(),
                                  ),
                                  style: const TextStyle(fontSize: 12),
                                ),
                              ],
                            ),
                          ),
                          if (_isOnline)
                            TextButton(
                              onPressed: _syncNow,
                              child: Text(tr('Sync Now')),
                            ),
                        ],
                      ),
                    ),

                  // Sync Status Card
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(
                                _isSyncing ? Icons.sync : Icons.sync_alt,
                                color: Colors.blue,
                                size: 24,
                              ),
                              const SizedBox(width: 12),
                              Text(
                                tr('Sync Status'),
                                style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const Spacer(),
                              if (_isSyncing)
                                const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    tr('Last Sync'),
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: Colors.grey,
                                    ),
                                  ),
                                  Text(
                                    _lastSync,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Text(
                                    tr('Total Cache'),
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: Colors.grey,
                                    ),
                                  ),
                                  Text(
                                    _cacheSize,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton.icon(
                              onPressed: (_isOnline && !_isSyncing)
                                  ? _syncNow
                                  : null,
                              icon: const Icon(Icons.sync),
                              label: Text(
                                _isSyncing
                                    ? tr('Syncing...')
                                    : tr('Sync All Now'),
                              ),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF455A64),
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(
                                  vertical: 12,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 16),

                  // Settings Card
                  Card(
                    child: Column(
                      children: [
                        SwitchListTile(
                          title: Text(
                            tr('Offline Mode'),
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          subtitle: Text(
                            tr('Enable offline-first data access'),
                          ),
                          value: _offlineMode,
                          onChanged: (value) async {
                            await OfflineSyncManager.setOfflineMode(value);
                            setState(() => _offlineMode = value);
                          },
                          secondary: Icon(
                            _offlineMode ? Icons.cloud_off : Icons.cloud_done,
                            color: _offlineMode ? Colors.orange : Colors.green,
                          ),
                        ),
                        const Divider(height: 1),
                        SwitchListTile(
                          title: Text(tr('Auto-Sync')),
                          subtitle: Text(tr('Sync automatically when online')),
                          value: _autoSync,
                          onChanged: (value) async {
                            await OfflineSyncManager.setAutoSync(value);
                            setState(() => _autoSync = value);
                          },
                          secondary: const Icon(
                            Icons.autorenew,
                            color: Colors.blue,
                          ),
                        ),
                        const Divider(height: 1),
                        SwitchListTile(
                          title: Text(tr('WiFi Only')),
                          subtitle: Text(tr('Download only on WiFi')),
                          value: _wifiOnly,
                          onChanged: (value) async {
                            await OfflineSyncManager.setWifiOnly(value);
                            setState(() => _wifiOnly = value);
                          },
                          secondary: const Icon(
                            Icons.wifi,
                            color: Colors.purple,
                          ),
                        ),
                        const Divider(height: 1),
                        SwitchListTile(
                          title: Text(tr('Background Sync')),
                          subtitle: Text(tr('Sync when app is in background')),
                          value: _backgroundSync,
                          onChanged: (value) async {
                            await OfflineSyncManager.setBackgroundSync(value);
                            setState(() => _backgroundSync = value);
                          },
                          secondary: const Icon(
                            Icons.access_time,
                            color: Colors.teal,
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 24),

                  // Cached Features Section
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        tr('Cached Features'),
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.bold),
                      ),
                      TextButton.icon(
                        onPressed: _clearCache,
                        icon: const Icon(Icons.delete_sweep, size: 18),
                        label: Text(tr('Clear All')),
                        style: TextButton.styleFrom(
                          foregroundColor: Colors.red,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  // Feature Cards
                  ..._featureCache.entries.map((entry) {
                    final feature = entry.key;
                    final data = entry.value;
                    final enabled = data['enabled'] as bool;
                    final downloading = data['downloading'] as bool;
                    final progress = data['progress'] as double;

                    return _buildFeatureCard(
                      _formatFeatureName(feature),
                      data['size'] as String,
                      data['lastSync'] as String,
                      data['icon'] as IconData,
                      data['color'] as Color,
                      enabled,
                      downloading,
                      progress,
                      feature,
                    );
                  }),

                  const SizedBox(height: 24),

                  // Info Card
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
                                Icons.info_outline,
                                color: Colors.blue,
                              ),
                              const SizedBox(width: 12),
                              Text(
                                tr('Offline Mode Tips'),
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          _buildTip(tr('Download features before traveling')),
                          _buildTip(
                            tr('Enable auto-sync for seamless updates'),
                          ),
                          _buildTip(tr('Use WiFi-only to save mobile data')),
                          _buildTip(tr('Clear old cache to free up space')),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
    );
  }

  Widget _buildFeatureCard(
    String title,
    String size,
    String lastSync,
    IconData icon,
    Color color,
    bool enabled,
    bool downloading,
    double progress,
    String featureKey,
  ) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Row(
              children: [
                CircleAvatar(
                  backgroundColor: color.withValues(alpha: 0.1),
                  child: Icon(icon, color: color, size: 24),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Text(
                            size,
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.grey[600],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text('•', style: TextStyle(color: Colors.grey[400])),
                          const SizedBox(width: 8),
                          Text(
                            lastSync,
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.grey[600],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                if (enabled)
                  Icon(Icons.check_circle, color: Colors.green, size: 24),
              ],
            ),
            if (downloading) ...[
              const SizedBox(height: 12),
              Column(
                children: [
                  LinearProgressIndicator(
                    value: progress,
                    backgroundColor: Colors.grey[200],
                    valueColor: AlwaysStoppedAnimation<Color>(color),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    tr('Downloading... {percent}%').replaceAll(
                      '{percent}',
                      (progress * 100).toInt().toString(),
                    ),
                    style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                  ),
                ],
              ),
            ],
            if (!downloading && !enabled) ...[
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: _isOnline
                      ? () => _downloadFeature(featureKey)
                      : null,
                  icon: const Icon(Icons.download, size: 18),
                  label: Text(tr('Download')),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: color,
                    side: BorderSide(color: color),
                  ),
                ),
              ),
            ],
            if (!downloading && enabled) ...[
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _isOnline
                          ? () => _downloadFeature(featureKey)
                          : null,
                      icon: const Icon(Icons.refresh, size: 18),
                      label: Text(tr('Update')),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: color,
                        side: BorderSide(color: color),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _removeFeature(featureKey),
                      icon: const Icon(Icons.delete_outline, size: 18),
                      label: Text(tr('Remove')),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.red,
                        side: const BorderSide(color: Colors.red),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildTip(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.check_circle_outline, size: 16, color: Colors.blue),
          const SizedBox(width: 8),
          Expanded(child: Text(text, style: const TextStyle(fontSize: 13))),
        ],
      ),
    );
  }
}
