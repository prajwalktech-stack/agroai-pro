import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

class AskDraftStore {
  static String _key(String userId) => 'ask.draft.$userId';

  Future<void> save(
    String userId, {
    required String title,
    required List<Map<String, dynamic>> messages,
  }) async {
    final p = await SharedPreferences.getInstance();
    final payload = jsonEncode({'title': title, 'messages': messages});
    await p.setString(_key(userId), payload);
  }

  Future<(String title, List<Map<String, dynamic>> messages)?> load(
    String userId,
  ) async {
    final p = await SharedPreferences.getInstance();
    final s = p.getString(_key(userId));
    if (s == null) return null;
    final j = jsonDecode(s) as Map<String, dynamic>;
    return (
      (j['title'] as String?) ?? '',
      (j['messages'] as List).cast<Map<String, dynamic>>(),
    );
  }

  Future<void> clear(String userId) async {
    final p = await SharedPreferences.getInstance();
    await p.remove(_key(userId));
  }
}
