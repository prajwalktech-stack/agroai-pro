// Language Selection Screen with Three-Tier Translation System
//
// This screen uses local fallback translations for instant UI updates.
// Once a language is selected, the app uses UnifiedTranslationService which provides:
//
// Three-Tier Translation System:
// 1. Google Cloud Translation API (Primary - Premium quality)
// 2. Azure Translator API (Secondary - Free tier 2M chars/month)
// 3. Static Offline Fallback (Tertiary - 195+ phrases per language)
//
// Supported Languages: English, Hindi, Kannada, Telugu, Tamil
//
// Features:
// - Automatic failover between translation services
// - Works completely offline with static fallback translations
// - Intelligent caching to minimize API usage
// - Graceful degradation if services fail

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'app_routes.dart';
import '../services/voice_assistant.dart';
import '../services/translation/unified_translation_service.dart';
import '../services/translation/translation_service.dart';
import '../services/translation/translation_mixin.dart';
import 'package:shared_preferences/shared_preferences.dart';

class LanguageSelectionScreen extends StatefulWidget {
  const LanguageSelectionScreen({super.key});

  @override
  State<LanguageSelectionScreen> createState() =>
      _LanguageSelectionScreenState();
}

class _LanguageSelectionScreenState extends State<LanguageSelectionScreen>
    with TranslationMixin {
  String _selected = 'en';
  bool _isLoading = false;
  // Voice assistant is no longer enabled here; only help preview allowed.

  final _langs = const <(String code, String label, String chip)>[
    ('en', 'English', 'E'),
    ('hi', 'हिंदी', 'हिं'),
    ('kn', 'ಕನ್ನಡ', 'ಕ'),
    ('te', 'తెలుగు', 'తె'),
    ('ta', 'தமிழ்', 'த'),
  ];

  // Fallback translations for language selection screen
  static const Map<String, Map<String, String>> _fallbackTranslations = {
    'en': {
      'Select Language': 'Select Language',
      'Choose your': 'Choose your',
      'language.': 'language.',
      'Continue': 'Continue',
      'Loading translations...': 'Loading translations...',
      'Exit App?': 'Exit App?',
      'Please select a language to continue. Do you want to exit the app?':
          'Please select a language to continue. Do you want to exit the app?',
      'Cancel': 'Cancel',
      'Exit': 'Exit',
    },
    'hi': {
      'Select Language': 'भाषा चुनें',
      'Choose your': 'अपनी',
      'language.': 'भाषा चुनें।',
      'Continue': 'जारी रखें',
      'Loading translations...': 'अनुवाद लोड हो रहे हैं...',
      'Exit App?': 'ऐप से बाहर निकलें?',
      'Please select a language to continue. Do you want to exit the app?':
          'कृपया जारी रखने के लिए एक भाषा चुनें। क्या आप ऐप से बाहर निकलना चाहते हैं?',
      'Cancel': 'रद्द करें',
      'Exit': 'बाहर निकलें',
    },
    'kn': {
      'Select Language': 'ಭಾಷೆಯನ್ನು ಆಯ್ಕೆಮಾಡಿ',
      'Choose your': 'ನಿಮ್ಮ',
      'language.': 'ಭಾಷೆಯನ್ನು ಆಯ್ಕೆಮಾಡಿ.',
      'Continue': 'ಮುಂದುವರಿಸಿ',
      'Loading translations...': 'ಅನುವಾದಗಳನ್ನು ಲೋಡ್ ಮಾಡಲಾಗುತ್ತಿದೆ...',
      'Exit App?': 'ಆ್ಯಪ್ ನಿಂದ ನಿರ್ಗಮಿಸುವುದೇ?',
      'Please select a language to continue. Do you want to exit the app?':
          'ಮುಂದುವರಿಸಲು ದಯವಿಟ್ಟು ಭಾಷೆಯನ್ನು ಆಯ್ಕೆಮಾಡಿ. ನೀವು ಆ್ಯಪ್ ನಿಂದ ನಿರ್ಗಮಿಸಲು ಬಯಸುವಿರಾ?',
      'Cancel': 'ರದ್ದುಮಾಡಿ',
      'Exit': 'ನಿರ್ಗಮಿಸು',
    },
    'te': {
      'Select Language': 'భాషను ఎంచుకోండి',
      'Choose your': 'మీ',
      'language.': 'భాషను ఎంచుకోండి.',
      'Continue': 'కొనసాగించు',
      'Loading translations...': 'అనువాదాలు లోడ్ అవుతున్నాయి...',
      'Exit App?': 'యాప్ నుండి నిష్క్రమించాలా?',
      'Please select a language to continue. Do you want to exit the app?':
          'కొనసాగించడానికి దయచేసి భాషను ఎంచుకోండి. మీరు యాప్ నుండి నిష్క్రమించాలనుకుంటున్నారా?',
      'Cancel': 'రద్దు చేయి',
      'Exit': 'నిష్క్రమించు',
    },
    'ta': {
      'Select Language': 'மொழியைத் தேர்ந்தெடு',
      'Choose your': 'உங்கள்',
      'language.': 'மொழியைத் தேர்ந்தெடுக்கவும்.',
      'Continue': 'தொடரவும்',
      'Loading translations...': 'மொழிபெயர்ப்புகள் ஏற்றப்படுகின்றன...',
      'Exit App?': 'பயன்பாட்டிலிருந்து வெளியேறவா?',
      'Please select a language to continue. Do you want to exit the app?':
          'தொடர மொழியைத் தேர்ந்தெடுக்கவும். நீங்கள் பயன்பாட்டிலிருந்து வெளியேற விரும்புகிறீர்களா?',
      'Cancel': 'ரத்து செய்',
      'Exit': 'வெளியேறு',
    },
  };

  String _translate(String text) {
    // Use local fallback translations directly for language selection screen
    // This ensures immediate UI update without waiting for async translations
    return _fallbackTranslations[_selected]?[text] ?? text;
  }

  @override
  void initState() {
    super.initState();
    // Initialize language from saved preference first
    _initializeLanguage();
    // Defer context-dependent locale lookup until after first frame
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _deriveSystemLocale();
    });
  }

  Future<void> _initializeLanguage() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedLanguage = prefs.getString('selected_language') ?? 'en';
      setState(() => _selected = savedLanguage);

      // Initialize UnifiedTranslationService (Google → Azure → Fallback chain)
      await UnifiedTranslationService().initialize();
      await UnifiedTranslationService().setTargetLanguage(savedLanguage);

      // Note: Language selection screen uses local fallback translations for instant UI
      // The UnifiedTranslationService will be used throughout the rest of the app
    } catch (e) {
      // If initialization fails, default to English
      setState(() => _selected = 'en');
    }
  }

  void _deriveSystemLocale() {
    final systemLocale = Localizations.maybeLocaleOf(context);
    final code = systemLocale?.languageCode;
    if (code != null && _langs.any((e) => e.$1 == code)) {
      setState(() => _selected = code);
    }
  }

  Future<void> _updateLanguage(String code) async {
    setState(() {
      _selected = code;
      _isLoading = true;
    });

    try {
      // Update UnifiedTranslationService target language
      // This activates the three-tier translation system:
      // 1️⃣ Google Cloud Translation (Primary)
      // 2️⃣ Azure Translator (Secondary - Free Tier 2M chars/month)
      // 3️⃣ Static Offline Fallback (Tertiary - 195+ phrases per language)
      await UnifiedTranslationService().setTargetLanguage(code);

      // Small delay for smooth UI transition
      await Future.delayed(const Duration(milliseconds: 300));
    } catch (e) {
      // Ignore errors - local fallback translations will handle UI
    }

    // Update UI - local fallback translations provide instant display
    if (mounted) {
      setState(() {
        _isLoading = false;
      });
    }
  }

  // Voice assistant removed from this screen per requirements.

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return PopScope(
      canPop: false, // Prevent back navigation
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;

        // Show exit confirmation dialog
        final shouldExit = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: Text(_translate('Exit App?')),
            content: Text(
              _translate(
                'Please select a language to continue. Do you want to exit the app?',
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(false),
                child: Text(_translate('Cancel')),
              ),
              FilledButton(
                onPressed: () => Navigator.of(context).pop(true),
                style: FilledButton.styleFrom(backgroundColor: Colors.red),
                child: Text(_translate('Exit')),
              ),
            ],
          ),
        );

        if (shouldExit == true) {
          // Exit the app properly using SystemNavigator
          SystemNavigator.pop();
        }
      },
      child: Scaffold(
        appBar: AppBar(
          automaticallyImplyLeading: false,
          title: Text(_translate('Select Language')),
        ),
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 8),
                Text(
                  '${_translate('Choose your')}\n${_translate('language.')}',
                  style: Theme.of(context).textTheme.displaySmall?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 24),
                // Toggle removed; only list of languages remains
                const SizedBox(height: 4),
                const SizedBox(height: 12),
                Expanded(
                  child: _isLoading
                      ? Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              CircularProgressIndicator(color: cs.primary),
                              const SizedBox(height: 16),
                              Text(
                                _translate('Loading translations...'),
                                style: TextStyle(
                                  color: cs.onSurface.withValues(alpha: 0.6),
                                ),
                              ),
                            ],
                          ),
                        )
                      : ListView.separated(
                          itemCount: _langs.length,
                          separatorBuilder: (_, _) =>
                              const SizedBox(height: 12),
                          itemBuilder: (context, index) {
                            final (code, label, chip) = _langs[index];
                            final selected = code == _selected;
                            return _LangTile(
                              label: label,
                              chip: chip,
                              selected: selected,
                              onTap: () {
                                _updateLanguage(code);
                              },
                            );
                          },
                        ),
                ),
                const SizedBox(height: 12),
                Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: SizedBox(
                    width: double.infinity,
                    height: 56,
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: cs.primary,
                        foregroundColor: cs.onPrimary,
                        shape: const StadiumBorder(),
                      ),
                      onPressed: _isLoading
                          ? null
                          : () {
                              final nav = Navigator.of(context);
                              final localeController = LocaleController.of(
                                context,
                              );
                              localeController.setLocale(Locale(_selected));
                              () async {
                                // Save selected language to SharedPreferences for translation service
                                try {
                                  final prefs =
                                      await SharedPreferences.getInstance();
                                  await prefs.setString(
                                    'selected_language',
                                    _selected,
                                  );
                                  await prefs.setString(
                                    'app_language',
                                    _selected,
                                  );

                                  // ✅ Update Unified Translation Service (Three-Tier System)
                                  // Priority 1: Google Cloud Translation API
                                  // Priority 2: Azure Translator API (Free Tier - 2M chars/month)
                                  // Priority 3: Static Offline Fallback (195+ phrases/language)
                                  final unifiedService =
                                      UnifiedTranslationService();
                                  await unifiedService.setTargetLanguage(
                                    _selected,
                                  );

                                  // Clear cache to ensure fresh translations for new language
                                  unifiedService.clearCache();

                                  // Log service status for debugging
                                  // ignore: avoid_print
                                  print('🌐 Translation Service Status:');
                                  // ignore: avoid_print
                                  print(unifiedService.getServiceStatus());

                                  // Update Translation Service (backward compatibility)
                                  await TranslationService().setLanguage(
                                    _selected,
                                  );
                                } catch (e) {
                                  // ignore: avoid_print
                                  print('⚠️ Translation setup error: $e');
                                }

                                // Pre-set voice assistant locale immediately
                                try {
                                  await VoiceAssistant.instance.setLocale(
                                    _selected,
                                  );
                                } catch (_) {}
                                if (!mounted) return;
                                nav.pushNamed(AppRoutes.roleSelection);
                              }();
                            },
                      child: Text(_translate('Continue')),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // Autoplay removed with toggle removal.
}

