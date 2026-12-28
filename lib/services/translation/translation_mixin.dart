import 'package:flutter/material.dart';
import 'unified_translation_service.dart';
import '/main.dart' show getFallbackTranslation;

/// Global translation cache shared across all widgets
/// This ensures cache is cleared when language changes
class _GlobalTranslationCache {
  static final _GlobalTranslationCache _instance =
      _GlobalTranslationCache._internal();
  factory _GlobalTranslationCache() => _instance;
  _GlobalTranslationCache._internal();

  final Map<String, Map<String, String>> _cache =
      {}; // {language: {text: translation}}
  String _currentLanguage = 'en';

  String? get(String text, String language) {
    return _cache[language]?[text];
  }

  void put(String text, String translation, String language) {
    _cache.putIfAbsent(language, () => {});
    _cache[language]![text] = translation;
  }

  void clearForLanguage(String language) {
    _cache.remove(language);
    // ignore: avoid_print
    print('🗑️ GlobalTranslationCache: Cleared cache for language: $language');
  }

  void clearAll() {
    _cache.clear();
    // ignore: avoid_print
    print('🗑️ GlobalTranslationCache: Cleared all translation caches');
  }

  void setCurrentLanguage(String language) {
    if (_currentLanguage != language) {
      _currentLanguage = language;
      // Don't clear cache - keep translations for all languages
      // ignore: avoid_print
      print('🌐 GlobalTranslationCache: Language changed to: $language');
    }
  }
}

/// Mixin to add translation capabilities to any StatefulWidget
///
/// Now uses three-tier translation system:
/// 1. Google Cloud Translate (Priority 1)
/// 2. Azure Translator (Priority 2)
/// 3. Static Fallback (Priority 3)
///
/// Usage in your State class:
/// ```dart
/// class _MyWidgetState extends State<MyWidget> with TranslationMixin {
///   @override
///   Widget build(BuildContext context) {
///     return Text(tr('Hello World'));
///   }
/// }
/// ```
mixin TranslationMixin<T extends StatefulWidget> on State<T> {
  final _globalCache = _GlobalTranslationCache();
  final _translateService = UnifiedTranslationService();
  final Set<String> _pendingTranslations = <String>{};

  /// Translate a string synchronously (uses cache if available)
  String tr(String text) {
    // Get current language
    final lang = _translateService.targetLanguage;
    final cacheKey = '$lang::$text';

    // Update global cache language
    _globalCache.setCurrentLanguage(lang);

    // Return cached translation if available
    final cached = _globalCache.get(text, lang);
    if (cached != null) {
      // ignore: avoid_print
      print('🔍 TranslationMixin.tr: Found cached "$text" → "$cached"');
      return cached;
    }

    if (lang == 'en') {
      _globalCache.put(text, text, lang);
      return text;
    }

    // Check fallback translations first (offline support)
    final fallback = getFallbackTranslation(text, lang);
    if (fallback != null && fallback != text) {
      _globalCache.put(text, fallback, lang);
      // ignore: avoid_print
      print('📚 TranslationMixin.tr: Using fallback "$text" → "$fallback"');
      return fallback;
    }

    // ignore: avoid_print
    print('⚠️ TranslationMixin.tr: No cache/fallback for "$text", fetching...');
    // Return original text and fetch translation in background
    if (_pendingTranslations.add(cacheKey)) {
      _fetchTranslation(text, lang);
    }
    return text;
  }

  /// Fetch and cache translation
  Future<void> _fetchTranslation(String text, String lang) async {
    final cacheKey = '$lang::$text';
    try {
      final translated = await _translateService.translate(
        text,
        targetLang: lang,
      );
      if (mounted) {
        setState(() {
          _globalCache.put(text, translated, lang);
        });
      }
    } catch (e) {
      // Check fallback on API failure
      final fallback = getFallbackTranslation(text, lang);
      if (fallback != null && fallback != text && mounted) {
        setState(() {
          _globalCache.put(text, fallback, lang);
        });
      }
      // Silently fail - original text or fallback will be shown
    } finally {
      _pendingTranslations.remove(cacheKey);
    }
  }

  /// Preload translations for multiple texts
  Future<void> preloadTranslations(List<String> texts) async {
    try {
      final lang = _translateService.targetLanguage;
      if (lang == 'en') {
        for (final text in texts) {
          _globalCache.put(text, text, lang);
        }
        return;
      }
      // ignore: avoid_print
      print(
        '📝 TranslationMixin: Preloading ${texts.length} translations for language: $lang',
      );
      final translations = await _translateService.translateBatch(texts);
      if (mounted) {
        setState(() {
          for (int i = 0; i < texts.length; i++) {
            if (i < translations.length) {
              _globalCache.put(texts[i], translations[i], lang);
              // ignore: avoid_print
              print(
                '💾 TranslationMixin: Cached "${texts[i]}" → "${translations[i]}"',
              );
            }
          }
        });
        // ignore: avoid_print
        print(
          '✅ TranslationMixin: Cache updated with ${translations.length} translations',
        );
      }
    } catch (e) {
      // ignore: avoid_print
      print('❌ TranslationMixin: Preload failed: $e');
      // Silently fail
    }
  }

  /// Clear translation cache for current language
  void clearTranslationCache() {
    final lang = _translateService.targetLanguage;
    _globalCache.clearForLanguage(lang);
  }

  /// Clear all translation caches
  void clearAllTranslationCaches() {
    _globalCache.clearAll();
  }
}

