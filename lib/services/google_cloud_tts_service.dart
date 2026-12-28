import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:audioplayers/audioplayers.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:developer' as developer;
import '/config/api_keys.dart';

/// Premium Google Cloud Text-to-Speech Service
/// Uses Neural2 voices for studio-quality AI speech
/// FREE TIER: 4 Million characters/month
class GoogleCloudTTSService {
  static final GoogleCloudTTSService _instance =
      GoogleCloudTTSService._internal();
  factory GoogleCloudTTSService() => _instance;
  GoogleCloudTTSService._internal();

  final AudioPlayer _audioPlayer = AudioPlayer();
  String _apiKey = '';
  String _currentVoiceModel = 'female5'; // Default: Sophia (Premium)
  bool _isInitialized = false;
  bool _isSpeaking = false;

  // Public getter to check if service is initialized
  bool get isInitialized => _isInitialized;
  bool get isSpeaking => _isSpeaking;

  // Premium Neural2 Voice Configurations (4 Best Voices)
  // These are studio-quality voices that sound completely natural
  final Map<String, Map<String, dynamic>> _googleVoices = {
    // === FEMALE VOICES (Premium Selection) ===
    'female5': {
      'name': 'Sophia',
      'description': 'Elegant and natural voice ⭐ (Recommended)',
      'languageCode': 'en-US',
      'voiceName': 'en-US-Neural2-F', // BEST female voice - warm, natural
      'ssmlGender': 'FEMALE',
      'pitch': 0.0, // Perfect natural pitch
      'speakingRate': 0.95, // Slightly slower for clarity
      'volumeGainDb': 0.0,
      'audioEncoding': 'MP3',
    },
    'female1': {
      'name': 'Sarah',
      'description': 'Warm and friendly voice',
      'languageCode': 'en-US',
      'voiceName': 'en-US-Neural2-C', // Clear, friendly female
      'ssmlGender': 'FEMALE',
      'pitch': 1.0, // Slightly higher for friendliness
      'speakingRate': 1.0,
      'volumeGainDb': 0.0,
      'audioEncoding': 'MP3',
    },

    // === MALE VOICES (Premium Selection) ===
    'male5': {
      'name': 'Alexander',
      'description': 'Natural and mature male ⭐ (Recommended)',
      'languageCode': 'en-US',
      'voiceName': 'en-US-Neural2-J', // BEST male voice - natural, mature
      'ssmlGender': 'MALE',
      'pitch': 0.0, // Perfect natural pitch
      'speakingRate': 0.95, // Slightly slower for authority
      'volumeGainDb': 0.0,
      'audioEncoding': 'MP3',
    },
    'male1': {
      'name': 'David',
      'description': 'Deep bass and authoritative 🎙️',
      'languageCode': 'en-US',
      'voiceName': 'en-US-Neural2-D', // Deep, commanding male
      'ssmlGender': 'MALE',
      'pitch': -2.0, // Lower pitch for depth
      'speakingRate': 0.92, // Slower for authority
      'volumeGainDb': 1.0, // Slightly louder
      'audioEncoding': 'MP3',
    },
  };

  /// Initialize the service
  Future<void> initialize() async {
    try {
      // Load API key from centralized config
      _apiKey = ApiKeys.googleTTS;

      if (_apiKey.isEmpty || _apiKey == 'your_google_tts_api_key_here') {
        developer.log('⚠️ Google Cloud TTS API key not configured');
        developer.log('Using fallback flutter_tts for voice output');
        _isInitialized = false;
        return;
      }

      // Load saved preferences
      await _loadPreferences();

      _isInitialized = true;
      developer.log('✅ Google Cloud TTS Service initialized');
    } catch (e) {
      developer.log('❌ Error initializing Google Cloud TTS: $e');
      _isInitialized = false;
    }
  }

  /// Load saved preferences
  Future<void> _loadPreferences() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _currentVoiceModel = prefs.getString('selected_voice_model') ?? 'female1';
    } catch (e) {
      developer.log('Error loading preferences: $e');
    }
  }

  /// Synthesize speech using Google Cloud TTS API
  /// [onComplete] callback will be called when speech finishes
  Future<bool> speak(String text, {Function? onComplete}) async {
    if (_apiKey.isEmpty || _apiKey == 'your_google_tts_api_key_here') {
      developer.log('⚠️ Google Cloud TTS not configured, skipping');
      return false;
    }

    if (text.isEmpty) return false;

    try {
      // Stop any ongoing speech
      await _audioPlayer.stop();
      _isSpeaking = true;

      // Get current voice configuration
      final voiceConfig = _googleVoices[_currentVoiceModel]!;

      // Build request body
      final requestBody = {
        'input': {'text': text},
        'voice': {
          'languageCode': voiceConfig['languageCode'],
          'name': voiceConfig['voiceName'],
          'ssmlGender': voiceConfig['ssmlGender'],
        },
        'audioConfig': {
          'audioEncoding': 'MP3',
          'pitch': voiceConfig['pitch'],
          'speakingRate': voiceConfig['speakingRate'],
          'volumeGainDb': 0.0,
          'effectsProfileId': ['small-bluetooth-speaker-class-device'],
        },
      };

      // Call Google Cloud TTS API
      final response = await http.post(
        Uri.parse(
          'https://texttospeech.googleapis.com/v1/text:synthesize?key=$_apiKey',
        ),
        headers: {'Content-Type': 'application/json'},
        body: json.encode(requestBody),
      );

      if (response.statusCode == 200) {
        final responseData = json.decode(response.body);
        final audioContent = responseData['audioContent'];

        // Decode base64 audio
        final audioBytes = base64.decode(audioContent);

        // Set up completion listener if callback provided
        if (onComplete != null) {
          _audioPlayer.onPlayerComplete.listen((_) {
            _isSpeaking = false;
            onComplete();
          });
        }

        // Play audio using audioplayers
        await _audioPlayer.play(BytesSource(audioBytes), volume: 1.0);

        developer.log('🎤 Speaking with ${voiceConfig['name']}');
        return true;
      } else {
        developer.log(
          '❌ TTS API Error: ${response.statusCode} - ${response.body}',
        );
        _isSpeaking = false;
        return false;
      }
    } catch (e) {
      developer.log('❌ Error in Google Cloud TTS: $e');
      _isSpeaking = false;
      return false;
    }
  }

  /// Set voice model
  Future<void> setVoiceModel(String voiceModelId) async {
    if (!_googleVoices.containsKey(voiceModelId)) return;

    try {
      _currentVoiceModel = voiceModelId;

      // Save preference
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('selected_voice_model', voiceModelId);

      developer.log(
        'Voice model changed to: ${_googleVoices[voiceModelId]!['name']}',
      );
    } catch (e) {
      developer.log('Error changing voice model: $e');
    }
  }

  /// Set language
  Future<void> setLanguage(String languageCode) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('app_language', languageCode);
    } catch (e) {
      developer.log('Error saving language: $e');
    }
  }

  /// Stop speaking
  Future<void> stop() async {
    await _audioPlayer.stop();
    _isSpeaking = false;
  }

  /// Check if API is configured
  bool isConfigured() {
    return _apiKey.isNotEmpty && _apiKey != 'your_google_tts_api_key_here';
  }

  /// Get current voice info
  Map<String, dynamic> getCurrentVoiceInfo() {
    return _googleVoices[_currentVoiceModel] ?? _googleVoices['female1']!;
  }

  /// Dispose
  void dispose() {
    _audioPlayer.dispose();
  }
}