class _LangTile extends StatelessWidget {
  final String label;
  final String chip;
  final bool selected;
  final VoidCallback onTap;
  const _LangTile({
    required this.label,
    required this.chip,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(28),
      child: Ink(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(28),
          color: selected
              ? cs.primaryContainer.withValues(alpha: 0.5)
              : cs.surface,
          border: Border.all(color: cs.outlineVariant),
        ),
        child: ListTile(
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 8,
            vertical: 4,
          ),
          leading: CircleAvatar(
            radius: 18,
            backgroundColor: cs.primaryContainer,
            child: Text(
              chip,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
          title: Text(
            label,
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
          trailing: selected
              ? Icon(Icons.check, color: cs.primary)
              : const SizedBox(width: 24),
        ),
      ),
    );
  }
}

// Simple inherited widget to control locale at runtime without state management package.
class LocaleController extends InheritedWidget {
  final Locale locale;
  final void Function(Locale) setLocale;

  const LocaleController({
    super.key,
    required this.locale,
    required this.setLocale,
    required super.child,
  });

  static LocaleController of(BuildContext context) {
    final result = context
        .dependOnInheritedWidgetOfExactType<LocaleController>();
    assert(result != null, 'LocaleController not found in context');
    return result!;
  }

  @override
  bool updateShouldNotify(LocaleController oldWidget) =>
      locale != oldWidget.locale;
}
