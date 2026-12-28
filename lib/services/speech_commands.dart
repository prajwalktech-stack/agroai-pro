import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'voice_assistant.dart';
import 'locale_helper.dart';

enum SpeechCommandType {
  phone,
  email,
  resend,
  back,
  focusPhone,
  focusOtp,
  focusEmail,
  toggleContinuousOn,
  toggleContinuousOff,
  unknown,
}

/// Simple speech command recognizer to supplement VoiceAssistant (one-shot commands).
class SpeechCommandService {
  SpeechCommandService._();
  static final SpeechCommandService instance = SpeechCommandService._();

  // LAZY INITIALIZATION: Don't create SpeechToText until explicitly needed
  // This prevents microphone permission prompt on app startup
  stt.SpeechToText? _speech;
  bool _available = false;
  bool _listening = false;
  bool _continuous = false;
  final _controller = StreamController<SpeechCommandType>.broadcast();
  Stream<SpeechCommandType> get commands => _controller.stream;
  String? _lastLocale;

  bool get isListening => _listening;
  bool get isAvailable => _available;

  /// Initialize the underlying STT engine. Call once before first use.
  /// This will request microphone permission, so call it ONLY when user
  /// explicitly wants to use speech recognition.
  ///
  /// Note: On web platforms, speech recognition is disabled due to
  /// browser permission prompts and reliability issues.
  Future<void> init({String? locale}) async {
    // Disable speech recognition on web platform
    // Web browsers request microphone permission proactively
    // which triggers unwanted permission prompts
    if (kIsWeb) {
      if (kDebugMode) {
        debugPrint('🌐 Speech recognition not available on web platform');
      }
      _available = false;
      return;
    }

    if (_available) return; // already initialized

    // Create SpeechToText instance only when initializing
    _speech ??= stt.SpeechToText();

    if (locale != null) _lastLocale = locale;
    try {
      _available = await _speech!.initialize(
        onStatus: (s) {
          if (kDebugMode) debugPrint('Speech status: $s');
        },
        onError: (e) {
          if (kDebugMode) debugPrint('Speech error: $e');
        },
      );
    } catch (e) {
      if (kDebugMode) debugPrint('Speech initialize failed: $e');
      _available = false;
    }
  }

  /// Returns the list of available localeIds the plugin reports (e.g. 'kn_IN').
  Future<List<String>> getAvailableSttLocales() async {
    try {
      if (_speech == null) return <String>[];
      final locales = await _speech!.locales();
      final out = <String>[];
      for (final l in locales) {
        final id = l.localeId;
        if (id.isNotEmpty) out.add(id);
      }
      return out;
    } catch (e) {
      if (kDebugMode) debugPrint('getAvailableSttLocales failed: $e');
      return <String>[];
    }
  }

  /// Start listening for a single command (or continuous when [continuous] is true).
  Future<void> startListening({String? locale, bool continuous = false}) async {
    if (!_available || _speech == null) return;
    final code = locale ?? _lastLocale ?? 'en';
    _lastLocale = code;
    _listening = true;
    _continuous = continuous || _continuous;
    if (VoiceAssistant.instance.isEnabled) {
      VoiceAssistant.instance.speakKey('speech_listening', locale: code);
    }
    try {
      await _speech!.listen(
        localeId: sttLocale(code),
        onResult: (result) {
          if (result.finalResult) {
            _handleText(result.recognizedWords, code);
          }
        },
        listenFor: const Duration(seconds: 10),
        pauseFor: const Duration(seconds: 3),
        onSoundLevelChange: null,
        // Use SpeechListenOptions to set options in newer plugin versions
        listenOptions: stt.SpeechListenOptions(
          partialResults: false,
          cancelOnError: true,
          listenMode: stt.ListenMode.confirmation,
        ),
      );
    } catch (e) {
      if (kDebugMode) debugPrint('startListening failed: $e');
    }
  }

  Future<void> stop() async {
    if (!_listening || _speech == null) return;
    try {
      await _speech!.stop();
    } catch (_) {}
    _listening = false;
  }

