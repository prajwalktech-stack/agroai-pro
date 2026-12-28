import 'package:shared_preferences/shared_preferences.dart';
import 'detection_result.dart';

class DetectionStorage {
  static const _key = 'ai_disease_detections_v1';

  Future<List<DetectionResult>> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw == null) return [];
    try {
      return DetectionResult.decodeList(raw);
    } catch (_) {
      return [];
    }
  }

  Future<void> saveAll(List<DetectionResult> list) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, DetectionResult.encodeList(list));
  }

  Future<void> append(DetectionResult item) async {
    final list = await load();
    list.insert(0, item); // most recent first
    await saveAll(list.take(50).toList()); // cap to 50 entries
  }
}
