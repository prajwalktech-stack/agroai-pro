import 'google_translate_service.dart';
import 'azure_translator_service.dart';
import 'offline_fallback_translations.dart';
import '/config/api_keys.dart';
import '/services/cost/cost_controls.dart';
import '/services/cost/persistent_cache.dart';
import '/services/cost/usage_limiter.dart';

/// Unified Translation Service with Three-Tier Failover
///
/// Priority System:
/// 1. Google Cloud Translate (Primary - Most accurate, premium)
/// 2. Azure Translator (Secondary - High quality, reliable fallback - Free Tier Optimized)
/// 3. Static Fallback Translations (Tertiary - Offline support)
///
/// Features:
/// - Automatic failover between services with retry logic
/// - Intelligent caching across all tiers (minimizes API usage)
/// - Graceful degradation (no errors if services fail)
/// - Works for all user roles (farmer, student, researcher, gardener)
/// - Azure Free Tier optimized (2M characters/month)
/// - Rate limit handling (429 errors)
/// - Usage tracking for free tier monitoring
/// - Comprehensive error handling and logging
class UnifiedTranslationService {
  static final UnifiedTranslationService _instance =
      UnifiedTranslationService._internal();
  factory UnifiedTranslationService() => _instance;
  UnifiedTranslationService._internal();

  final GoogleTranslateService _googleService = GoogleTranslateService();
  final AzureTranslatorService _azureService = AzureTranslatorService();

  // Global cache for all translation tiers
  final Map<String, Map<String, String>> _unifiedCache = {};
  String _targetLanguage = 'en';

  // Track which services are available
  bool _googleAvailable = true;
  bool _azureAvailable = true;

  /// Initialize the unified translation service
  Future<void> initialize() async {
    // Initialize Google Translate if key is available
    if (ApiKeys.hasGoogleTranslateKey) {
      await _googleService.initialize(ApiKeys.googleTranslate);
      _googleAvailable = true;
      // ignore: avoid_print
      print('✅ Google Cloud Translate initialized');
    } else {
      _googleAvailable = false;
      // ignore: avoid_print
      print('⚠️ Google Cloud Translate: No API key');
    }

    // Check Azure availability
    if (_azureService.isConfigured) {
      _azureAvailable = true;
      // ignore: avoid_print
      print('✅ Azure Translator initialized (Free Tier - Student)');
      // ignore: avoid_print
      print('   Limit: 2M characters/month with aggressive caching');
    } else {
      _azureAvailable = false;
      // ignore: avoid_print
      print('⚠️ Azure Translator: No API key');
    }

    // ignore: avoid_print
    print('🌐 Unified Translation Service ready');
    // ignore: avoid_print
    print('   Priority: Google → Azure (Free Tier) → Fallback');
  }

  /// Set target language for translations
  Future<void> setTargetLanguage(String languageCode) async {
    _targetLanguage = languageCode;
    await _googleService.setTargetLanguage(languageCode);
    // ignore: avoid_print
    print('🌐 Target language set to: $languageCode');
  }

  /// Get current target language
  String get targetLanguage => _targetLanguage;

