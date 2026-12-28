import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../config/role_features_config.dart';

/// Role-based offline storage service
/// Only caches data for features that are actually connected and accessible
class RoleBasedOfflineStorage {
  static const String _prefixFeature = 'offline_feature_';
  static const String _keyLastSync = 'offline_last_sync';
  static const String _keyTotalSize = 'offline_total_size_mb';

  /// Save offline data for a specific feature (only if feature is available for role)
  static Future<bool> saveFeatureData({
    required String role,
    required String featureKey,
    required Map<String, dynamic> data,
  }) async {
    // Check if feature is available for this role
    if (!RoleFeatures.isFeatureAvailable(role, featureKey)) {
      debugPrint(
        '⚠️ Feature $featureKey not available for role $role - skipping save',
      );
      return false;
    }

    // Check if feature supports offline
    if (!RoleFeatures.supportsOffline(role, featureKey)) {
      debugPrint(
        '⚠️ Feature $featureKey does not support offline - skipping save',
      );
      return false;
    }

    try {
      final prefs = await SharedPreferences.getInstance();
      final key = '$_prefixFeature${role}_$featureKey';
      final jsonString = jsonEncode({
        'data': data,
        'timestamp': DateTime.now().millisecondsSinceEpoch,
        'role': role,
        'feature': featureKey,
      });

      final success = await prefs.setString(key, jsonString);

      if (success) {
        // Update total cache size
        await _updateCacheSize(prefs);
        debugPrint('✓ Saved offline data for $featureKey (role: $role)');
      }

      return success;
    } catch (e) {
      debugPrint('❌ Error saving offline data for $featureKey: $e');
      return false;
    }
  }

  /// Load offline data for a specific feature
  static Future<Map<String, dynamic>?> loadFeatureData({
    required String role,
    required String featureKey,
  }) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final key = '$_prefixFeature${role}_$featureKey';
      final jsonString = prefs.getString(key);

      if (jsonString == null) {
        return null;
      }