  void _handleText(String rawText, String code) {
    var text = rawText.toLowerCase();
    // In continuous mode some callers expect a wake word like 'assistant'.
    if (_continuous) {
      if (!text.contains('assistant')) {
        return; // ignore unrelated phrase
      }
      text = text.replaceFirst('assistant', '').trim();
    }

    final type = parseSpeechCommand(text, code);

    if (type == SpeechCommandType.unknown) {
      VoiceAssistant.instance.speakKey(
        'speech_command_unrecognized',
        locale: code,
      );
    } else {
      _controller.add(type);
    }

    if (!_continuous) {
      stop();
    } else {
      Future.delayed(const Duration(milliseconds: 200), () {
        if (_listening) startListening(locale: code, continuous: true);
      });
    }
  }

  Future<void> setContinuous(bool value, {String? locale}) async {
    _continuous = value;
    if (VoiceAssistant.instance.isEnabled) {
      VoiceAssistant.instance.speakKey(
        value ? 'speech_continuous_on' : 'speech_continuous_off',
        locale: locale ?? _lastLocale ?? 'en',
      );
    }
    if (value && !_listening) {
      await startListening(locale: locale ?? _lastLocale, continuous: true);
    } else if (!value && _listening) {
      await stop();
    }
  }

  bool get isContinuous => _continuous;
}

// Public parsing helper used by the service and unit tests.
SpeechCommandType parseSpeechCommand(String rawText, String code) {
  final text = rawText.toLowerCase();
  // Prefer exact language keywords if available, otherwise fallback to English.
  final keywords = _localizedKeywords[code] ?? _localizedKeywords['en']!;

  if (keywords['phone']!.any((k) => text.contains(k))) {
    return SpeechCommandType.phone;
  }
  if (keywords['email']!.any((k) => text.contains(k))) {
    return SpeechCommandType.email;
  }
  if (keywords['resend']!.any((k) => text.contains(k))) {
    return SpeechCommandType.resend;
  }
  if (keywords['back']!.any((k) => text.contains(k))) {
    return SpeechCommandType.back;
  }
  if (keywords['otp']!.any((k) => text.contains(k))) {
    return SpeechCommandType.focusOtp;
  }
  if (keywords['number']!.any((k) => text.contains(k))) {
    return SpeechCommandType.focusPhone;
  }
  if (keywords['continuous_on']!.any((k) => text.contains(k))) {
    return SpeechCommandType.toggleContinuousOn;
  }
  if (keywords['continuous_off']!.any((k) => text.contains(k))) {
    return SpeechCommandType.toggleContinuousOff;
  }

  return SpeechCommandType.unknown;
}

