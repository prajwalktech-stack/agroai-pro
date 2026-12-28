import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

class UsageLimiter {
  static const _prefix = 'usage_limit';

  static String _todayKey(String feature) {
    final now = DateTime.now();
    final date =
        '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
    return '$_prefix:$feature:$date';
  }

  static Future<int> currentUsage(String feature) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_todayKey(feature));
    if (raw == null) return 0;
    try {
      final parsed = jsonDecode(raw) as Map<String, dynamic>;
      return (parsed['count'] as num?)?.toInt() ?? 0;
    } catch (_) {
      return 0;
    }
  }

  static Future<bool> canUse(String feature, int dailyQuota) async {
    final used = await currentUsage(feature);
    return used < dailyQuota;
  }

  static Future<int> increment(String feature, {int by = 1}) async {
    final prefs = await SharedPreferences.getInstance();
    final key = _todayKey(feature);
    final current = await currentUsage(feature);
    final next = current + by;
    await prefs.setString(key, jsonEncode({'count': next}));
    return next;
  }
}
