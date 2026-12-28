import 'dart:developer' as developer;
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:flutter_tts/flutter_tts.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:shared_preferences/shared_preferences.dart';
import '../../../../../services/google_cloud_tts_service.dart';

/// Voice Service for Speech-to-Text and Text-to-Speech
/// Supports 5 Indian languages: English, Hindi, Kannada, Telugu, Tamil
///
/// Enhanced Multi-Language Speech Recognition:
/// - Automatically loads user's language preference
/// - Uses correct locale codes for STT (e.g., hi_IN for Hindi)
/// - Provides language-specific optimizations
/// - Falls back gracefully if language not available
class VoiceService {
  // LAZY INITIALIZATION: Don't create SpeechToText instance until needed
  // This prevents microphone permission prompt on app startup
  stt.SpeechToText? _speechToText;
  final FlutterTts _flutterTts = FlutterTts();
  final GoogleCloudTTSService _cloudTtsService = GoogleCloudTTSService();

  bool _isInitialized = false;
  bool _isListening = false;
  bool _useCloudTts = false;
  String _currentLocale = 'en_IN';

  // User's preferred language code (en, hi, kn, te, ta)
  String _userLanguageCode = 'en';

  // Supported languages with STT locale codes (underscore format for STT)
  static const Map<String, String> supportedLanguages = {
    'en_IN': 'English',
    'hi_IN': 'हिंदी (Hindi)',
    'kn_IN': 'ಕನ್ನಡ (Kannada)',
    'te_IN': 'తెలుగు (Telugu)',
    'ta_IN': 'தமிழ் (Tamil)',
  };

  // TTS locale codes (hyphen format for TTS)
  static const Map<String, String> ttsLocales = {
    'en': 'en-IN',
    'hi': 'hi-IN',
    'kn': 'kn-IN',
    'te': 'te-IN',
    'ta': 'ta-IN',
  };

  // STT locale codes (underscore format for speech_to_text)
  static const Map<String, String> sttLocales = {
    'en': 'en_IN',
    'hi': 'hi_IN',
    'kn': 'kn_IN',
    'te': 'te_IN',
    'ta': 'ta_IN',
  };

  // Language names for display
  static const Map<String, String> languageNames = {
    'en': 'English',
    'hi': 'Hindi',
    'kn': 'Kannada',
    'te': 'Telugu',
    'ta': 'Tamil',
  };

  // Getters
  bool get isListening => _isListening;
  bool get isInitialized => _isInitialized;
  String get currentLocale => _currentLocale;
  String get userLanguageCode => _userLanguageCode;

  /// Get the STT locale for a given language code
  static String getSttLocale(String langCode) {
    return sttLocales[langCode] ?? 'en_IN';
  }

  /// Get the TTS locale for a given language code
  static String getTtsLocale(String langCode) {
    return ttsLocales[langCode] ?? 'en-IN';
  }