const Map<String, Map<String, List<String>>> _localizedKeywords = {
  'en': {
    'phone': ['phone', 'mobile', 'call'],
    'email': ['email', 'mail'],
    'resend': ['resend', 'send again', 'send'],
    'back': ['back', 'previous'],
    'otp': ['otp', 'one time', 'one-time'],
    'number': ['number'],
    'continuous_on': ['continuous on', 'assistant on', 'start listening'],
    'continuous_off': ['continuous off', 'assistant off', 'stop listening'],
  },
  'hi': {
    'phone': [
      'फोन',
      'phone',
      'फोन नंबर',
      'mobile',
      'मोबाइल',
      'मोबाइल नंबर',
      'कृपया फोन',
      'फोन नंबर डालें',
    ],
    'email': ['ईमेल', 'email', 'ईमेल पता'],
    'resend': [
      'रीसेंड',
      'पुनः भेज',
      'दोबारा भेज',
      'फिर भेजें',
      'फिर से भेजें',
      'send again',
    ],
    'back': ['वापस', 'बैक', 'पीछे', 'back', 'वापस जाएँ', 'पीछे जाएँ'],
    'otp': ['ओटीपी', 'otp', 'कोड', 'ओ टी पी'],
    'number': ['नंबर', 'नंबर डालो', 'number', 'मोबाइल'],
    'continuous_on': ['निरंतर चालू', 'सतत चलाएं', 'continuous on'],
    'continuous_off': ['निरंतर बंद', 'continuous off', 'बंद करो'],
  },
  'kn': {
    'phone': [
      'ಫೋನ್',
      'phone',
      'ಫೋನ್ ನಂಬರ್',
      'ಮೊಬೈಲ್',
      'ಮೊಬೈಲ್ ಸಂಖ್ಯೆ',
      'ಮೊಬೈಲ್ ನಂಬರ್',
      'mobile',
      'ಫೋನ್ ಸಂಖ್ಯೆಯನ್ನು',
      'ಫೋನ್ ಸಂಖ್ಯೆ',
    ],
    'email': ['ಇಮೇಲ್', 'email', 'ಮೇಲ್'],
    'resend': [
      'ಮತ್ತೆ ಕಳುಹಿಸಿ',
      'ಮರುಪ್ರೇರ್ಪಣಿ',
      'ಮತ್ತೆ ಕಳುಹಿಸು',
      'resend',
      'ಹೆಚ್ಚುವರಿ ಕಳುಹಿಸು',
      'ಮತ್ತೆ ಕಳುಹಿಸಿ',
    ],
    'back': [
      'ಹಿಂತಿರುಗಿ',
      'ಹಿಂಬಾಲಿಸಿ',
      'back',
      'ಹೋಗಿ ಹಿಂದೆ',
      'ಹಿಂದಕ್ಕೆ',
      'ಹಿಂದಕ್ಕೆ ಹೋಗಿ',
    ],
    'otp': ['ಒಟಿಪಿ', 'OTP', 'otp', 'ಕೋಡ್'],
    'number': ['ಸಂಖ್ಯೆ', 'ನಂಬರ್', 'number', 'ಸಂಖ್ಯೆ ನಮೂದಿಸಿ', 'ನಂಬರ'],
    'continuous_on': ['ನಿರಂತರ ಆನ್', 'ನಿರಂತರ ಆರಂಭ', 'continuous on'],
    'continuous_off': ['ನಿರಂತರ ಆಫ್', 'ನಿರಂತರ ನಿಲ್ಲಿಸಿ', 'continuous off'],
  },
  'te': {
    'phone': [
      'ఫోన్',
      'phone',
      'ఫోన్ నెంబర్',
      'మొబైల్',
      'ఫోన్ నంబర్',
      'mobile',
      'ఫోన్ సంఖ్య',
      'ఫోన్ సంఖ్యను',
    ],
    'email': ['ఈమెయిల్', 'email', 'ఇమెయిల్'],
    'resend': ['మరోసారి పంపు', 'మళ్లీ పంపు', 'మళ్లీ పంపండి', 'resend'],
    'back': ['వెనుక', 'back', 'వాపస్', 'వెనుకకు వెళ్లు', 'వెనుకకు'],
    'otp': ['ఓటీపీ', 'ఓటిపి', 'OTP', 'otp', 'కోడ్'],
    'number': ['నంబర్', 'సంఖ్య', 'number'],
    'continuous_on': ['నిరంతర ఆన్', 'కొనసాగింపు ఆన్', 'continuous on'],
    'continuous_off': ['నిరంతర ఆఫ్', 'కొనసాగింపు ఆఫ్', 'continuous off'],
  },
  'ta': {
    'phone': [
      'போன்',
      'phone',
      'நம்பர்',
      'மொபைல்',
      'போன் நம்பர்',
      'mobile',
      'தொலைபேசி',
      'தொலைபேசி எண்ணை',
    ],
    'email': ['இமெயில்', 'email', 'மின்னஞ்சல்', 'மின்னஞ்சலை பயன்படுத்தவும்'],
    'resend': [
      'மீண்டும் அனுப்பு',
      'மீண்டும் அனுப்பு',
      'resend',
      'மீண்டும் அனுப்பவும்',
    ],
    'back': ['பின்', 'back', 'மீண்டும்', 'பின்நோக்கி', 'பின் செல்லுங்கள்'],
    'otp': ['ஓடிபி', 'OTP', 'otp', 'குறியீடு'],
    'number': ['எண்', 'number', 'அறிவு'],
    'continuous_on': ['தொடர்ந்து இயக்கு', 'continuous on', 'செயல்படுத்து'],
    'continuous_off': ['தொடர்ந்து நிறுத்தவும்', 'continuous off', 'நிறுத்து'],
  },
};
