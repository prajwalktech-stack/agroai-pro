import 'dart:developer' as developer;
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:flutter_tts/flutter_tts.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import '../../../../../services/google_cloud_tts_service.dart';

/// Voice Service for Student Chatbot - Speech-to-Text and Text-to-Speech
/// Supports 5 Indian languages: English, Hindi, Kannada, Telugu, Tamil
class StudentVoiceService {
  stt.SpeechToText? _speechToText;
  final FlutterTts _flutterTts = FlutterTts();
  final GoogleCloudTTSService _cloudTtsService = GoogleCloudTTSService();

  bool _isInitialized = false;
  bool _isListening = false;
  bool _useCloudTts = false;
  String _currentLocale = 'en-IN';

  static const Map<String, String> supportedLanguages = {
    'en-IN': 'English',
    'hi-IN': 'हिंदी (Hindi)',
    'kn-IN': 'ಕನ್ನಡ (Kannada)',
    'te-IN': 'తెలుగు (Telugu)',
    'ta-IN': 'தமிழ் (Tamil)',
  };

  bool get isListening => _isListening;
  bool get isInitialized => _isInitialized;
  String get currentLocale => _currentLocale;

  Future<bool> initialize() async {
    try {
      if (kIsWeb) {
        developer.log('🌐 Web platform: Speech recognition disabled, TTS only');

        await _flutterTts.setLanguage('en-IN');
        await _flutterTts.setSpeechRate(0.5);
        await _flutterTts.setVolume(1.0);
        await _flutterTts.setPitch(1.0);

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
        developer.log('Student voice service initialized (TTS only for web)');
        return true;
      }

      _speechToText ??= stt.SpeechToText();

      final micPermission = await Permission.microphone.request();
      if (!micPermission.isGranted) {
        developer.log('Microphone permission denied');
        return false;
      }

      _isInitialized = await _speechToText!.initialize(
        onStatus: (status) {
          developer.log('Speech status: $status');
          _isListening = status == 'listening';
        },
        onError: (error) {
          developer.log('Speech error: ${error.errorMsg}');
          _isListening = false;
        },
      );

      if (!_isInitialized) {
        developer.log('Speech-to-Text initialization failed');
        return false;
      }

      try {
        await _cloudTtsService.initialize();
        if (_cloudTtsService.isInitialized) {
          _useCloudTts = true;
          developer.log(
            '✓ Student VoiceService: Premium Cloud TTS initialized',
          );
        }
      } catch (e) {
        developer.log('⚠️ Student VoiceService: Cloud TTS not available: $e');
      }

      await _flutterTts.setLanguage('en-IN');
      await _flutterTts.setSpeechRate(0.5);
      await _flutterTts.setVolume(1.0);
      await _flutterTts.setPitch(1.0);

      _flutterTts.setStartHandler(() {
        developer.log('TTS started');
      });

      _flutterTts.setCompletionHandler(() {
        developer.log('TTS completed');
      });

      _flutterTts.setErrorHandler((message) {
        developer.log('TTS error: $message');
      });

      developer.log('Student voice service initialized successfully');
      return true;
    } catch (e) {
      developer.log('Error initializing student voice service: $e');
      return false;
    }
  }

  Future<void> startListening({
    required Function(String) onResult,
    String locale = 'en-IN',
  }) async {
    if (_isListening && _speechToText != null) {
      developer.log('⚠️ Already listening, stopping first...');
      await stopListening();
      await Future.delayed(const Duration(milliseconds: 300));
    }

    if (!_isInitialized) {
      final initialized = await initialize();
      if (!initialized) {
        developer.log('❌ Cannot start listening: not initialized');
        return;
      }
    }

    _currentLocale = locale;

    try {
      developer.log('🎤 Student: Starting to listen in $locale...');

      await _speechToText!.listen(
        onResult: (result) {
          developer.log(
            '🎙️ Student Speech result: final=${result.finalResult}, text="${result.recognizedWords}"',
          );
          if (result.finalResult) {
            developer.log(
              '✅ Final result received: "${result.recognizedWords}"',
            );
            onResult(result.recognizedWords);
          }
        },
        localeId: locale,
        listenOptions: stt.SpeechListenOptions(
          listenMode: stt.ListenMode.confirmation,
          cancelOnError: true,
          partialResults: false,
        ),
      );

      _isListening = true;
      developer.log('✅ Started listening successfully in $locale');
    } catch (e) {
      developer.log('❌ Error starting to listen: $e');
      _isListening = false;
    }
  }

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

  Future<void> speak(
    String text, {
    String? language,
    Function()? onComplete,
  }) async {
    try {
      developer.log(
        '🔊 Student Speaking: ${text.substring(0, text.length > 50 ? 50 : text.length)}...',
      );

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

      if (language != null) {
        await _flutterTts.setLanguage(language);
      }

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

  Future<void> stopSpeaking() async {
    try {
      if (_useCloudTts) {
        await _cloudTtsService.stop();
      }
      await _flutterTts.stop();
      developer.log('Stopped speaking');
    } catch (e) {
      developer.log('Error stopping speech: $e');
    }
  }

  Future<void> setSpeechRate(double rate) async {
    try {
      await _flutterTts.setSpeechRate(rate);
    } catch (e) {
      developer.log('Error setting speech rate: $e');
    }
  }

  Future<void> setVolume(double volume) async {
    try {
      await _flutterTts.setVolume(volume);
    } catch (e) {
      developer.log('Error setting volume: $e');
    }
  }

  Future<void> setPitch(double pitch) async {
    try {
      await _flutterTts.setPitch(pitch);
    } catch (e) {
      developer.log('Error setting pitch: $e');
    }
  }

  Future<List<String>> getAvailableLanguages() async {
    try {
      final languages = await _flutterTts.getLanguages;
      return List<String>.from(languages);
    } catch (e) {
      developer.log('Error getting languages: $e');
      return [];
    }
  }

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

  Future<bool> isLanguageSupported(String language) async {
    try {
      final languages = await getAvailableLanguages();
      return languages.contains(language);
    } catch (e) {
      developer.log('Error checking language support: $e');
      return false;
    }
  }

  Future<void> switchToHindi() async {
    await switchLanguage('hi-IN');
  }

  Future<void> switchToEnglish() async {
    await switchLanguage('en-IN');
  }

  Future<void> switchToKannada() async {
    await switchLanguage('kn-IN');
  }

  Future<void> switchToTelugu() async {
    await switchLanguage('te-IN');
  }

  Future<void> switchToTamil() async {
    await switchLanguage('ta-IN');
  }

  Future<void> switchLanguage(String locale) async {
    if (!supportedLanguages.containsKey(locale)) {
      developer.log('Unsupported locale: $locale');
      return;
    }
    _currentLocale = locale;
    await _flutterTts.setLanguage(locale);
    developer.log('Switched to ${supportedLanguages[locale]}');
  }

  String getLanguageName(String locale) {
    return supportedLanguages[locale] ?? 'Unknown';
  }

  void dispose() {
    _speechToText?.cancel();
    _flutterTts.stop();
  }
}
