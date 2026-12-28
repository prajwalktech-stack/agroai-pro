import 'package:flutter_tts/flutter_tts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:io' show Platform;
import 'dart:developer' as developer;

/// Google Cloud Text-to-Speech Service
/// Integrates with voice model selection and provides AI voice responses
class GoogleTTSService {
  static final GoogleTTSService _instance = GoogleTTSService._internal();
  factory GoogleTTSService() => _instance;
  GoogleTTSService._internal();

  final FlutterTts _flutterTts = FlutterTts();
  bool _isInitialized = false;
  String _currentVoiceModel =
      'female5'; // Default: Sophia - Premium natural voice ⭐
  String _currentLanguage = 'en';

  // Voice model configurations using device voices (more reliable)
  // Extended to 12 voices (6 female + 6 male) for natural human-like speech
  final Map<String, Map<String, dynamic>> _voiceConfigs = {
    // === FEMALE VOICES (Natural & Human-like) ===
    'female1': {
      'name': 'Sarah',
      'language': 'en-US',
      'pitch': 1.3, // Higher pitch for female
      'rate': 0.5,
      'volume': 1.0,
      'description': 'Warm and friendly voice',
      'gender': 'female',
      'voicePreference': 'en-us-x-tpc-network', // Google TTS female variant
    },
    'female2': {
      'name': 'Emily',
      'language': 'en-US',
      'pitch': 1.4, // Even higher pitch
      'rate': 0.52,
      'volume': 1.0,
      'description': 'Clear and professional voice',
      'gender': 'female',
      'voicePreference': 'en-us-x-tpf-network', // Google TTS female variant
    },
    'female3': {
      'name': 'Rachel',
      'language': 'en-US',
      'pitch': 1.25, // Slightly lower for mature sound
      'rate': 0.48,
      'volume': 1.0,
      'description': 'Calm and soothing voice',
      'gender': 'female',
      'voicePreference': 'en-us-x-sfg-local', // Female voice variant 3
    },
    'female4': {
      'name': 'Lisa',
      'language': 'en-US',
      'pitch': 1.35, // Balanced pitch
      'rate': 0.54,
      'volume': 1.0,
      'description': 'Bright and enthusiastic voice',
      'gender': 'female',
      'voicePreference': 'en-us-x-iol-local', // Female voice variant 4
    },
    'female5': {
      'name': 'Sophia',
      'language': 'en-US',
      'pitch': 1.28, // Natural feminine pitch
      'rate': 0.51,
      'volume': 1.0,
      'description': 'Elegant and natural voice',
      'gender': 'female',
      'voicePreference': 'en-us-x-sfb-local', // Natural female voice
    },
    'female6': {
      'name': 'Olivia',
      'language': 'en-US',
      'pitch': 1.32, // Sweet feminine tone
      'rate': 0.49,
      'volume': 1.0,
      'description': 'Sweet and caring voice',
      'gender': 'female',
      'voicePreference': 'en-us-x-ioa-local', // Human-like female
    },

    // === MALE VOICES (Deep & Human-like) ===
    'male1': {
      'name': 'David',
      'language': 'en-US',
      'pitch': 0.45, // VERY LOW pitch for deep masculine bass voice
      'rate': 0.46,
      'volume': 1.0,
      'description': 'Deep bass and authoritative voice',
      'gender': 'male',
      'voicePreference': 'en-us-x-iom-local', // Deep male voice
    },
    'male2': {
      'name': 'James',
      'language': 'en-US',
      'pitch': 0.50, // Very low pitch for strong masculine voice
      'rate': 0.48,
      'volume': 1.0,
      'description': 'Strong and confident baritone',
      'gender': 'male',
      'voicePreference': 'en-us-x-iog-local', // Strong male voice
    },
    'male3': {
      'name': 'Michael',
      'language': 'en-US',
      'pitch': 0.55, // Low pitch for professional male voice
      'rate': 0.50,
      'volume': 1.0,
      'description': 'Professional and articulate voice',
      'gender': 'male',
      'voicePreference': 'en-us-x-tpm-local', // Professional male
    },
    'male4': {
      'name': 'Robert',
      'language': 'en-US',
      'pitch': 0.48, // Very low for commanding presence
      'rate': 0.45,
      'volume': 1.0,
      'description': 'Commanding and powerful voice',
      'gender': 'male',
      'voicePreference': 'en-us-x-tpd-local', // Powerful male voice
    },
    'male5': {
      'name': 'Alexander',
      'language': 'en-US',
      'pitch': 0.52, // Natural deep male pitch
      'rate': 0.49,
      'volume': 1.0,
      'description': 'Natural and mature male voice',
      'gender': 'male',
      'voicePreference': 'en-us-x-iol-network', // Natural human-like male
    },
    'male6': {
      'name': 'Benjamin',
      'language': 'en-US',
      'pitch': 0.47, // Very deep for rich baritone
      'rate': 0.47,
      'volume': 1.0,
      'description': 'Rich baritone with warm tone',
      'gender': 'male',
      'voicePreference': 'en-us-x-tpc-local', // Rich male voice
    },
  };

