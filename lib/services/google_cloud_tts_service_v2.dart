import 'dart:convert';
import 'dart:typed_data';
import 'package:http/http.dart' as http;
import 'package:audioplayers/audioplayers.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:developer' as developer;
import '/config/api_keys.dart';

/// Premium Google Cloud Text-to-Speech Service (Neural2)
///
/// FREE TIER: 4 Million characters/month forever!
/// Perfect for AgroAI - studio-quality voices at zero cost for small-medium scale
///
/// Setup Required:
/// 1. Enable Cloud Text-to-Speech API in Google Cloud Console
/// 2. Create API key (restrict to Cloud TTS API only for security)
/// 3. Add to .env: GOOGLE_CLOUD_TTS_API_KEY=your_key_here
///
/// Pricing (after free tier):
/// - Neural2: $16 per 1M characters (~1,600 conversations free/month)
/// - Average farming conversation: 2,500 characters
class GoogleCloudTTSService {
  static final GoogleCloudTTSService _instance =
      GoogleCloudTTSService._internal();
  factory GoogleCloudTTSService() => _instance;
  GoogleCloudTTSService._internal();

  final AudioPlayer _audioPlayer = AudioPlayer();
  String _apiKey = '';
  String _currentVoiceModel = 'female5'; // Default: Sophia (Premium ⭐)
  bool _isInitialized = false;
  bool _isSpeaking = false;

  // Callback when speech completes
  Function()? _onSpeechComplete;

  static const String _apiEndpoint =
      'https://texttospeech.googleapis.com/v1/text:synthesize';

  /// Premium Neural2 Voice Configurations
  /// These are the TOP 4 voices - studio-quality, natural human speech
  final Map<String, Map<String, dynamic>> _voiceConfigs = {
    // === FEMALE VOICES (Premium Selection) ===
    'female5': {
      'id': 'female5',
      'name': 'Sophia',
      'type': 'Female',
      'description': 'Elegant and natural voice ⭐ (Recommended)',
      'languageCode': 'en-US',
      'voiceName': 'en-US-Neural2-F', // BEST female - warm, clear, natural
      'ssmlGender': 'FEMALE',
      'pitch': 0.0, // Perfect neutral pitch
      'speakingRate': 0.95, // Slightly slower for clarity
      'volumeGainDb': 0.0,
      'effectsProfileId': 'small-bluetooth-speaker-class-device',
    },
    'female1': {
      'id': 'female1',
      'name': 'Sarah',
      'type': 'Female',
      'description': 'Warm and friendly voice',
      'languageCode': 'en-US',
      'voiceName': 'en-US-Neural2-C', // Friendly, approachable
      'ssmlGender': 'FEMALE',
      'pitch': 1.0, // Slightly higher for warmth
      'speakingRate': 1.0,
      'volumeGainDb': 0.0,
      'effectsProfileId': 'small-bluetooth-speaker-class-device',
    },

    // === MALE VOICES (Premium Selection) ===
    'male5': {
      'id': 'male5',
      'name': 'Alexander',
      'type': 'Male',
      'description': 'Natural and mature male ⭐ (Recommended)',
      'languageCode': 'en-US',
      'voiceName': 'en-US-Neural2-J', // BEST male - natural, mature, trusted
      'ssmlGender': 'MALE',
      'pitch': 0.0, // Perfect neutral pitch
      'speakingRate': 0.95, // Slightly slower for authority
      'volumeGainDb': 0.0,
      'effectsProfileId': 'small-bluetooth-speaker-class-device',
    },
    'male1': {
      'id': 'male1',
      'name': 'David',
      'type': 'Male',
      'description': 'Deep bass and authoritative 🎙️',
      'languageCode': 'en-US',
      'voiceName': 'en-US-Neural2-D', // Deep, commanding, professional
      'ssmlGender': 'MALE',
      'pitch': -2.0, // Lower for deeper voice
      'speakingRate': 0.92, // Slower for gravitas
      'volumeGainDb': 1.0, // Slightly louder
      'effectsProfileId': 'small-bluetooth-speaker-class-device',
    },
  };

