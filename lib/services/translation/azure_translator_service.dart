import 'dart:convert';
import 'package:http/http.dart' as http;
import '/config/api_keys.dart';

/// Microsoft Azure Translator Service
///
/// Optimized for Azure Free Tier (Student Subscription)
/// Free Tier Limits:
/// - 2 million characters/month free
/// - Rate limiting applies
/// - No cost but usage monitored
///
/// Features:
/// - High-quality neural machine translation
/// - Support for 100+ languages
/// - Automatic language detection
/// - Batch translation support
/// - Aggressive caching to minimize API usage
/// - Rate limit handling (429 errors)
class AzureTranslatorService {
  static final AzureTranslatorService _instance =
      AzureTranslatorService._internal();
  factory AzureTranslatorService() => _instance;
  AzureTranslatorService._internal();

  static const String _baseUrl =
      'https://api.cognitive.microsofttranslator.com';
  final String _apiKey = ApiKeys.azureTranslatorKey;
  final String _region = ApiKeys.azureTranslatorRegion;
  final Map<String, Map<String, String>> _cache = {};
  bool _isAvailable = true;

  // Free tier usage tracking (optional, for monitoring)
  int _charactersTranslated = 0;
  static const int _freeMonthlyLimit = 2000000; // 2 million characters

  /// Check if Azure Translator is properly configured
  bool get isConfigured => ApiKeys.hasAzureTranslatorKey;

  /// Check if service is available (not disabled due to errors)
  bool get isAvailable => _isAvailable && isConfigured;

  /// Translate a single text
  Future<String?> translate(
    String text, {
    required String targetLang,
    String sourceLang = 'en',
  }) async {
    if (!isAvailable) return null;
    if (text.isEmpty) return text;

    // Check cache first
    final cacheKey = '$sourceLang:$targetLang:$text';
    if (_cache.containsKey(sourceLang) &&
        _cache[sourceLang]!.containsKey(cacheKey)) {
      return _cache[sourceLang]![cacheKey];
    }

    try {
      final response = await http.post(
        Uri.parse('$_baseUrl/translate?api-version=3.0&to=$targetLang'),
        headers: {
          'Ocp-Apim-Subscription-Key': _apiKey,
          'Ocp-Apim-Subscription-Region': _region,
          'Content-Type': 'application/json',
        },
        body: jsonEncode([
          {'text': text},
        ]),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as List;
        if (data.isNotEmpty) {
          final translations = data[0]['translations'] as List;
          if (translations.isNotEmpty) {
            final translatedText = translations[0]['text'] as String;

            // Track character usage for free tier monitoring
            _charactersTranslated += text.length;

            // Cache the result
            _cache.putIfAbsent(sourceLang, () => {});
            _cache[sourceLang]![cacheKey] = translatedText;

            // ignore: avoid_print
            print(
              '✅ Azure Translator: "$text" → "$translatedText" ($targetLang)',
            );
            // ignore: avoid_print
            print(
              '   [Free Tier] Characters used: $_charactersTranslated / $_freeMonthlyLimit',
            );
            return translatedText;
          }
        }
      } else if (response.statusCode == 429) {
        // Rate limit exceeded - wait and retry handled by unified service
        // ignore: avoid_print
        print(
          '⚠️ Azure Translator: Rate limit reached (429). Will retry with other service.',
        );
        return null;
      } else if (response.statusCode == 401 || response.statusCode == 403) {
        _isAvailable = false;
        // ignore: avoid_print
        print('⚠️ Azure Translator: Authentication failed. Service disabled.');
        return null;
      } else {
        // ignore: avoid_print
        print('❌ Azure Translator: Failed with status ${response.statusCode}');
        return null;
      }
    } catch (e) {
      // ignore: avoid_print
      print('❌ Azure Translator: Error - $e');
      return null;
    }

    return null;
  }

  /// Translate multiple texts in batch
  Future<List<String>?> translateBatch(
    List<String> texts, {
    required String targetLang,
    String sourceLang = 'en',
  }) async {
    if (!isAvailable) return null;
    if (texts.isEmpty) return texts;

    try {
      final body = texts.map((text) => {'text': text}).toList();

      final response = await http.post(
        Uri.parse('$_baseUrl/translate?api-version=3.0&to=$targetLang'),
        headers: {
          'Ocp-Apim-Subscription-Key': _apiKey,
          'Ocp-Apim-Subscription-Region': _region,
          'Content-Type': 'application/json',
        },
        body: jsonEncode(body),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as List;
        final results = <String>[];

        // Track character usage
        int batchCharCount = 0;
        for (var text in texts) {
          batchCharCount += text.length;
        }
        _charactersTranslated += batchCharCount;

        for (var item in data) {
          final translations = item['translations'] as List;
          if (translations.isNotEmpty) {
            results.add(translations[0]['text'] as String);
          }
        }

        // ignore: avoid_print
        print(
          '✅ Azure Translator: Batch translated ${texts.length} texts to $targetLang',
        );
        // ignore: avoid_print
        print(
          '   [Free Tier] Characters used: $_charactersTranslated / $_freeMonthlyLimit',
        );
        return results;
      } else if (response.statusCode == 429) {
        // Rate limit - free tier has lower rate limits
        // ignore: avoid_print
        print(
          '⚠️ Azure Translator: Rate limit reached. Consider caching more aggressively.',
        );
        return null;
      } else if (response.statusCode == 401 || response.statusCode == 403) {
        _isAvailable = false;
        // ignore: avoid_print
        print('⚠️ Azure Translator: Authentication failed. Service disabled.');
        return null;
      } else {
        // ignore: avoid_print
        print(
          '❌ Azure Translator: Batch failed with status ${response.statusCode}',
        );
        return null;
      }
    } catch (e) {
      // ignore: avoid_print
      print('❌ Azure Translator: Batch error - $e');
      return null;
    }
  }

  /// Clear translation cache
  void clearCache() {
    _cache.clear();
  }

  /// Get cache size
  int get cacheSize {
    int total = 0;
    for (final langCache in _cache.values) {
      total += langCache.length;
    }
    return total;
  }

  /// Re-enable service (useful after fixing authentication issues)
  void enableService() {
    _isAvailable = true;
  }

  /// Get free tier usage statistics
  Map<String, dynamic> getUsageStats() {
    final percentUsed = (_charactersTranslated / _freeMonthlyLimit * 100)
        .toStringAsFixed(2);
    return {
      'charactersUsed': _charactersTranslated,
      'monthlyLimit': _freeMonthlyLimit,
      'remainingCharacters': _freeMonthlyLimit - _charactersTranslated,
      'percentUsed': '$percentUsed%',
      'isNearLimit': _charactersTranslated > _freeMonthlyLimit * 0.8,
    };
  }

  /// Reset character counter (call at start of each month)
  void resetUsageCounter() {
    _charactersTranslated = 0;
    // ignore: avoid_print
    print('🔄 Azure Translator: Usage counter reset for new month');
  }
}
