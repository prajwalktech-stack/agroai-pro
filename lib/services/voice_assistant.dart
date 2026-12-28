import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';
import '../app/local_store.dart';
import 'locale_helper.dart';

class VoiceAssistant {
  VoiceAssistant._();
  static final VoiceAssistant instance = VoiceAssistant._();

  final FlutterTts _tts = FlutterTts();
  bool _enabled = false;
  bool _initialized = false;
  String? _lastLocale;

  bool get isEnabled => _enabled;

  Future<void> init({String? locale}) async {
    if (_initialized) return;
    _enabled = await _loadEnabled();
    await _configureTts(locale: locale);
    _initialized = true;
  }

  Future<void> setEnabled(bool value) async {
    _enabled = value;
    await _saveEnabled(value);
  }

  Future<void> setLocale(String locale) async {
    _lastLocale = locale;
    try {
      await _tts.setLanguage(ttsLocale(locale));
    } catch (_) {}
  }

  Future<void> speak(
    String text, {
    String? locale,
    bool interrupt = true,
  }) async {
    if (!_enabled) return;
    if (!_initialized) {
      await init(locale: locale);
    }
    if (interrupt) {
      try {
        await _tts.stop();
      } catch (_) {}
    }
    if (locale != null && locale != _lastLocale) {
      // set TTS language using normalized locale
      await setLocale(locale);
    }
    try {
      await _tts.setSpeechRate(0.5);
      await _tts.setVolume(1.0);
      await _tts.setPitch(1.0);
      await _tts.speak(text);
    } catch (e) {
      if (kDebugMode) {
        // Ignore TTS errors in production
        print('TTS error: $e');
      }
    }
  }

  // Localized prompt helper
  Future<void> speakKey(String key, {String? locale}) async {
    final code = locale ?? _lastLocale ?? 'en';
    final lang = _prompts[key];
    final text = lang?[code] ?? lang?['en'];
    if (text != null && text.isNotEmpty) {
      await speak(text, locale: code);
    }
  }

  // Simple in-memory cooldown for one-time intro prompts
  final Map<String, DateTime> _lastSpokenKey = {};
  Future<void> speakKeyOnce(
    String key, {
    String? locale,
    Duration cooldown = const Duration(seconds: 25),
  }) async {
    final now = DateTime.now();
    final last = _lastSpokenKey[key];
    if (last != null && now.difference(last) < cooldown) return;
    await speakKey(key, locale: locale);
    _lastSpokenKey[key] = now;
  }

  void resetCooldowns() {
    _lastSpokenKey.clear();
  }

  Future<void> dispose() async {
    try {
      await _tts.stop();
    } catch (_) {}
  }

  Future<void> stop() async {
    try {
      await _tts.stop();
    } catch (_) {}
  }

  Future<void> _configureTts({String? locale}) async {
    try {
      await _tts.awaitSpeakCompletion(true);
      if (locale != null) {
        await setLocale(locale);
      }
    } catch (_) {}
  }

  /// Diagnostic: list available TTS languages reported by the engine.
  Future<List<String>> getAvailableTtsLanguages() async {
    try {
      final langs = await _tts.getLanguages; // returns List<dynamic>
      if (langs == null) return <String>[];
      return langs.map((e) => e.toString()).toList();
    } catch (_) {
      return <String>[];
    }
  }

  /// Diagnostic: list available TTS voices (platform dependent).
  Future<List<Map<String, dynamic>>> getAvailableTtsVoices() async {
    try {
      final voices =
          await _tts.getVoices; // returns List<dynamic> of maps or strings
      if (voices == null) return <Map<String, dynamic>>[];
      final out = <Map<String, dynamic>>[];
      for (final v in voices) {
        if (v is Map) {
          out.add(Map<String, dynamic>.from(v));
        } else {
          out.add({'name': v.toString()});
        }
      }
      return out;
    } catch (_) {
      return <Map<String, dynamic>>[];
    }
  }

  /// Test speaking directly (bypasses the enabled flag) to help debugging voices.
  Future<bool> testSpeak(String text, String locale) async {
    try {
      await _tts.setLanguage(ttsLocale(locale));
      await _tts.setSpeechRate(0.5);
      await _tts.setVolume(1.0);
      await _tts.setPitch(1.0);
      await _tts.speak(text);
      return true;
    } catch (e) {
      if (kDebugMode) debugPrint('testSpeak failed: $e');
      return false;
    }
  }

  static const _prefKey = 'voiceAssistant.enabled.v1';
  Future<void> _saveEnabled(bool v) async {
    await LocalStore.saveString(_prefKey, v ? '1' : '0');
  }

  Future<bool> _loadEnabled() async {
    final s = await LocalStore.loadString(_prefKey);
    return s == '1';
  }
}

