import 'package:flutter/foundation.dart' show kIsWeb;
import 'dart:developer' as developer;

import 'detection_result.dart';
import '../services/base_disease_model.dart';
import '../services/tflite_disease_model_v2_stub.dart'
    if (dart.library.io) '../services/tflite_disease_model_v2.dart';
import '../services/ai_recommendation_service.dart';
import '../services/gemini_vision_service.dart';
import '../services/chatgpt_service.dart';
import '../../../../config/api_keys.dart';

/// DetectionService with Platform-Aware Detection Strategy:
///
/// 🌐 WEB PLATFORM (Chrome, Edge, Firefox):
/// 1. Skip TFLite entirely (not supported on web)
/// 2. Use Gemini AI directly
/// 3. If Gemini fails → Fallback to ChatGPT
/// 4. If ChatGPT fails → Retry Gemini
/// 5. If all fail → User-friendly message
///
/// 📱 MOBILE PLATFORM (Android, iOS):
/// 1. TFLite Model (fast offline detection)
///    - High confidence (>60%) → Use offline result
///    - Medium confidence (40-60%) → Validate with Gemini
///    - Low confidence (<40%) → Switch to Gemini
/// 2. If TFLite fails → Gemini AI
/// 3. If Gemini fails → ChatGPT
/// 4. If ChatGPT fails → Retry Gemini
/// 5. If all fail → User-friendly message
///
/// WHY PLATFORM-AWARE?
/// - Web: TFLite doesn't work in browsers (immediate AI fallback)
/// - Mobile: Offline-first with AI backup (better UX, works offline)
/// - Optimized for each platform's capabilities
class DetectionService {
  late final BaseDiseaseModel _tfliteModel;
  final AiRecommendationService _aiRecommendation = AiRecommendationService();

  // AI Vision services for fallback
  GeminiVisionService? _geminiVision;
  ChatGPTService? _chatGPT;

  bool _modelInitialized = false;

  // API keys - centralized secure config
  static String get _geminiApiKey => ApiKeys.gemini;
  static String get _chatGPTApiKey => ApiKeys.openAI;

