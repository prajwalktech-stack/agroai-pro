import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';

/// Enhanced Offline Sync Manager
/// Handles caching, sync management, and offline-first architecture
/// with per-feature control and smart synchronization
class OfflineSyncManager {
  static const String _lastSyncKey = 'garden_last_sync_v1';
  static const String _cachedGuidesKey = 'garden_cached_guides_v1';
  static const String _offlineModeKey = 'garden_offline_mode_v1';
  static const String _autoSyncKey = 'garden_auto_sync_v1';
  static const String _wifiOnlyKey = 'garden_wifi_only_v1';
  static const String _backgroundSyncKey = 'garden_background_sync_v1';
  static const String _pendingChangesKey = 'garden_pending_changes_v1';

  /// Get auto-sync setting
  static Future<bool> getAutoSync() async {
    final sp = await SharedPreferences.getInstance();
    return sp.getBool(_autoSyncKey) ?? true;
  }

  /// Set auto-sync
  static Future<void> setAutoSync(bool enabled) async {
    final sp = await SharedPreferences.getInstance();
    await sp.setBool(_autoSyncKey, enabled);
  }

  /// Get WiFi-only setting
  static Future<bool> getWifiOnly() async {
    final sp = await SharedPreferences.getInstance();
    return sp.getBool(_wifiOnlyKey) ?? false;
  }

  /// Set WiFi-only
  static Future<void> setWifiOnly(bool enabled) async {
    final sp = await SharedPreferences.getInstance();
    await sp.setBool(_wifiOnlyKey, enabled);
  }

  /// Get background sync setting
  static Future<bool> getBackgroundSync() async {
    final sp = await SharedPreferences.getInstance();
    return sp.getBool(_backgroundSyncKey) ?? true;
  }

  /// Set background sync
  static Future<void> setBackgroundSync(bool enabled) async {
    final sp = await SharedPreferences.getInstance();
    await sp.setBool(_backgroundSyncKey, enabled);
  }

  /// Get pending changes count
  static Future<int> getPendingChangesCount() async {
    final sp = await SharedPreferences.getInstance();
    return sp.getInt(_pendingChangesKey) ?? 0;
  }

  /// Increment pending changes
  static Future<void> incrementPendingChanges() async {
    final sp = await SharedPreferences.getInstance();
    final current = sp.getInt(_pendingChangesKey) ?? 0;
    await sp.setInt(_pendingChangesKey, current + 1);
  }

  /// Clear pending changes
  static Future<void> clearPendingChanges() async {
    final sp = await SharedPreferences.getInstance();
    await sp.setInt(_pendingChangesKey, 0);
  }

  /// Get feature cache size
  static Future<String> getFeatureCacheSize(String feature) async {
    final sp = await SharedPreferences.getInstance();
    final key = 'garden_feature_${feature}_cache';
    final data = sp.getString(key);
    if (data == null) return '0 KB';

    final size = data.length;
    if (size < 1024) {
      return '$size bytes';
    } else if (size < 1024 * 1024) {
      return '${(size / 1024).toStringAsFixed(1)} KB';
    } else {
      return '${(size / (1024 * 1024)).toStringAsFixed(1)} MB';
    }
  }

  /// Get feature last sync time
  static Future<String> getFeatureLastSync(String feature) async {
    final sp = await SharedPreferences.getInstance();
    final key = 'garden_feature_${feature}_last_sync';
    final lastSync = sp.getString(key);
    if (lastSync == null) return 'Never';

    final lastSyncTime = DateTime.parse(lastSync);
    final now = DateTime.now();
    final difference = now.difference(lastSyncTime);

    if (difference.inMinutes < 1) {
      return 'Just now';
    } else if (difference.inMinutes < 60) {
      return '${difference.inMinutes}m ago';
    } else if (difference.inHours < 24) {
      return '${difference.inHours}h ago';
    } else {
      return '${difference.inDays}d ago';
    }
  }

  /// Check if feature is enabled
  static Future<bool> isFeatureEnabled(String feature) async {
    final sp = await SharedPreferences.getInstance();
    final key = 'garden_feature_${feature}_enabled';
    return sp.getBool(key) ?? false;
  }

  /// Enable feature
  static Future<void> enableFeature(String feature) async {
    final sp = await SharedPreferences.getInstance();
    final key = 'garden_feature_${feature}_enabled';
    await sp.setBool(key, true);
  }

  /// Disable feature
  static Future<void> disableFeature(String feature) async {
    final sp = await SharedPreferences.getInstance();
    final key = 'garden_feature_${feature}_enabled';
    await sp.setBool(key, false);
  }

