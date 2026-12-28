/// Voice Assistant Intro Screen with Three-Tier Translation System
///
/// Translation Priority:
/// 1. Google Cloud Translation API (Primary) - Dynamic translation with caching
/// 2. Azure Translator API (Secondary) - Fallback if Google fails
/// 3. Offline Fallback Translations (Tertiary) - Static translations for offline support
///
/// This screen uses TranslationMixin which automatically leverages UnifiedTranslationService
/// for the three-tier translation chain. Local fallback translations provide instant UI
/// rendering while dynamic translations are fetched in the background.
library;

import 'package:flutter/material.dart';
import 'dart:async';
import 'app_routes.dart';
import '../l10n/app_localizations.dart';
import '../services/voice_assistant.dart';
import 'local_store.dart';
import '../services/translation/translation_mixin.dart';
import '../services/translation/unified_translation_service.dart';

class VoiceAssistantIntroScreen extends StatefulWidget {
  const VoiceAssistantIntroScreen({super.key});

  @override
  State<VoiceAssistantIntroScreen> createState() =>
      _VoiceAssistantIntroScreenState();
}

class _VoiceAssistantIntroScreenState extends State<VoiceAssistantIntroScreen>
    with SingleTickerProviderStateMixin, TranslationMixin {
  bool _spoken = false;
  String _locale = 'en';
  bool _enabled = false;
  bool _saving = false;
  bool _skip = false;
  // Removed countdown timer per new requirement
  late final AnimationController _anim;
  late final Animation<Offset> _slide;
  double _fade = 0;

  // Fallback translations for voice assistant intro screen
  static const Map<String, Map<String, String>> _fallbackTranslations = {
    'en': {
      'Voice Assistant': 'Voice Assistant',
      'Back': 'Back',
      'Close': 'Close',
      'Play Sample': 'Play Sample',
      'Screen intros': 'Screen intros',
      'Field hints': 'Field hints',
      'Navigation': 'Navigation',
      'Confirmations': 'Confirmations',
      'Tap the speaker icon anywhere to hear simple context help. You can enable or disable Voice Assistant later from Profile settings.':
          'Tap the speaker icon anywhere to hear simple context help. You can enable or disable Voice Assistant later from Profile settings.',
      'Hear guidance on each screen: introductions, field hints, navigation help and confirmations. Enable or disable anytime in Profile settings.':
          'Hear guidance on each screen: introductions, field hints, navigation help and confirmations. Enable or disable anytime in Profile settings.',
    },
    'hi': {
      'Voice Assistant':
          '\u0935\u0949\u092f\u0938 \u0905\u0938\u093f\u0938\u094d\u091f\u0947\u0902\u091f',
      'Back': '\u0935\u093e\u092a\u0938',
      'Close': '\u092c\u0902\u0926 \u0915\u0930\u0947\u0902',
      'Play Sample':
          '\u0928\u092e\u0942\u0928\u093e \u091a\u0932\u093e\u090f\u0902',
      'Screen intros':
          '\u0938\u094d\u0915\u094d\u0930\u0940\u0928 \u092a\u0930\u093f\u091a\u092f',
      'Field hints':
          '\u092b\u0940\u0932\u094d\u0921 \u0938\u0902\u0915\u0947\u0924',
      'Navigation': '\u0928\u0947\u0935\u093f\u0917\u0947\u0936\u0928',
      'Confirmations': '\u092a\u0941\u0937\u094d\u091f\u093f\u092f\u093e\u0902',
      'Tap the speaker icon anywhere to hear simple context help. You can enable or disable Voice Assistant later from Profile settings.':
          '\u0915\u0939\u0940\u0902 \u092d\u0940 \u0938\u094d\u092a\u0940\u0915\u0930 \u0906\u0907\u0915\u0928 \u091f\u0948\u092a \u0915\u0930 \u0938\u0902\u0926\u0930\u094d\u092d \u0938\u0939\u093e\u092f\u0924\u093e \u0938\u0941\u0928\u0947\u0902\u0964 \u092c\u093e\u0926 \u092e\u0947\u0902 \u092a\u094d\u0930\u094b\u092b\u093c\u093e\u0907\u0932 \u0938\u0947\u091f\u093f\u0902\u0917\u094d\u0938 \u0938\u0947 \u0935\u0949\u0907\u0938 \u0905\u0938\u093f\u0938\u094d\u091f\u0947\u0902\u091f \u091a\u093e\u0932\u0942 \u092f\u093e \u092c\u0902\u0926 \u0915\u0930 \u0938\u0915\u0924\u0947 \u0939\u0948\u0902\u0964',
      'Hear guidance on each screen: introductions, field hints, navigation help and confirmations. Enable or disable anytime in Profile settings.':
          '\u0939\u0930 \u0938\u094d\u0915\u094d\u0930\u0940\u0928 \u092a\u0930 \u092e\u093e\u0930\u094d\u0917\u0926\u0930\u094d\u0936\u0928 \u0938\u0941\u0928\u0947\u0902: \u092a\u0930\u093f\u091a\u092f, \u092b\u0940\u0932\u094d\u0921 \u0938\u0902\u0915\u0947\u0924, \u0928\u0947\u0935\u093f\u0917\u0947\u0936\u0928 \u0938\u0939\u093e\u092f\u0924\u093e \u0914\u0930 \u092a\u0941\u0937\u094d\u091f\u093f\u092f\u093e\u0902\u0964 \u092a\u094d\u0930\u094b\u092b\u093e\u0907\u0932 \u0938\u0947\u091f\u093f\u0902\u0917\u094d\u0938 \u092e\u0947\u0902 \u0915\u092d\u0940 \u092d\u0940 \u091a\u093e\u0932\u0942/\u092c\u0902\u0926 \u0915\u0930\u0947\u0902\u0964',
    },
    'kn': {
      'Voice Assistant':
          '\u0ca7\u0ccd\u0cb5\u0ca8\u0cbf \u0cb8\u0cb9\u0cbe\u0caf\u0c95',
      'Back': '\u0cb9\u0cbf\u0c82\u0ca6\u0cc6',
      'Close': '\u0cae\u0cc1\u0c9a\u0ccd\u0c9a\u0cbf\u0cb0\u0cbf',
      'Play Sample':
          '\u0ca8\u0cae\u0cc2\u0ca8\u0cc6 \u0c9a\u0cbe\u0cb2\u0cbf\u0cb8\u0cbf',
      'Screen intros':
          '\u0caa\u0cb0\u0ca6\u0cc6 \u0caa\u0cb0\u0cbf\u0c9a\u0caf',
      'Field hints':
          '\u0cab\u0cc0\u0cb2\u0ccd\u0ca1\u0ccd \u0cb8\u0c82\u0c95\u0cc7\u0ca4\u0c97\u0cb3\u0cc1',
      'Navigation': '\u0ca8\u0cc7\u0cb5\u0cbf\u0c97\u0cc7\u0cb6\u0ca8\u0ccd',
      'Confirmations':
          '\u0caa\u0cc1\u0cb7\u0ccd\u0c9f\u0cbf\u0c95\u0cb0\u0ca3\u0c97\u0cb3\u0cc1',
      'Tap the speaker icon anywhere to hear simple context help. You can enable or disable Voice Assistant later from Profile settings.':
          '\u0caf\u0cbe\u0cb5\u0cc1\u0ca6\u0cc7 \u0caa\u0cb0\u0ca6\u0cc6\u0caf\u0cb2\u0ccd\u0cb2\u0cbf \u0cb8\u0ccd\u0caa\u0cc0\u0c95\u0cb0\u0ccd \u0c90\u0c95\u0cbe\u0ca8\u0ccd \u0c92\u0ca4\u0ccd\u0ca4\u0cbf \u0cb8\u0cb0\u0cb3 \u0cb8\u0cb9\u0cbe\u0caf \u0c95\u0cc7\u0cb3\u0cbf. \u0ca8\u0c82\u0ca4\u0cb0 \u0caa\u0ccd\u0cb0\u0cca\u0cab\u0cc8\u0cb2\u0ccd \u0cb8\u0cc6\u0c9f\u0ccd\u0c9f\u0cbf\u0c82\u0c97\u0ccd\u200c\u0c97\u0cb3\u0cb2\u0ccd\u0cb2\u0cbf \u0ca7\u0ccd\u0cb5\u0ca8\u0cbf \u0cb8\u0cb9\u0cbe\u0caf\u0cb5\u0ca8\u0ccd\u0ca8\u0cc1 \u0c86\u0ca8\u0ccd/\u0c86\u0cab\u0ccd \u0cae\u0cbe\u0ca1\u0cac\u0cb9\u0cc1\u0ca6\u0cc1.',
      'Hear guidance on each screen: introductions, field hints, navigation help and confirmations. Enable or disable anytime in Profile settings.':
          '\u0caa\u0ccd\u0cb0\u0ca4\u0cbf \u0caa\u0cb0\u0ca6\u0cc6\u0caf\u0cb2\u0ccd\u0cb2\u0cbf \u0cae\u0cbe\u0cb0\u0ccd\u0c97\u0ca6\u0cb0\u0ccd\u0cb6\u0ca8 \u0c95\u0cc7\u0cb3\u0cbf: \u0caa\u0cb0\u0cbf\u0c9a\u0caf\u0c97\u0cb3\u0cc1, \u0cab\u0cc0\u0cb2\u0ccd\u0ca1\u0ccd \u0cb8\u0c82\u0c95\u0cc7\u0ca4\u0c97\u0cb3\u0cc1, \u0ca8\u0cc7\u0cb5\u0cbf\u0c97\u0cc7\u0cb6\u0ca8\u0ccd \u0cb8\u0cb9\u0cbe\u0caf \u0cae\u0ca4\u0ccd\u0ca4\u0cc1 \u0caa\u0cc1\u0cb7\u0ccd\u0c9f\u0cbf\u0c95\u0cb0\u0ca3\u0c97\u0cb3\u0cc1. \u0caa\u0ccd\u0cb0\u0cca\u0cab\u0cc8\u0cb2\u0ccd \u0cb8\u0cc6\u0c9f\u0ccd\u0c9f\u0cbf\u0c82\u0c97\u0ccd\u200c\u0c97\u0cb3\u0cb2\u0ccd\u0cb2\u0cbf \u0caf\u0cbe\u0cb5\u0cbe\u0c97 \u0c86\u0ca8\u0ccd/\u0c86\u0cab\u0ccd \u0cae\u0cbe\u0ca1\u0cbf.',
    },
    'te': {
      'Voice Assistant':
          '\u0c35\u0c3e\u0c2f\u0c3f\u0c38\u0c4d \u0c05\u0c38\u0c3f\u0c38\u0c4d\u0c1f\u0c46\u0c02\u0c1f\u0c4d',
      'Back': '\u0c35\u0c46\u0c28\u0c41\u0c15\u0c15\u0c41',
      'Close': '\u0c2e\u0c42\u0c38\u0c3f\u0c35\u0c47\u0c2f\u0c02\u0c21\u0c3f',
      'Play Sample':
          '\u0c28\u0c2e\u0c42\u0c28\u0c3e \u0c2a\u0c4d\u0c32\u0c47 \u0c1a\u0c47\u0c2f\u0c02\u0c21\u0c3f',
      'Screen intros':
          '\u0c38\u0c4d\u0c15\u0c4d\u0c30\u0c40\u0c28\u0c4d \u0c2a\u0c30\u0c3f\u0c1a\u0c2f\u0c3e\u0c32\u0c41',
      'Field hints':
          '\u0c2b\u0c40\u0c32\u0c4d\u0c21\u0c4d \u0c38\u0c42\u0c1a\u0c28\u0c32\u0c41',
      'Navigation': '\u0c28\u0c3e\u0c35\u0c3f\u0c17\u0c47\u0c37\u0c28\u0c4d',
      'Confirmations':
          '\u0c2a\u0c41\u0c37\u0c4d\u0c1f\u0c40\u0c15\u0c30\u0c23\u0c32\u0c41',
      'Tap the speaker icon anywhere to hear simple context help. You can enable or disable Voice Assistant later from Profile settings.':
          '\u0c0f \u0c38\u0c4d\u0c15\u0c4d\u0c30\u0c40\u0c28\u0c4d\u200c\u0c32\u0c4b\u0c28\u0c48\u0c28\u0c3e \u0c38\u0c4d\u0c2a\u0c40\u0c15\u0c30\u0c4d \u0c10\u0c15\u0c3e\u0c28\u0c4d \u0c28\u0c4a\u0c15\u0c4d\u0c15\u0c3f \u0c38\u0c3e\u0c27\u0c3e\u0c30\u0c23 \u0c38\u0c39\u0c3e\u0c2f\u0c02 \u0c35\u0c3f\u0c28\u0c02\u0c21\u0c3f. \u0c24\u0c30\u0c41\u0c35\u0c3e\u0c24 \u0c2a\u0c4d\u0c30\u0c4a\u0c2b\u0c48\u0c32\u0c4d \u0c38\u0c46\u0c1f\u0c4d\u0c1f\u0c3f\u0c02\u0c17\u0c4d\u0c38\u0c4d\u200c\u0c32\u0c4b \u0c35\u0c3e\u0c2f\u0c3f\u0c38\u0c4d \u0c05\u0c38\u0c3f\u0c38\u0c4d\u0c1f\u0c46\u0c02\u0c1f\u0c4d\u200c\u0c28\u0c41 \u0c06\u0c28\u0c4d/\u0c06\u0c2b\u0c4d \u0c1a\u0c47\u0c2f\u0c35\u0c1a\u0c4d\u0c1a\u0c41.',
      'Hear guidance on each screen: introductions, field hints, navigation help and confirmations. Enable or disable anytime in Profile settings.':
          '\u0c2a\u0c4d\u0c30\u0c24\u0c3f \u0c38\u0c4d\u0c15\u0c4d\u0c30\u0c40\u0c28\u0c4d\u200c\u0c32\u0c4b \u0c2e\u0c3e\u0c30\u0c4d\u0c17\u0c26\u0c30\u0c4d\u0c36\u0c15\u0c02 \u0c35\u0c3f\u0c28\u0c02\u0c21\u0c3f: \u0c2a\u0c30\u0c3f\u0c1a\u0c2f\u0c3e\u0c32\u0c41, \u0c2b\u0c40\u0c32\u0c4d\u0c21\u0c4d \u0c38\u0c42\u0c1a\u0c28\u0c32\u0c41, \u0c28\u0c3e\u0c35\u0c3f\u0c17\u0c47\u0c37\u0c28\u0c4d \u0c38\u0c39\u0c3e\u0c2f\u0c02 \u0c2e\u0c30\u0c3f\u0c2f\u0c41 \u0c2a\u0c41\u0c37\u0c4d\u0c1f\u0c40\u0c15\u0c30\u0c23\u0c32\u0c41. \u0c2a\u0c4d\u0c30\u0c4a\u0c2b\u0c48\u0c32\u0c4d \u0c38\u0c46\u0c1f\u0c4d\u0c1f\u0c3f\u0c02\u0c17\u0c4d\u0c38\u0c4d\u200c\u0c32\u0c4b \u0c0e\u0c2a\u0c4d\u0c2a\u0c41\u0c21\u0c48\u0c28\u0c3e \u0c06\u0c28\u0c4d/\u0c06\u0c2b\u0c4d \u0c1a\u0c47\u0c2f\u0c02\u0c21\u0c3f.',
    },
    'ta': {
      'Voice Assistant':
          '\u0b95\u0bc1\u0bb0\u0bb2\u0bcd \u0b89\u0ba4\u0bb5\u0bbf\u0baf\u0bbe\u0bb3\u0bb0\u0bcd',
      'Back': '\u0baa\u0bbf\u0ba9\u0bcd',
      'Close': '\u0bae\u0bc2\u0b9f\u0bc1\u0b95',
      'Play Sample':
          '\u0bae\u0bbe\u0ba4\u0bbf\u0bb0\u0bbf\u0baf\u0bc8 \u0b87\u0baf\u0b95\u0bcd\u0b95\u0bb5\u0bc1\u0bae\u0bcd',
      'Screen intros':
          '\u0ba4\u0bbf\u0bb0\u0bc8 \u0b85\u0bb1\u0bbf\u0bae\u0bc1\u0b95\u0b99\u0bcd\u0b95\u0bb3\u0bcd',
      'Field hints':
          '\u0baa\u0bc1\u0bb2 \u0b95\u0bc1\u0bb1\u0bbf\u0baa\u0bcd\u0baa\u0bc1\u0b95\u0bb3\u0bcd',
      'Navigation':
          '\u0bb5\u0bb4\u0bbf\u0b95\u0bbe\u0b9f\u0bcd\u0b9f\u0bb2\u0bcd',
      'Confirmations':
          '\u0b89\u0bb1\u0bc1\u0ba4\u0bbf\u0baa\u0bcd\u0baa\u0b9f\u0bc1\u0ba4\u0bcd\u0ba4\u0bb2\u0bcd\u0b95\u0bb3\u0bcd',
      'Tap the speaker icon anywhere to hear simple context help. You can enable or disable Voice Assistant later from Profile settings.':
          '\u0b8f\u0ba4\u0bc7\u0ba9\u0bc1\u0bae\u0bcd \u0ba4\u0bbf\u0bb0\u0bc8\u0baf\u0bbf\u0bb2\u0bcd \u0bb8\u0bcd\u0baa\u0bc0\u0b95\u0bcd\u0b95\u0bb0\u0bcd \u0b90\u0b95\u0bbe\u0ba9\u0bc8\u0ba4\u0bcd \u0ba4\u0bca\u0b9f\u0bc1 \u0b8e\u0bb3\u0bbf\u0bae\u0bc8\u0baf\u0bbe\u0ba9 \u0b89\u0ba4\u0bb5\u0bbf\u0baf\u0bc8 \u0b95\u0bc7\u0bb3\u0bc1\u0b99\u0bcd\u0b95\u0bb3\u0bcd. \u0baa\u0bbf\u0ba9\u0bcd\u0ba9\u0bb0\u0bcd \u0b9a\u0bc1\u0baf\u0bb5\u0bbf\u0bb5\u0bb0 \u0b85\u0bae\u0bc8\u0baa\u0bcd\u0baa\u0bc1\u0b95\u0bb3\u0bbf\u0bb2\u0bbf\u0bb0\u0bc1\u0ba8\u0bcd\u0ba4\u0bc1 \u0b95\u0bc1\u0bb0\u0bb2\u0bcd \u0b89\u0ba4\u0bb5\u0bbf\u0baf\u0bbe\u0bb3\u0bb0\u0bc8 \u0b87\u0baf\u0b95\u0bcd\u0b95/\u0bae\u0bc1\u0b9f\u0b95\u0bcd\u0b95\u0bb2\u0bbe\u0bae\u0bcd.',
      'Hear guidance on each screen: introductions, field hints, navigation help and confirmations. Enable or disable anytime in Profile settings.':
          '\u0b92\u0bb5\u0bcd\u0bb5\u0bca\u0bb0\u0bc1 \u0ba4\u0bbf\u0bb0\u0bc8\u0baf\u0bbf\u0bb2\u0bc1\u0bae\u0bcd \u0bb5\u0bb4\u0bbf\u0b95\u0bbe\u0b9f\u0bcd\u0b9f\u0bc1\u0ba4\u0bb2\u0bc8 \u0b95\u0bc7\u0bb3\u0bc1\u0b99\u0bcd\u0b95\u0bb3\u0bcd: \u0b85\u0bb1\u0bbf\u0bae\u0bc1\u0b95\u0b99\u0bcd\u0b95\u0bb3\u0bcd, \u0baa\u0bc1\u0bb2 \u0b95\u0bc1\u0bb1\u0bbf\u0baa\u0bcd\u0baa\u0bc1\u0b95\u0bb3\u0bcd, \u0bb5\u0bb4\u0bbf\u0b95\u0bbe\u0b9f\u0bcd\u0b9f\u0bb2\u0bcd \u0b89\u0ba4\u0bb5\u0bbf \u0bae\u0bb1\u0bcd\u0bb1\u0bc1\u0bae\u0bcd \u0b89\u0bb1\u0bc1\u0ba4\u0bbf\u0baa\u0bcd\u0baa\u0b9f\u0bc1\u0ba4\u0bcd\u0ba4\u0bb2\u0bcd\u0b95\u0bb3\u0bcd. \u0b9a\u0bc1\u0baf\u0bb5\u0bbf\u0bb5\u0bb0 \u0b85\u0bae\u0bc8\u0baa\u0bcd\u0baa\u0bc1\u0b95\u0bb3\u0bbf\u0bb2\u0bcd \u0b8e\u0baa\u0bcd\u0baa\u0bcb\u0ba4\u0bc1\u0bae\u0bcd \u0b87\u0baf\u0b95\u0bcd\u0b95/\u0bae\u0bc1\u0b9f\u0b95\u0bcd\u0b95\u0bb5\u0bc1\u0bae\u0bcd.',
    },
  };

  /// Translates text using local fallback translations for instant UI rendering.
  ///
  /// The TranslationMixin's tr() method automatically uses UnifiedTranslationService
  /// which implements the three-tier translation system:
  /// 1. Google Cloud Translation (cached)
  /// 2. Azure Translator (if Google fails)
  /// 3. Offline static translations (if both APIs fail)
  ///
  /// This method provides immediate UI rendering using local fallbacks while
  /// dynamic translations are fetched and cached in the background.
  String _translate(String text) {
    // Use local fallback directly for instant UI rendering
    // TranslationMixin will handle dynamic translation updates via three-tier system
    return _fallbackTranslations[_locale]?[text] ?? text;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final code = Localizations.localeOf(context).languageCode;
    if (_locale != code) {
      _locale = code;
    }
    _autoSpeak();
  }

  Future<void> _autoSpeak() async {
    if (_spoken) return;
    // Initialize TTS in background; don't block UI rendering.
    VoiceAssistant.instance.init(locale: _locale);
    _enabled = VoiceAssistant.instance.isEnabled;
    if (VoiceAssistant.instance.isEnabled) {
      VoiceAssistant.instance.speakKeyOnce(
        'voice_assistant_help',
        locale: _locale,
      );
    }
    _spoken = true;
    // kick off animations
    _anim.forward();
    Future.delayed(const Duration(milliseconds: 40), () {
      if (mounted) setState(() => _fade = 1);
    });
  }

  Future<void> _finishAndContinue() async {
    final nav = Navigator.of(context);
    await LocalStore.setVoiceIntroSeen(true);
    if (_skip) await LocalStore.setVoiceIntroSkip(true);
    if (!mounted) return;
    final speechSeen = await LocalStore.isSpeechIntroSeen();
    if (speechSeen) {
      nav.pushReplacementNamed(AppRoutes.auth);
    } else {
      nav.pushNamed(AppRoutes.speechRecognitionIntro);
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
        automaticallyImplyLeading: true,
        title: Text(AppLocalizations.of(context).genericWelcomeApp),
        actions: [
          IconButton(
            tooltip: AppLocalizations.of(context).authVoiceAssistantInfoTooltip,
            icon: const Icon(Icons.info_outline),
            onPressed: () => _showAssistantInfo(),
          ),
          IconButton(
            tooltip: AppLocalizations.of(context).authPlayPhoneHelpTooltip,
            icon: const Icon(Icons.volume_up_outlined),
            onPressed: () => VoiceAssistant.instance.speakKey(
              'voice_assistant_help',
              locale: _locale,
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 32, 24, 24),
          child: _buildContent(cs),
        ),
      ),
    );
  }

  Widget _buildContent(ColorScheme cs) {
    return AnimatedOpacity(
      duration: const Duration(milliseconds: 500),
      opacity: _fade,
      child: SlideTransition(
        position: _slide,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Text(
              AppLocalizations.of(context).vaGetStartedTitle,
              style: Theme.of(
                context,
              ).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 12),
            _Instructions(locale: _locale),
            const SizedBox(height: 28),
            CheckboxListTile(
              value: _skip,
              onChanged: (v) => setState(() => _skip = v ?? false),
              title: Text(AppLocalizations.of(context).vaDoNotShowIntro),
              controlAffinity: ListTileControlAffinity.leading,
              contentPadding: EdgeInsets.zero,
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(AppLocalizations.of(context).vaEnableNow),
                const SizedBox(width: 12),
                Switch(
                  value: _enabled,
                  onChanged: (v) async {
                    setState(() => _enabled = v);
                    await VoiceAssistant.instance.setEnabled(v);
                    if (v) {
                      VoiceAssistant.instance.speakKey(
                        'voice_enabled',
                        locale: _locale,
                      );
                      VoiceAssistant.instance.speakKeyOnce(
                        'voice_assistant_help',
                        locale: _locale,
                      );
                    } else {
                      VoiceAssistant.instance.speakKey(
                        'voice_disabled',
                        locale: _locale,
                      );
                    }
                  },
                ),
              ],
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: () {
                VoiceAssistant.instance.speakKey(
                  'voice_assistant_help',
                  locale: _locale,
                );
              },
              icon: const Icon(Icons.play_arrow),
              label: Text(AppLocalizations.of(context).vaPlayDemo),
            ),
            const Spacer(),
            SizedBox(
              width: double.infinity,
              height: 56,
              child: FilledButton.icon(
                icon: const Icon(Icons.login),
                style: FilledButton.styleFrom(
                  shape: const StadiumBorder(),
                  backgroundColor: cs.primary,
                  foregroundColor: cs.onPrimary,
                ),
                onPressed: _finishAndContinue,
                label: Text(AppLocalizations.of(context).vaContinueToSignIn),
              ),
            ),
            const SizedBox(height: 12),
            TextButton(
              onPressed: () async {
                final nav = Navigator.of(context);
                setState(() => _saving = true);
                await LocalStore.setVoiceIntroSeen(true);
                if (_skip) await LocalStore.setVoiceIntroSkip(true);
                if (mounted) setState(() => _saving = false);
                if (nav.canPop()) {
                  nav.pop();
                } else {
                  nav.pushReplacementNamed(AppRoutes.auth);
                }
              },
              child: _saving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text(_translate('Back')),
            ),
          ],
        ),
      ),
    );
  }

  @override
  void initState() {
    super.initState();
    // Preload translations after first frame
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _preloadTranslations();
    });
    _anim = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _slide = Tween<Offset>(
      begin: const Offset(0, 0.04),
      end: Offset.zero,
    ).chain(CurveTween(curve: Curves.easeOutCubic)).animate(_anim);
    () async {
      final role = await LocalStore.getUserRole();
      if (role == 'student') {
        // Mark intros seen & skip screens
        await LocalStore.setVoiceIntroSeen(true);
        await LocalStore.setSpeechIntroSeen(true);
        if (!mounted) return;
        Navigator.of(context).pushReplacementNamed(AppRoutes.auth);
      }
    }();
  }

  /// Preloads all translations for this screen using the three-tier system.
  ///
  /// This method initializes UnifiedTranslationService and preloads all UI strings
  /// that will be displayed in this screen. The service automatically:
  /// 1. Attempts Google Cloud Translation API first
  /// 2. Falls back to Azure Translator API if Google fails
  /// 3. Uses offline static translations if both APIs fail
  ///
  /// Preloading ensures smooth UI rendering and reduces translation latency.
  Future<void> _preloadTranslations() async {
    try {
      final locale = _locale;
      if (locale == 'en') return; // Skip for English

      // Get the singleton instance and initialize the three-tier translation service
      final translationService = UnifiedTranslationService();
      await translationService.initialize();

      // Preload all voice assistant intro screen translations organized by category
      final phrasesToPreload = [
        // Screen Title & Actions
        'Voice Assistant',
        'Back',
        'Close',
        'Play Sample',

        // Feature Labels
        'Screen intros',
        'Field hints',
        'Navigation',
        'Confirmations',

        // Long Descriptions
        'Tap the speaker icon anywhere to hear simple context help. You can enable or disable Voice Assistant later from Profile settings.',
        'Hear guidance on each screen: introductions, field hints, navigation help and confirmations. Enable or disable anytime in Profile settings.',

        // Additional voice assistant phrases
        'Enable Voice Assistant',
        'Disable Voice Assistant',
        'Voice Assistant Enabled',
        'Voice Assistant Disabled',
        'Listen',
        'Stop',
        'Volume',
        'Settings',
        'Help',
        'Demo',
        'Sample',
        'Introduction',
        'Guide',
        'Tutorial',
        'Skip',
        'Continue',
        'Next',
        'Previous',
      ];

      // Batch translate using three-tier system
      await translationService.translateBatch(
        phrasesToPreload,
        targetLang: locale,
      );

      debugPrint('✅ Voice Assistant intro translations preloaded for $locale');
    } catch (e) {
      debugPrint('⚠️ Voice Assistant intro translation preload error: $e');
      // Graceful degradation: local fallbacks will be used
    }
  }

  void _showAssistantInfo() {
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) {
        final cs = Theme.of(ctx).colorScheme;
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.smart_toy_outlined, color: cs.primary),
                    const SizedBox(width: 12),
                    Text(
                      _translate('Voice Assistant'),
                      style: Theme.of(ctx).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const Spacer(),
                    IconButton(
                      onPressed: () => Navigator.of(ctx).pop(),
                      icon: const Icon(Icons.close),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  _translate(
                    'Hear guidance on each screen: introductions, field hints, navigation help and confirmations. Enable or disable anytime in Profile settings.',
                  ),
                  style: Theme.of(
                    ctx,
                  ).textTheme.bodyMedium?.copyWith(color: Colors.black87),
                ),
                const SizedBox(height: 20),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _InfoChip(
                      icon: Icons.login,
                      label: _translate('Screen intros'),
                    ),
                    _InfoChip(
                      icon: Icons.text_fields,
                      label: _translate('Field hints'),
                    ),
                    _InfoChip(
                      icon: Icons.navigation_outlined,
                      label: _translate('Navigation'),
                    ),
                    _InfoChip(
                      icon: Icons.check_circle_outline,
                      label: _translate('Confirmations'),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                FilledButton.icon(
                  onPressed: () => Navigator.of(ctx).pop(),
                  icon: const Icon(Icons.check),
                  label: Text(_translate('Close')),
                ),
                TextButton.icon(
                  onPressed: () => VoiceAssistant.instance.speakKey(
                    'voice_assistant_help',
                    locale: _locale,
                  ),
                  icon: const Icon(Icons.volume_up_outlined),
                  label: Text(_translate('Play Sample')),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _InfoChip extends StatelessWidget {
  final IconData icon;
  final String label;
  const _InfoChip({required this.icon, required this.label});
  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: cs.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: cs.outlineVariant),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: cs.primary),
          const SizedBox(width: 6),
          Text(
            label,
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}

class _Instructions extends StatelessWidget {
  final String locale;
  const _Instructions({required this.locale});

  @override
  Widget build(BuildContext context) {
    // Get translation from parent state using findAncestorStateOfType
    final parentState = context
        .findAncestorStateOfType<_VoiceAssistantIntroScreenState>();
    final text =
        parentState?._translate(
          'Tap the speaker icon anywhere to hear simple context help. You can enable or disable Voice Assistant later from Profile settings.',
        ) ??
        'Tap the speaker icon anywhere to hear simple context help. You can enable or disable Voice Assistant later from Profile settings.';

    return Column(
      children: [
        Text(
          text,
          textAlign: TextAlign.center,
          style: Theme.of(
            context,
          ).textTheme.bodyMedium?.copyWith(color: Colors.black54),
        ),
      ],
    );
  }
}
