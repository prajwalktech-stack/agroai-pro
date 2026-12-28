import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

class PersistentCache {
  static const _prefix = 'persistent_cache';

  static String _key(String namespace, String key) =>
      '$_prefix:$namespace:$key';

  static Future<void> set(
    String namespace,
    String key,
    String value, {
    required Duration ttl,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final expiresAt = DateTime.now().add(ttl).millisecondsSinceEpoch;
    final payload = jsonEncode({'v': value, 'exp': expiresAt});
    await prefs.setString(_key(namespace, key), payload);
  }

  static Future<String?> get(String namespace, String key) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key(namespace, key));
    if (raw == null) return null;

    try {
      final data = jsonDecode(raw) as Map<String, dynamic>;
      final exp = (data['exp'] as num?)?.toInt() ?? 0;
      if (DateTime.now().millisecondsSinceEpoch > exp) {
        await prefs.remove(_key(namespace, key));
        return null;
      }
      return data['v'] as String?;
    } catch (_) {
      await prefs.remove(_key(namespace, key));
      return null;
    }
  }
}