// Minimal prompt catalog for supported app languages
const Map<String, Map<String, String>> _prompts = {
  // Enhanced staged authentication guidance
  'auth_phone_overview': {
    'en':
        'Phone sign in. First enter your 10 digit mobile number. Then press Send OTP. After you receive the code, enter the six digits and press Verify.',
    'hi':
        'फोन साइन इन: पहले 10 अंकों का मोबाइल नंबर दर्ज करें, फिर ओटीपी भेजें दबाएँ। कोड मिलने पर छह अंक दर्ज करें और वेरिफाई दबाएँ।',
    'kn':
        'ಫೋನ್ ಸೈನ್ ಇನ್: ಮೊದಲು ನಿಮ್ಮ 10 ಅಂಕೆಯ ಮೊಬೈಲ್ ಸಂಖ್ಯೆಯನ್ನು ನಮೂದಿಸಿ. ನಂತರ Send OTP ಒತ್ತಿ. ಕೋಡ್ ಬಂದ ಬಳಿಕ ಆರು ಅಂಕೆಗಳನ್ನು ನಮೂದಿಸಿ Verify ಒತ್ತಿ.',
    'te':
        'ఫోన్ సైన్ ఇన్: ముందుగా మీ 10 అంకెల మొబైల్ నంబర్ నమోదు చేయండి. తర్వాత Send OTP నొక్కండి. కోడ్ వచ్చిన తర్వాత ఆరు అంకెలను నమోదు చేసి Verify నొక్కండి.',
    'ta':
        'போன் உள்நுழைவு: முதலில் உங்கள் 10 இலக்க மொபைல் எண்ணை உள்ளிடவும். பின்னர் OTP அனுப்பு பொத்தானை அழுத்தவும். குறியீடு வந்ததும் ஆறு இலக்கங்களை உள்ளிட்டு சரிபார்க்க அழுத்தவும்.',
  },
  'auth_phone_number_enter_prompt': {
    'en': 'Enter your 10 digit phone number now.',
    'hi': 'अब अपना 10 अंकों का फोन नंबर दर्ज करें।',
    'kn': 'ಈಗ ನಿಮ್ಮ 10 ಅಂಕೆಯ ಫೋನ್ ಸಂಖ್ಯೆಯನ್ನು ನಮೂದಿಸಿ.',
    'te': 'ఇప్పుడు మీ 10 అంకెల ఫోన్ నంబర్ నమోదు చేయండి.',
    'ta': 'இப்போது உங்கள் 10 இலக்க தொலைபேசி எண்ணை உள்ளிடவும்.',
  },
  'auth_phone_number_ready_send': {
    'en': 'Number looks correct. Press Send OTP button.',
    'hi': 'नंबर सही लगता है। अब ओटीपी भेजें बटन दबाएँ।',
    'kn': 'ಸಂಖ್ಯೆ ಸರಿಯಾಗಿದೆ. ಈಗ Send OTP ಬಟನ್ ಒತ್ತಿ.',
    'te': 'నంబర్ సరైనదిగా ఉంది. Send OTP బటన్ నొక్కండి.',
    'ta': 'எண் சரியாக உள்ளது. OTP அனுப்பு பொத்தானை அழுத்துங்கள்.',
  },
  'otp_sent_enter_code': {
    'en': 'OTP sent. Enter the six digit code you received.',
    'hi': 'ओटीपी भेजा गया। प्राप्त छह अंकों का कोड दर्ज करें।',
    'kn': 'OTP ಕಳುಹಿಸಲಾಗಿದೆ. ನೀವು ಪಡೆದ ಆರು ಅಂಕೆಯ ಕೋಡ್ ನಮೂದಿಸಿ.',
    'te': 'OTP పంపబడింది. మీరు పొందిన ఆరు అంకెల కోడ్ నమోదు చేయండి.',
    'ta': 'OTP அனுப்பப்பட்டது. பெற்ற ஆறு இலக்க குறியீட்டை உள்ளிடவும்.',
  },
  'otp_verifying': {
    'en': 'Verifying code. Please wait.',
    'hi': 'कोड जाँचा जा रहा है, कृपया प्रतीक्षा करें।',
    'kn': 'ಕೋಡ್ ಪರಿಶೀಲಿಸಲಾಗುತ್ತಿದೆ. ದಯವಿಟ್ಟು ನಿರೀಕ್ಷಿಸಿ.',
    'te': 'కోడ్ పరిశీలిస్తోంది. దయచేసి వేచి ఉండండి.',
    'ta': 'குறியீடு சரிபார்க்கப்படுகிறது. தயவு செய்து காத்திருங்கள்.',
  },
  'otp_verified_next': {
    'en': 'Phone verified. Next you will set up your profile.',
    'hi': 'फोन सत्यापित। अब आप अपनी प्रोफ़ाइल सेट करेंगे।',
    'kn':
        'ಫೋನ್ ಪರಿಶೀಲಿಸಲಾಗಿದೆ. ಮುಂದಾಗಿ ನೀವು ನಿಮ್ಮ ಪ್ರೊಫೈಲ್ ಅನ್ನು ಸೆಟಪ್ ಮಾಡುತ್ತೀರಿ.',
    'te': 'ఫోన్ ధృవీకరించబడింది. తరువాత మీరు మీ ప్రొఫైల్ సెట్ చేస్తారు.',
    'ta': 'போன் சரிபார்க்கப்பட்டது. அடுத்து உங்கள் சுயவிவரத்தை அமைப்பீர்கள்.',
  },
  // Email staged guidance & auth flow
  'email_valid_enter_password': {
    'en': 'Email looks valid. Now enter your password.',
    'hi': 'ईमेल सही है। अब पासवर्ड दर्ज करें।',
    'kn': 'ಇಮೇಲ್ ಸರಿಯಾಗಿದೆ. ಈಗ ನಿಮ್ಮ ಪಾಸ್‌ವರ್ಡ್ ನಮೂದಿಸಿ.',
    'te': 'ఇమెయిల్ సరైనది. ఇప్పుడు మీ పాస్‌వర్డ్ నమోదు చేయండి.',
    'ta': 'மின்னஞ்சல் சரியாக உள்ளது. இப்போது கடவுச்சொல்லை உள்ளிடவும்.',
  },
  'signing_in_wait': {
    'en': 'Signing in. Please wait.',
    'hi': 'साइन इन हो रहा है, कृपया प्रतीक्षा करें।',
    'kn': 'ಸೈನ್ ಇನ್ ಆಗುತ್ತಿದೆ, ದಯವಿಟ್ಟು ನಿರೀಕ್ಷಿಸಿ.',
    'te': 'సైన్ ఇన్ జరుగుతోంది, దయచేసి వేచి ఉండండి.',
    'ta': 'உள்நுழைகிறது, தயவு செய்து காத்திருங்கள்.',
  },
  'registration_creating_account': {
    'en': 'Creating your account. Please wait.',
    'hi': 'आपका खाता बनाया जा रहा है, प्रतीक्षा करें।',
    'kn': 'ನಿಮ್ಮ ಖಾತೆಯನ್ನು ಸೃಷ್ಟಿಸಲಾಗುತ್ತಿದೆ, ದಯವಿಟ್ಟು ನಿರೀಕ್ಷಿಸಿ.',
    'te': 'మీ ఖాతా సృష్టిస్తోంది, దయచేసి వేచి ఉండండి.',
    'ta': 'உங்கள் கணக்கை உருவாக்குகிறது, தயவு செய்து காத்திருங்கள்.',
  },
  // Error & validation prompts
  'phone_invalid_length': {
    'en': 'Phone number must be ten digits.',
    'hi': 'फोन नंबर दस अंकों का होना चाहिए।',
    'kn': 'ಫೋನ್ ಸಂಖ್ಯೆ ಹತ್ತು ಅಂಕೆಗಳಾಗಿರಬೇಕು.',
    'te': 'ఫోన్ నంబర్ పది అంకెలుగా ఉండాలి.',
    'ta': 'தொலைபேசி எண் பத்து இலக்கமாக இருக்க வேண்டும்.',
  },
  'otp_incorrect_try_again': {
    'en': 'Incorrect code. Try again or resend OTP.',
    'hi': 'गलत कोड। पुनः प्रयास करें या ओटीपी फिर से भेजें।',
    'kn': 'ತಪ್ಪು ಕೋಡ್. ಮರುಪ್ರಯತ್ನಿಸಿ ಅಥವಾ OTP ಮತ್ತೆ ಕಳುಹಿಸಿ.',
    'te': 'తప్పు కోడ్. మళ్లీ ప్రయత్నించండి లేదా OTP మళ్లీ పంపండి.',
    'ta':
        'தவறான குறியீடு. மீண்டும் முயற்சிக்கவும் அல்லது OTP மறுபடியும் அனுப்பவும்.',
  },
  // Resend flow
  'otp_resending': {
    'en': 'Resending OTP. Please wait.',
    'hi': 'ओटीपी दोबारा भेजा जा रहा है।',
    'kn': 'OTP ಅನ್ನು ಮತ್ತೆ ಕಳುಹಿಸಲಾಗುತ್ತಿದೆ.',
    'te': 'OTP మళ్లీ పంపుతోంది.',
    'ta': 'OTP மீண்டும் அனுப்பப்படுகிறது.',
  },
  'otp_resend_sent': {
    'en': 'OTP resent. Enter the new code when received.',
    'hi': 'ओटीपी दोबारा भेजा गया। नया कोड मिलने पर दर्ज करें।',
    'kn': 'OTP ಮತ್ತೆ ಕಳುಹಿಸಲಾಗಿದೆ. ಹೊಸ ಕೋಡ್ ಬಂದಾಗ ನಮೂದಿಸಿ.',
    'te': 'OTP మళ్లీ పంపబడింది. కొత్త కోడ్ వచ్చినప్పుడు నమోదు చేయండి.',
    'ta': 'OTP மீண்டும் அனுப்பப்பட்டது. புதிய குறியீடு வந்ததும் உள்ளிடவும்.',
  },
  // Speech command feedback
  'speech_listening': {
    'en': 'Listening. Say phone, email, resend, or back.',
    'hi': 'सुन रहा हूँ। बोलें: फोन, ईमेल, रीसेंड या बैक।',
    'kn': 'ಕೆಳಗೆಯುತ್ತಿದೆ. ಫೋನ್, ಇಮೇಲ್, ರಿಸೆಂಡ್ ಅಥವಾ ಬ್ಯಾಕ್ ಎಂದು ಹೇಳಿ.',
    'te': 'వింటోంది. ఫోన్, ఈమెయిల్, రీసెండ్ లేదా బ్యాక్ అనండి.',
    'ta': 'கேட்கிறது. போன், இமெயில், ரீசெண்டு, அல்லது பின் என்று சொல்லுங்கள்.',
  },
  'speech_command_unrecognized': {
    'en': 'Did not catch that. Try again.',
    'hi': 'समझ नहीं आया, दोबारा बोलें।',
    'kn': 'ಅರ್ಥವಾಗಲಿಲ್ಲ, ಮತ್ತೆ ಹೇಳಿ.',
    'te': 'అర్థం కాలేదు, మళ్లీ చెప్పండి.',
    'ta': 'புரியவில்லை, மீண்டும் சொல்லுங்கள்.',
  },
  // Additional advanced auth & system prompts
  'otp_expired_request_new': {
    'en': 'Code expired. Request a new OTP.',
    'hi': 'कोड समाप्त हो गया। नया ओटीपी माँगें।',
    'kn': 'ಕೋಡ್ ಅವಧಿ ಮುಗಿದಿದೆ. ಹೊಸ OTP ಕೇಳಿ.',
    'te': 'కోడ్ గడువు ముగిసింది. కొత్త OTP కోరండి.',
    'ta': 'குறியீடு காலாவதியானது. புதிய OTP கேளுங்கள்.',
  },
  'network_offline': {
    'en': 'No internet connection detected.',
    'hi': 'कोई इंटरनेट कनेक्शन नहीं मिला।',
    'kn': 'ಇಂಟರ್‌ನೆಟ್ ಸಂಪರ್ಕ ಕಂಡುಬರಲಿಲ್ಲ.',
    'te': 'ఇంటర్నెట్ కనెక్షన్ కనిపించలేదు.',
    'ta': 'இணைய இணைப்பு இல்லை.',
  },
  'network_error_try_again': {
    'en': 'Network issue. Try again.',
    'hi': 'नेटवर्क समस्या। दोबारा प्रयास करें।',
    'kn': 'ಜಾಲ ತೊಂದರೆ. ಮತ್ತೆ ಪ್ರಯತ್ನಿಸಿ.',
    'te': 'నెట్వర్క్ సమస్య. మళ్లీ ప్రయత్నించండి.',
    'ta': 'பிணைய சிக்கல். மீண்டும் முயற்சிக்கவும்.',
  },
  'voice_guidance_reset_done': {
    'en': 'Voice guidance reset. All tips will replay.',
    'hi': 'वॉइस मार्गदर्शन रीसेट हुआ। सभी सुझाव फिर दोहराए जाएंगे।',
    'kn': 'ವಾಯ್ಸ್ ಮಾರ್ಗದರ್ಶನ ಮರುಹೊಂದಿಸಲಾಗಿದೆ. ಎಲ್ಲ ಸಲಹೆಗಳು ಮತ್ತೆ ಬರುತ್ತವೆ.',
    'te': 'వాయిస్ మార్గనిర్దేశం రీసెట్ అయ్యింది. అన్ని సూచనలు తిరిగి వస్తాయి.',
    'ta':
        'குரல் வழிகாட்டுதல் மீட்டமைக்கப்பட்டது. அனைத்து குறிப்புகளும் மீண்டும் வருகின்றன.',
  },
  'speech_continuous_on': {
    'en': 'Continuous listening enabled. Say assistant then a command.',
    'hi': 'निरंतर लिसनिंग चालू। पहले बोलें असिस्टेंट फिर कमांड।',
    'kn': 'ನಿರಂತರ ಕೇಳುವಿಕೆ ಸಕ್ರಿಯ. ಮೊದಲು Assistant ಎಂದು ಹೇಳಿ ನಂತರ ಆದೇಶ.',
    'te': 'నిరంతర వినికిడి ఆన్. ముందుగా assistant అని చెప్పి కమాండ్ చెప్పండి.',
    'ta':
        'தொடர்ந்து கேட்கும் செயல்பாடு இயக்கப்பட்டது. முதலில் assistant என்று கூறி கட்டளை சொல்லுங்கள்.',
  },
  'speech_continuous_off': {
    'en': 'Continuous listening disabled.',
    'hi': 'निरंतर लिसनिंग बंद।',
    'kn': 'ನಿರಂತರ ಕೇಳುವಿಕೆ ನಿಷ್ಕ್ರಿಯ.',
    'te': 'నిరంతర వినికిడి ఆఫ్.',
    'ta': 'தொடர்ந்து கேட்பது நிறுத்தப்பட்டது.',
  },
  'speech_intro_overview': {
    'en':
        'Speech recognition lets you speak commands instead of typing. You will learn how to use simple words to navigate and fill forms.',
    'hi':
        'स्पीच रिकग्निशन आपको टाइप करने की जगह बोलने देता है। आप सीखेंगे कैसे आसान शब्दों से नेविगेट करें और फ़ॉर्म भरें।',
    'kn':
        'ಸ್ಪೀಚ್ ರೆಕಗ್ನಿಷನ್ ನಿಮಗೆ ಟೈಪ್ ಮಾಡುವ ಬದಲು ಮಾತನಾಡಲು ಸಹಾಯ ಮಾಡುತ್ತದೆ. ಸರಳ ಪದಗಳಿಂದ ಸಂಚರಿಸುವುದು ಮತ್ತು ಫಾರ್ಮ್ ತುಂಬುವುದು ಕಲಿಯುವಿರಿ.',
    'te':
        'స్పీచ్ గుర్తింపు మీకు టైప్ చేయకుండా మాట్లాడే అవకాశం ఇస్తుంది. సులభమైన పదాలతో ఎలా నావిగేట్ చేసి ఫారమ్ నింపాలో మీరు నేర్చుకుంటారు.',
    'ta':
        'குரல் அங்கீகாரம் தட்டச்சு செய்வதற்குப் பதிலாக நீங்கள் பேச உதவுகிறது. எளிய சொற்களை கொண்டு எப்படிச் சுற்றிச் செல்லவும் படிவத்தை நிரப்பவும் கற்றுக்கொள்வீர்கள்.',
  },
  'speech_intro_examples': {
    'en':
        'Examples: say phone to go to phone sign in, email to switch to email. Say resend to send code again. Say number or O T P to focus a field. In continuous mode, first say assistant then the command.',
    'hi':
        'उदाहरण: फोन बोलें फोन साइन इन पर जाएँ, ईमेल बोलें ईमेल पर जाएँ। रीसेंड बोलें कोड फिर भेजने के लिए। नंबर या ओ टी पी बोलें फ़ील्ड पर जाने के लिए। निरंतर मोड में पहले असिस्टेंट बोलें फिर कमांड।',
    'kn':
        'ಉದಾಹರಣೆ: phone ಎಂದು ಹೇಳಿ ಫೋನ್ ಸೈನ್ ಇನ್ ಗೆ ಹೋಗಿ, email ಎಂದು ಹೇಳಿ ಇಮೇಲ್ ಗೆ ಬದಲಿಸು. resend ಎಂದು ಹೇಳಿ ಕೋಡ್ ಮತ್ತೆ ಕಳುಹಿಸು. number ಅಥವಾ O T P ಎಂದು ಹೇಳಿ ಫೀಲ್ಡ್ ಫೋಕಸ್. ನಿರಂತರ ಮೋಡ್‌ನಲ್ಲಿ ಮೊದಲು assistant ನಂತರ ಆದೇಶ.',
    'te':
        'ఉదాహరణలు: phone అని చెప్పండి ఫోన్ సైన్ ఇన్ కు వెళ్లడానికి, email అనండి ఇమెయిల్ కు మారడానికి. resend అనండి కోడ్ మళ్లీ పంపేందుకు. number లేదా O T P అనండి ఫీల్డ్‌కి వెళ్లేందుకు. నిరంతర స్థితిలో ముందు assistant అనీ తర్వాత కమాండ్ చెప్పండి.',
    'ta':
        'உதாரணங்கள்: phone என்று கூறி போன் உள்நுழைவுக்கு செல்லவும், email என்று கூறி மின்னஞ்சலுக்கு மாறவும். resend என்று கூறி குறியீட்டை மீண்டும் அனுப்பவும். number அல்லது O T P என்று கூறி புலத்தைத் திறக்கவும். தொடர்ச்சியான முறையில் முதலில் assistant என்று கூறி பிறகு கட்டளையைச் சொல்லவும்.',
  },
  'welcome_signin': {
    'en':
        'Welcome to AgroAI Pro. This is the sign in screen. You can sign in using Phone, Email, or Google. Phone is the primary option: enter your phone number, send OTP, then enter the code to continue. Or choose Email to sign in or register with your email and password. Google sign in button is also shown.',
    'hi':
        'एग्रो एआई प्रो में आपका स्वागत है। यह साइन इन स्क्रीन है। आप फोन, ईमेल या गूगल से साइन इन कर सकते हैं। फोन प्राथमिक विकल्प है: नंबर डालें, ओटीपी भेजें और कोड दर्ज करें। या ईमेल चुनकर ईमेल और पासवर्ड से साइन इन / रजिस्टर करें। गूगल साइन इन बटन भी दिख रहा है।',
    'kn':
        'ಅಗ್ರೋಎಐ ಪ್ರೊಗೆ ಸ್ವಾಗತ. ಇದು ಸೈನ್ ಇನ್ ಪರದೆ. ನೀವು ಫೋನ್, ಇಮೇಲ್ ಅಥವಾ ಗೂಗಲ್ ಮೂಲಕ ಸೈನ್ ಇನ್ ಮಾಡಬಹುದು. ಫೋನ್ ಪ್ರಾಥಮಿಕ ಆಯ್ಕೆ: ಸಂಖ್ಯೆಯನ್ನು ನಮೂದಿಸಿ OTP ಕಳುಹಿಸಿ ಬಂದ ಕೋಡ್ ನಮೂದಿಸಿ. ಇಲ್ಲವಾದರೆ ಇಮೇಲ್ ಆಯ್ಕೆ ಮಾಡಿ ಇಮೇಲ್ ಮತ್ತು ಪಾಸ್‌ವರ್ಡ್ ಬಳಸಿ ಸೈನ್ ಇನ್ ಅಥವಾ ನೋಂದಾಯಿಸಿ. ಗೂಗಲ್ ಸೈನ್ ಇನ್ ಬಟನ್ ಕೂಡ ಇದೆ.',
    'te':
        'AgroAI Pro కి స్వాగతం. ఇది సైన్ ఇన్ స్క్రీన్. మీరు ఫోన్, ఇమెయిల్ లేదా గూగుల్ ద్వారా సైన్ ఇన్ చేయవచ్చు. ఫోన్ ప్రధాన ఎంపిక: నంబర్ నమోదు చేసి OTP పంపి వచ్చిన కోడ్ నమోదు చేయండి. లేదా ఇమెయిల్ ఎంపిక చేసి ఇమెయిల్, పాస్‌వర్డ్‌తో సైన్ ఇన్ / రిజిస్టర్ చేయండి. గూగుల్ సైన్ ఇన్ బటన్ కూడా ఉంది.',
    'ta':
        'AgroAI Pro வரவேற்கிறது. இது உள்நுழைவு திரை. நீங்கள் போன், மின்னஞ்சல் அல்லது Google மூலம் உள்நுழையலாம். போன் முதன்மை விருப்பம்: எண்ணை உள்ளிட்டு OTP அனுப்பி வந்த குறியீட்டை உள்ளிடவும். அல்லது மின்னஞ்சலைத் தேர்ந்தெடுத்து மின்னஞ்சல், கடவுச்சொல் மூலம் உள்நுழைய / பதிவு செய்யவும். Google உள்நுழைவு பொத்தானும் உள்ளது.',
  },
  'auth_intro': {
    'en':
        'Welcome to AgroAI Pro. If you are new, register your account. If you already registered, please sign in using your preferred method: phone, email, or Google.',
    'hi':
        'AgroAI Pro में आपका स्वागत है। यदि आप नए हैं तो रजिस्टर करें। यदि पहले से रजिस्टर हैं तो साइन इन करें—फोन, ईमेल या गूगल से।',
    'kn':
        'AgroAI Pro ಗೆ ಸ್ವಾಗತ. ನೀವು ಹೊಸ ಬಳಕೆದಾರರಾಗಿದ್ದರೆ ನೋಂದಾಯಿಸಿಕೊಳ್ಳಿ. ಈಗಾಗಲೇ ಇದ್ದರೆ ಫೋನ್, ಇಮೇಲ್ ಅಥವಾ ಗೂಗಲ್ ಮೂಲಕ ಸೈನ್ ಇನ್ ಮಾಡಿ.',
    'te':
        'AgroAI Pro కు స్వాగతం. కొత్తవారు అయితే రిజిస్టర్ అవ్వండి. ఇప్పటికే నమోదు చేసి ఉంటే ఫోన్, ఇమెయిల్ లేదా గూగుల్ ద్వారా సైన్ ఇన్ చేయండి.',
    'ta':
        'AgroAI Pro க்கு வரவேற்பு. நீங்கள் புதிய பயனர் என்றால் பதிவு செய்யவும். ஏற்கனவே பதிவு செய்திருந்தால் போன், மின்னஞ்சல் அல்லது Google மூலம் உள்நுழையவும்.',
  },
  'profile_setup_intro': {
    'en':
        'Profile setup. Enter your name, choose app language, country and address details. You can pick community languages and use My Location to auto fill.',
    'hi':
        'प्रोफ़ाइल सेटअप: नाम दर्ज करें, ऐप भाषा, देश और पता भरें। कम्युनिटी भाषाएँ चुनें और माई लोकेशन से ऑटो-फिल कर सकते हैं।',
    'kn':
        'ಪ್ರೊಫೈಲ್ ಸೆಟಪ್: ನಿಮ್ಮ ಹೆಸರು, ಆಪ್ ಭಾಷೆ, ದೇಶ ಮತ್ತು ವಿಳಾಸ ನಮೂದಿಸಿ. ಸಮುದಾಯ ಭಾಷೆಗಳನ್ನು ಆಯ್ಕೆ ಮಾಡಿ ಹಾಗೂ ಮೈ ಲೊಕೇಶನ್ ಬಳಸಿ ಸ್ವಯಂ ಭರ್ತಿ ಮಾಡಬಹುದು.',
    'te':
        'ప్రొఫైల్ సెటప్: మీ పేరు, యాప్ భాష, దేశం, చిరునామా నమోదు చేయండి. కమ్యూనిటీ భాషలను ఎంచుకోండి. మై లోకేషన్ తో ఆటో ఫిల్ పొందండి.',
    'ta':
        'சுயவிவரம் அமைப்பு: பெயர், பயன்பாட்டு மொழி, நாடு, முகவரி உள்ளிடவும். சமூக மொழிகளைத் தேர்வுசெய்து “என் இருப்பிடம்” மூலம் தானாக நிரப்பலாம்.',
  },
  'profile_name_focus': {
    'en': 'Enter your name.',
    'hi': 'अपना नाम दर्ज करें।',
    'kn': 'ನಿಮ್ಮ ಹೆಸರನ್ನು ನಮೂದಿಸಿ.',
    'te': 'మీ పేరు నమోదు చేయండి.',
    'ta': 'உங்கள் பெயரை உள்ளிடவும்.',
  },
  'profile_language_focus': {
    'en': 'Select your app language.',
    'hi': 'ऐप भाषा चुनें।',
    'kn': 'ಆಪ್ ಭಾಷೆಯನ್ನು ಆರಿಸಿ.',
    'te': 'యాప్ భాషను ఎంచుకోండి.',
    'ta': 'பயன்பாட்டு மொழியைத் தேர்வுசெய்க.',
  },
  'profile_country_focus': {
    'en': 'Select your country.',
    'hi': 'अपना देश चुनें।',
    'kn': 'ನಿಮ್ಮ ದೇಶವನ್ನು ಆರಿಸಿ.',
    'te': 'మీ దేశాన్ని ఎంచుకోండి.',
    'ta': 'உங்கள் நாட்டைத் தேர்வுசெய்க.',
  },
  'profile_address_hint': {
    'en': 'Fill address fields. Use My Location to auto-fill.',
    'hi': 'पता फ़ील्ड भरें। माय लोकेशन से ऑटो-फिल करें।',
    'kn': 'ವಿಳಾಸ ಕ್ಷೇತ್ರಗಳನ್ನು ಭರ್ತಿ ಮಾಡಿ. ಮೈ ಲೊಕೇಶನ್ ಬಳಸಿ ಸ್ವಯಂ-ಭರ್ತಿ.',
    'te': 'చిరునామా ఫీల్డ్స్ నింపండి. మై లోకేషన్ తో ఆటో ఫిల్ చేయండి.',
    'ta': 'முகவரி புலங்களை நிரப்பவும். என் இருப்பிடம் மூலம் தானாக நிரப்பவும்.',
  },
  'profile_state_focus': {
    'en': 'Select your state.',
    'hi': 'अपना राज्य चुनें।',
    'kn': 'ನಿಮ್ಮ ರಾಜ್ಯವನ್ನು ಆರಿಸಿ.',
    'te': 'మీ రాష్ట్రాన్ని ఎంచుకోండి.',
    'ta': 'உங்கள் மாநிலத்தைத் தேர்வுசெய்க.',
  },
  'profile_district_focus': {
    'en': 'Enter your district.',
    'hi': 'अपना जिला दर्ज करें।',
    'kn': 'ನಿಮ್ಮ ಜಿಲ್ಲೆಯನ್ನು ನಮೂದಿಸಿ.',
    'te': 'మీ జిల్లాను నమోదు చేయండి.',
    'ta': 'உங்கள் மாவட்டத்தை உள்ளிடவும்.',
  },
  'profile_city_focus': {
    'en': 'Enter your city or village.',
    'hi': 'अपना शहर या गाँव दर्ज करें।',
    'kn': 'ನಿಮ್ಮ ನಗರ ಅಥವಾ ಹಳ್ಳಿಯನ್ನು ನಮೂದಿಸಿ.',
    'te': 'మీ పట్టణం లేదా గ్రామాన్ని నమోదు చేయండి.',
    'ta': 'உங்கள் நகரம் அல்லது கிராமத்தை உள்ளிடவும்.',
  },
  'profile_village_focus': {
    'en':
        'Enter your village or taluka name. This helps us provide location-specific information.',
    'hi':
        'अपना गाँव या तालुका का नाम दर्ज करें। यह हमें स्थान-विशिष्ट जानकारी प्रदान करने में मदद करता है।',
    'kn':
        'ನಿಮ್ಮ ಹಳ್ಳಿ ಅಥವಾ ತಾಲೂಕು ಹೆಸರನ್ನು ನಮೂದಿಸಿ. ಇದು ಸ್ಥಳ-ನಿರ್ದಿಷ್ಟ ಮಾಹಿತಿಯನ್ನು ಒದಗಿಸಲು ನಮಗೆ ಸಹಾಯ ಮಾಡುತ್ತದೆ.',
    'te':
        'మీ గ్రామం లేదా తాలూకా పేరును నమోదు చేయండి. ఇది స్థాన-నిర్దిష్ట సమాచారాన్ని అందించడానికి మాకు సహాయపడుతుంది.',
    'ta':
        'உங்கள் கிராமம் அல்லது தாலுகா பெயரை உள்ளிடவும். இது இட-குறிப்பிட்ட தகவலை வழங்க எங்களுக்கு உதவுகிறது.',
  },
  'profile_pin_focus': {
    'en': 'Enter your PIN code.',
    'hi': 'अपना पिन कोड दर्ज करें।',
    'kn': 'ನಿಮ್ಮ ಪಿನ್ ಕೋಡ್ ನಮೂದಿಸಿ.',
    'te': 'మీ పిన్ కోడ్ నమోదు చేయండి.',
    'ta': 'உங்கள் PIN குறியீட்டை உள்ளிடவும்.',
  },
  'profile_use_location': {
    'en': 'Using your location to fill address.',
    'hi': 'पता भरने के लिए लोकेशन उपयोग कर रहा हूँ।',
    'kn': 'ವಿಳಾಸ ಭರ್ತಿಗೆ ನಿಮ್ಮ ಸ್ಥಳವನ್ನು ಬಳಸಲಾಗುತ್ತಿದೆ.',
    'te': 'చిరునామా నింపడానికి మీ స్థానాన్ని ఉపయోగిస్తోంది.',
    'ta': 'முகவரியை நிரப்ப உங்கள் இருப்பிடம் பயன்படுத்தப்படுகிறது.',
  },
  'profile_saved_crops': {
    'en': 'Profile saved. Now select your crops of interest.',
    'hi': 'प्रोफ़ाइल सेव हो गई। अब अपनी पसंद की फसलें चुनें।',
    'kn': 'ಪ್ರೊಫೈಲ್ ಸಂರಕ್ಷಿಸಲಾಗಿದೆ. ಈಗ ನಿಮ್ಮ ಬೆಳೆಗಳ ಆಯ್ಕೆ ಮಾಡಿ.',
    'te': 'ప్రొఫైల్ సేవ్ అయింది. ఇప్పుడు మీ పంటలను ఎంచుకోండి.',
    'ta': 'சுயவிவரம் சேமிக்கப்பட்டது. இப்போது உங்கள் பயிர்களைத் தேர்வுசெய்க.',
  },
  'email_focus': {
    'en': 'Enter your email address',
    'hi': 'अपना ईमेल पता दर्ज करें',
    'kn': 'ನಿಮ್ಮ ಇಮೇಲ್ ವಿಳಾಸವನ್ನು ನಮೂದಿಸಿ',
    'te': 'మీ ఇమెయిల్ చిరునామా నమోదు చేయండి',
    'ta': 'உங்கள் மின்னஞ்சலை உள்ளிடவும்',
  },
  'password_focus': {
    'en': 'Enter your password',
    'hi': 'अपना पासवर्ड दर्ज करें',
    'kn': 'ನಿಮ್ಮ ಪಾಸ್‌ವರ್ಡ್ ನಮೂದಿಸಿ',
    'te': 'మీ పాస్‌వర్డ్ నమోదు చేయండి',
    'ta': 'உங்கள் கடவுச்சொல்லை உள்ளிடவும்',
  },
  'phone_focus': {
    'en': 'Enter your phone number',
    'hi': 'अपना फोन नंबर दर्ज करें',
    'kn': 'ನಿಮ್ಮ ಫೋನ್ ಸಂಖ್ಯೆಯನ್ನು ನಮೂದಿಸಿ',
    'te': 'మీ ఫోన్ నంబర్ నమోదు చేయండి',
    'ta': 'உங்கள் தொலைபேசி எண்ணை உள்ளிடவும்',
  },
  'otp_focus': {
    'en': 'Enter the one time password',
    'hi': 'वन टाइम पासवर्ड दर्ज करें',
    'kn': 'ಒಂದೇ ಸಲದ ಪಾಸ್ವರ್ಡ್ ನಮೂದಿಸಿ',
    'te': 'ఒకసారి ఉపయోగించే పాస్‌వర్డ్ నమోదు చేయండి',
    'ta': 'ஒருமுறை கடவுச்சொல்லை உள்ளிடவும்',
  },
  'otp_sent': {
    'en': 'OTP sent. Enter the one time password you received.',
    'hi': 'ओटीपी भेजा गया। प्राप्त पासवर्ड दर्ज करें।',
    'kn': 'OTP ಕಳುಹಿಸಲಾಗಿದೆ. ನೀವು ಪಡೆದ ಪಾಸ್‌ವರ್ಡ್ ನಮೂದಿಸಿ.',
    'te': 'OTP పంపబడింది. మీరు పొందిన పాస్‌వర్డ్ నమోదు చేయండి.',
    'ta': 'OTP அனுப்பப்பட்டது. பெற்ற கடவுச்சொல்லை உள்ளிடவும்.',
  },
  'otp_can_resend': {
    'en': 'You can resend the OTP now if you did not receive it.',
    'hi': 'यदि ओटीपी नहीं मिला तो अब आप दोबारा भेज सकते हैं।',
    'kn': 'ನಿಮಗೆ OTP ಸಿಗದಿದ್ದರೆ ಈಗ ಮತ್ತೆ ಕಳುಹಿಸಬಹುದು.',
    'te': 'మీకు OTP రాకపోతే ఇప్పుడు మళ్లీ పంపవచ్చు.',
    'ta': 'OTP வரவில்லை என்றால் இப்போது மீண்டும் அனுப்பலாம்.',
  },
  'signin': {
    'en': 'Signing in.',
    'hi': 'साइन इन हो रहा है।',
    'kn': 'ಸೈನ್ ಇನ್ ಮಾಡಲಾಗುತ್ತಿದೆ.',
    'te': 'సైన్ ఇన్ జరుగుతోంది.',
    'ta': 'உள்நுழைகிறது.',
  },
  'phone_verified': {
    'en': 'Phone verified. Continuing.',
    'hi': 'फोन सत्यापित हो गया। आगे बढ़ रहे हैं।',
    'kn': 'ಫೋನ್ ಪರಿಶೀಲಿಸಲಾಗಿದೆ. ಮುಂದುವರಿಯುತ್ತಿದೆ.',
    'te': 'ఫోన్ ధృవీకరించబడింది. కొనసాగుతోంది.',
    'ta': 'போன் சரிபார்க்கப்பட்டது. தொடர்கிறது.',
  },
  'home_intro': {
    'en':
        'This is the Home page. Use the menu button at the top left or the tabs at the bottom to navigate.',
    'hi': 'यह होम पेज है। ऊपर बाईं ओर मेनू बटन या नीचे के टैब का उपयोग करें।',
    'kn': 'ಇದು ಹೋಮ್ ಪುಟ. ಎಡಮೇಲಿನ ಮೆನು ಬಟನ್ ಅಥವಾ ಕೆಳಗಿನ ಟ್ಯಾಬ್‌ಗಳನ್ನು ಬಳಸಿ.',
    'te':
        'ఇది హోమ్ పేజీ. పై ఎడమవైపు మెనూ బటన్ లేదా క్రింది ట్యాబ్లను ఉపయోగించండి.',
    'ta':
        'இது முகப்பு. மேலே இடது பக்க மெனு பொத்தானை அல்லது கீழே உள்ள தாவல்களைப் பயன்படுத்தவும்.',
  },
  'opening_menu': {
    'en': 'Opening main menu',
    'hi': 'मुख्य मेनू खोल रहा है',
    'kn': 'ಮುಖ್ಯ ಮೆನು ತೆರೆಯಲಾಗುತ್ತಿದೆ',
    'te': 'ప్రధాన మెనును తెరవుతోంది',
    'ta': 'முதன்மை மெனு திறக்கப்படுகிறது',
  },
  'nav_home': {
    'en': 'Home',
    'hi': 'होम',
    'kn': 'ಹೋಮ್',
    'te': 'హోమ్',
    'ta': 'முகப்பு',
  },
  'nav_assistant': {
    'en': 'Assistant',
    'hi': 'सहायक',
    'kn': 'ಸಹಾಯಕ',
    'te': 'అసిస్టెంట్',
    'ta': 'உதவியாளர்',
  },
  'nav_market': {
    'en': 'Market',
    'hi': 'मार्केट',
    'kn': 'ಮಾರ್ಕೆಟ್',
    'te': 'మార్కెట్',
    'ta': 'சந்தை',
  },
  'nav_analytics': {
    'en': 'Analytics',
    'hi': 'एनालिटिक्स',
    'kn': 'ವಿಶ್ಲೇಷಣೆ',
    'te': 'విశ్లేషణ',
    'ta': 'பகுப்பாய்வு',
  },
  'nav_community': {
    'en': 'Community',
    'hi': 'कम्युनिटी',
    'kn': 'ಸಮುದಾಯ',
    'te': 'సంఘం',
    'ta': 'சமூகம்',
  },
  'nav_profile': {
    'en': 'Profile',
    'hi': 'प्रोफ़ाइल',
    'kn': 'ಪ್ರೊಫೈಲ್',
    'te': 'ప్రొఫైల్',
    'ta': 'சுயவிவரம்',
  },
  'profile_setup_hint': {
    'en':
        'Fill your profile details. Select your language, country and address. You can use my location to auto-fill.',
    'hi':
        'अपनी प्रोफ़ाइल भरें। भाषा, देश और पता चुनें। आप माई लोकेशन से ऑटो-फिल कर सकते हैं।',
    'kn':
        'ನಿಮ್ಮ ಪ್ರೊಫೈಲ್ ವಿವರಗಳನ್ನು ಭರ್ತಿ ಮಾಡಿ. ಭಾಷೆ, ದೇಶ ಮತ್ತು ವಿಳಾಸವನ್ನು ಆರಿಸಿ. ಮೈ ಲೊಕೇಶನ್ ಬಳಸಿ ಸ್ವಯಂಚಾಲಿತ ಭರ್ತಿ ಮಾಡಬಹುದು.',
    'te':
        'మీ ప్రొఫైల్ వివరాలు పూరించండి. భాష, దేశం, చిరునామా ఎంచుకోండి. నా లొకేషన్ తో ఆటో-ఫిల్ చేయవచ్చు.',
    'ta':
        'உங்கள் சுயவிவரத்தை நிரப்பவும். மொழி, நாடு, முகவரி தேர்வு செய்யவும். “என் இருப்பிடம்” மூலம் தானாக நிரப்பலாம்.',
  },
  'profile_tab_intro': {
    'en':
        'This is your Profile area. Manage user profiles, offline mode, soil health, knowledge hub and voice assistant settings here.',
    'hi':
        'यह आपकी प्रोफ़ाइल क्षेत्र है। यहां उपयोगकर्ता प्रोफाइल, ऑफलाइन मोड, मृदा स्वास्थ्य, नॉलेज हब और वॉइस असिस्टेंट सेटिंग्स प्रबंधित करें।',
    'kn':
        'ಇದು ನಿಮ್ಮ ಪ್ರೊಫೈಲ್ ಪ್ರದೇಶ. ಇಲ್ಲಿ ಬಳಕೆದಾರ ಪ್ರೊಫೈಲ್‌ಗಳು, ಆಫ್ಲೈನ್ ಮೋಡ್, ಮಣ್ಣಿನ ಆರೋಗ್ಯ, ಜ್ಞಾನ ಹಬ್ ಮತ್ತು ವಾಯ್ಸ್ ಸಹಾಯಕ ಸೆಟ್ಟಿಂಗ್‌ಗಳನ್ನು ನಿರ್ವಹಿಸಿ.',
    'te':
        'ఇది మీ ప్రొఫైల్ విభాగం. ఇక్కడ యూజర్ ప్రొఫైల్స్, ఆఫ్లైన్ మోడ్, మట్టి ఆరోగ్యం, నాలెడ్జ్ హబ్ మరియు వాయిస్ అసిస్టెంట్ సెట్టింగ్స్‌ను నిర్వహించండి.',
    'ta':
        'இது உங்கள் சுயவிவர பகுதி. பயனர் சுயவிவரங்கள், ஆஃப்லைன் முறை, மண் ஆரோக்கியம், அறிவு மையம் மற்றும் குரல் உதவியாளர் அமைப்புகளை இங்கே நிர்வகிக்கவும்.',
  },
  'crop_selection_hint': {
    'en':
        'Select your crops of interest. Use search to find crops. Tap Save when done.',
    'hi':
        'अपनी रुचि की फसलें चुनें। खोज का उपयोग करें। पूरा होने पर सेव दबाएं।',
    'kn':
        'ನಿಮಗೆ ಆಸಕ್ತಿ ಇರುವ ಬೆಳೆಗಳನ್ನು ಆಯ್ಕೆಮಾಡಿ. ಹುಡುಕಾಟ ಬಳಸಿ. ಮುಗಿದ ನಂತರ ಸೇವ್ ಒತ್ತಿ.',
    'te':
        'మీ పంటలను ఎంచుకోండి. శోధనను ఉపయోగించండి. పూర్తయిన తర్వాత సేవ్ నొక్కండి.',
    'ta':
        'நீங்கள் விரும்பும் பயிர்களைத் தேர்ந்தெடுக்கவும். தேடலைப் பயன்படுத்தவும். முடிந்ததும் சேமிக்கவும்.',
  },
  'voice_enabled': {
    'en': 'Voice assistant enabled.',
    'hi': 'वॉइस असिस्टेंट चालू है।',
    'kn': 'ವಾಯ್ಸ್ ಸಹಾಯಕ ಸಕ್ರಿಯವಾಗಿದೆ.',
    'te': 'వాయిస్ సహాయకుడు ఎనేబుల్ అయ్యాడు.',
    'ta': 'ஒலி உதவியாளர் இயக்கு.',
  },
  'voice_disabled': {
    'en': 'Voice assistant disabled.',
    'hi': 'वॉइस असिस्टेंट बंद है।',
    'kn': 'ವಾಯ್ಸ್ ಸಹಾಯಕ ನಿಷ್ಕ್ರಿಯ.',
    'te': 'వాయిస్ సహాయకుడు ఆపివేయబడింది.',
    'ta': 'ஒலி உதவியாளர் முடக்கு.',
  },
  'open_settings': {
    'en': 'Opening settings',
    'hi': 'सेटिंग्स खोल रहा हूँ',
    'kn': 'ಸೆಟ್ಟಿಂಗ್‌ಗಳನ್ನು ತೆರೆಯಲಾಗುತ್ತಿದೆ',
    'te': 'సెట్టింగ్స్ తెరుస్తోంది',
    'ta': 'அமைப்புகள் திறக்கப்படுகிறது',
  },
  'open_quickstart': {
    'en': 'Opening quickstart',
    'hi': 'क्विकस्टार्ट खोल रहा हूँ',
    'kn': 'ಕ್ವಿಕ್‌ಸ್ಟಾರ್ಟ್ ತೆರೆಯಲಾಗುತ್ತಿದೆ',
    'te': 'క్విక్‌స్టార్ట్ తెరుస్తోంది',
    'ta': 'க்விக்ஸ்டார்ட் திறக்கப்படுகிறது',
  },
  'voice_assistant_help': {
    'en':
        'Voice Assistant helps you navigate AgroAI Pro. It will speak guidance for each screen in your selected language. You can replay help using the voice icon. Enable or disable voice later in profile settings.',
    'hi':
        'वॉइस असिस्टेंट आपको एग्रो एआई प्रो में मार्गदर्शन देगा। यह चुनी हुई भाषा में हर स्क्रीन की जानकारी बोलेगा। वॉइस आइकन से दोबारा सुनें। प्रोफ़ाइल सेटिंग्स में बाद में इसे चालू या बंद कर सकते हैं।',
    'kn':
        'ವಾಯ್ಸ್ ಸಹಾಯಕನು ಅಗ್ರೋಎಐ ಪ್ರೊನಲ್ಲಿ ನಿಮ್ಮನ್ನು ಮಾರ್ಗದರ್ಶನ ಮಾಡುತ್ತದೆ. ನೀವು ಆರಿಸಿದ ಭಾಷೆಯಲ್ಲಿ ಪ್ರತಿಯೊಬ್ಬ ಪರದೆಗೆ ಪರಿಚಯವನ್ನು ಹೇಳುತ್ತದೆ. ವಾಯ್ಸ್ ಐಕಾನ್ ಒತ್ತಿ ಮತ್ತೆ ಕೇಳಬಹುದು. ನಂತರ ಪ್ರೊಫೈಲ್ ಸೆಟ್ಟಿಂಗ್‌ಗಳಲ್ಲಿ ಸಕ್ರಿಯಗೊಳಿಸಬಹುದು ಅಥವಾ ನಿಷ್ಕ್ರಿಯಗೊಳಿಸಬಹುದು.',
    'te':
        'వాయిస్ అసిస్టెంట్ AgroAI Pro లో మీకు మార్గనిర్దేశం చేస్తుంది. మీరు ఎంచుకున్న భాషలో ప్రతి స్క్రీన్‌కు పరిచయం చెబుతుంది. వాయిస్ ఐకాన్‌తో మళ్లీ వినండి. తర్వాత ప్రొఫైల్ సెట్టింగ్స్‌లో ఆన్ లేదా ఆఫ్ చేయవచ్చు.',
    'ta':
        'குரல் உதவியாளர் AgroAI Pro இல் உங்களுக்கு வழிகாட்டும். நீங்கள் தேர்ந்தெடுத்த மொழியில் ஒவ்வொரு திரைக்கும் அறிமுகத்தை கூறும். குரல் ஐகானைத் தொட்டு மீண்டும் கேட்கலாம். பிறகு சுயவிவர அமைப்புகளில் இதை இயக்க / நிறுத்தலாம்.',
  },
  // Screen intro prompts
  'market_intro': {
    'en':
        'Marketplace: track live prices, predictions, mandi locations and analytics. Swipe tabs for more.',
    'hi':
        'मार्केटप्लेस: लाइव कीमतें, अनुमान, मंडी लोकेशन और एनालिटिक्स देखें। टैब स्वाइप करें।',
    'kn':
        'ಮಾರ್ಕೆಟ್‌ಪ್ಲೇಸ್: ಲೈವ್ ಬೆಲೆ, ಭವಿಷ್ಯ ನಿರೀಕ್ಷೆ, ಮಂಡಿ ಸ್ಥಳಗಳು ಮತ್ತು ವಿಶ್ಲೇಷಣೆ. ಟ್ಯಾಬ್‌ಗಳನ್ನು ಸ್ವೈಪ್ ಮಾಡಿ.',
    'te':
        'మార్కెట్‌ప్లేస్: లైవ్ ధరలు, అంచనలు, మండీ స్థానాలు, విశ్లేషణ. ట్యాబ్‌లను స్వైప్ చేయండి.',
    'ta':
        'மார்க்கெட்ட்ப்ளேஸ்: நேரடி விலைகள், கணிப்புகள், சந்தை இடங்கள், பகுப்பாய்வு. தாவல்கள் ஸ்வைப் செய்யவும்.',
  },
  'community_intro': {
    'en':
        'Community forum: read farmer posts, discussions and expert Q&A. Use AI Help to draft questions.',
    'hi':
        'कम्युनिटी फोरम: किसान पोस्ट, चर्चाएँ और विशेषज्ञ प्रश्नोत्तर पढ़ें। AI हेल्प से प्रश्न लिखें।',
    'kn':
        'ಸಮುದಾಯ ವೇದಿಕೆ: ರೈತರ ಪೋಸ್ಟ್‌ಗಳು, ಚರ್ಚೆಗಳು ಮತ್ತು ತಜ್ಞ ಪ್ರಶ್ನೋತ್ತರ. ಪ್ರಶ್ನೆ ರಚಿಸಲು AI ಸಹಾಯ ಬಳಸಿ.',
    'te':
        'సమాజ ఫోరం: రైతుల పోస్టులు, చర్చలు, నిపుణుల ప్రశ్నోత్తరాలు చదవండి. AI సహాయం తో ప్రశ్న ముసాయిదా చేయండి.',
    'ta':
        'சமூக நடைமேடை: விவசாயி பதிவுகள், விவாதங்கள், நிபுணர் கேள்வி-பதில். AI உதவி மூலம் கேள்விகள் எழுதவும்.',
  },
  'analytics_intro': {
    'en':
        'Analytics: view farm performance charts, yield and risk indicators to guide decisions.',
    'hi': 'एनालिटिक्स: खेत प्रदर्शन चार्ट, उपज व जोखिम संकेतक देखें।',
    'kn':
        'ವಿಶ್ಲೇಷಣೆ: ತೋಟದ ಪ್ರದರ್ಶನ ಚಾರ್ಟ್‌ಗಳು, ಉತ್ಪಾದನೆ ಮತ್ತು ಅಪಾಯ ಸೂಚಕಗಳನ್ನು ನೋಡಿ.',
    'te':
        'విశ్లేషణ: వ్యవసాయ ప్రదర్శన చార్ట్‌లు, దిగుబడి మరియు ప్రమాద సూచికలు చూడండి.',
    'ta':
        'பகுப்பாய்வு: பண்ணை செயல்திறன் வரைபடங்கள், விளைச்சல் மற்றும் அபாய குறிப்புகளைப் பாருங்கள்.',
  },
  'chatbot_intro': {
    'en':
        'AI Assistant chat: ask about crops, pests, soil or weather. Attach images for better analysis.',
    'hi':
        'एआई असिस्टेंट चैट: फसल, कीट, मिट्टी या मौसम पूछें। बेहतर विश्लेषण के लिए छवि जोड़ें।',
    'kn':
        'AI ಸಹಾಯಕ ಚಾಟ್: ಬೆಳೆ, ಕೀಟ, ಮಣ್ಣು ಅಥವಾ ಹವಾಮಾನ ಕುರಿತು ಪ್ರಶ್ನಿಸಿ. ಉತ್ತಮ ವಿಶ್ಲೇಷಣೆಗೆ ಚಿತ್ರವನ್ನು ಸೇರಿಸಿ.',
    'te':
        'AI సహాయక చాట్: పంటలు, పురుగులు, మట్టి లేదా వాతావరణం పై అడగండి. మంచి విశ్లేషణ కోసం చిత్రం జోడించండి.',
    'ta':
        'AI உதவி உரையாடல்: பயிர், பூச்சி, மண், காலநிலை குறித்து கேளுங்கள். சிறந்த பகுப்பாய்வுக்கு படம் சேர்க்கவும்.',
  },
};
