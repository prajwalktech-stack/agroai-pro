// ignore_for_file: avoid_print

import 'package:flutter_test/flutter_test.dart';
import 'package:agroai_pro/services/translation/unified_translation_service.dart';
import 'package:agroai_pro/config/api_keys.dart';

/// Test suite for Unified Translation Service
/// Demonstrates the three-tier fallback system:
/// Google Cloud Translation → Azure Translator → Static Fallback
void main() {
  group('UnifiedTranslationService Tests', () {
    late UnifiedTranslationService service;

    setUp(() {
      service = UnifiedTranslationService();
    });

    test('Service initialization', () async {
      await service.initialize();
      expect(service.targetLanguage, 'en'); // Default language
    });

    test('Set target language', () async {
      await service.setTargetLanguage('hi');
      expect(service.targetLanguage, 'hi');
    });

    test('Translation with same source and target returns original', () async {
      await service.setTargetLanguage('en');
      final result = await service.translate(
        'Hello',
        targetLang: 'en',
        sourceLang: 'en',
      );
      expect(result, 'Hello');
    });

    test('Empty string translation returns empty', () async {
      final result = await service.translate('');
      expect(result, '');
    });

    test('Batch translation with empty list returns empty list', () async {
      final results = await service.translateBatch([]);
      expect(results, isEmpty);
    });

    test('Static fallback translations work', () async {
      // Test Hindi fallbacks
      await service.setTargetLanguage('hi');

      // These are in the static fallback dictionary
      final welcomeHi = await service.translate('Welcome', sourceLang: 'en');
      final homeHi = await service.translate('Home', sourceLang: 'en');
      final saveHi = await service.translate('Save', sourceLang: 'en');

      // Should get fallback translations even if APIs fail
      // (actual API translations might differ, but fallbacks always work)
      expect(welcomeHi, isNotEmpty);
      expect(homeHi, isNotEmpty);
      expect(saveHi, isNotEmpty);
    });

    test('Batch translation maintains order', () async {
      await service.setTargetLanguage('hi');

      final texts = ['Welcome', 'Home', 'Back'];
      final results = await service.translateBatch(texts, sourceLang: 'en');

      expect(results.length, texts.length);
      // Each result should be non-empty
      for (final result in results) {
        expect(result, isNotEmpty);
      }
    });

    test('Cache functionality', () async {
      // Clear cache first
      service.clearCache();

      await service.setTargetLanguage('hi');

      // First translation
      final first = await service.translate('Hello', sourceLang: 'en');

      // Second translation (should use cache)
      final second = await service.translate('Hello', sourceLang: 'en');

      // Results should be identical
      expect(first, second);
    });

    test('Service status returns valid information', () {
      final status = service.getServiceStatus();

      expect(status, isNotEmpty);
      expect(status, contains('Unified Translation Service'));
      expect(status, contains('Google Translate'));
      expect(status, contains('Azure Translator'));
      expect(status, contains('Static Fallback'));
    });

    test('Azure usage stats are available', () {
      final stats = service.getAzureUsageStats();

      expect(stats, isNotNull);
      expect(stats['charactersUsed'], isA<int>());
      expect(stats['monthlyLimit'], isA<int>());
      expect(stats['remainingCharacters'], isA<int>());
      expect(stats['percentUsed'], isA<String>());
      expect(stats['isNearLimit'], isA<bool>());
    });

    test('API keys configuration check', () {
      // Verify API keys are configured
      print('Google Translate configured: ${ApiKeys.hasGoogleTranslateKey}');
      print('Azure Translator configured: ${ApiKeys.hasAzureTranslatorKey}');

      // At least one should be configured for the service to work optimally
      expect(
        ApiKeys.hasGoogleTranslateKey || ApiKeys.hasAzureTranslatorKey,
        isTrue,
        reason: 'At least one translation API should be configured',
      );
    });

    test('Multiple language support', () async {
      final languages = ['hi', 'kn', 'te', 'ta'];

      for (final lang in languages) {
        await service.setTargetLanguage(lang);
        expect(service.targetLanguage, lang);

        // Try translating a common word
        final result = await service.translate('Welcome', sourceLang: 'en');
        expect(result, isNotEmpty);
      }
    });

    test('Fallback chain demonstration', () async {
      await service.initialize();
      await service.setTargetLanguage('hi');

      // This will demonstrate the fallback chain:
      // 1. Try Google Cloud Translation
      // 2. If fails, try Azure Translator
      // 3. If fails, use Static Fallback
      // 4. If not in fallback, return original

      final result = await service.translate(
        'Hello, Farmer!',
        sourceLang: 'en',
      );

      print('Translation result: $result');
      print('Service status:\n${service.getServiceStatus()}');

      expect(result, isNotEmpty);
    });
  });
}
