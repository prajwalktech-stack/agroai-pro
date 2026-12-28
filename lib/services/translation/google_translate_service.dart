import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '/services/cost/cost_controls.dart';
import '/services/cost/persistent_cache.dart';
import '/services/cost/usage_limiter.dart';

/// Google Cloud Translation API Service
///
/// Provides real-time translation using Google Cloud Translation API
/// Features:
/// - Automatic language detection
/// - Caching for improved performance
/// - Batch translation support
/// - Offline fallback
class GoogleTranslateService {
  static final GoogleTranslateService _instance =
      GoogleTranslateService._internal();
  factory GoogleTranslateService() => _instance;
  GoogleTranslateService._internal();

  static const String _baseUrl =
      'https://translation.googleapis.com/language/translate/v2';
  String? _apiKey;
  final Map<String, Map<String, String>> _cache = {};
  String _targetLanguage = 'en';
  bool _apiDisabled = false; // Flag to track if API is disabled due to errors

  /// Initialize the service with API key
  Future<void> initialize(String apiKey) async {
    _apiKey = apiKey;
    await _loadTargetLanguage();
  }

  /// Load target language from SharedPreferences
  Future<void> _loadTargetLanguage() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _targetLanguage = prefs.getString('selected_language') ?? 'en';
    } catch (e) {
      _targetLanguage = 'en';
    }
  }

  /// Set target language for translations
  Future<void> setTargetLanguage(String languageCode) async {
    _targetLanguage = languageCode;
    // ignore: avoid_print
    print('🌐 GoogleTranslateService: Target language set to: $languageCode');
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('selected_language', languageCode);
      // ignore: avoid_print
      print('✅ GoogleTranslateService: Language saved to SharedPreferences');
    } catch (e) {
      // ignore: avoid_print
      print('⚠️ GoogleTranslateService: Failed to save language: $e');
      // Continue without saving
    }
  }

  /// Get current target language
  String get targetLanguage => _targetLanguage;

  /// Check if API is disabled (for unified translation service)
  bool get isDisabled => _apiDisabled;

  /// Translate a single text
  Future<String> translate(
    String text, {
    String? targetLang,
    String sourceLang = 'en',
  }) async {
    // Check if API is disabled due to previous errors
    if (_apiDisabled) {
      return text; // Silently return original text
    }

    if (_apiKey == null || _apiKey!.isEmpty) {
      // ignore: avoid_print
      print('⚠️ GoogleTranslateService: No API key, returning original text');
      return text; // Return original if no API key
    }

    final target = targetLang ?? _targetLanguage;
    final persisted = await PersistentCache.get(
      'translate_google',
      '$sourceLang:$target:$text',
    );
    if (persisted != null) return persisted;

    final allowed = await UsageLimiter.canUse(
      'translate',
      CostControls.dailyTranslateRequests,
    );
    if (!allowed) return text;

    // If target is English, no translation needed
    if (target == 'en' && sourceLang == 'en') {
      return text;
    }

    // Check cache first
    final cacheKey = '$sourceLang:$target:$text';
    if (_cache.containsKey(sourceLang) &&
        _cache[sourceLang]!.containsKey(cacheKey)) {
      return _cache[sourceLang]![cacheKey]!;
    }

    try {
      final response = await http.post(
        Uri.parse(_baseUrl),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'q': text,
          'target': target,
          'source': sourceLang,
          'key': _apiKey,
          'format': 'text',
        }),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final translatedText =
            data['data']['translations'][0]['translatedText'] as String;

        // Cache the result
        _cache.putIfAbsent(sourceLang, () => {});
        _cache[sourceLang]![cacheKey] = translatedText;
        await UsageLimiter.increment('translate');
        await PersistentCache.set(
          'translate_google',
          '$sourceLang:$target:$text',
          translatedText,
          ttl: Duration(hours: CostControls.translateCacheHours),
        );

        return translatedText;
      } else if (response.statusCode == 403) {
        // API key is invalid or API not enabled - disable further calls
        _apiDisabled = true;
        // ignore: avoid_print
        print(
          '⚠️ GoogleTranslateService: API authentication failed (403). Dynamic translation disabled. Please ensure all strings are preloaded.',
        );
        return text;
      } else {
        // ignore: avoid_print
        print(
          '❌ GoogleTranslateService: Translation failed with status ${response.statusCode}',
        );
        return text;
      }
    } catch (e) {
      // ignore: avoid_print
      print('❌ GoogleTranslateService: Translation error: $e');
      return text;
    }
  }

  /// Translate multiple texts in batch
  Future<List<String>> translateBatch(
    List<String> texts, {
    String? targetLang,
    String sourceLang = 'en',
  }) async {
    // Check if API is disabled due to previous errors
    if (_apiDisabled) {
      return texts; // Silently return original texts
    }

    if (_apiKey == null || _apiKey!.isEmpty) {
      return texts; // Return original if no API key
    }

    final target = targetLang ?? _targetLanguage;
    final allowed = await UsageLimiter.canUse(
      'translate',
      CostControls.dailyTranslateRequests,
    );
    if (!allowed) return texts;

    // If target is English, no translation needed
    if (target == 'en' && sourceLang == 'en') {
      return texts;
    }

    try {
      final response = await http.post(
        Uri.parse(_baseUrl),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'q': texts,
          'target': target,
          'source': sourceLang,
          'key': _apiKey,
          'format': 'text',
        }),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final translations = data['data']['translations'] as List;
        final results = translations
            .map((t) => t['translatedText'] as String)
            .toList();
        await UsageLimiter.increment('translate', by: texts.length);
        return results;
      } else if (response.statusCode == 403) {
        // API key is invalid or API not enabled - disable further calls
        _apiDisabled = true;
        // ignore: avoid_print
        print(
          '⚠️ GoogleTranslateService: API authentication failed (403). Dynamic translation disabled. Please ensure all strings are preloaded.',
        );
        return texts;
      } else {
        // ignore: avoid_print
        print(
          '❌ GoogleTranslateService: Batch translation failed with status ${response.statusCode}',
        );
        return texts;
      }
    } catch (e) {
      // ignore: avoid_print
      print('❌ GoogleTranslateService: Batch translation error: $e');
      return texts;
    }
  }

  /// Translate a map of strings (useful for UI text)
  Future<Map<String, String>> translateMap(
    Map<String, String> textMap, {
    String? targetLang,
    String sourceLang = 'en',
  }) async {
    final keys = textMap.keys.toList();
    final values = textMap.values.toList();

    final translatedValues = await translateBatch(
      values,
      targetLang: targetLang,
      sourceLang: sourceLang,
    );

    return Map.fromIterables(keys, translatedValues);
  }

  /// Clear translation cache
  void clearCache() {
    _cache.clear();
  }

  /// Get cache size (for debugging)
  int get cacheSize {
    int total = 0;
    for (final langCache in _cache.values) {
      total += langCache.length;
    }
    return total;
  }
}

/// Extension to make translation easier to use
extension TranslateExtension on String {
  /// Translate this string to the current target language
  Future<String> tr([String sourceLang = 'en']) async {
    return await GoogleTranslateService().translate(
      this,
      sourceLang: sourceLang,
    );
  }
}