  /// Translate a single text using three-tier system with perfect fallback chain
  Future<String> translate(
    String text, {
    String? targetLang,
    String sourceLang = 'en',
  }) async {
    if (text.isEmpty) return text;

    final target = targetLang ?? _targetLanguage;
    final persistentKey = '$sourceLang:$target:$text';

    final persisted = await PersistentCache.get('translate', persistentKey);
    if (persisted != null) return persisted;

    final allowed = await UsageLimiter.canUse(
      'translate',
      CostControls.dailyTranslateRequests,
    );
    if (!allowed) {
      return _getFallbackTranslation(text, target) ?? text;
    }

    // Skip translation if target is same as source
    if (target == sourceLang) return text;

    // Check unified cache first (fastest path)
    final cacheKey = '$sourceLang:$target:$text';
    if (_unifiedCache.containsKey(sourceLang) &&
        _unifiedCache[sourceLang]!.containsKey(cacheKey)) {
      return _unifiedCache[sourceLang]![cacheKey]!;
    }

    String? translatedText;

    // TIER 1: Try Google Cloud Translate (Primary - Priority 1)
    if (_googleAvailable && ApiKeys.hasGoogleTranslateKey) {
      try {
        final result = await _googleService.translate(
          text,
          targetLang: target,
          sourceLang: sourceLang,
        );

        // Check if translation was successful (not same as input and not disabled)
        if (!_googleService.isDisabled && result != text) {
          translatedText = result;
          _cacheTranslation(sourceLang, cacheKey, translatedText);
          await UsageLimiter.increment('translate');
          await PersistentCache.set(
            'translate',
            persistentKey,
            translatedText,
            ttl: Duration(hours: CostControls.translateCacheHours),
          );
          // ignore: avoid_print
          print('✅ [Tier 1: Google] "$text" → "$translatedText" [$target]');
          return translatedText;
        } else if (_googleService.isDisabled) {
          // Google got disabled due to API issues
          _googleAvailable = false;
          // ignore: avoid_print
          print('⚠️ [Tier 1: Google] Service disabled, falling back to Azure');
        }
      } catch (e) {
        // Google failed, mark as unavailable and continue to Azure
        _googleAvailable = false;
        // ignore: avoid_print
        print('❌ [Tier 1: Google] Error: $e - Falling back to Azure');
      }
    }

    // TIER 2: Try Azure Translator (Secondary - Priority 2)
    if (_azureAvailable && _azureService.isAvailable) {
      try {
        final result = await _azureService.translate(
          text,
          targetLang: target,
          sourceLang: sourceLang,
        );

        if (result != null && result.isNotEmpty && result != text) {
          translatedText = result;
          _cacheTranslation(sourceLang, cacheKey, translatedText);
          await UsageLimiter.increment('translate');
          await PersistentCache.set(
            'translate',
            persistentKey,
            translatedText,
            ttl: Duration(hours: CostControls.translateCacheHours),
          );
          // ignore: avoid_print
          print('✅ [Tier 2: Azure] "$text" → "$translatedText" [$target]');
          return translatedText;
        } else {
          // Azure returned null or same text
          // ignore: avoid_print
          print('⚠️ [Tier 2: Azure] No translation, falling back to static');
        }
      } catch (e) {
        _azureAvailable = false;
        // ignore: avoid_print
        print('❌ [Tier 2: Azure] Error: $e - Falling back to static');
      }
    }

    // TIER 3: Static Fallback Translations (Tertiary - Priority 3)
    final fallback = _getFallbackTranslation(text, target);
    if (fallback != null && fallback.isNotEmpty && fallback != text) {
      _cacheTranslation(sourceLang, cacheKey, fallback);
      await PersistentCache.set(
        'translate',
        persistentKey,
        fallback,
        ttl: Duration(hours: CostControls.translateCacheHours),
      );
      // ignore: avoid_print
      print('✅ [Tier 3: Fallback] "$text" → "$fallback" [$target]');
      return fallback;
    }

    // No translation available - return original text
    // This is normal for technical terms or proper nouns
    // Cache original to avoid retrying
    _cacheTranslation(sourceLang, cacheKey, text);
    await PersistentCache.set(
      'translate',
      persistentKey,
      text,
      ttl: Duration(hours: CostControls.translateCacheHours),
    );
    // ignore: avoid_print
    print('ℹ️ [Original] Keeping original text: "$text" [$target]');
    return text;
  }

  /// Translate multiple texts in batch with perfect fallback chain
  Future<List<String>> translateBatch(
    List<String> texts, {
    String? targetLang,
    String sourceLang = 'en',
  }) async {
    if (texts.isEmpty) return texts;

    final target = targetLang ?? _targetLanguage;
    if (target == sourceLang) return texts;

    // TIER 1: Try Google Cloud Translate (Primary)
    if (_googleAvailable && ApiKeys.hasGoogleTranslateKey) {
      try {
        final results = await _googleService.translateBatch(
          texts,
          targetLang: target,
          sourceLang: sourceLang,
        );

        if (!_googleService.isDisabled && results.length == texts.length) {
          // Verify results are different from input
          bool hasTranslations = false;
          for (int i = 0; i < texts.length; i++) {
            if (results[i] != texts[i]) {
              hasTranslations = true;
              break;
            }
          }

          if (hasTranslations) {
            // ignore: avoid_print
            print('✅ [Tier 1: Google Batch] Translated ${texts.length} texts');
            return results;
          }
        } else if (_googleService.isDisabled) {
          _googleAvailable = false;
          // ignore: avoid_print
          print(
            '⚠️ [Tier 1: Google Batch] Service disabled, falling back to Azure',
          );
        }
      } catch (e) {
        _googleAvailable = false;
        // ignore: avoid_print
        print('❌ [Tier 1: Google Batch] Error: $e - Falling back to Azure');
      }
    }

    // TIER 2: Try Azure Translator (Secondary)
    if (_azureAvailable && _azureService.isAvailable) {
      try {
        final results = await _azureService.translateBatch(
          texts,
          targetLang: target,
          sourceLang: sourceLang,
        );

        if (results != null && results.length == texts.length) {
          // ignore: avoid_print
          print('✅ [Tier 2: Azure Batch] Translated ${texts.length} texts');
          return results;
        } else {
          // ignore: avoid_print
          print(
            '⚠️ [Tier 2: Azure Batch] Incomplete results, falling back to individual',
          );
        }
      } catch (e) {
        _azureAvailable = false;
        // ignore: avoid_print
        print('❌ [Tier 2: Azure Batch] Error: $e - Falling back to individual');
      }
    }

    // TIER 3: Fallback - translate individually using the full fallback chain
    // ignore: avoid_print
    print(
      'ℹ️ [Tier 3: Individual] Translating ${texts.length} texts one by one',
    );
    final results = <String>[];
    for (final text in texts) {
      results.add(
        await translate(text, targetLang: target, sourceLang: sourceLang),
      );
    }

    return results;
  }