  /// Update feature sync timestamp
  static Future<void> updateFeatureSync(String feature) async {
    final sp = await SharedPreferences.getInstance();
    final key = 'garden_feature_${feature}_last_sync';
    await sp.setString(key, DateTime.now().toIso8601String());

    // Also update cache with mock data
    final cacheKey = 'garden_feature_${feature}_cache';
    await sp.setString(
      cacheKey,
      jsonEncode({
        'feature': feature,
        'data': 'Mock cached data for $feature',
        'timestamp': DateTime.now().toIso8601String(),
      }),
    );
  }

  /// Clear feature cache
  static Future<void> clearFeatureCache(String feature) async {
    final sp = await SharedPreferences.getInstance();
    final cacheKey = 'garden_feature_${feature}_cache';
    final syncKey = 'garden_feature_${feature}_last_sync';
    await sp.remove(cacheKey);
    await sp.remove(syncKey);
  }

  /// Check if data needs syncing (older than 24 hours)
  static Future<bool> needsSync() async {
    final sp = await SharedPreferences.getInstance();
    final lastSync = sp.getString(_lastSyncKey);
    if (lastSync == null) return true;

    final lastSyncTime = DateTime.parse(lastSync);
    final now = DateTime.now();
    final difference = now.difference(lastSyncTime);

    return difference.inHours >= 24;
  }

  /// Update last sync timestamp
  static Future<void> updateLastSync() async {
    final sp = await SharedPreferences.getInstance();
    await sp.setString(_lastSyncKey, DateTime.now().toIso8601String());
  }

  /// Check if offline mode is enabled
  static Future<bool> isOfflineMode() async {
    final sp = await SharedPreferences.getInstance();
    return sp.getBool(_offlineModeKey) ?? false;
  }

  /// Toggle offline mode
  static Future<void> setOfflineMode(bool enabled) async {
    final sp = await SharedPreferences.getInstance();
    await sp.setBool(_offlineModeKey, enabled);
  }

  /// Cache growing guides for offline access
  static Future<void> cacheGrowingGuides(
    List<Map<String, dynamic>> guides,
  ) async {
    final sp = await SharedPreferences.getInstance();
    final encoded = guides.map((g) => jsonEncode(g)).toList();
    await sp.setStringList(_cachedGuidesKey, encoded);
  }

  /// Get cached growing guides
  static Future<List<Map<String, dynamic>>> getCachedGuides() async {
    final sp = await SharedPreferences.getInstance();
    final cached = sp.getStringList(_cachedGuidesKey) ?? [];
    return cached
        .map((s) {
          try {
            return jsonDecode(s) as Map<String, dynamic>;
          } catch (_) {
            return <String, dynamic>{};
          }
        })
        .where((m) => m.isNotEmpty)
        .toList();
  }

  /// Check data freshness
  static Future<String> getLastSyncTime() async {
    final sp = await SharedPreferences.getInstance();
    final lastSync = sp.getString(_lastSyncKey);
    if (lastSync == null) return 'Never synced';

    final lastSyncTime = DateTime.parse(lastSync);
    final now = DateTime.now();
    final difference = now.difference(lastSyncTime);

    if (difference.inMinutes < 60) {
      return '${difference.inMinutes} minutes ago';
    } else if (difference.inHours < 24) {
      return '${difference.inHours} hours ago';
    } else {
      return '${difference.inDays} days ago';
    }
  }

  /// Get cache size estimate
  static Future<String> getCacheSize() async {
    final sp = await SharedPreferences.getInstance();
    int totalSize = 0;

    // Estimate size from all garden-related keys
    final keys = sp.getKeys().where((k) => k.startsWith('garden_'));
    for (final key in keys) {
      final value = sp.get(key);
      if (value is String) {
        totalSize += value.length;
      } else if (value is List<String>) {
        totalSize += value.join('').length;
      }
    }

    // Convert to KB or MB
    if (totalSize < 1024) {
      return '$totalSize bytes';
    } else if (totalSize < 1024 * 1024) {
      return '${(totalSize / 1024).toStringAsFixed(1)} KB';
    } else {
      return '${(totalSize / (1024 * 1024)).toStringAsFixed(1)} MB';
    }
  }

  /// Clear all cached data
  static Future<void> clearCache() async {
    final sp = await SharedPreferences.getInstance();
    final keys = sp.getKeys().where((k) => k.startsWith('garden_cached_'));
    for (final key in keys) {
      await sp.remove(key);
    }
  }
}
