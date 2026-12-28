import 'dart:developer' as developer;
import 'package:flutter/foundation.dart'
    show kIsWeb, defaultTargetPlatform, TargetPlatform;
import 'package:device_info_plus/device_info_plus.dart';
import 'base_disease_model.dart';
import 'tflite_disease_model_v2.dart';
import 'ensemble_detection.dart';

/// Ensemble model service that combines multiple models for better accuracy
/// Automatically selects models based on device capabilities
class EnsembleModelService {
  final List<BaseDiseaseModel> _models = [];
  bool _initialized = false;
  DeviceCapability? _deviceCapability;

  /// Check if service is ready
  bool get isReady => _initialized && _models.any((m) => m.isReady);

  /// Number of active models
  int get activeModelCount => _models.where((m) => m.isReady).length;

  /// Initialize all models based on device capability
  Future<void> initialize() async {
    if (_initialized) return;
    if (kIsWeb) {
      developer.log('⚠️ Ensemble models not available on web');
      return;
    }

    developer.log('🚀 Initializing ensemble model service...');

    // Detect device capability
    _deviceCapability = await _detectDeviceCapability();
    developer.log(
      '📱 Device capability: ${_deviceCapability?.name ?? 'Unknown'}',
    );

    // Select models based on device capability
    _selectModels();

    // Initialize all models in parallel
    final results = await Future.wait(
      _models.map((model) async {
        try {
          await model.initialize();
          return true;
        } catch (e) {
          developer.log('❌ Failed to initialize ${model.name}: $e');
          return false;
        }
      }),
    );

    final successCount = results.where((r) => r).length;
    developer.log('✅ Initialized $successCount/${_models.length} models');

    _initialized = true;
  }

  /// Select models based on device capability
  void _selectModels() {
    _models.clear();

    // Always try to load primary model
    _models.add(
      TFLiteDiseaseModelV2(
        modelPath: 'assets/models/plant_disease_model.tflite',
        labelsPath: 'assets/models/plant_disease_labels.txt',
        name: 'Primary Model',
        modelType: ModelType.quantized,
      ),
    );

    switch (_deviceCapability) {
      case DeviceCapability.highEnd:
        developer.log('   Loading HIGH-END configuration (4 models)');
        // Maximum accuracy: 4 models
        _models.addAll([
          TFLiteDiseaseModelV2(
            modelPath:
                'assets/models/agroai Tf Lite/16 Tf Lite/mobilenet_v3_large_fp16.tflite',
            labelsPath: 'assets/models/plant_disease_labels.txt',
            name: 'MobileNetV3 Large',
            modelType: ModelType.fp16,
          ),
          TFLiteDiseaseModelV2(
            modelPath:
                'assets/models/agroai Tf Lite/16 Tf Lite/resnet50_plant_fp16.tflite',
            labelsPath: 'assets/models/plant_disease_labels.txt',
            name: 'ResNet50',
            modelType: ModelType.fp16,
          ),
          TFLiteDiseaseModelV2(
            modelPath:
                'assets/models/agroai Tf Lite/16 Tf Lite/resnet101_plant_fp16.tflite',
            labelsPath: 'assets/models/plant_disease_labels.txt',
            name: 'ResNet101',
            modelType: ModelType.fp16,
          ),
        ]);
        break;

      case DeviceCapability.midRange:
        developer.log('   Loading BALANCED configuration (3 models)');
        // Balanced: 3 models
        _models.addAll([
          TFLiteDiseaseModelV2(
            modelPath:
                'assets/models/agroai Tf Lite/16 Tf Lite/mobilenet_v3_large_fp16.tflite',
            labelsPath: 'assets/models/plant_disease_labels.txt',
            name: 'MobileNetV3 Large',
            modelType: ModelType.fp16,
          ),
          TFLiteDiseaseModelV2(
            modelPath:
                'assets/models/agroai Tf Lite/16 Tf Lite/resnet50_plant_fp16.tflite',
            labelsPath: 'assets/models/plant_disease_labels.txt',
            name: 'ResNet50',
            modelType: ModelType.fp16,
          ),
        ]);
        break;

      case DeviceCapability.lowEnd:
      default:
        developer.log('   Loading SPEED OPTIMIZED configuration (3 models)');
        // Speed optimized: 3 lightweight models
        _models.addAll([
          TFLiteDiseaseModelV2(
            modelPath:
                'assets/models/agroai Tf Lite/16 Tf Lite/mobilenet_v3_small_fp16.tflite',
            labelsPath: 'assets/models/plant_disease_labels.txt',
            name: 'MobileNetV3 Small',
            modelType: ModelType.fp16,
          ),
          TFLiteDiseaseModelV2(
            modelPath:
                'assets/models/agroai Tf Lite/16 Tf Lite/mobilenet_v2_fp16.tflite',
            labelsPath: 'assets/models/plant_disease_labels.txt',
            name: 'MobileNetV2',
            modelType: ModelType.fp16,
          ),
        ]);
    }

    developer.log('   Selected ${_models.length} models');
  }

