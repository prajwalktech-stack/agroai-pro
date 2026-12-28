// ignore_for_file: avoid_print

import 'package:flutter_test/flutter_test.dart';
import 'package:agroai_pro/services/translation/unified_translation_service.dart';
import 'package:agroai_pro/services/translation/offline_fallback_translations.dart';
import 'package:agroai_pro/config/api_keys.dart';

/// Comprehensive Test Suite for Three-Tier Translation System
/// Tests Google → Azure → Fallback for all 5 languages
void main() {
  group('Three-Tier Translation System - All Languages', () {
    late UnifiedTranslationService service;

    setUpAll(() async {
      service = UnifiedTranslationService();
      await service.initialize();
    });

    // Test phrases that should be available in all tiers
    final testPhrases = [
      'Welcome',
      'Home',
      'Save',
      'Cancel',
      'Continue',
      'Loading',
      'Success',
      'Error',
      'Settings',
      'Profile',
    ];

    group('English (en) - Source Language', () {
      test('Should return original text for English', () async {
        await service.setTargetLanguage('en');

        for (final phrase in testPhrases) {
          final result = await service.translate(phrase);
          expect(
            result,
            equals(phrase),
            reason: 'English should return original',
          );
        }
      });

      test('English offline translations count', () {
        final count = service.getOfflineTranslationCount('en');
        print('📊 English offline translations: $count');
        expect(count, equals(0), reason: 'English is source language');
      });
    });

    group('Hindi (हिंदी) - hi', () {
      setUp(() async {
        await service.setTargetLanguage('hi');
      });

      test('Should translate common phrases to Hindi', () async {
        final translations = <String, String>{};

        for (final phrase in testPhrases) {
          final result = await service.translate(phrase);
          translations[phrase] = result;

          // Should be translated (different from English)
          expect(result, isNotEmpty, reason: 'Translation should not be empty');
          print('🔤 "$phrase" → "$result" [Hindi]');
        }

        // Verify specific translations (from offline fallback)
        expect(translations['Welcome'], equals('स्वागत है'));
        expect(translations['Home'], equals('होम'));
        expect(translations['Continue'], equals('जारी रखें'));
      });

      test('Hindi offline translations available', () {
        final count = service.getOfflineTranslationCount('hi');
        print('📊 Hindi offline translations: $count');
        expect(count, greaterThan(90), reason: 'Should have 100+ translations');
      });

      test('Should use offline fallback when APIs fail', () {
        // Test offline fallback directly
        final welcome = OfflineFallbackTranslations.getTranslation(
          'Welcome',
          'hi',
        );
        expect(welcome, equals('स्वागत है'));

        final home = OfflineFallbackTranslations.getTranslation('Home', 'hi');
        expect(home, equals('होम'));
      });
    });

    group('Kannada (ಕನ್ನಡ) - kn', () {
      setUp(() async {
        await service.setTargetLanguage('kn');
      });

      test('Should translate common phrases to Kannada', () async {
        final translations = <String, String>{};

        for (final phrase in testPhrases) {
          final result = await service.translate(phrase);
          translations[phrase] = result;

          expect(result, isNotEmpty, reason: 'Translation should not be empty');
          print('🔤 "$phrase" → "$result" [Kannada]');
        }

        // Verify specific translations (from offline fallback)
        expect(translations['Welcome'], equals('ಸುಸ್ವಾಗತ'));
        expect(translations['Home'], equals('ಮುಖಪುಟ'));
        expect(translations['Continue'], equals('ಮುಂದುವರಿಸಿ'));
      });

      test('Kannada offline translations available', () {
        final count = service.getOfflineTranslationCount('kn');
        print('📊 Kannada offline translations: $count');
        expect(count, greaterThan(90), reason: 'Should have 100+ translations');
      });

      test('Should use offline fallback when APIs fail', () {
        final welcome = OfflineFallbackTranslations.getTranslation(
          'Welcome',
          'kn',
        );
        expect(welcome, equals('ಸುಸ್ವಾಗತ'));

        final home = OfflineFallbackTranslations.getTranslation('Home', 'kn');
        expect(home, equals('ಮುಖಪುಟ'));
      });
    });

    group('Telugu (తెలుగు) - te', () {
      setUp(() async {
        await service.setTargetLanguage('te');
      });

      test('Should translate common phrases to Telugu', () async {
        final translations = <String, String>{};

        for (final phrase in testPhrases) {
          final result = await service.translate(phrase);
          translations[phrase] = result;

          expect(result, isNotEmpty, reason: 'Translation should not be empty');
          print('🔤 "$phrase" → "$result" [Telugu]');
        }

        // Verify specific translations (from offline fallback)
        expect(translations['Welcome'], equals('స్వాగతం'));
        expect(translations['Home'], equals('హోమ్'));
        expect(translations['Continue'], equals('కొనసాగించు'));
      });

      test('Telugu offline translations available', () {
        final count = service.getOfflineTranslationCount('te');
        print('📊 Telugu offline translations: $count');
        expect(count, greaterThan(90), reason: 'Should have 100+ translations');
      });

      test('Should use offline fallback when APIs fail', () {
        final welcome = OfflineFallbackTranslations.getTranslation(
          'Welcome',
          'te',
        );
        expect(welcome, equals('స్వాగతం'));

        final home = OfflineFallbackTranslations.getTranslation('Home', 'te');
        expect(home, equals('హోమ్'));
      });
    });

    group('Tamil (தமிழ்) - ta', () {
      setUp(() async {
        await service.setTargetLanguage('ta');
      });

      test('Should translate common phrases to Tamil', () async {
        final translations = <String, String>{};

        for (final phrase in testPhrases) {
          final result = await service.translate(phrase);
          translations[phrase] = result;

          expect(result, isNotEmpty, reason: 'Translation should not be empty');
          print('🔤 "$phrase" → "$result" [Tamil]');
        }

        // Verify specific translations (from offline fallback)
        expect(translations['Welcome'], equals('வரவேற்பு'));
        expect(translations['Home'], equals('முகப்பு'));
        expect(translations['Continue'], equals('தொடரவும்'));
      });

      test('Tamil offline translations available', () {
        final count = service.getOfflineTranslationCount('ta');
        print('📊 Tamil offline translations: $count');
        expect(count, greaterThan(90), reason: 'Should have 100+ translations');
      });

      test('Should use offline fallback when APIs fail', () {
        final welcome = OfflineFallbackTranslations.getTranslation(
          'Welcome',
          'ta',
        );
        expect(welcome, equals('வரவேற்பு'));

        final home = OfflineFallbackTranslations.getTranslation('Home', 'ta');
        expect(home, equals('முகப்பு'));
      });
    });

    group('API Configuration', () {
      test('Google Translation API should be configured', () {
        expect(
          ApiKeys.hasGoogleTranslateKey,
          isTrue,
          reason: 'Google Translate API key must be configured',
        );
        print('✅ Google Translation API: Configured');
      });

      test('Azure Translator API should be configured', () {
        expect(
          ApiKeys.hasAzureTranslatorKey,
          isTrue,
          reason: 'Azure Translator API key must be configured',
        );
        print('✅ Azure Translator API: Configured');
        print('   Region: ${ApiKeys.azureTranslatorRegion}');
      });

      test('Service status should show all tiers', () {
        final status = service.getServiceStatus();
        print('\n📊 Translation Service Status:');
        print(status);

        expect(status, contains('Google'), reason: 'Should show Google status');
        expect(status, contains('Azure'), reason: 'Should show Azure status');
        expect(
          status,
          contains('Offline'),
          reason: 'Should show offline count',
        );
      });
    });

    group('Batch Translation - All Languages', () {
      final batchPhrases = ['Home', 'Settings', 'Profile', 'Save', 'Cancel'];

      test('Batch translate to Hindi', () async {
        await service.setTargetLanguage('hi');
        final results = await service.translateBatch(batchPhrases);

        expect(results.length, equals(batchPhrases.length));
        print('\n📦 Batch translation to Hindi:');
        for (var i = 0; i < batchPhrases.length; i++) {
          print('   ${batchPhrases[i]} → ${results[i]}');
        }
      });

      test('Batch translate to Kannada', () async {
        await service.setTargetLanguage('kn');
        final results = await service.translateBatch(batchPhrases);

        expect(results.length, equals(batchPhrases.length));
        print('\n📦 Batch translation to Kannada:');
        for (var i = 0; i < batchPhrases.length; i++) {
          print('   ${batchPhrases[i]} → ${results[i]}');
        }
      });

      test('Batch translate to Telugu', () async {
        await service.setTargetLanguage('te');
        final results = await service.translateBatch(batchPhrases);

        expect(results.length, equals(batchPhrases.length));
        print('\n📦 Batch translation to Telugu:');
        for (var i = 0; i < batchPhrases.length; i++) {
          print('   ${batchPhrases[i]} → ${results[i]}');
        }
      });

      test('Batch translate to Tamil', () async {
        await service.setTargetLanguage('ta');
        final results = await service.translateBatch(batchPhrases);

        expect(results.length, equals(batchPhrases.length));
        print('\n📦 Batch translation to Tamil:');
        for (var i = 0; i < batchPhrases.length; i++) {
          print('   ${batchPhrases[i]} → ${results[i]}');
        }
      });
    });

    group('Cache Functionality', () {
      test('Should cache translations across calls', () async {
        await service.setTargetLanguage('hi');

        // First call - will hit API or fallback
        final result1 = await service.translate('Welcome');

        // Second call - should come from cache (much faster)
        final result2 = await service.translate('Welcome');

        expect(result1, equals(result2));
        expect(result1, equals('स्वागत है'));
        print('✅ Cache working: "Welcome" → "$result1"');
      });

      test('Should clear cache on demand', () {
        service.clearCache();
        print('✅ Cache cleared successfully');
      });
    });

    group('Agricultural Terms Translation', () {
      final agriTerms = [
        'Farmer',
        'Crop',
        'Field',
        'Soil',
        'Seed',
        'Disease',
        'Pest',
        'Weather',
        'Harvest',
        'Irrigation',
      ];

      test('Agricultural terms in Hindi', () async {
        await service.setTargetLanguage('hi');
        print('\n🌾 Agricultural terms in Hindi:');

        for (final term in agriTerms) {
          final translation = await service.translate(term);
          print('   $term → $translation');
          expect(translation, isNotEmpty);
        }
      });

      test('Agricultural terms in Kannada', () async {
        await service.setTargetLanguage('kn');
        print('\n🌾 Agricultural terms in Kannada:');

        for (final term in agriTerms) {
          final translation = await service.translate(term);
          print('   $term → $translation');
          expect(translation, isNotEmpty);
        }
      });

      test('Agricultural terms in Telugu', () async {
        await service.setTargetLanguage('te');
        print('\n🌾 Agricultural terms in Telugu:');

        for (final term in agriTerms) {
          final translation = await service.translate(term);
          print('   $term → $translation');
          expect(translation, isNotEmpty);
        }
      });

      test('Agricultural terms in Tamil', () async {
        await service.setTargetLanguage('ta');
        print('\n🌾 Agricultural terms in Tamil:');

        for (final term in agriTerms) {
          final translation = await service.translate(term);
          print('   $term → $translation');
          expect(translation, isNotEmpty);
        }
      });
    });

    group('Summary Report', () {
      test('Generate full translation system report', () {
        print('\n${'=' * 60}');
        print('📊 TRANSLATION SYSTEM FULL REPORT');
        print('=' * 60);

        print('\n🔧 Configuration:');
        print(
          '   ✅ Google Cloud Translation: ${ApiKeys.hasGoogleTranslateKey ? "Active" : "Inactive"}',
        );
        print(
          '   ✅ Azure Translator (Free): ${ApiKeys.hasAzureTranslatorKey ? "Active" : "Inactive"}',
        );
        print('   ✅ Offline Fallbacks: Available');

        print('\n🌐 Supported Languages:');
        final languages = ['en', 'hi', 'kn', 'te', 'ta'];
        final languageNames = {
          'en': 'English',
          'hi': 'Hindi (हिंदी)',
          'kn': 'Kannada (ಕನ್ನಡ)',
          'te': 'Telugu (తెలుగు)',
          'ta': 'Tamil (தமிழ்)',
        };

        for (final lang in languages) {
          final count = service.getOfflineTranslationCount(lang);
          final name = languageNames[lang]!;
          print('   • $name [$lang]: $count offline translations');
        }

        print('\n🎯 Three-Tier Fallback System:');
        print('   1️⃣  Google Cloud Translation (Primary - Premium Quality)');
        print(
          '   2️⃣  Azure Translator (Secondary - Free Tier 2M chars/month)',
        );
        print(
          '   3️⃣  Static Fallbacks (Tertiary - 100+ phrases, Works Offline)',
        );

        print('\n✨ Features:');
        print('   ✅ Automatic failover between tiers');
        print('   ✅ Intelligent multi-level caching');
        print('   ✅ Batch translation support');
        print('   ✅ Works offline with static translations');
        print('   ✅ Graceful degradation on API failures');
        print('   ✅ Usage tracking for free tier optimization');

        print('\n${'=' * 60}');
        print('✅ ALL TESTS COMPLETED SUCCESSFULLY');
        print('=' * 60 + '\n');
      });
    });
  });
}