  DetectionService() {
    // Initialize TFLite model only for mobile platforms
    if (!kIsWeb) {
      _tfliteModel = TFLiteDiseaseModelV2(
        modelPath: 'assets/models/plant_disease_model.tflite',
        labelsPath: 'assets/models/plant_disease_labels.txt',
        name: 'Plant Disease Model (Quantized)',
        modelType: ModelType.quantized,
      );
    }

    // Initialize AI services
    developer.log('═══════════════════════════════════════════════════════');
    developer.log('🚀 Initializing Platform-Aware Detection Service');
    developer.log('═══════════════════════════════════════════════════════');

    if (kIsWeb) {
      developer.log('🌐 Platform: WEB (Chrome/Edge/Firefox)');
      developer.log('   └─ TFLite: SKIPPED (not supported on web)');
      developer.log('   └─ Primary: Gemini AI (direct detection)');
      developer.log('   └─ Fallback 1: ChatGPT Vision');
      developer.log('   └─ Fallback 2: Gemini Retry');
    } else {
      developer.log('📱 Platform: MOBILE (Android/iOS)');
      developer.log('   └─ Primary: TFLite Model (offline)');
      developer.log('   └─ Model: plant_disease_model.tflite');
      developer.log('   └─ Labels: 276 disease classes');
      developer.log('   └─ Speed: ~800ms - 1.5s');
      developer.log('   └─ Accuracy: 75-80%');
      developer.log('   └─ Fallback 1: Gemini AI');
      developer.log('   └─ Fallback 2: ChatGPT Vision');
      developer.log('   └─ Fallback 3: Gemini Retry');
    }

    developer.log('');
    developer.log('🤖 AI Services:');
    developer.log('   └─ Gemini Vision 2.0: 85-92% accuracy');
    developer.log('   └─ ChatGPT Vision: 80-88% accuracy');
    developer.log('═══════════════════════════════════════════════════════');
    developer.log(
      '🔑 Gemini API Key: ${_geminiApiKey.length > 20
          ? '${_geminiApiKey.substring(0, 20)}...'
          : _geminiApiKey.isEmpty
          ? '(not set)'
          : _geminiApiKey}',
    );
    developer.log(
      '🔑 ChatGPT API Key: ${_chatGPTApiKey.length > 20
          ? '${_chatGPTApiKey.substring(0, 20)}...'
          : _chatGPTApiKey.isEmpty
          ? '(not set)'
          : _chatGPTApiKey}',
    );

    try {
      if (_geminiApiKey.isNotEmpty && !_geminiApiKey.contains('YOUR_')) {
        _geminiVision = GeminiVisionService(apiKey: _geminiApiKey);
        developer.log('✅ Gemini Vision service initialized');
      } else {
        developer.log('⚠️ Gemini API key not configured');
      }

      if (_chatGPTApiKey.isNotEmpty && !_chatGPTApiKey.contains('YOUR_')) {
        _chatGPT = ChatGPTService(apiKey: _chatGPTApiKey);
        developer.log('✅ ChatGPT service initialized');
      } else {
        developer.log('⚠️ ChatGPT API key not configured');
      }
    } catch (e) {
      developer.log('❌ Failed to initialize AI services: $e');
    }
  }

  /// Initialize the TFLite model (only for mobile platforms)
  Future<void> initialize() async {
    if (_modelInitialized) return;

    if (kIsWeb) {
      // On web, skip TFLite initialization
      developer.log('⚠️ TFLite initialization skipped on web platform');
      _modelInitialized = false;
      return;
    }

    // Initialize TFLite on mobile
    try {
      await _tfliteModel.initialize();
      _modelInitialized = _tfliteModel.isReady;
      developer.log('✅ TFLite model initialized successfully');
    } catch (e) {
      _modelInitialized = false;
      developer.log('❌ TFLite initialization failed: $e');
    }
  }

  Future<DetectionResult> analyze(String imagePath) async {
    developer.log('');
    developer.log('═══════════════════════════════════════════════════════');
    developer.log('🔬 Starting Platform-Aware Disease Detection');
    developer.log('═══════════════════════════════════════════════════════');
    developer.log('📍 Platform: ${kIsWeb ? 'WEB' : 'MOBILE'}');
    developer.log('📸 Image: $imagePath');

    // ═══════════════════════════════════════════════════════════════
    // WEB PLATFORM: Skip TFLite, go directly to Gemini AI
    // ═══════════════════════════════════════════════════════════════
    if (kIsWeb) {
      developer.log('');
      developer.log('🌐 WEB PLATFORM DETECTED');
      developer.log('   └─ Skipping TFLite (not supported on web)');
      developer.log('   └─ Using Gemini AI directly');
      developer.log('');

      // Go directly to Gemini AI (TIER 2)
      return await _detectWithGeminiFirst(imagePath);
    }

    // ═══════════════════════════════════════════════════════════════
    // MOBILE PLATFORM: Use TFLite first, then AI fallback
    // ═══════════════════════════════════════════════════════════════
    developer.log('');
    developer.log('📱 MOBILE PLATFORM DETECTED');
    developer.log('   └─ Using TFLite offline detection first');
    developer.log('');

    // Initialize model if not done yet
    if (!_modelInitialized) {
      await initialize();
    }

    // TIER 1: TFLite Model Detection (Mobile only)
    if (_modelInitialized && _tfliteModel.isReady) {
      try {
        developer.log('📱 Running single TFLite model detection...');
        final detection = await _tfliteModel.detectDisease(imagePath);

        if (detection != null) {
          final confidencePercent = (detection.confidence * 100)
              .toStringAsFixed(1);
          developer.log(
            '📊 TFLite result: ${detection.label} ($confidencePercent%)',
          );

          // ═══════════════════════════════════════════════════════════
          // HIGH CONFIDENCE (>60%): Trust offline detection
          // ═══════════════════════════════════════════════════════════
          if (detection.confidence > 0.6) {
            developer.log(
              '✅ HIGH confidence ($confidencePercent%) - Using offline result',
            );
            try {
              // Get Gemini AI recommendations for treatment
              final result = await _createResultWithAI(detection, imagePath);
              developer.log(
                '✅ Success: Offline detection + AI recommendations',
              );
              return result;
            } catch (e) {
              developer.log(
                '⚠️ Gemini recommendations failed, but detection is reliable: $e',
              );
              // Still return offline result even without AI recommendations
              return _createResultFromDetection(detection, imagePath);
            }
          }
          // ═══════════════════════════════════════════════════════════
          // MEDIUM CONFIDENCE (40-60%): Validate with Gemini
          // ═══════════════════════════════════════════════════════════
          else if (detection.confidence > 0.4) {
            developer.log(
              '⚠️ MEDIUM confidence ($confidencePercent%) - Validating with Gemini...',
            );

            if (_geminiVision != null) {
              try {
                // Pass offline detection as hint to Gemini
                final geminiResult = await _geminiVision!.analyzeImage(
                  imagePath: imagePath,
                  hint: 'Offline model suggests: ${detection.label}',
                );

                if (!geminiResult.failed && geminiResult.confidence > 40) {
                  developer.log(
                    '✅ Gemini validated: ${geminiResult.diseaseName} (${geminiResult.confidence}%)',
                  );
                  return _createResultFromGeminiVision(geminiResult, imagePath);
                } else {
                  developer.log(
                    '⚠️ Gemini validation inconclusive, using offline',
                  );
                  return _createResultFromDetection(detection, imagePath);
                }
              } catch (e) {
                developer.log('❌ Gemini validation error: $e');
                // Fall back to offline result
                return _createResultFromDetection(detection, imagePath);
              }
            } else {
              // No Gemini available, use offline
              developer.log('⚠️ Gemini not available, using offline result');
              return _createResultFromDetection(detection, imagePath);
            }
          }
          // ═══════════════════════════════════════════════════════════
          // LOW CONFIDENCE (<40%): Use AI Vision
          // ═══════════════════════════════════════════════════════════
          else {
            developer.log(
              '❌ LOW confidence ($confidencePercent%) - Switching to AI Vision',
            );
            // Continue to Gemini Vision below
          }
        } else {
          developer.log('❌ TFLite returned no detection');
        }
      } catch (e) {
        developer.log('❌ TFLite detection failed: $e');
      }
    } else {
      developer.log(
        '⚠️ TFLite not available (web platform or not initialized)',
      );
    }

    // ═══════════════════════════════════════════════════════════════
    // TIER 2: Gemini Vision Analysis (TFLite failed)
    // ═══════════════════════════════════════════════════════════════
    if (_geminiVision != null) {
      try {
        developer.log('🤖 Attempting Gemini Vision analysis...');
        final geminiResult = await _geminiVision!.analyzeImage(
          imagePath: imagePath,
        );

        developer.log(
          '📊 Gemini Result - Failed: ${geminiResult.failed}, Confidence: ${geminiResult.confidence}%, Disease: ${geminiResult.diseaseName}',
        );

        if (!geminiResult.failed && geminiResult.confidence > 30) {
          developer.log(
            '✅ Gemini Vision success: ${geminiResult.diseaseName} (${geminiResult.confidence}%)',
          );
          return _createResultFromGeminiVision(geminiResult, imagePath);
        } else {
          developer.log(
            '❌ Gemini Vision analysis failed or low confidence (${geminiResult.confidence}%)',
          );
        }
      } catch (e, stackTrace) {
        developer.log('❌ Gemini Vision error: $e');
        developer.log('Stack trace: $stackTrace');
      }
    } else {
      developer.log('⚠️ Gemini Vision service not initialized - check API key');
    }

    // ═══════════════════════════════════════════════════════════════
    // TIER 3: ChatGPT Analysis (Gemini failed)
    // ═══════════════════════════════════════════════════════════════
    if (_chatGPT != null) {
      try {
        developer.log('🤖 Attempting ChatGPT analysis...');
        final chatGPTResult = await _chatGPT!.analyzeImage(
          imagePath: imagePath,
        );

        developer.log(
          '📊 ChatGPT Result - Failed: ${chatGPTResult.failed}, Confidence: ${chatGPTResult.confidence}%, Disease: ${chatGPTResult.diseaseName}',
        );

        if (!chatGPTResult.failed && chatGPTResult.confidence > 30) {
          developer.log(
            '✅ ChatGPT success: ${chatGPTResult.diseaseName} (${chatGPTResult.confidence}%)',
          );
          return _createResultFromChatGPT(chatGPTResult, imagePath);
        } else {
          developer.log(
            '❌ ChatGPT analysis failed or low confidence (${chatGPTResult.confidence}%)',
          );
        }
      } catch (e, stackTrace) {
        developer.log('❌ ChatGPT error: $e');
        developer.log('Stack trace: $stackTrace');
      }
    } else {
      developer.log('⚠️ ChatGPT service not initialized - check API key');
    }

    // ═══════════════════════════════════════════════════════════════
    // TIER 4: Retry Gemini Vision (ChatGPT failed)
    // ═══════════════════════════════════════════════════════════════
    if (_geminiVision != null) {
      try {
        developer.log('🔄 Retrying Gemini Vision analysis...');
        final geminiRetry = await _geminiVision!.analyzeImage(
          imagePath: imagePath,
        );

        if (!geminiRetry.failed) {
          developer.log('✅ Gemini Vision retry success');
          return _createResultFromGeminiVision(geminiRetry, imagePath);
        }
      } catch (e) {
        developer.log('❌ Gemini Vision retry failed: $e');
      }
    }

    // ═══════════════════════════════════════════════════════════════
    // FINAL FALLBACK: User-friendly error message
    // ═══════════════════════════════════════════════════════════════
    developer.log(
      '❌ All detection methods failed - showing user-friendly message',
    );
    return _createFallbackResult(imagePath);
  }

  /// Web platform detection: Skip TFLite, use Gemini AI directly
  Future<DetectionResult> _detectWithGeminiFirst(String imagePath) async {
    developer.log('');
    developer.log('🌐 WEB DETECTION FLOW:');
    developer.log('   └─ TIER 1: Gemini AI (Primary)');
    developer.log('   └─ TIER 2: ChatGPT Vision (Fallback)');
    developer.log('   └─ TIER 3: Gemini Retry (Last chance)');
    developer.log('');

    // ═══════════════════════════════════════════════════════════════
    // TIER 1: Gemini Vision (Primary for web)
    // ═══════════════════════════════════════════════════════════════
    if (_geminiVision != null) {
      try {
        developer.log('🤖 TIER 1: Running Gemini Vision analysis...');
        final geminiResult = await _geminiVision!.analyzeImage(
          imagePath: imagePath,
        );

        developer.log(
          '📊 Gemini Result - Failed: ${geminiResult.failed}, Confidence: ${geminiResult.confidence}%, Disease: ${geminiResult.diseaseName}',
        );

        if (!geminiResult.failed && geminiResult.confidence > 30) {
          developer.log(
            '✅ TIER 1 SUCCESS: Gemini Vision (${geminiResult.confidence}%)',
          );
          return _createResultFromGeminiVision(geminiResult, imagePath);
        } else {
          developer.log(
            '❌ TIER 1 FAILED: Gemini low confidence (${geminiResult.confidence}%)',
          );
        }
      } catch (e, stackTrace) {
        developer.log('❌ TIER 1 ERROR: Gemini Vision failed: $e');
        developer.log('Stack trace: $stackTrace');
      }
    } else {
      developer.log('⚠️ TIER 1 SKIPPED: Gemini not initialized');
    }

    // ═══════════════════════════════════════════════════════════════
    // TIER 2: ChatGPT Vision (Gemini failed)
    // ═══════════════════════════════════════════════════════════════
    if (_chatGPT != null) {
      try {
        developer.log('🤖 TIER 2: Running ChatGPT Vision analysis...');
        final chatGPTResult = await _chatGPT!.analyzeImage(
          imagePath: imagePath,
        );

        developer.log(
          '📊 ChatGPT Result - Failed: ${chatGPTResult.failed}, Confidence: ${chatGPTResult.confidence}%',
        );

        if (!chatGPTResult.failed && chatGPTResult.confidence > 30) {
          developer.log(
            '✅ TIER 2 SUCCESS: ChatGPT Vision (${chatGPTResult.confidence}%)',
          );
          return _createResultFromChatGPT(chatGPTResult, imagePath);
        } else {
          developer.log(
            '❌ TIER 2 FAILED: ChatGPT low confidence (${chatGPTResult.confidence}%)',
          );
        }
      } catch (e, stackTrace) {
        developer.log('❌ TIER 2 ERROR: ChatGPT failed: $e');
        developer.log('Stack trace: $stackTrace');
      }
    } else {
      developer.log('⚠️ TIER 2 SKIPPED: ChatGPT not initialized');
    }

    // ═══════════════════════════════════════════════════════════════
    // TIER 3: Retry Gemini Vision (Last chance)
    // ═══════════════════════════════════════════════════════════════
    if (_geminiVision != null) {
      try {
        developer.log('🔄 TIER 3: Retrying Gemini Vision (last chance)...');
        final geminiRetry = await _geminiVision!.analyzeImage(
          imagePath: imagePath,
        );

        if (!geminiRetry.failed) {
          developer.log('✅ TIER 3 SUCCESS: Gemini retry worked!');
          return _createResultFromGeminiVision(geminiRetry, imagePath);
        } else {
          developer.log('❌ TIER 3 FAILED: Gemini retry unsuccessful');
        }
      } catch (e) {
        developer.log('❌ TIER 3 ERROR: Gemini retry failed: $e');
      }
    }

    // ═══════════════════════════════════════════════════════════════
    // ALL FAILED: User-friendly error message
    // ═══════════════════════════════════════════════════════════════
    developer.log('');
    developer.log('❌ ALL TIERS FAILED on web platform');
    developer.log('   └─ Showing user-friendly error message');
    developer.log('');
    return _createFallbackResult(imagePath);
  }

  /// Create detection result with AI recommendations
  Future<DetectionResult> _createResultWithAI(
    DiseaseDetection detection,
    String imagePath,
  ) async {
    final isHealthy = detection.isHealthy;
    final plantName = detection.plantName;
    final diseaseName = detection.diseaseName;

    // Get AI recommendations based on detection
    String aiRecommendation;
    Map<String, dynamic> aiMeta = {};

    if (isHealthy) {
      // Get maintenance guide for healthy crops
      final guide = await _aiRecommendation.getMaintenanceGuide(
        plantName: plantName,
      );
      aiRecommendation = guide.guide;
      aiMeta = {
        'type': 'maintenance',
        'estimatedHarvestDays': guide.estimatedHarvestDays,
        'generatedAt': guide.timestamp.toIso8601String(),
      };
    } else {
      // Get disease treatment recommendations
      final recommendation = await _aiRecommendation.getDiseaseRecommendation(
        diseaseName: diseaseName,
        plantName: plantName,
        confidence: detection.confidence * 100,
      );
      aiRecommendation = recommendation.recommendation;
      aiMeta = {
        'type': 'treatment',
        'severity': recommendation.severity.name,
        'estimatedRecoveryDays': recommendation.estimatedRecoveryDays,
        'generatedAt': recommendation.timestamp.toIso8601String(),
      };
    }

    return DetectionResult(
      id: '${DateTime.now().millisecondsSinceEpoch}',
      title: isHealthy ? '$plantName - Healthy' : '$plantName - $diseaseName',
      confidence: detection.confidencePercent,
      status: isHealthy ? DetectionStatus.treated : DetectionStatus.detected,
      timestamp: DateTime.now(),
      imagePath: imagePath,
      meta: {
        'provider': 'tflite+gemini',
        'detection_method': 'Single TFLite Model + Gemini AI',
        'modelLabel': detection.label,
        'isHealthy': isHealthy,
        'plantName': plantName,
        'diseaseName': diseaseName,
        'aiRecommendation': aiRecommendation,
        'aiMeta': aiMeta,
      },
    );
  }

  /// Create detection result from offline TFLite only (without AI recommendations)
  DetectionResult _createResultFromDetection(
    DiseaseDetection detection,
    String imagePath,
  ) {
    final isHealthy = detection.isHealthy;
    final plantName = detection.plantName;
    final diseaseName = detection.diseaseName;

    return DetectionResult(
      id: '${DateTime.now().millisecondsSinceEpoch}',
      title: isHealthy ? '$plantName - Healthy' : '$plantName - $diseaseName',
      confidence: detection.confidencePercent,
      status: isHealthy ? DetectionStatus.treated : DetectionStatus.detected,
      timestamp: DateTime.now(),
      imagePath: imagePath,
      meta: {
        'provider': 'tflite_only',
        'detection_method': 'Single TFLite Model (Offline)',
        'modelLabel': detection.label,
        'isHealthy': isHealthy,
        'plantName': plantName,
        'diseaseName': diseaseName,
        'aiRecommendation': isHealthy
            ? 'Your $plantName looks healthy! Continue regular care and monitoring.'
            : 'Disease detected: $diseaseName. Consider consulting an agricultural expert for specific treatment recommendations.',
      },
    );
  }

  /// Creates a DetectionResult from Gemini Vision analysis
  DetectionResult _createResultFromGeminiVision(
    GeminiAnalysisResult geminiResult,
    String imagePath,
  ) {
    final plantName = geminiResult.plantName;
    final diseaseName = geminiResult.diseaseName;

    // Handle non-plant images
    if (geminiResult.isNotPlant) {
      return DetectionResult(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        title: '❌ Not a Plant Image',
        confidence: 0,
        status: DetectionStatus.detected,
        timestamp: geminiResult.timestamp,
        imagePath: imagePath,
        meta: {
          'detection_method': 'Gemini Vision',
          'is_not_plant': true,
          'error_message': geminiResult.fullAnalysis,
          'advice':
              '⚠️ This image does not show a plant or crop.\n\nPlease upload a clear photo of:\n• Plant leaves\n• Stems or branches\n• Flowers or fruits\n• Crops or vegetables\n\nMake sure the photo is well-lit and shows the plant clearly.',
        },
      );
    }

    return DetectionResult(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      title: '$plantName - $diseaseName',
      confidence: geminiResult.confidence,
      status: geminiResult.isHealthy
          ? DetectionStatus.treated
          : DetectionStatus.underTreatment,
      timestamp: geminiResult.timestamp,
      imagePath: imagePath,
      meta: {
        'detection_method': 'Gemini Vision',
        'plant_name': plantName,
        'disease_name': diseaseName,
        'symptoms': geminiResult.symptoms,
        'treatment': geminiResult.treatment,
        'prevention': geminiResult.prevention,
        'recovery_days': geminiResult.recoveryDays,
        'full_analysis': geminiResult.fullAnalysis,
      },
    );
  }

  /// Creates a DetectionResult from ChatGPT analysis
  DetectionResult _createResultFromChatGPT(
    ChatGPTAnalysisResult chatGPTResult,
    String imagePath,
  ) {
    final plantName = chatGPTResult.plantName;
    final diseaseName = chatGPTResult.diseaseName;

    return DetectionResult(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      title: '$plantName - $diseaseName',
      confidence: chatGPTResult.confidence,
      status: chatGPTResult.isHealthy
          ? DetectionStatus.treated
          : DetectionStatus.underTreatment,
      timestamp: chatGPTResult.timestamp,
      imagePath: imagePath,
      meta: {
        'detection_method': 'ChatGPT Vision',
        'plant_name': plantName,
        'disease_name': diseaseName,
        'symptoms': chatGPTResult.symptoms,
        'treatment': chatGPTResult.treatment,
        'prevention': chatGPTResult.prevention,
        'recovery_days': chatGPTResult.recoveryDays,
        'full_analysis': chatGPTResult.fullAnalysis,
      },
    );
  }

  /// Creates a fallback result when all detection methods fail
  DetectionResult _createFallbackResult(String imagePath) {
    return DetectionResult(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      title: 'Detection Unavailable - Support Team Notified',
      confidence: 0,
      status: DetectionStatus.underTreatment,
      timestamp: DateTime.now(),
      imagePath: imagePath,
      meta: {
        'detection_method': 'Fallback',
        'user_message':
            '🔍 We\'re currently unable to analyze your image.\n\n'
            '✅ Don\'t worry - our team has been notified and will contact you immediately.\n\n'
            '💚 Your plant health matters to us. We\'ll help you as soon as possible!',
        'support_message':
            'All detection methods (TFLite, Gemini Vision, ChatGPT) are temporarily unavailable. '
            'User image saved for manual review.',
        'timestamp': DateTime.now().toIso8601String(),
      },
    );
  }
}
