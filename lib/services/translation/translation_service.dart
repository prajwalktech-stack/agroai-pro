import 'package:flutter/material.dart';
import 'unified_translation_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Comprehensive Translation Service Wrapper
/// Now uses UnifiedTranslationService (Google → Azure → Fallback) under the hood
/// Provides real-time translation with intelligent caching and batch processing
class TranslationService {
  static final TranslationService _instance = TranslationService._internal();
  factory TranslationService() => _instance;
  TranslationService._internal();

  final UnifiedTranslationService _unifiedTranslate =
      UnifiedTranslationService();
  final Map<String, String> _globalCache = {};
  bool _isInitialized = false;
  String _currentLanguage = 'en';

  /// Initialize translation service with API key and target language
  /// Now uses UnifiedTranslationService for automatic Google → Azure → Fallback chain
  Future<void> initialize({String? apiKey, String? targetLanguage}) async {
    if (_isInitialized) return;

    // Initialize Unified Translation service (already initialized in main.dart)
    // This method is kept for backward compatibility

    // Load saved language preference
    final prefs = await SharedPreferences.getInstance();
    _currentLanguage =
        targetLanguage ?? prefs.getString('app_language') ?? 'en';
    await _unifiedTranslate.setTargetLanguage(_currentLanguage);

    _isInitialized = true;
  }

  /// Check if service is initialized
  bool get isInitialized => _isInitialized;

  /// Get current target language
  String get currentLanguage => _currentLanguage;

  /// Set target language for translation
  Future<void> setLanguage(String languageCode) async {
    _currentLanguage = languageCode;
    await _unifiedTranslate.setTargetLanguage(languageCode);

    // Save preference
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('app_language', languageCode);
  }

  /// Translate a single text with caching
  /// Uses UnifiedTranslationService (Google → Azure → Fallback)
  Future<String> translate(
    String text, {
    String sourceLang = 'en',
    bool useCache = true,
  }) async {
    if (!_isInitialized) {
      return text;
    }

    // If target is same as source, no translation needed
    if (_currentLanguage == sourceLang) {
      return text;
    }

    // Check global cache first
    final cacheKey = '${sourceLang}_${_currentLanguage}_$text';
    if (useCache && _globalCache.containsKey(cacheKey)) {
      return _globalCache[cacheKey]!;
    }

    try {
      final translated = await _unifiedTranslate.translate(
        text,
        targetLang: _currentLanguage,
        sourceLang: sourceLang,
      );

      // Cache the result
      _globalCache[cacheKey] = translated;
      return translated;
    } catch (e) {
      // Return original text on error
      return text;
    }
  }

  /// Translate multiple texts in batch for better performance
  /// Uses UnifiedTranslationService (Google → Azure → Fallback)
  Future<List<String>> translateBatch(
    List<String> texts, {
    String sourceLang = 'en',
    bool useCache = true,
  }) async {
    if (!_isInitialized || _currentLanguage == sourceLang) {
      return texts;
    }

    final results = <String>[];
    final textsToTranslate = <String>[];
    final indices = <int>[];

    // Check cache for each text
    for (int i = 0; i < texts.length; i++) {
      final cacheKey = '${sourceLang}_${_currentLanguage}_${texts[i]}';
      if (useCache && _globalCache.containsKey(cacheKey)) {
        results.add(_globalCache[cacheKey]!);
      } else {
        textsToTranslate.add(texts[i]);
        indices.add(i);
        results.add(texts[i]); // Placeholder
      }
    }

    // Translate uncached texts in batch
    if (textsToTranslate.isNotEmpty) {
      try {
        final translations = await _unifiedTranslate.translateBatch(
          textsToTranslate,
          targetLang: _currentLanguage,
          sourceLang: sourceLang,
        );

        // Update results and cache
        for (int i = 0; i < translations.length; i++) {
          final originalIndex = indices[i];
          results[originalIndex] = translations[i];

          final cacheKey =
              '${sourceLang}_${_currentLanguage}_${textsToTranslate[i]}';
          _globalCache[cacheKey] = translations[i];
        }
      } catch (e) {
        // Keep original texts on error
      }
    }

    return results;
  }

  /// Translate a map of key-value pairs (useful for structured data)
  Future<Map<String, String>> translateMap(
    Map<String, String> data, {
    String sourceLang = 'en',
  }) async {
    final values = data.values.toList();
    final translatedValues = await translateBatch(
      values,
      sourceLang: sourceLang,
    );

    final result = <String, String>{};
    final keys = data.keys.toList();
    for (int i = 0; i < keys.length; i++) {
      result[keys[i]] = translatedValues[i];
    }

    return result;
  }

  /// Clear all cached translations
  void clearCache() {
    _globalCache.clear();
    _unifiedTranslate.clearCache();
  }

  /// Get cache statistics
  Map<String, dynamic> getCacheStats() {
    return {
      'globalCacheSize': _globalCache.length,
      'unifiedServiceCache': 'See UnifiedTranslationService.getServiceStatus()',
      'currentLanguage': _currentLanguage,
      'isInitialized': _isInitialized,
    };
  }
}

/// Extension on BuildContext for easy translation access
extension TranslationContext on BuildContext {
  /// Get translation service instance
  TranslationService get translations => TranslationService();

  /// Get current language code
  String get currentLanguage => TranslationService().currentLanguage;
}
