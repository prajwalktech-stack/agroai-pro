import 'dart:async';
import 'package:google_generative_ai/google_generative_ai.dart';
import 'dart:developer' as developer;

/// Enhanced Gemini wrapper with optimized configuration for agricultural AI.
/// Supports multiple models with automatic fallback priority.
class GeminiService {
  static final List<String> _modelPriority = [
    'gemini-3-pro-preview', // NEW: Gemini 3 (Nov 18, 2025)
    'gemini-3-flash-preview', // NEW: Gemini 3 Flash
    'gemini-2.0-flash-exp',
    'gemini-2.0-flash',
    'gemini-1.5-pro',
    'gemini-1.5-flash',
    'gemini-1.5-flash-latest',
    'gemini-pro',
  ];

  GeminiService(
    String apiKey, {
    String? model,
    double temperature = 0.7,
    int maxOutputTokens = 8192,
  }) : _apiKey = apiKey,
       _temperature = temperature,
       _maxOutputTokens = maxOutputTokens {
    _model = _createModel(model ?? _modelPriority.first);
    developer.log(
      '🤖 Initialized GeminiService with model: ${model ?? _modelPriority.first}',
    );
  }

  final String _apiKey;
  final double _temperature;
  final int _maxOutputTokens;
  late GenerativeModel _model;
  int _currentModelIndex = 0;

  GenerativeModel _createModel(String modelName) {
    return GenerativeModel(
      model: modelName,
      apiKey: _apiKey,
      generationConfig: GenerationConfig(
        temperature: _temperature,
        maxOutputTokens: _maxOutputTokens,
        topP: 0.95,
        topK: 40,
      ),
      safetySettings: [
        SafetySetting(HarmCategory.harassment, HarmBlockThreshold.none),
        SafetySetting(HarmCategory.hateSpeech, HarmBlockThreshold.none),
        SafetySetting(HarmCategory.sexuallyExplicit, HarmBlockThreshold.none),
        SafetySetting(HarmCategory.dangerousContent, HarmBlockThreshold.none),
      ],
    );
  }

  /// Switch to next available model in priority list
  bool _switchToNextModel() {
    if (_currentModelIndex < _modelPriority.length - 1) {
      _currentModelIndex++;
      final nextModel = _modelPriority[_currentModelIndex];
      developer.log('⚠️ Switching to fallback model: $nextModel');
      _model = _createModel(nextModel);
      return true;
    }
    return false;
  }

  /// Send a text prompt and get a response with automatic model fallback.
  /// Uses optimized settings for agricultural JSON generation.
  Future<String> textReply(String prompt, {bool enableFallback = true}) async {
    Exception? lastError;

    // Try current model
    try {
      developer.log(
        '📤 Sending request to ${_modelPriority[_currentModelIndex]}...',
      );
      final resp = await _model.generateContent([Content.text(prompt)]);
      final text = resp.text?.trim() ?? '';

      if (text.isNotEmpty) {
        developer.log(
          '✅ Response received from ${_modelPriority[_currentModelIndex]} (${text.length} chars)',
        );
        return text;
      }
    } catch (e) {
      developer.log('❌ Error with ${_modelPriority[_currentModelIndex]}: $e');
      lastError = e as Exception;

      // Try fallback models if enabled
      if (enableFallback) {
        while (_switchToNextModel()) {
          try {
            developer.log(
              '🔄 Retrying with ${_modelPriority[_currentModelIndex]}...',
            );
            final resp = await _model.generateContent([Content.text(prompt)]);
            final text = resp.text?.trim() ?? '';

            if (text.isNotEmpty) {
              developer.log(
                '✅ Success with fallback model: ${_modelPriority[_currentModelIndex]}',
              );
              return text;
            }
          } catch (fallbackError) {
            developer.log(
              '❌ Fallback model ${_modelPriority[_currentModelIndex]} failed: $fallbackError',
            );
            lastError = fallbackError as Exception;
            continue;
          }
        }
      }
    }

    throw lastError ?? Exception('All models failed to generate response');
  }

  /// Get structured JSON response with retry logic and model fallback.
  Future<String> getJsonResponse(String prompt, {int maxRetries = 2}) async {
    int retries = 0;
    Exception? lastError;

    while (retries <= maxRetries) {
      try {
        final response = await textReply(prompt, enableFallback: retries > 0);
        if (response.isNotEmpty) {
          return response;
        }
      } catch (e) {
        lastError = e as Exception;
        retries++;
        if (retries <= maxRetries) {
          developer.log(
            '⏳ Retry $retries/$maxRetries after ${retries * 2}s delay...',
          );
          await Future.delayed(Duration(seconds: retries * 2));
        }
      }
    }

    throw lastError ??
        Exception('Failed to get response after $maxRetries retries');
  }

  /// Get current active model name
  String get currentModel => _modelPriority[_currentModelIndex];

  /// Reset to primary model
  void resetToPrimaryModel() {
    if (_currentModelIndex != 0) {
      _currentModelIndex = 0;
      _model = _createModel(_modelPriority.first);
      developer.log('🔄 Reset to primary model: ${_modelPriority.first}');
    }
  }
}
