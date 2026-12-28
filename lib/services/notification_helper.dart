import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';

class NotificationHelper {
  static final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  static bool _inited = false;

  static Future<void> ensureInit() async {
    if (_inited) return;
    const android = AndroidInitializationSettings('@mipmap/ic_launcher');
    const initSettings = InitializationSettings(android: android);
    await _plugin.initialize(initSettings);
    tzdata.initializeTimeZones();
    try {
      final raw = await FlutterTimezone.getLocalTimezone();
      String name;
      if (raw is String) {
        name = raw as String;
      } else {
        // Newer flutter_timezone versions may return a TimezoneInfo-like
        // object. Attempt to read a `name` property, otherwise fall back
        // to toString() (best-effort).
        try {
          name = (raw as dynamic).name as String;
        } catch (_) {
          name = raw.toString();
        }
      }
      tz.setLocalLocation(tz.getLocation(name));
    } catch (_) {
      tz.setLocalLocation(tz.getLocation('UTC'));
    }
    _inited = true;
  }

  // Schedules a notification once at a future TZ datetime
  static Future<void> scheduleOnce({
    required int id,
    required tz.TZDateTime when,
    required String title,
    required String body,
  }) async {
    await ensureInit();
    final androidDetails = AndroidNotificationDetails(
      'advisory',
      'Advisory',
      importance: Importance.defaultImportance,
      priority: Priority.defaultPriority,
    );
    final details = NotificationDetails(android: androidDetails);
    await _plugin.zonedSchedule(
      id,
      title,
      body,
      when,
      details,
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
    );
  }

  // Persist list of scheduled IDs under a key
  static Future<void> persistScheduledIds(String key, List<int> ids) async {
    final prefs = await SharedPreferences.getInstance();
    final str = ids.map((i) => i.toString()).toList();
    await prefs.setStringList(key, str);
  }

  static Future<List<int>> loadScheduledIds(String key) async {
    final prefs = await SharedPreferences.getInstance();
    final list = prefs.getStringList(key) ?? <String>[];
    return list.map((s) => int.tryParse(s) ?? 0).where((v) => v > 0).toList();
  }

  static Future<void> cancelPersisted(String key) async {
    final ids = await loadScheduledIds(key);
    for (final id in ids) {
      await _plugin.cancel(id);
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(key);
  }

  // Store arbitrary metadata (as JSON string) under a key
  static Future<void> persistMetadata(
    String key,
    Map<String, dynamic> data,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    final jsonStr = jsonEncode(data);
    await prefs.setString(key, jsonStr);
  }

  // Maintain a central index of reminder keys so UI can enumerate them
  static const String _indexKey = 'reminders_index_keys';

  static Future<void> persistIndexAdd(String key) async {
    final prefs = await SharedPreferences.getInstance();
    final list = prefs.getStringList(_indexKey) ?? <String>[];
    if (!list.contains(key)) {
      list.add(key);
      await prefs.setStringList(_indexKey, list);
    }
  }

  static Future<void> persistIndexRemove(String key) async {
    final prefs = await SharedPreferences.getInstance();
    final list = prefs.getStringList(_indexKey) ?? <String>[];
    if (list.contains(key)) {
      list.remove(key);
      await prefs.setStringList(_indexKey, list);
    }
  }

  static Future<List<String>> loadIndexKeys() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getStringList(_indexKey) ?? <String>[];
  }

  static Future<Map<String, dynamic>?> loadMetadata(String key) async {
    final prefs = await SharedPreferences.getInstance();
    final s = prefs.getString(key);
    if (s == null) return null;
    try {
      final m = jsonDecode(s) as Map<String, dynamic>;
      return m;
    } catch (_) {
      return null;
    }
  }

  static Future<void> removeMetadata(String key) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(key);
  }

  // Cancel a range of ids
  static Future<void> cancelRange(int idBase, int count) async {
    for (int i = 0; i < count; i++) {
      await _plugin.cancel(idBase + i);
    }
  }

  // Cancel a single scheduled id
  static Future<void> cancelId(int id) async {
    await _plugin.cancel(id);
  }

  // Persist a plan (list of occurrence objects) under a key
  static Future<void> persistPlan(
    String key,
    List<Map<String, dynamic>> plan,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    final jsonStr = jsonEncode(plan);
    await prefs.setString(key, jsonStr);
  }

  static Future<List<Map<String, dynamic>>?> loadPlan(String key) async {
    final prefs = await SharedPreferences.getInstance();
    final s = prefs.getString(key);
    if (s == null) return null;
    try {
      final list = jsonDecode(s) as List<dynamic>;
      return list
          .map((e) => Map<String, dynamic>.from(e as Map<String, dynamic>))
          .toList();
    } catch (_) {
      return null;
    }
  }

  static Future<void> removePlan(String key) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(key);
  }
}