  /// Detect device capability
  Future<DeviceCapability> _detectDeviceCapability() async {
    try {
      final deviceInfo = DeviceInfoPlugin();

      if (defaultTargetPlatform == TargetPlatform.android) {
        final androidInfo = await deviceInfo.androidInfo;
        // Use device info to estimate capability
        final sdkInt = androidInfo.version.sdkInt;

        // Android 12+ (SDK 31+) = high-end
        if (sdkInt >= 31) {
          return DeviceCapability.highEnd;
        }
        // Android 10-11 (SDK 29-30) = mid-range
        else if (sdkInt >= 29) {
          return DeviceCapability.midRange;
        }
      } else if (defaultTargetPlatform == TargetPlatform.iOS) {
        final iosInfo = await deviceInfo.iosInfo;
        final model = iosInfo.model;

        // iPhone 12 and newer = high-end
        if (model.contains('iPhone 1') || model.contains('iPhone 2')) {
          return DeviceCapability.highEnd;
        }
        // iPhone 8-11 = mid-range
        else if (model.contains('iPhone')) {
          return DeviceCapability.midRange;
        }
      }
    } catch (e) {
      developer.log('⚠️ Failed to detect device capability: $e');
    }

    // Default to mid-range for safety
    return DeviceCapability.midRange;
  }

  /// Detect disease using ensemble of models
  Future<EnsembleDetection?> detectDisease(String imagePath) async {
    if (!isReady) {
      developer.log('⚠️ Ensemble service not initialized');
      return null;
    }

    developer.log(
      '🔬 Running ensemble detection with $activeModelCount models...',
    );
    final startTime = DateTime.now();

    // Run all models in parallel
    final predictions = await Future.wait(
      _models.where((m) => m.isReady).map((model) async {
        try {
          return await model.detectDisease(imagePath);
        } catch (e) {
          developer.log('❌ ${model.name} failed: $e');
          return null;
        }
      }),
    );

    // Filter out null results
    final validPredictions = predictions
        .whereType<DiseaseDetection>()
        .where((p) => p.confidence > 0.1) // Min confidence threshold
        .toList();

    if (validPredictions.isEmpty) {
      developer.log('❌ No valid predictions from ensemble');
      return null;
    }

    developer.log('✅ Got ${validPredictions.length} predictions:');
    for (var pred in validPredictions) {
      developer.log('   $pred');
    }

    // Perform ensemble voting
    final ensembleResult = _performEnsembleVoting(validPredictions);

    final totalTime = DateTime.now().difference(startTime).inMilliseconds;
    developer.log('⚡ Ensemble detection completed in ${totalTime}ms');
    developer.log('🎯 Final result: $ensembleResult');

    return ensembleResult;
  }

  /// Perform weighted ensemble voting
  EnsembleDetection _performEnsembleVoting(List<DiseaseDetection> predictions) {
    // Count occurrences and sum confidences for each label
    final Map<String, double> labelScores = {};
    final Map<String, int> labelCounts = {};

    for (var pred in predictions) {
      labelScores[pred.label] =
          (labelScores[pred.label] ?? 0) + pred.confidence;
      labelCounts[pred.label] = (labelCounts[pred.label] ?? 0) + 1;
    }

    // Find label with highest weighted score
    String bestLabel = labelScores.entries
        .reduce((a, b) => a.value > b.value ? a : b)
        .key;

    // Calculate average confidence for winning label
    final double avgConfidence =
        labelScores[bestLabel]! / labelCounts[bestLabel]!;

    // Calculate model agreement (what % of models agreed on this label)
    final double agreement = labelCounts[bestLabel]! / predictions.length;

    return EnsembleDetection(
      label: bestLabel,
      confidence: avgConfidence,
      modelAgreement: agreement,
      individualPredictions: predictions,
    );
  }

  /// Dispose all models
  void dispose() {
    for (var model in _models) {
      model.dispose();
    }
    _models.clear();
    _initialized = false;
    developer.log('🗑️ Ensemble service disposed');
  }
}

/// Device capability levels
enum DeviceCapability {
  lowEnd, // < 4GB RAM, older devices
  midRange, // 4-6GB RAM, recent devices
  highEnd, // > 6GB RAM, latest devices
}
