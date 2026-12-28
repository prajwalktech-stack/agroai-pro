import 'dart:developer' as developer;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'ensemble_model_service.dart';
import 'gemini_vision_service.dart';
import 'ensemble_detection.dart';

/// Comprehensive AI detection service that combines:
/// 1. Multiple TFLite models (ensemble)
/// 2. Gemini AI for validation and treatment
/// 3. ChatGPT for second opinion (optional)
class AIEnsembleDetectionService {
  final EnsembleModelService _ensembleService;
  final GeminiVisionService? _geminiService;
  final String? _openAIApiKey;

  bool _initialized = false;

  AIEnsembleDetectionService({
    required EnsembleModelService ensembleService,
    GeminiVisionService? geminiService,
    String? openAIApiKey,
  }) : _ensembleService = ensembleService,
       _geminiService = geminiService,
       _openAIApiKey = openAIApiKey;

  /// Initialize all services
  Future<void> initialize() async {
    if (_initialized) return;

    developer.log('🚀 Initializing AI Ensemble Detection Service...');

    // Initialize TFLite ensemble models
    if (!kIsWeb) {
      try {
        await _ensembleService.initialize();
        developer.log('✅ TFLite ensemble initialized');
      } catch (e) {
        developer.log('⚠️ TFLite ensemble initialization failed: $e');
      }
    }

    _initialized = true;
    developer.log('✅ AI Ensemble Detection Service ready');
  }

  /// Perform comprehensive AI-powered disease detection
  Future<AIDetectionResult> detectDisease({
    required String imagePath,
    bool includeGeminiValidation = true,
    bool includeChatGPT = false,
  }) async {
    if (!_initialized) {
      await initialize();
    }

    developer.log('🔬 Starting AI ensemble detection...');
    final startTime = DateTime.now();

    // Step 1: Run TFLite ensemble models
    EnsembleDetection? ensembleResult;
    if (_ensembleService.isReady) {
      try {
        ensembleResult = await _ensembleService.detectDisease(imagePath);
        if (ensembleResult != null) {
          developer.log(
            '✅ Ensemble detection: ${ensembleResult.label} '
            '(${(ensembleResult.confidence * 100).toStringAsFixed(1)}% confidence, '
            '${(ensembleResult.modelAgreement * 100).toStringAsFixed(1)}% agreement)',
          );
        }
      } catch (e) {
        developer.log('❌ Ensemble detection failed: $e');
      }
    }

    // Step 2: Gemini AI validation and treatment plan
    GeminiAnalysisResult? geminiResult;
    if (includeGeminiValidation && _geminiService != null) {
      try {
        developer.log('🤖 Running Gemini AI analysis...');
        geminiResult = await _geminiService.analyzeImage(
          imagePath: imagePath,
          hint: ensembleResult?.label, // Use ensemble result as hint
        );
        developer.log(
          '✅ Gemini analysis: ${geminiResult.diseaseName} '
          '(${geminiResult.confidence}% confidence)',
        );
      } catch (e) {
        developer.log('⚠️ Gemini analysis failed: $e');
      }
    }

    // Step 3: ChatGPT second opinion (optional)
    ChatGPTAnalysisResult? chatgptResult;
    if (includeChatGPT && _openAIApiKey != null) {
      try {
        developer.log('🤖 Running ChatGPT analysis...');
        chatgptResult = await _getChatGPTAnalysis(
          imagePath: imagePath,
          hint: ensembleResult?.label,
        );
        developer.log('✅ ChatGPT analysis: ${chatgptResult.diseaseName}');
      } catch (e) {
        developer.log('⚠️ ChatGPT analysis failed: $e');
      }
    }

    final totalTime = DateTime.now().difference(startTime).inMilliseconds;
    developer.log('⚡ Total AI detection time: ${totalTime}ms');

    // Combine all results
    return AIDetectionResult(
      ensembleDetection: ensembleResult,
      geminiAnalysis: geminiResult,
      chatgptAnalysis: chatgptResult,
      totalInferenceTimeMs: totalTime,
      timestamp: DateTime.now(),
    );
  }

  /// Get analysis from ChatGPT-4 Vision
  Future<ChatGPTAnalysisResult> _getChatGPTAnalysis({
    required String imagePath,
    String? hint,
  }) async {
    // Implement ChatGPT-4 Vision API call
    // For now, return a placeholder
    developer.log('⚠️ ChatGPT integration not yet implemented');
    return ChatGPTAnalysisResult(
      diseaseName: 'Not Implemented',
      confidence: 0,
      analysis: 'ChatGPT integration coming soon',
    );
  }