/// Singleton class to hold global translation strings
/// This allows for batch translation of common UI strings
class AppTranslations {
  static final AppTranslations _instance = AppTranslations._internal();
  factory AppTranslations() => _instance;
  AppTranslations._internal();

  final Map<String, String> _translations = {};
  bool _initialized = false;

  /// Initialize with common app strings
  Future<void> initialize() async {
    if (_initialized) return;

    final commonStrings = [
      // Navigation & Actions
      'Home',
      'Back',
      'Save',
      'Cancel',
      'Delete',
      'Edit',
      'Done',
      'Next',
      'Previous',
      'Continue',
      'Confirm',
      'Close',
      'Search',
      'Filter',
      'Share',
      'Export',
      'Import',

      // Common Labels
      'Name',
      'Description',
      'Date',
      'Time',
      'Location',
      'Status',
      'Category',
      'Type',
      'Details',
      'Settings',
      'Profile',
      'Notifications',
      'Help',
      'About',

      // Farmer Features
      'AI Disease Detection',
      'Analyze Crop',
      'Take Photo',
      'Choose from Gallery',
      'Analyzing...',
      'Analysis Complete',
      'Disease Detected',
      'Healthy Crop',
      'Confidence',
      'Recommendations',
      'Treatment',
      'Prevention',
      'History',
      'Recent Detections',
      'View Details',

      // Chatbot
      'AI Assistant',
      'Ask me anything',
      'Type your question',
      'Send',
      'Listening...',
      'Speak now',
      'Clear History',

      // Community
      'Community',
      'Ask Community',
      'Post Question',
      'View Answers',
      'Like',
      'Comment',
      'Reply',

      // Weather & Conditions
      'Weather',
      'Temperature',
      'Humidity',
      'Wind Speed',
      'Rainfall',
      'Forecast',
      'Today',
      'Tomorrow',
      'This Week',

      // Fields & Crops
      'My Fields',
      'Add Field',
      'Crop Type',
      'Area',
      'Planting Date',
      'Harvest Date',
      'Manage Fields',

      // Agricultural Stores
      'Agricultural Stores',
      'Nearby Stores',
      'Products',
      'Seeds',
      'Fertilizers',
      'Pesticides',
      'Equipment',
      'View Store',
      'Contact',

      // Messages
      'Success',
      'Error',
      'Warning',
      'Information',
      'Loading...',
      'No data available',
      'Try again',
      'Something went wrong',
      'Please wait',
    ];

    try {
      final translations = await UnifiedTranslationService().translateBatch(
        commonStrings,
      );
      for (int i = 0; i < commonStrings.length; i++) {
        if (i < translations.length) {
          _translations[commonStrings[i]] = translations[i];
        }
      }
      _initialized = true;
    } catch (e) {
      // Silently fail - will use original strings
    }
  }

  /// Get translated string
  String get(String key) {
    return _translations[key] ?? key;
  }

  /// Check if translations are loaded
  bool get isInitialized => _initialized;
}