      final decoded = jsonDecode(jsonString) as Map<String, dynamic>;
      return decoded['data'] as Map<String, dynamic>?;
    } catch (e) {
      debugPrint('❌ Error loading offline data for $featureKey: $e');
      return null;
    }
  }

  /// Get all cached features for a role
  static Future<Map<String, Map<String, dynamic>>> getAllCachedFeaturesForRole(
    String role,
  ) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final prefix = '$_prefixFeature${role}_';
      final result = <String, Map<String, dynamic>>{};

      final keys = prefs.getKeys().where((key) => key.startsWith(prefix));

      for (final key in keys) {
        final featureKey = key.replaceFirst(prefix, '');
        final jsonString = prefs.getString(key);

        if (jsonString != null) {
          try {
            final decoded = jsonDecode(jsonString) as Map<String, dynamic>;
            result[featureKey] = decoded['data'] as Map<String, dynamic>;
          } catch (e) {
            debugPrint('⚠️ Error decoding cached data for $featureKey: $e');
          }
        }
      }

      return result;
    } catch (e) {
      debugPrint('❌ Error loading cached features: $e');
      return {};
    }
  }

  /// Clear offline data for a specific feature
  static Future<bool> clearFeatureData({
    required String role,
    required String featureKey,
  }) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final key = '$_prefixFeature${role}_$featureKey';
      final success = await prefs.remove(key);

      if (success) {
        await _updateCacheSize(prefs);
        debugPrint('✓ Cleared offline data for $featureKey (role: $role)');
      }

      return success;
    } catch (e) {
      debugPrint('❌ Error clearing offline data for $featureKey: $e');
      return false;
    }
  }

  /// Clear all offline data for a role
  static Future<bool> clearAllDataForRole(String role) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final prefix = '$_prefixFeature${role}_';
      final keys = prefs
          .getKeys()
          .where((key) => key.startsWith(prefix))
          .toList();

      var success = true;
      for (final key in keys) {
        final removed = await prefs.remove(key);
        if (!removed) success = false;
      }

      if (success) {
        await _updateCacheSize(prefs);
        debugPrint('✓ Cleared all offline data for role: $role');
      }

      return success;
    } catch (e) {
      debugPrint('❌ Error clearing all offline data: $e');
      return false;
    }
  }

  /// Get cache statistics for a role
  static Future<CacheStatistics> getCacheStatistics(String role) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final prefix = '$_prefixFeature${role}_';
      final keys = prefs.getKeys().where((key) => key.startsWith(prefix));

      var totalSizeBytes = 0;
      var featureCount = 0;
      final Map<String, int> featureSizes = {};
      final Map<String, DateTime> featureTimestamps = {};

      for (final key in keys) {
        final jsonString = prefs.getString(key);
        if (jsonString != null) {
          featureCount++;
          final sizeBytes = jsonString.length;
          totalSizeBytes += sizeBytes;

          try {
            final decoded = jsonDecode(jsonString) as Map<String, dynamic>;
            final featureKey = key.replaceFirst(prefix, '');
            featureSizes[featureKey] = sizeBytes;

            final timestamp = decoded['timestamp'] as int?;
            if (timestamp != null) {
              featureTimestamps[featureKey] =
                  DateTime.fromMillisecondsSinceEpoch(timestamp);
            }
          } catch (e) {
            debugPrint('⚠️ Error parsing cache entry: $e');
          }
        }
      }

      final lastSync = await getLastSyncTime();
      final totalSizeMb = totalSizeBytes / (1024 * 1024);

      return CacheStatistics(
        role: role,
        totalSizeMb: totalSizeMb,
        featureCount: featureCount,
        featureSizes: featureSizes,
        featureTimestamps: featureTimestamps,
        lastSync: lastSync,
      );
    } catch (e) {
      debugPrint('❌ Error getting cache statistics: $e');
      return CacheStatistics(
        role: role,
        totalSizeMb: 0,
        featureCount: 0,
        featureSizes: {},
        featureTimestamps: {},
        lastSync: null,
      );
    }
  }

  /// Update last sync timestamp
  static Future<void> updateLastSyncTime() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(_keyLastSync, DateTime.now().millisecondsSinceEpoch);
    } catch (e) {
      debugPrint('❌ Error updating last sync time: $e');
    }
  }

  /// Get last sync timestamp
  static Future<DateTime?> getLastSyncTime() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final timestamp = prefs.getInt(_keyLastSync);
      if (timestamp == null) return null;
      return DateTime.fromMillisecondsSinceEpoch(timestamp);
    } catch (e) {
      debugPrint('❌ Error getting last sync time: $e');
      return null;
    }
  }

  /// Cleanup old cached data (older than specified days)
  static Future<int> cleanupOldData({
    required String role,
    int olderThanDays = 7,
  }) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final prefix = '$_prefixFeature${role}_';
      final keys = prefs.getKeys().where((key) => key.startsWith(prefix));
      final cutoffDate = DateTime.now().subtract(Duration(days: olderThanDays));

      var removedCount = 0;

      for (final key in keys) {
        final jsonString = prefs.getString(key);
        if (jsonString != null) {
          try {
            final decoded = jsonDecode(jsonString) as Map<String, dynamic>;
            final timestamp = decoded['timestamp'] as int?;

            if (timestamp != null) {
              final date = DateTime.fromMillisecondsSinceEpoch(timestamp);
              if (date.isBefore(cutoffDate)) {
                await prefs.remove(key);
                removedCount++;
              }
            }
          } catch (e) {
            debugPrint('⚠️ Error processing key $key: $e');
          }
        }
      }

      if (removedCount > 0) {
        await _updateCacheSize(prefs);
        debugPrint('✓ Cleaned up $removedCount old cache entries');
      }

      return removedCount;
    } catch (e) {
      debugPrint('❌ Error cleaning up old data: $e');
      return 0;
    }
  }

  /// Export cache data for debugging
  static Future<Map<String, dynamic>> exportCacheData(String role) async {
    try {
      final allData = await getAllCachedFeaturesForRole(role);
      final stats = await getCacheStatistics(role);

      return {
        'role': role,
        'exportTime': DateTime.now().toIso8601String(),
        'statistics': stats.toJson(),
        'features': allData,
      };
    } catch (e) {
      debugPrint('❌ Error exporting cache data: $e');
      return {'error': e.toString()};
    }
  }

  /// Update total cache size (internal helper)
  static Future<void> _updateCacheSize(SharedPreferences prefs) async {
    try {
      var totalSize = 0;
      final keys = prefs.getKeys().where(
        (key) => key.startsWith(_prefixFeature),
      );

      for (final key in keys) {
        final value = prefs.getString(key);
        if (value != null) {
          totalSize += value.length;
        }
      }

      final sizeMb = totalSize / (1024 * 1024);
      await prefs.setDouble(_keyTotalSize, sizeMb);
    } catch (e) {
      debugPrint('⚠️ Error updating cache size: $e');
    }
  }

  /// Get total cache size across all roles
  static Future<double> getTotalCacheSizeMb() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getDouble(_keyTotalSize) ?? 0.0;
    } catch (e) {
      debugPrint('❌ Error getting total cache size: $e');
      return 0.0;
    }
  }

  /// Validate cache integrity
  static Future<List<String>> validateCacheIntegrity(String role) async {
    final errors = <String>[];

    try {
      final prefs = await SharedPreferences.getInstance();
      final prefix = '$_prefixFeature${role}_';
      final keys = prefs.getKeys().where((key) => key.startsWith(prefix));

      for (final key in keys) {
        final featureKey = key.replaceFirst(prefix, '');

        // Check if feature still exists in config
        if (!RoleFeatures.isFeatureAvailable(role, featureKey)) {
          errors.add('Feature $featureKey no longer available for role $role');
          continue;
        }

        // Try to decode data
        final jsonString = prefs.getString(key);
        if (jsonString != null) {
          try {
            jsonDecode(jsonString);
          } catch (e) {
            errors.add('Invalid JSON for $featureKey: $e');
          }
        }
      }
    } catch (e) {
      errors.add('Validation error: $e');
    }

    return errors;
  }
}