  /// Initialize the service
  Future<bool> initialize() async {
    if (_isInitialized) return true;

    try {
      // Load API key from centralized config
      _apiKey = ApiKeys.googleTTS;

      if (_apiKey.isEmpty) {
        developer.log('⚠️ GOOGLE_TTS_API_KEY not configured via --dart-define');
        return false;
      }

      // Load saved voice preference
      await _loadPreferences();

      // Setup audio player completion listener
      _audioPlayer.onPlayerComplete.listen((_) {
        _isSpeaking = false;
        if (_onSpeechComplete != null) {
          _onSpeechComplete!();
          _onSpeechComplete = null; // Clear after calling
        }
      });

      _isInitialized = true;
      developer.log('✅ Google Cloud TTS (Neural2) initialized successfully');
      developer.log(
        '🎙️ Current voice: ${_voiceConfigs[_currentVoiceModel]!['name']}',
      );
      developer.log('🆓 FREE: 4M characters/month (~1,600 conversations)');

      return true;
    } catch (e) {
      developer.log('❌ Error initializing Google Cloud TTS: $e');
      return false;
    }
  }

  /// Load saved voice preferences
  Future<void> _loadPreferences() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _currentVoiceModel =
          prefs.getString('selected_voice_model') ??
          'female5'; // Default to Sophia
      developer.log(
        'Voice preference loaded: ${_voiceConfigs[_currentVoiceModel]!['name']}',
      );
    } catch (e) {
      developer.log('Error loading voice preferences: $e');
      _currentVoiceModel = 'female5'; // Fallback to Sophia
    }
  }

  /// Synthesize speech using Google Cloud Neural2 voices
  ///
  /// Parameters:
  /// - text: The text to speak (will be cleaned of emojis)
  /// - onComplete: Optional callback when speech finishes
  Future<bool> speak(String text, {Function()? onComplete}) async {
    if (!_isInitialized) {
      final initialized = await initialize();
      if (!initialized) {
        developer.log('⚠️ TTS not initialized, cannot speak');
        return false;
      }
    }

    if (text.trim().isEmpty) {
      developer.log('⚠️ Empty text provided');
      return false;
    }

    try {
      // Stop any ongoing speech
      await stop();

      // Store completion callback
      _onSpeechComplete = onComplete;

      // Clean text (remove emojis for better TTS)
      final cleanText = _cleanTextForSpeech(text);

      developer.log('🎤 Speaking: ${cleanText.length} characters');
      developer.log('   Voice: ${_voiceConfigs[_currentVoiceModel]!['name']}');

      // Get current voice configuration
      final voice = _voiceConfigs[_currentVoiceModel]!;

      // Build Google Cloud TTS request
      final requestBody = {
        'input': {'text': cleanText},
        'voice': {
          'languageCode': voice['languageCode'],
          'name': voice['voiceName'],
          'ssmlGender': voice['ssmlGender'],
        },
        'audioConfig': {
          'audioEncoding': 'MP3',
          'pitch': voice['pitch'],
          'speakingRate': voice['speakingRate'],
          'volumeGainDb': voice['volumeGainDb'],
          'effectsProfileId': [voice['effectsProfileId']],
        },
      };

      // Call Google Cloud TTS API
      final response = await http
          .post(
            Uri.parse('$_apiEndpoint?key=$_apiKey'),
            headers: {'Content-Type': 'application/json'},
            body: json.encode(requestBody),
          )
          .timeout(
            const Duration(seconds: 10),
            onTimeout: () {
              throw Exception('API request timeout');
            },
          );

      if (response.statusCode == 200) {
        final responseData = json.decode(response.body);
        final audioContent = responseData['audioContent'] as String;

        // Decode base64 audio to bytes
        final Uint8List audioBytes = base64.decode(audioContent);

        // Play audio
        _isSpeaking = true;
        await _audioPlayer.play(BytesSource(audioBytes), volume: 1.0);

        developer.log('✅ Speech started successfully');
        return true;
      } else if (response.statusCode == 400) {
        developer.log('❌ TTS API Error 400: Invalid request');
        developer.log('   Response: ${response.body}');
        return false;
      } else if (response.statusCode == 401) {
        developer.log('❌ TTS API Error 401: Invalid API key');
        developer.log('   Check your GOOGLE_CLOUD_TTS_API_KEY in .env');
        return false;
      } else if (response.statusCode == 403) {
        developer.log('❌ TTS API Error 403: API not enabled or quota exceeded');
        developer.log(
          '   Enable Cloud Text-to-Speech API in Google Cloud Console',
        );
        return false;
      } else {
        developer.log('❌ TTS API Error ${response.statusCode}');
        developer.log('   Response: ${response.body}');
        return false;
      }
    } catch (e) {
      developer.log('❌ Error in Google Cloud TTS speak: $e');
      _isSpeaking = false;
      return false;
    }
  }

  /// Clean text for speech (remove emojis, special characters)
  String _cleanTextForSpeech(String text) {
    // Remove emojis
    String cleaned = text.replaceAll(
      RegExp(
        r'[\u{1F300}-\u{1F9FF}]|[\u{2600}-\u{26FF}]|[\u{2700}-\u{27BF}]',
        unicode: true,
      ),
      '',
    );

    // Remove markdown markers
    cleaned = cleaned.replaceAll(RegExp(r'\*\*'), '');
    cleaned = cleaned.replaceAll(RegExp(r'__'), '');
    cleaned = cleaned.replaceAll(RegExp(r'[*_]'), '');

    // Remove extra spaces
    cleaned = cleaned.replaceAll(RegExp(r'\s+'), ' ');

    return cleaned.trim();
  }

  /// Stop speaking
  Future<void> stop() async {
    try {
      await _audioPlayer.stop();
      _isSpeaking = false;
      _onSpeechComplete = null; // Clear callback
      developer.log('🛑 Speech stopped');
    } catch (e) {
      developer.log('Error stopping speech: $e');
    }
  }

  /// Pause speaking
  Future<void> pause() async {
    try {
      await _audioPlayer.pause();
      developer.log('⏸️ Speech paused');
    } catch (e) {
      developer.log('Error pausing speech: $e');
    }
  }

  /// Resume speaking
  Future<void> resume() async {
    try {
      await _audioPlayer.resume();
      developer.log('▶️ Speech resumed');
    } catch (e) {
      developer.log('Error resuming speech: $e');
    }
  }

  /// Set voice model
  Future<void> setVoiceModel(String voiceModelId) async {
    if (!_voiceConfigs.containsKey(voiceModelId)) {
      developer.log('⚠️ Unknown voice model: $voiceModelId');
      return;
    }

    try {
      _currentVoiceModel = voiceModelId;

      // Save preference
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('selected_voice_model', voiceModelId);

      final voice = _voiceConfigs[voiceModelId]!;
      developer.log(
        '✅ Voice changed to: ${voice['name']} (${voice['voiceName']})',
      );
    } catch (e) {
      developer.log('Error changing voice model: $e');
    }
  }

  /// Get current voice info
  Map<String, dynamic> getCurrentVoiceInfo() {
    return _voiceConfigs[_currentVoiceModel] ?? _voiceConfigs['female5']!;
  }

  /// Get all available voices
  List<Map<String, dynamic>> getAllVoices() {
    return _voiceConfigs.values.toList();
  }

  /// Check if currently speaking
  bool get isSpeaking => _isSpeaking;

  /// Check if service is initialized
  bool get isInitialized => _isInitialized;

  /// Check if API is properly configured
  bool isConfigured() {
    return _apiKey.isNotEmpty && _isInitialized;
  }

  /// Get available device voices (for debugging)
  Future<List<Map<String, dynamic>>> getDeviceVoices() async {
    // This service uses Google Cloud, so no device voices
    developer.log('ℹ️ Using Google Cloud TTS - no device voices needed');
    return [];
  }

  /// Dispose resources
  void dispose() {
    _audioPlayer.dispose();
    developer.log('♻️ Google Cloud TTS Service disposed');
  }
}
