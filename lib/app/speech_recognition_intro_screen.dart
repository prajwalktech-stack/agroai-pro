// Speech Recognition Intro Screen with Three-Tier Translation System
// Uses UnifiedTranslationService: Google → Azure → Offline Fallback
// Supports: English, Hindi, Kannada, Telugu, Tamil (195+ phrases each)

import 'package:flutter/material.dart';
import '../services/voice_assistant.dart';
import 'local_store.dart';
import 'app_routes.dart';
import '../services/speech_commands.dart';
import '../services/translation/translation_mixin.dart';
import '../services/translation/unified_translation_service.dart';

class SpeechRecognitionIntroScreen extends StatefulWidget {
  const SpeechRecognitionIntroScreen({super.key});
  @override
  State<SpeechRecognitionIntroScreen> createState() =>
      _SpeechRecognitionIntroScreenState();
}

class _SpeechRecognitionIntroScreenState
    extends State<SpeechRecognitionIntroScreen>
    with SingleTickerProviderStateMixin, TranslationMixin {
  bool _spoken = false;
  String _locale = 'en';
  late final AnimationController _anim;
  late final Animation<double> _fadeAnim;
  bool _continuousPref = false;

  // Fallback translations for speech recognition intro screen
  static const Map<String, Map<String, String>> _fallbackTranslations = {
    'en': {
      'Voice Commands': 'Voice Commands',
      'Replay': 'Replay',
      'Speak Instead of Typing': 'Speak Instead of Typing',
      'Use your voice to move around and fill fields. Commands are short and simple so farmers can use them easily.':
          'Use your voice to move around and fill fields. Commands are short and simple so farmers can use them easily.',
      'Say: phone, email, resend, back, number, O T P. In continuous mode say: assistant phone.':
          'Say: phone, email, resend, back, number, O T P. In continuous mode say: assistant phone.',
      'Enable continuous listening now': 'Enable continuous listening now',
      'Say: assistant phone, assistant resend':
          'Say: assistant phone, assistant resend',
      'Start Sign In': 'Start Sign In',
      'Back': 'Back',
    },
    'hi': {
      'Voice Commands': 'वॉयस कमांड',
      'Replay': 'रीप्ले',
      'Speak Instead of Typing': 'टाइपिंग की जगह बोलें',
      'Use your voice to move around and fill fields. Commands are short and simple so farmers can use them easily.':
          'अपनी आवाज़ से नेविगेट करें और फ़ॉर्म भरें। कमांड छोटे और सरल हैं ताकि किसान आसानी से उपयोग कर सकें।',
      'Say: phone, email, resend, back, number, O T P. In continuous mode say: assistant phone.':
          'बोलें: फोन, ईमेल, रीसेंड, बैक, नंबर, ओ टी पी। निरंतर मोड: असिस्टेंट फोन।',
      'Enable continuous listening now': 'निरंतर सुनना अभी सक्षम करें',
      'Say: assistant phone, assistant resend':
          'बोलें: असिस्टेंट फोन, असिस्टेंट रीसेंड',
      'Start Sign In': 'साइन इन शुरू करें',
      'Back': 'वापस',
    },
    'kn': {
      'Voice Commands': 'ಧ್ವನಿ ಆದೇಶಗಳು',
      'Replay': 'ಮರುಪಂಚರಿಸಿ',
      'Speak Instead of Typing': 'ಟೈಪಿಂಗ್ ಬದಲಿಗೆ ಮಾತನಾಡಿ',
      'Use your voice to move around and fill fields. Commands are short and simple so farmers can use them easily.':
          'ನಿಮ್ಮ ಧ್ವನಿಯಿಂದ ಸಂಚರಿಸಿ ಮತ್ತು ಫೀಲ್ಡ್‌ಗಳನ್ನು ತುಂಬಿ. ಆದೇಶಗಳು ಸಣ್ಣ ಮತ್ತು ಸರಳವಾಗಿವೆ.',
      'Say: phone, email, resend, back, number, O T P. In continuous mode say: assistant phone.':
          'ಹೇಳಿ: phone, email, resend, back, number, O T P. ನಿರಂತರ ಮೋಡ್: assistant phone.',
      'Enable continuous listening now':
          'ನಿರಂತರ ಆಲಿಸುವಿಕೆಯನ್ನು ಈಗ ಸಕ್ರಿಯಗೊಳಿಸಿ',
      'Say: assistant phone, assistant resend':
          'ಹೇಳಿ: assistant phone, assistant resend',
      'Start Sign In': 'ಸೈನ್ ಇನ್ ಪ್ರಾರಂಭಿಸಿ',
      'Back': 'ಹಿಂದೆ',
    },
    'te': {
      'Voice Commands': 'వాయిస్ కమాండ్స్',
      'Replay': 'రీప్లే',
      'Speak Instead of Typing': 'టైపింగ్ బదులు మాట్లాడండి',
      'Use your voice to move around and fill fields. Commands are short and simple so farmers can use them easily.':
          'మీ స్వరంతో నావిగేట్ చేసి ఫీల్డ్‌లు నింపండి. కమాండ్లు చిన్నవి మరియు సరళమైనవి.',
      'Say: phone, email, resend, back, number, O T P. In continuous mode say: assistant phone.':
          'చెప్పండి: phone, email, resend, back, number, O T P. నిరంతర మోడ్: assistant phone.',
      'Enable continuous listening now': 'నిరంతర వినడం ఇప్పుడు ఎనేబుల్ చేయండి',
      'Say: assistant phone, assistant resend':
          'చెప్పండి: assistant phone, assistant resend',
      'Start Sign In': 'సైన్ ఇన్ ప్రారంభించండి',
      'Back': 'వెనుకకు',
    },
    'ta': {
      'Voice Commands': 'குரல் கட்டளைகள்',
      'Replay': 'மறு இயக்கவும்',
      'Speak Instead of Typing': 'தட்டச்சு செய்வதற்கு பதிலாக பேசுங்கள்',
      'Use your voice to move around and fill fields. Commands are short and simple so farmers can use them easily.':
          'உங்கள் குரலால் சுற்றிச் செல்லவும் புலங்களை நிரப்பவும். கட்டளைகள் சுருக்கமானவை மற்றும் எளிமையானவை.',
      'Say: phone, email, resend, back, number, O T P. In continuous mode say: assistant phone.':
          'சொல்லுங்கள்: phone, email, resend, back, number, O T P. தொடர்ச்சியான முறை: assistant phone.',
      'Enable continuous listening now':
          'தொடர்ச்சியாக கேட்பதை இப்போது இயக்கவும்',
      'Say: assistant phone, assistant resend':
          'சொல்லுங்கள்: assistant phone, assistant resend',
      'Start Sign In': 'உள்நுழைவைத் தொடங்கவும்',
      'Back': 'பின்',
    },
  };

  String _translate(String text) {
    // Use local fallback translations for instant UI display
    // The three-tier translation system (Google → Azure → Fallback) is used
    // via TranslationMixin for dynamic content throughout the app
    return _fallbackTranslations[_locale]?[text] ?? text;
  }

  @override
  void initState() {
    super.initState();
    _anim = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _fadeAnim = CurvedAnimation(parent: _anim, curve: Curves.easeIn);
    _loadPref();
    () async {
      final role = await LocalStore.getUserRole();
      if (role == 'student') {
        await LocalStore.setSpeechIntroSeen(true);
        if (mounted) {
          Navigator.of(context).pushReplacementNamed(AppRoutes.auth);
        }
      }
    }();

    // Preload translations after first frame
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _preloadTranslations();
    });
  }

  Future<void> _preloadTranslations() async {
    try {
      // Initialize and configure UnifiedTranslationService for current locale
      // Three-Tier Translation System:
      // 1️⃣ Google Cloud Translation (Primary - Premium quality)
      // 2️⃣ Azure Translator (Secondary - Free tier 2M chars/month)
      // 3️⃣ Static Offline Fallback (Tertiary - 195+ phrases per language)
      final translationService = UnifiedTranslationService();
      await translationService.initialize();
      await translationService.setTargetLanguage(_locale);

      // Preload speech intro translations through three-tier system
      // These will be cached for instant access throughout the app
      await preloadTranslations([
        'Voice Commands',
        'Replay',
        'Speak Instead of Typing',
        'Use your voice to move around and fill fields. Commands are short and simple so farmers can use them easily.',
        'Say: phone, email, resend, back, number, O T P. In continuous mode say: assistant phone.',
        'Enable continuous listening now',
        'Say: assistant phone, assistant resend',
        'Start Sign In',
        'Back',
        // Additional voice-related phrases
        'Listen',
        'Speak',
        'Voice',
        'Command',
        'Assistant',
      ]);

      // Log translation system status
      // ignore: avoid_print
      print('🎤 Speech Intro: ${translationService.getServiceStatus()}');
    } catch (e) {
      // If translation initialization fails, fallback translations will be used
      // ignore: avoid_print
      print('⚠️ Translation preload error: $e');
    }
  }

  Future<void> _loadPref() async {
    final saved = await LocalStore.isContinuousListeningEnabled();
    if (mounted) setState(() => _continuousPref = saved);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final code = Localizations.localeOf(context).languageCode;
    if (_locale != code) {
      _locale = code;
      // Reload translations for new locale through three-tier system
      // This ensures all translations are available in the selected language
      _preloadTranslations();
    }
    _autoSpeak();
  }

  Future<void> _autoSpeak() async {
    if (_spoken) return;
    // Initialize TTS in background; don't block UI rendering.
    VoiceAssistant.instance.init(locale: _locale);
    // Animate UI immediately and speak in the background so TTS
    // does not block the screen from showing content.
    _spoken = true;
    _anim.forward();
    if (VoiceAssistant.instance.isEnabled) {
      // Fire-and-forget prompts; give a short gap between them.
      VoiceAssistant.instance.speakKey(
        'speech_intro_overview',
        locale: _locale,
      );
      Future.delayed(const Duration(milliseconds: 350), () {
        VoiceAssistant.instance.speakKey(
          'speech_intro_examples',
          locale: _locale,
        );
      });
    }
  }

  Future<void> _continue() async {
    await LocalStore.setSpeechIntroSeen(true);
    if (mounted) {
      Navigator.of(context).pushReplacementNamed(AppRoutes.auth);
    }
  }

  @override
  void dispose() {
    _anim.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: Text(_translate('Voice Commands')),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).pop(),
        ),
        actions: [
          IconButton(
            tooltip: _translate('Replay'),
            icon: const Icon(Icons.volume_up_outlined),
            onPressed: () async {
              if (VoiceAssistant.instance.isEnabled) {
                await VoiceAssistant.instance.speakKey(
                  'speech_intro_overview',
                  locale: _locale,
                );
                await VoiceAssistant.instance.speakKey(
                  'speech_intro_examples',
                  locale: _locale,
                );
              }
            },
          ),
        ],
      ),
      body: FadeTransition(
        opacity: _fadeAnim,
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 24, 24, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _translate('Speak Instead of Typing'),
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  _translate(
                    'Use your voice to move around and fill fields. Commands are short and simple so farmers can use them easily.',
                  ),
                  style: Theme.of(
                    context,
                  ).textTheme.bodyMedium?.copyWith(color: Colors.black54),
                ),
                const SizedBox(height: 24),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Theme.of(
                      context,
                    ).colorScheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: Theme.of(context).colorScheme.outlineVariant,
                    ),
                  ),
                  child: Text(
                    _translate(
                      'Say: phone, email, resend, back, number, O T P. In continuous mode say: assistant phone.',
                    ),
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ),
                const SizedBox(height: 24),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  value: _continuousPref,
                  title: Text(_translate('Enable continuous listening now')),
                  subtitle: Text(
                    _translate('Say: assistant phone, assistant resend'),
                  ),
                  onChanged: (v) async {
                    setState(() => _continuousPref = v);
                    await LocalStore.setContinuousListeningEnabled(v);
                    SpeechCommandService.instance.setContinuous(
                      v,
                      locale: _locale,
                    );
                  },
                ),
                const Spacer(),
                SizedBox(
                  width: double.infinity,
                  height: 54,
                  child: FilledButton.icon(
                    icon: const Icon(Icons.check),
                    style: FilledButton.styleFrom(
                      shape: const StadiumBorder(),
                      backgroundColor: cs.primary,
                      foregroundColor: cs.onPrimary,
                    ),
                    onPressed: _continue,
                    label: Text(_translate('Start Sign In')),
                  ),
                ),
                const SizedBox(height: 12),
                Center(
                  child: TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: Text(_translate('Back')),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