  /// Initialize TTS service
  Future<void> initialize({String? language}) async {
    if (_isInitialized) return;

    try {
      // Load saved preferences
      await _loadPreferences();

      if (language != null) {
        _currentLanguage = language;
      }

      // Configure TTS
      await _configureTTS();

      _isInitialized = true;
      developer.log('GoogleTTSService initialized successfully');
    } catch (e) {
      developer.log('Error initializing GoogleTTSService: $e');
    }
  }

  /// Load saved voice preferences
  Future<void> _loadPreferences() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _currentVoiceModel =
          prefs.getString('selected_voice_model') ??
          'female5'; // Default to Sophia (Premium ⭐)
      _currentLanguage = prefs.getString('app_language') ?? 'en';
    } catch (e) {
      developer.log('Error loading TTS preferences: $e');
    }
  }

  /// Configure TTS with current voice model
  Future<void> _configureTTS() async {
    try {
      final voiceConfig = _voiceConfigs[_currentVoiceModel]!;

      // Set language based on current app language
      final language = _getLanguageCode();
      await _flutterTts.setLanguage(language);

      // Set voice parameters
      await _flutterTts.setPitch(voiceConfig['pitch']);
      await _flutterTts.setSpeechRate(voiceConfig['rate']);
      await _flutterTts.setVolume(voiceConfig['volume']);

      // Platform-specific configuration
      if (Platform.isAndroid) {
        await _flutterTts.setSharedInstance(true);
        // Try to set a voice that matches gender
        await _selectBestVoiceForGender(voiceConfig['gender'], language);
      } else if (Platform.isIOS) {
        await _flutterTts.setSharedInstance(true);
        // Try to set a voice that matches gender
        await _selectBestVoiceForGender(voiceConfig['gender'], language);
      }

      developer.log(
        'TTS configured: ${voiceConfig['name']} (${voiceConfig['gender']}, $language)',
      );
    } catch (e) {
      developer.log('Error configuring TTS: $e');
    }
  }

  /// Select best available voice for gender
  Future<void> _selectBestVoiceForGender(
    String gender,
    String languageCode,
  ) async {
    try {
      final voices = await _flutterTts.getVoices;
      if (voices == null || voices.isEmpty) {
        developer.log('No voices available on device');
        return;
      }

      developer.log('Total voices available: ${voices.length}');

      // Try to find a voice matching the language and gender preference
      dynamic selectedVoice;

      // First, filter voices by language
      final languageVoices = voices.where((v) {
        final locale = v['locale']?.toString().toLowerCase() ?? '';
        final name = v['name']?.toString().toLowerCase() ?? '';
        developer.log('Available voice: $name ($locale)');
        return locale.contains('en'); // English voices
      }).toList();

      developer.log('English voices found: ${languageVoices.length}');

      if (languageVoices.isNotEmpty) {
        // Try to find gender-matching voice with better heuristics
        if (gender == 'female') {
          // Look for female voice indicators
          selectedVoice = languageVoices.firstWhere(
            (v) {
              final name = v['name']?.toString().toLowerCase() ?? '';
              return name.contains('female') ||
                  name.contains('woman') ||
                  name.contains('girl') ||
                  name.contains('zira') || // Microsoft Zira (female)
                  name.contains('hazel') ||
                  name.contains('susan') ||
                  name.contains('allison') ||
                  name.contains('samantha') ||
                  name.contains('victoria') ||
                  name.contains('tessa') ||
                  name.contains('karen') ||
                  name.contains('moira') ||
                  name.contains('raveena') ||
                  name.contains('eva') ||
                  name.contains('tpc') || // Google TTS female
                  name.contains('tpf') || // Google TTS female
                  name.contains('sfb') || // Samsung female
                  name.contains('#3') || // Common female voice index
                  name.contains('#4');
            },
            orElse: () {
              // Fallback: prefer higher voice numbers (often female)
              return languageVoices.lastWhere(
                (v) => true,
                orElse: () => languageVoices.first,
              );
            },
          );
          developer.log('Selected FEMALE voice: ${selectedVoice?['name']}');
        } else {
          // Look for male voice indicators - Enhanced for better male voice detection
          selectedVoice = languageVoices.firstWhere(
            (v) {
              final name = v['name']?.toString().toLowerCase() ?? '';
              return name.contains('male') ||
                  name.contains('man') ||
                  name.contains('boy') ||
                  name.contains('david') || // Microsoft David (male)
                  name.contains('mark') ||
                  name.contains('alex') ||
                  name.contains('tom') ||
                  name.contains('daniel') ||
                  name.contains('oliver') ||
                  name.contains('james') ||
                  name.contains('gordon') ||
                  name.contains('lee') ||
                  name.contains('george') ||
                  name.contains('peter') ||
                  name.contains('john') ||
                  name.contains('michael') ||
                  name.contains('william') ||
                  name.contains('robert') ||
                  name.contains('tpd') || // Google TTS male deep
                  name.contains('iom') || // Google TTS male
                  name.contains('iob') || // Google TTS male
                  name.contains('iog') || // Google TTS male variant
                  name.contains('tpm') || // Google TTS male variant
                  name.contains('sma') || // Samsung male
                  name.contains('smb') || // Samsung male variant
                  name.contains('en-us-language') || // Often male default
                  name.contains('#1') || // Common male voice index
                  name.contains('#2') ||
                  name.contains('language-0') || // First voice often male
                  name.contains('variant-0'); // First variant often male
            },
            orElse: () {
              // Fallback: prefer lower voice numbers (often male)
              // Try to find a voice that doesn't match female patterns
              return languageVoices.firstWhere((v) {
                final name = v['name']?.toString().toLowerCase() ?? '';
                // Exclude voices that are clearly female
                return !name.contains('female') &&
                    !name.contains('woman') &&
                    !name.contains('girl') &&
                    !name.contains('zira') &&
                    !name.contains('hazel') &&
                    !name.contains('susan') &&
                    !name.contains('samantha') &&
                    !name.contains('tpc') &&
                    !name.contains('tpf') &&
                    !name.contains('sfb');
              }, orElse: () => languageVoices.first);
            },
          );
          developer.log('Selected MALE voice: ${selectedVoice?['name']}');
        }
      } else {
        // Fallback to first available voice
        selectedVoice = voices.first;
        developer.log('Fallback voice selected: ${selectedVoice?['name']}');
      }

      if (selectedVoice != null) {
        await _flutterTts.setVoice({
          'name': selectedVoice['name'],
          'locale': selectedVoice['locale'],
        });
        developer.log(
          '✅ Voice SET: ${selectedVoice['name']} (${selectedVoice['locale']}) for $gender',
        );
      }
    } catch (e) {
      developer.log('❌ Error selecting voice: $e');
    }
  }

  /// Get language code for current app language
  String _getLanguageCode() {
    switch (_currentLanguage) {
      case 'hi':
        return 'hi-IN';
      case 'kn':
        return 'en-IN'; // Kannada content spoken in Indian English
      case 'te':
        return 'en-IN'; // Telugu content spoken in Indian English
      case 'ta':
        return 'ta-IN';
      default:
        return 'en-US';
    }
  }

  /// Change voice model
  Future<void> setVoiceModel(String voiceModelId) async {
    if (!_voiceConfigs.containsKey(voiceModelId)) {
      developer.log('Invalid voice model: $voiceModelId');
      return;
    }

    try {
      _currentVoiceModel = voiceModelId;

      // Save preference
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('selected_voice_model', voiceModelId);

      // Reconfigure TTS
      await _configureTTS();

      developer.log(
        'Voice model changed to: ${_voiceConfigs[voiceModelId]!['name']}',
      );
    } catch (e) {
      developer.log('Error changing voice model: $e');
    }
  }

  /// Change language
  Future<void> setLanguage(String languageCode) async {
    try {
      _currentLanguage = languageCode;

      // Save preference
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('app_language', languageCode);

      // Reconfigure TTS
      await _configureTTS();

      developer.log('TTS language changed to: $languageCode');
    } catch (e) {
      developer.log('Error changing TTS language: $e');
    }
  }

  /// Speak text with current voice model
  Future<void> speak(String text, {Function()? onComplete}) async {
    if (!_isInitialized) {
      await initialize();
    }

    if (text.isEmpty) return;

    try {
      // Stop any ongoing speech
      await stop();

      // Set completion handler if provided
      if (onComplete != null) {
        _flutterTts.setCompletionHandler(() {
          developer.log('✅ TTS completed - triggering callback');
          onComplete();
        });
      }

      // Speak the text
      await _flutterTts.speak(text);
      developer.log(
        'Speaking: ${text.substring(0, text.length > 50 ? 50 : text.length)}...',
      );
    } catch (e) {
      developer.log('Error speaking text: $e');
    }
  }

  /// Stop speaking
  Future<void> stop() async {
    try {
      await _flutterTts.stop();
    } catch (e) {
      developer.log('Error stopping TTS: $e');
    }
  }

  /// Pause speaking
  Future<void> pause() async {
    try {
      await _flutterTts.pause();
    } catch (e) {
      developer.log('Error pausing TTS: $e');
    }
  }

  /// Get current voice model info
  Map<String, dynamic> getCurrentVoiceInfo() {
    return _voiceConfigs[_currentVoiceModel] ??
        _voiceConfigs['female5']!; // Fallback to Sophia (Premium)
  }

  /// Get all available voices
  List<Map<String, dynamic>> getAllVoices() {
    return _voiceConfigs.entries.map((e) {
      return {'id': e.key, ...e.value};
    }).toList();
  }

  /// Check if TTS is available
  Future<bool> isAvailable() async {
    try {
      final languages = await _flutterTts.getLanguages;
      return languages != null && languages.isNotEmpty;
    } catch (e) {
      developer.log('Error checking TTS availability: $e');
      return false;
    }
  }

  /// Get available voices from device
  Future<List<dynamic>> getDeviceVoices() async {
    try {
      return await _flutterTts.getVoices ?? [];
    } catch (e) {
      developer.log('Error getting device voices: $e');
      return [];
    }
  }

  /// Set speech rate (0.0 to 1.0)
  Future<void> setSpeechRate(double rate) async {
    try {
      await _flutterTts.setSpeechRate(rate);
    } catch (e) {
      developer.log('Error setting speech rate: $e');
    }
  }

  /// Set pitch (0.5 to 2.0)
  Future<void> setPitch(double pitch) async {
    try {
      await _flutterTts.setPitch(pitch);
    } catch (e) {
      developer.log('Error setting pitch: $e');
    }
  }

  /// Set volume (0.0 to 1.0)
  Future<void> setVolume(double volume) async {
    try {
      await _flutterTts.setVolume(volume);
    } catch (e) {
      developer.log('Error setting volume: $e');
    }
  }

  /// Dispose TTS
  void dispose() {
    _flutterTts.stop();
  }
}