/// Cache statistics model
class CacheStatistics {
  final String role;
  final double totalSizeMb;
  final int featureCount;
  final Map<String, int> featureSizes;
  final Map<String, DateTime> featureTimestamps;
  final DateTime? lastSync;

  const CacheStatistics({
    required this.role,
    required this.totalSizeMb,
    required this.featureCount,
    required this.featureSizes,
    required this.featureTimestamps,
    this.lastSync,
  });

  Map<String, dynamic> toJson() => {
    'role': role,
    'totalSizeMb': totalSizeMb,
    'featureCount': featureCount,
    'featureSizes': featureSizes.map((k, v) => MapEntry(k, v / 1024)), // KB
    'featureTimestamps': featureTimestamps.map(
      (k, v) => MapEntry(k, v.toIso8601String()),
    ),
    'lastSync': lastSync?.toIso8601String(),
  };

  String getFormattedSize() {
    if (totalSizeMb < 0.01) {
      return '${(totalSizeMb * 1024).toStringAsFixed(2)} KB';
    }
    return '${totalSizeMb.toStringAsFixed(2)} MB';
  }

  String getTimeSinceLastSync() {
    if (lastSync == null) return 'Never';

    final duration = DateTime.now().difference(lastSync!);
    if (duration.inMinutes < 1) return 'Just now';
    if (duration.inMinutes < 60) return '${duration.inMinutes}m ago';
    if (duration.inHours < 24) return '${duration.inHours}h ago';
    return '${duration.inDays}d ago';
  }
}
