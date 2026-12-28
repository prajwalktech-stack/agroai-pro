import 'package:flutter/foundation.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:flutter_tts/flutter_tts.dart';

/// Voice Service for Home Gardening Chatbot
/// Handles Speech-to-Text and Text-to-Speech
class GardeningVoiceService {
  late stt.SpeechToText _speech;
  late FlutterTts _tts;
  bool _initialized = false;

  /// Initialize voice services
  Future<bool> initialize() async {
    try {
      _speech = stt.SpeechToText();
      _tts = FlutterTts();

      final available = await _speech.initialize(
        onError: (error) => debugPrint('Speech error: $error'),
        onStatus: (status) => debugPrint('Speech status: $status'),
      );

      if (available) {
        await _tts.setLanguage('en-US');
        await _tts.setSpeechRate(0.5);
        await _tts.setVolume(1.0);
        await _tts.setPitch(1.0);

        _initialized = true;
        debugPrint('✅ Voice service initialized');
        return true;
      }

      debugPrint('❌ Speech recognition not available');
      return false;
    } catch (e) {
      debugPrint('❌ Error initializing voice service: $e');
      return false;
    }
  }

  /// Start listening to user voice
  Future<void> startListening({
    required Function(String) onResult,
    String locale = 'en-US',
  }) async {
    if (!_initialized || !_speech.isAvailable) {
      debugPrint('⚠️ Voice service not initialized or available');
      return;
    }

    try {
      await _speech.listen(
        onResult: (result) {
          if (result.finalResult) {
            onResult(result.recognizedWords);
          }
        },
        listenFor: const Duration(seconds: 30),
        pauseFor: const Duration(seconds: 3),
        localeId: locale,
        // ignore: deprecated_member_use
        cancelOnError: true,
        // ignore: deprecated_member_use
        partialResults: false,
      );
      debugPrint('🎤 Started listening');
    } catch (e) {
      debugPrint('❌ Error starting listening: $e');
      rethrow;
    }
  }

  /// Stop listening
  Future<void> stopListening() async {
    try {
      await _speech.stop();
      debugPrint('🛑 Stopped listening');
    } catch (e) {
      debugPrint('❌ Error stopping listening: $e');
    }
  }

  /// Check if currently listening
  bool get isListening => _speech.isListening;

  /// Speak text with optional completion callback
  Future<void> speak(String text, {VoidCallback? onComplete}) async {
    if (!_initialized) {
      debugPrint('⚠️ TTS not initialized');
      return;
    }

    try {
      await _tts.stop(); // Stop any ongoing speech

      if (onComplete != null) {
        _tts.setCompletionHandler(onComplete);
      }

      await _tts.speak(text);
      debugPrint(
        '🔊 Speaking: ${text.substring(0, text.length > 50 ? 50 : text.length)}...',
      );
    } catch (e) {
      debugPrint('❌ Error speaking: $e');
      rethrow;
    }
  }

  /// Stop speaking
  Future<void> stopSpeaking() async {
    try {
      await _tts.stop();
      debugPrint('🛑 Stopped speaking');
    } catch (e) {
      debugPrint('❌ Error stopping speaking: $e');
    }
  }

  /// Check if currently speaking
  Future<bool> isSpeaking() async {
    try {
      final status = await _tts.getLanguages;
      return status != null;
    } catch (e) {
      return false;
    }
  }

  /// Dispose resources
  void dispose() {
    _speech.stop();
    _tts.stop();
    debugPrint('🗑️ Voice service disposed');
  }
}