  /// Dispose all services
  void dispose() {
    _ensembleService.dispose();
    developer.log('🗑️ AI Ensemble Detection Service disposed');
  }
}

/// Combined result from all AI models
class AIDetectionResult {
  final EnsembleDetection? ensembleDetection;
  final GeminiAnalysisResult? geminiAnalysis;
  final ChatGPTAnalysisResult? chatgptAnalysis;
  final int totalInferenceTimeMs;
  final DateTime timestamp;

  AIDetectionResult({
    this.ensembleDetection,
    this.geminiAnalysis,
    this.chatgptAnalysis,
    required this.totalInferenceTimeMs,
    required this.timestamp,
  });

  /// Get the most confident prediction
  String get primaryDisease {
    // Priority: Gemini > Ensemble > ChatGPT
    if (geminiAnalysis != null && !geminiAnalysis!.failed) {
      return geminiAnalysis!.diseaseName;
    }
    if (ensembleDetection != null) {
      return ensembleDetection!.label;
    }
    if (chatgptAnalysis != null) {
      return chatgptAnalysis!.diseaseName;
    }
    return 'Unknown';
  }

  /// Get the highest confidence level
  double get primaryConfidence {
    // Return highest confidence from all models
    double maxConf = 0;
    if (ensembleDetection != null) {
      maxConf = ensembleDetection!.confidence;
    }
    if (geminiAnalysis != null && geminiAnalysis!.confidence > maxConf * 100) {
      maxConf = geminiAnalysis!.confidence / 100;
    }
    if (chatgptAnalysis != null &&
        chatgptAnalysis!.confidence > maxConf * 100) {
      maxConf = chatgptAnalysis!.confidence / 100;
    }
    return maxConf;
  }

  /// Check if all models agree
  bool get hasConsensus {
    if (ensembleDetection == null) return false;

    final ensembleLabel = ensembleDetection!.label.toLowerCase();
    bool allAgree = true;

    if (geminiAnalysis != null && !geminiAnalysis!.failed) {
      final geminiLabel = geminiAnalysis!.diseaseName.toLowerCase();
      allAgree =
          allAgree && ensembleLabel.contains(geminiLabel) ||
          geminiLabel.contains(ensembleLabel);
    }

    if (chatgptAnalysis != null) {
      final chatLabel = chatgptAnalysis!.diseaseName.toLowerCase();
      allAgree =
          allAgree && ensembleLabel.contains(chatLabel) ||
          chatLabel.contains(ensembleLabel);
    }

    return allAgree;
  }

  /// Get consensus description
  String get consensusDescription {
    if (hasConsensus) {
      int count = 0;
      if (ensembleDetection != null) count++;
      if (geminiAnalysis != null && !geminiAnalysis!.failed) count++;
      if (chatgptAnalysis != null) count++;
      return '$count AI models agree on the diagnosis';
    }
    return 'Models show different predictions';
  }

  /// Get detailed treatment plan (from Gemini)
  String? get treatmentPlan => geminiAnalysis?.treatment;

  /// Get prevention tips (from Gemini)
  String? get preventionTips => geminiAnalysis?.prevention;

  /// Get recovery timeline (from Gemini)
  int? get recoveryDays => geminiAnalysis?.recoveryDays;

  @override
  String toString() {
    final buffer = StringBuffer();
    buffer.writeln('AI Detection Result:');
    buffer.writeln('  Primary Disease: $primaryDisease');
    buffer.writeln(
      '  Confidence: ${(primaryConfidence * 100).toStringAsFixed(1)}%',
    );
    buffer.writeln('  Consensus: $consensusDescription');
    buffer.writeln('  Time: ${totalInferenceTimeMs}ms');

    if (ensembleDetection != null) {
      buffer.writeln(
        '  Ensemble: ${ensembleDetection!.individualPredictions.length} models, '
        '${(ensembleDetection!.modelAgreement * 100).toStringAsFixed(1)}% agreement',
      );
    }
    if (geminiAnalysis != null && !geminiAnalysis!.failed) {
      buffer.writeln('  Gemini: ${geminiAnalysis!.diseaseName}');
    }
    if (chatgptAnalysis != null) {
      buffer.writeln('  ChatGPT: ${chatgptAnalysis!.diseaseName}');
    }

    return buffer.toString();
  }
}

/// ChatGPT analysis result
class ChatGPTAnalysisResult {
  final String diseaseName;
  final double confidence;
  final String analysis;

  ChatGPTAnalysisResult({
    required this.diseaseName,
    required this.confidence,
    required this.analysis,
  });
}
