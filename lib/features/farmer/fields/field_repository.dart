// Three-tier translation: Google Translation API → Azure Translation API → Offline Static Translations

import 'dart:math';
import 'package:shared_preferences/shared_preferences.dart';
import 'field_models.dart';

class FieldRepository {
  static const _kFieldsKey = 'fields.v1';

  /// Load all stored fields.
  static Future<List<FieldProfile>> loadFields() async {
    final prefs = await SharedPreferences.getInstance();
    final s = prefs.getString(_kFieldsKey);
    if (s == null) return const [];
    try {
      return decodeFields(s);
    } catch (_) {
      return const [];
    }
  }

  static Future<void> _save(List<FieldProfile> all) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kFieldsKey, encodeFields(all));
  }

  /// Add a new field.
  static Future<FieldProfile> addField(FieldProfile field) async {
    final all = await loadFields();
    final updated = [...all, field];
    await _save(updated);
    return field;
  }

  /// Update an existing field by id.
  static Future<FieldProfile?> updateField(FieldProfile updated) async {
    final all = await loadFields();
    final idx = all.indexWhere((f) => f.id == updated.id);
    if (idx == -1) return null;
    all[idx] = updated;
    await _save(all);
    return updated;
  }

  static Future<void> deleteField(String id) async {
    final all = await loadFields();
    await _save(all.where((f) => f.id != id).toList());
  }

  /// Simple id generator.
  static String newId() {
    final r = Random();
    return List.generate(12, (_) => r.nextInt(36).toRadixString(36)).join();
  }
}
