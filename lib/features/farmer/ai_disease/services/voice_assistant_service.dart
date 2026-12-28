import 'package:flutter_tts/flutter_tts.dart';
import 'dart:developer' as developer;

/// Voice Assistant Service for explaining plant disease results
/// Provides text-to-speech functionality to help users understand their results
class VoiceAssistantService {
  final FlutterTts _flutterTts = FlutterTts();
  bool _isInitialized = false;
  bool _isSpeaking = false;

  /// Initialize TTS with optimal settings
  Future<void> initialize() async {
    if (_isInitialized) return;

    try {
      developer.log('🔊 Initializing Voice Assistant...');

      // Configure TTS settings
      await _flutterTts.setLanguage('en-US');
      await _flutterTts.setSpeechRate(0.5); // Slower for better understanding
      await _flutterTts.setVolume(1.0);
      await _flutterTts.setPitch(1.0);

      // iOS specific settings
      await _flutterTts.setSharedInstance(true);
      await _flutterTts.setIosAudioCategory(
        IosTextToSpeechAudioCategory.playback,
        [
          IosTextToSpeechAudioCategoryOptions.allowBluetooth,
          IosTextToSpeechAudioCategoryOptions.allowBluetoothA2DP,
          IosTextToSpeechAudioCategoryOptions.mixWithOthers,
        ],
        IosTextToSpeechAudioMode.voicePrompt,
      );

      // Set up handlers
      _flutterTts.setStartHandler(() {
        _isSpeaking = true;
        developer.log('🎙️ Voice Assistant started speaking');
      });

      _flutterTts.setCompletionHandler(() {
        _isSpeaking = false;
        developer.log('✅ Voice Assistant finished speaking');
      });

      _flutterTts.setErrorHandler((msg) {
        _isSpeaking = false;
        developer.log('❌ Voice Assistant error: $msg');
      });

      _isInitialized = true;
      developer.log('✅ Voice Assistant initialized');
    } catch (e) {
      developer.log('❌ Failed to initialize Voice Assistant: $e');
      _isInitialized = false;
    }
  }

  /// Explain healthy plant results
  Future<void> explainHealthyPlant({
    required String plantName,
    required double confidence,
  }) async {
    if (!_isInitialized) await initialize();

    final explanation =
        '''
Great news! Your $plantName plant is healthy. 
The detection confidence is ${confidence.toStringAsFixed(0)} percent.

This means your plant has no visible diseases. 
Continue with regular watering, proper fertilization, and pest prevention.

Here are some care tips:
First, apply balanced fertilizer every two to three weeks.
Second, water deeply but allow soil to dry between waterings.
Third, inspect regularly for early pest detection.
Fourth, prune dead leaves to maintain good air circulation.

Keep up the excellent work with your plant care routine!
''';

    await speak(explanation);
  }

  /// Explain diseased plant results
  Future<void> explainDiseasedPlant({
    required String plantName,
    required String diseaseName,
    required double confidence,
    String? treatment,
    String? prevention,
  }) async {
    if (!_isInitialized) await initialize();

    final cleanDisease = diseaseName
        .replaceAll('_', ' ')
        .replaceAll('  ', ' ')
        .trim();

    String explanation =
        '''
Attention! Your $plantName plant has been diagnosed with $cleanDisease. 
The detection confidence is ${confidence.toStringAsFixed(0)} percent.

Don't worry, early detection makes treatment easier.
''';

    if (treatment != null && treatment.isNotEmpty) {
      explanation +=
          '''

Treatment plan:
$treatment
''';
    } else {
      explanation += '''

Recommended treatment:
First, remove and destroy all infected leaves immediately.
Second, apply appropriate fungicide or pesticide as recommended.
Third, improve air circulation around the plant.
Fourth, avoid overhead watering to prevent moisture on leaves.
''';
    }

    if (prevention != null && prevention.isNotEmpty) {
      explanation +=
          '''

Prevention tips:
$prevention
''';
    } else {
      explanation += '''

Prevention tips:
First, maintain proper plant spacing.
Second, water early in the morning.
Third, apply preventive treatments regularly.
Fourth, practice crop rotation if possible.
''';
    }

    explanation += '''

You can find treatment products below with direct purchase links.
Act quickly for the best results!
''';

    await speak(explanation);
  }

  /// Explain product details
  Future<void> explainProduct({
    required String productName,
    required String brand,
    required double price,
    required double rating,
    required String dosage,
    required List<String> benefits,
  }) async {
    if (!_isInitialized) await initialize();

    String explanation =
        '''
Product details:
$productName by $brand.
Price: ${price.toStringAsFixed(0)} rupees.
Customer rating: ${rating.toStringAsFixed(1)} out of 5 stars.
Dosage: $dosage.
''';

    if (benefits.isNotEmpty) {
      explanation += '\nKey benefits:\n';
      for (int i = 0; i < benefits.length && i < 3; i++) {
        explanation += '${i + 1}. ${benefits[i]}\n';
      }
    }

    explanation +=
        '\nYou can purchase this product from Amazon, Flipkart, or AgroStar.';

    await speak(explanation);
  }

  /// Explain care recommendations
  Future<void> explainCareRecommendation({
    required String title,
    required String description,
    required List<String> tips,
  }) async {
    if (!_isInitialized) await initialize();

    String explanation =
        '''
$title:
$description

Here are the key tips:
''';

    for (int i = 0; i < tips.length && i < 5; i++) {
      explanation += '${i + 1}. ${tips[i]}\n';
    }

    await speak(explanation);
  }

  /// Generic speak function
  Future<void> speak(String text) async {
    if (!_isInitialized) await initialize();

    if (_isSpeaking) {
      await stop();
    }

    try {
      developer.log(
        '🎙️ Speaking: ${text.substring(0, text.length > 50 ? 50 : text.length)}...',
      );
      await _flutterTts.speak(text);
    } catch (e) {
      developer.log('❌ TTS speak error: $e');
    }
  }

  /// Stop current speech
  Future<void> stop() async {
    if (_isSpeaking) {
      try {
        await _flutterTts.stop();
        _isSpeaking = false;
        developer.log('🛑 Voice Assistant stopped');
      } catch (e) {
        developer.log('❌ TTS stop error: $e');
      }
    }
  }

  /// Pause current speech
  Future<void> pause() async {
    if (_isSpeaking) {
      try {
        await _flutterTts.pause();
        developer.log('⏸️ Voice Assistant paused');
      } catch (e) {
        developer.log('❌ TTS pause error: $e');
      }
    }
  }

  /// Check if currently speaking
  bool get isSpeaking => _isSpeaking;

  /// Check if initialized
  bool get isInitialized => _isInitialized;

  /// Dispose resources
  void dispose() {
    _flutterTts.stop();
    developer.log('🗑️ Voice Assistant disposed');
  }
}