  /// Load user's preferred language from SharedPreferences
  Future<String> loadUserLanguage() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _userLanguageCode = prefs.getString('selected_language') ?? 'en';
      _currentLocale = getSttLocale(_userLanguageCode);
      developer.log(
        '🌐 VoiceService: Loaded user language: $_userLanguageCode (STT locale: $_currentLocale)',
      );
      return _userLanguageCode;
    } catch (e) {
      developer.log(
        '⚠️ VoiceService: Error loading language, defaulting to English: $e',
      );
      _userLanguageCode = 'en';
      _currentLocale = 'en_IN';
      return 'en';
    }
  }

  /// Set user language directly
  void setUserLanguage(String langCode) {
    if (['en', 'hi', 'kn', 'te', 'ta'].contains(langCode)) {
      _userLanguageCode = langCode;
      _currentLocale = getSttLocale(langCode);
      developer.log(
        '🌐 VoiceService: Language set to: $langCode (STT locale: $_currentLocale)',
      );
    } else {
      developer.log(
        '⚠️ VoiceService: Unsupported language: $langCode, using English',
      );
      _userLanguageCode = 'en';
      _currentLocale = 'en_IN';
    }
  }

  /// Initialize speech services
  /// Note: On web platforms, only Text-to-Speech is available.
  /// Speech recognition is disabled to avoid browser permission prompts.
  Future<bool> initialize() async {
    try {
      // Load user's language preference first
      await loadUserLanguage();

      // On web, skip Speech-to-Text initialization
      // Only initialize Text-to-Speech
      if (kIsWeb) {
        developer.log('🌐 Web platform: Speech recognition disabled, TTS only');

        // Initialize Text-to-Speech only with user's language
        final ttsLocale = getTtsLocale(_userLanguageCode);
        await _flutterTts.setLanguage(ttsLocale);
        await _flutterTts.setSpeechRate(0.5);
        await _flutterTts.setVolume(1.0);
        await _flutterTts.setPitch(1.0);

        // Set up TTS handlers
        _flutterTts.setStartHandler(() {
          developer.log('TTS started');
        });

        _flutterTts.setCompletionHandler(() {
          developer.log('TTS completed');
        });

        _flutterTts.setErrorHandler((message) {
          developer.log('TTS error: $message');
        });

        _isInitialized = true;
        developer.log(
          'Voice service initialized (TTS only for web) with language: $_userLanguageCode',
        );
        return true;
      }

      // Mobile platforms: Full initialization with Speech-to-Text
      // Create SpeechToText instance only when explicitly initializing
      // This prevents microphone permission prompt on app startup
      _speechToText ??= stt.SpeechToText();

      // Request microphone permission
      final micPermission = await Permission.microphone.request();
      if (!micPermission.isGranted) {
        developer.log('Microphone permission denied');
        return false;
      }

      // Initialize Speech-to-Text with enhanced options
      _isInitialized = await _speechToText!.initialize(
        onStatus: (status) {
          developer.log('🎤 Speech status: $status (locale: $_currentLocale)');
          _isListening = status == 'listening';
        },
        onError: (error) {
          developer.log(
            '❌ Speech error: ${error.errorMsg} (locale: $_currentLocale)',
          );
          _isListening = false;
        },
        debugLogging: true, // Enable debug logging for better diagnostics
      );

      if (!_isInitialized) {
        developer.log('Speech-to-Text initialization failed');
        return false;
      }

      // Log available locales for debugging
      await _logAvailableLocales();

      // Try Cloud TTS first (premium Neural2 voices)
      try {
        await _cloudTtsService.initialize();
        if (_cloudTtsService.isInitialized) {
          _useCloudTts = true;
          developer.log('✓ VoiceService: Premium Cloud TTS initialized');
        }
      } catch (e) {
        developer.log('⚠️ VoiceService: Cloud TTS not available: $e');
      }

      // Initialize Text-to-Speech (fallback) with user's language
      final ttsLocale = getTtsLocale(_userLanguageCode);
      await _flutterTts.setLanguage(ttsLocale);
      await _flutterTts.setSpeechRate(0.5);
      await _flutterTts.setVolume(1.0);
      await _flutterTts.setPitch(1.0);

      // Set up TTS handlers
      _flutterTts.setStartHandler(() {
        developer.log('TTS started');
      });

      _flutterTts.setCompletionHandler(() {
        developer.log('TTS completed');
      });

      _flutterTts.setErrorHandler((message) {
        developer.log('TTS error: $message');
      });

      developer.log('✅ Voice service initialized successfully');
      developer.log('   User language: $_userLanguageCode');
      developer.log('   STT locale: $_currentLocale');
      developer.log('   TTS locale: $ttsLocale');
      return true;
    } catch (e) {
      developer.log('Error initializing voice service: $e');
      return false;
    }
  }

  /// Log available speech recognition locales for debugging
  Future<void> _logAvailableLocales() async {
    try {
      if (_speechToText == null) return;

      final locales = await _speechToText!.locales();
      developer.log('📋 Available STT locales (${locales.length} total):');

      // Check specifically for our supported Indian languages
      final supportedCodes = ['en_IN', 'hi_IN', 'kn_IN', 'te_IN', 'ta_IN'];
      for (final code in supportedCodes) {
        final found = locales.any(
          (l) =>
              l.localeId == code || l.localeId.startsWith(code.split('_')[0]),
        );
        final status = found ? '✅' : '❌';
        developer.log(
          '   $status $code (${languageNames[code.split('_')[0]] ?? code})',
        );
      }
    } catch (e) {
      developer.log('⚠️ Error logging available locales: $e');
    }
  }

  /// Check if a specific language is available for speech recognition
  Future<bool> isLanguageAvailable(String langCode) async {
    try {
      if (_speechToText == null) return false;

      final sttLocale = getSttLocale(langCode);
      final locales = await _speechToText!.locales();

      // Check exact match first
      if (locales.any((l) => l.localeId == sttLocale)) {
        return true;
      }

      // Check if any variant of the language is available (e.g., hi_IN or hi)
      return locales.any((l) => l.localeId.startsWith(langCode));
    } catch (e) {
      developer.log('⚠️ Error checking language availability: $e');
      return false;
    }
  }

  /// Find the best available locale for a given language code
  Future<String> findBestLocale(String langCode) async {
    try {
      if (_speechToText == null) return 'en_IN';

      final preferredLocale = getSttLocale(langCode);
      final locales = await _speechToText!.locales();

      // 1. Try exact match (e.g., hi_IN)
      if (locales.any((l) => l.localeId == preferredLocale)) {
        developer.log('✅ Exact locale match found: $preferredLocale');
        return preferredLocale;
      }

      // 2. Try with hyphen format (e.g., hi-IN)
      final hyphenFormat = preferredLocale.replaceAll('_', '-');
      if (locales.any((l) => l.localeId == hyphenFormat)) {
        developer.log('✅ Hyphen format locale found: $hyphenFormat');
        return hyphenFormat;
      }

      // 3. Try any variant of the language (e.g., hi, hi_IN, hi-IN)
      final langVariant = locales.firstWhere(
        (l) => l.localeId.startsWith(langCode),
        orElse: () => stt.LocaleName('en_IN', 'English'),
      );
      if (langVariant.localeId.startsWith(langCode)) {
        developer.log('✅ Language variant found: ${langVariant.localeId}');
        return langVariant.localeId;
      }

      // 4. Fallback to English
      developer.log('⚠️ No locale found for $langCode, falling back to en_IN');
      return 'en_IN';
    } catch (e) {
      developer.log('⚠️ Error finding best locale: $e');
      return 'en_IN';
    }
  }

  /// Start listening for speech with automatic language detection
  ///
  /// Enhanced features:
  /// - Uses user's preferred language by default
  /// - Automatically finds best available locale
  /// - Supports partial results for better UX
  /// - Handles continuous listening mode
  Future<void> startListening({
    required Function(String) onResult,
    String? locale,
    bool useUserLanguage = true,
    bool partialResults = true,
    Function(String)? onPartialResult,
  }) async {
    // IMPORTANT: Stop any existing listening session first
    if (_isListening && _speechToText != null) {
      developer.log('⚠️ Already listening, stopping first...');
      await stopListening();
      // Give it a moment to fully stop
      await Future.delayed(const Duration(milliseconds: 300));
    }

    if (!_isInitialized) {
      final initialized = await initialize();
      if (!initialized) {
        developer.log('❌ Cannot start listening: not initialized');
        return;
      }
    }

    // Determine the locale to use
    String targetLocale;
    if (locale != null) {
      // Use provided locale directly
      targetLocale = locale;
    } else if (useUserLanguage) {
      // Use user's preferred language - find best available locale
      targetLocale = await findBestLocale(_userLanguageCode);
    } else {
      targetLocale = _currentLocale;
    }

    _currentLocale = targetLocale;

    try {
      developer.log('🎤 Starting speech recognition...');
      developer.log(
        '   Language: ${languageNames[_userLanguageCode] ?? _userLanguageCode}',
      );
      developer.log('   Locale: $targetLocale');
      developer.log('   Partial results: $partialResults');

      // Track the last recognized text for fallback
      String lastRecognizedText = '';
      bool resultCallbackFired = false;

      // Set up status listener BEFORE calling listen() to avoid race condition
      _speechToText!.statusListener = (status) {
        developer.log('🎤 Speech status changed: $status');

        if (status == 'done' || status == 'notListening') {
          _isListening = false;

          // If no final result was received but we have partial text, use it
          // Add a small delay to ensure onResult callback had a chance to fire
          if (!resultCallbackFired) {
            Future.delayed(const Duration(milliseconds: 100), () {
              if (!resultCallbackFired && lastRecognizedText.isNotEmpty) {
                developer.log(
                  '⚠️ No final result callback, using last partial: "$lastRecognizedText"',
                );
                resultCallbackFired = true;
                onResult(lastRecognizedText);
              } else if (!resultCallbackFired && lastRecognizedText.isEmpty) {
                developer.log('⚠️ Speech ended with no recognized text');
              }
            });
          }
        }
      };

      await _speechToText!.listen(
        onResult: (result) {
          final text = result.recognizedWords;
          final isFinal = result.finalResult;
          final confidence = result.confidence;

          developer.log(
            '🎙️ Speech: "${text.length > 50 ? '${text.substring(0, 50)}...' : text}" '
            '(final: $isFinal, confidence: ${(confidence * 100).toStringAsFixed(1)}%)',
          );

          // Always update last recognized text
          if (text.isNotEmpty) {
            lastRecognizedText = text;
          }

          if (isFinal && text.isNotEmpty) {
            resultCallbackFired = true;
            developer.log('✅ Final result: "$text"');
            _isListening = false;
            onResult(text);
          } else if (partialResults &&
              onPartialResult != null &&
              text.isNotEmpty) {
            onPartialResult(text);
          }
        },
        localeId: targetLocale,
        listenFor: const Duration(seconds: 30), // Maximum listen duration
        pauseFor: const Duration(seconds: 3), // Pause duration before stopping
        listenOptions: stt.SpeechListenOptions(
          listenMode: stt.ListenMode.confirmation, // Quick response mode
          cancelOnError: false, // Don't cancel on minor errors
          partialResults: partialResults,
          onDevice: false, // Use cloud recognition for better accuracy
          autoPunctuation: true, // Enable auto-punctuation where supported
        ),
        onSoundLevelChange: (level) {
          // Optional: track sound level for visual feedback
        },
      );

      _isListening = true;
      developer.log(
        '✅ Listening started in ${languageNames[_userLanguageCode] ?? targetLocale}',
      );
    } catch (e) {
      developer.log('❌ Error starting to listen: $e');
      _isListening = false;

      // Try fallback to English if the preferred language fails
      if (targetLocale != 'en_IN') {
        developer.log('🔄 Retrying with English (en_IN)...');
        await startListening(
          onResult: onResult,
          locale: 'en_IN',
          useUserLanguage: false,
          partialResults: partialResults,
          onPartialResult: onPartialResult,
        );
      }
    }
  }

  /// Start listening with user's preferred language (convenience method)
  Future<void> startListeningInUserLanguage({
    required Function(String) onResult,
    Function(String)? onPartialResult,
  }) async {
    await startListening(
      onResult: onResult,
      useUserLanguage: true,
      partialResults: true,
      onPartialResult: onPartialResult,
    );
  }

  /// Stop listening
  Future<void> stopListening() async {
    if (!_isListening || _speechToText == null) {
      return;
    }

    try {
      await _speechToText!.stop();
      _isListening = false;
      developer.log('Stopped listening');
    } catch (e) {
      developer.log('Error stopping listening: $e');
    }
  }

  /// Cancel listening
  Future<void> cancelListening() async {
    if (!_isListening || _speechToText == null) {
      return;
    }

    try {
      await _speechToText!.cancel();
      _isListening = false;
      developer.log('Cancelled listening');
    } catch (e) {
      developer.log('Error cancelling listening: $e');
    }
  }

  /// Speak text (Text-to-Speech) with completion callback
  Future<void> speak(
    String text, {
    String? language,
    Function()? onComplete,
  }) async {
    try {
      developer.log(
        '🔊 Speaking: ${text.substring(0, text.length > 50 ? 50 : text.length)}...',
      );

      // Use Cloud TTS if available (premium Neural2 voices)
      if (_useCloudTts && _cloudTtsService.isInitialized) {
        await _cloudTtsService.speak(
          text,
          onComplete: () {
            developer.log('✅ Cloud TTS completed - triggering callback');
            if (onComplete != null) {
              onComplete();
            }
          },
        );
        return;
      }

      // Fallback to device TTS
      // Set language if provided
      if (language != null) {
        await _flutterTts.setLanguage(language);
      }

      // IMPORTANT: Always set completion handler before speaking
      // This ensures the callback is properly triggered
      _flutterTts.setCompletionHandler(() {
        developer.log('✅ Device TTS completed - triggering callback');
        if (onComplete != null) {
          onComplete();
        }
      });

      await _flutterTts.speak(text);
    } catch (e) {
      developer.log('❌ Error speaking: $e');
    }
  }

  /// Stop speaking
  Future<void> stopSpeaking() async {
    try {
      // Stop both TTS services
      if (_useCloudTts) {
        await _cloudTtsService.stop();
      }
      await _flutterTts.stop();
      developer.log('Stopped speaking');
    } catch (e) {
      developer.log('Error stopping speech: $e');
    }
  }

  /// Set speech rate (0.0 to 1.0, default 0.5)
  Future<void> setSpeechRate(double rate) async {
    try {
      await _flutterTts.setSpeechRate(rate);
    } catch (e) {
      developer.log('Error setting speech rate: $e');
    }
  }

  /// Set volume (0.0 to 1.0, default 1.0)
  Future<void> setVolume(double volume) async {
    try {
      await _flutterTts.setVolume(volume);
    } catch (e) {
      developer.log('Error setting volume: $e');
    }
  }

  /// Set pitch (0.5 to 2.0, default 1.0)
  Future<void> setPitch(double pitch) async {
    try {
      await _flutterTts.setPitch(pitch);
    } catch (e) {
      developer.log('Error setting pitch: $e');
    }
  }

  /// Get available languages
  Future<List<String>> getAvailableLanguages() async {
    try {
      final languages = await _flutterTts.getLanguages;
      return List<String>.from(languages);
    } catch (e) {
      developer.log('Error getting languages: $e');
      return [];
    }
  }

  /// Get available speech recognition locales
  Future<List<stt.LocaleName>> getAvailableLocales() async {
    try {
      if (_speechToText == null) {
        developer.log('SpeechToText not initialized, returning empty list');
        return [];
      }
      return await _speechToText!.locales();
    } catch (e) {
      developer.log('Error getting locales: $e');
      return [];
    }
  }

  /// Check if language is supported
  Future<bool> isLanguageSupported(String language) async {
    try {
      final languages = await getAvailableLanguages();
      return languages.contains(language);
    } catch (e) {
      developer.log('Error checking language support: $e');
      return false;
    }
  }

  /// Switch to Hindi
  Future<void> switchToHindi() async {
    await switchLanguage('hi-IN');
  }

  /// Switch to English
  Future<void> switchToEnglish() async {
    await switchLanguage('en-IN');
  }

  /// Switch to Kannada
  Future<void> switchToKannada() async {
    await switchLanguage('kn-IN');
  }

  /// Switch to Telugu
  Future<void> switchToTelugu() async {
    await switchLanguage('te-IN');
  }

  /// Switch to Tamil
  Future<void> switchToTamil() async {
    await switchLanguage('ta-IN');
  }

  /// Switch language
  Future<void> switchLanguage(String locale) async {
    if (!supportedLanguages.containsKey(locale)) {
      developer.log('Unsupported locale: $locale');
      return;
    }
    _currentLocale = locale;
    await _flutterTts.setLanguage(locale);
    developer.log('Switched to ${supportedLanguages[locale]}');
  }

  /// Get language name
  String getLanguageName(String locale) {
    return supportedLanguages[locale] ?? 'Unknown';
  }

  /// Dispose resources
  void dispose() {
    _speechToText?.cancel();
    _flutterTts.stop();
  }
}