  /// Cache a translation in unified cache
  void _cacheTranslation(
    String sourceLang,
    String cacheKey,
    String translation,
  ) {
    _unifiedCache.putIfAbsent(sourceLang, () => {});
    _unifiedCache[sourceLang]![cacheKey] = translation;
  }

  /// Get fallback translation from comprehensive offline translations
  /// Uses the OfflineFallbackTranslations class which contains 100+ translations
  /// per language covering all critical UI elements and agricultural terms
  ///
  /// This ensures the app works perfectly offline with extensive vocabulary
  String? _getFallbackTranslation(String text, String targetLang) {
    return OfflineFallbackTranslations.getTranslation(text, targetLang);
  }

  /// Get count of available offline translations for a language
  int getOfflineTranslationCount(String targetLang) {
    return OfflineFallbackTranslations.getTranslationCount(targetLang);
  }

  /// Check if offline translation exists for specific text
  bool hasOfflineTranslation(String text, String targetLang) {
    return OfflineFallbackTranslations.hasTranslation(text, targetLang);
  }

  /// Clear all caches
  void clearCache() {
    _unifiedCache.clear();
    _googleService.clearCache();
    _azureService.clearCache();
  }

  /// Get service status report
  String getServiceStatus() {
    final buffer = StringBuffer();
    buffer.writeln('🌐 Unified Translation Service Status:');
    buffer.writeln('');
    buffer.writeln('Priority 1 - Google Translate:');
    buffer.writeln(
      '  ${_googleAvailable && ApiKeys.hasGoogleTranslateKey ? "✅ Active" : "❌ Unavailable"}',
    );
    buffer.writeln('');
    buffer.writeln('Priority 2 - Azure Translator (Free Tier):');
    buffer.writeln(
      '  ${_azureAvailable && _azureService.isAvailable ? "✅ Active" : "❌ Unavailable"}',
    );

    // Add Azure usage stats if available
    if (_azureAvailable && _azureService.isAvailable) {
      final stats = _azureService.getUsageStats();
      buffer.writeln(
        '  Characters: ${stats['charactersUsed']} / ${stats['monthlyLimit']}',
      );
      buffer.writeln('  Usage: ${stats['percentUsed']}');
      if (stats['isNearLimit'] == true) {
        buffer.writeln('  ⚠️ Warning: Approaching free tier limit!');
      }
    }

    buffer.writeln('');
    buffer.writeln('Priority 3 - Static Fallback (Offline Support):');
    buffer.writeln('  ✅ Always Available');
    final offlineCount = getOfflineTranslationCount(_targetLanguage);
    buffer.writeln('  Offline Translations: $offlineCount phrases');
    buffer.writeln('  Works without internet connection');
    buffer.writeln('');
    buffer.writeln('Target Language: $_targetLanguage');
    buffer.writeln('Cache Size: ${_unifiedCache.length} entries');

    return buffer.toString();
  }

  /// Get Azure free tier usage statistics
  Map<String, dynamic> getAzureUsageStats() {
    return _azureService.getUsageStats();
  }

  /// Reset Azure usage counter (call at start of each month)
  void resetAzureUsageCounter() {
    _azureService.resetUsageCounter();
  }
}
