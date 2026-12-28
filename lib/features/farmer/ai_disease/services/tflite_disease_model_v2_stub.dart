import 'dart:developer' as developer;
import 'base_disease_model.dart';

/// Web Stub for TFLite Disease Model V2
/// TFLite is not supported on web platform
class TFLiteDiseaseModelV2 implements BaseDiseaseModel {
  final String modelPath;
  final String labelsPath;
  final ModelType modelType;

  @override
  final String name;

  TFLiteDiseaseModelV2({
    required this.modelPath,
    required this.labelsPath,
    required this.name,
    this.modelType = ModelType.quantized,
  });

  @override
  bool get isReady => false;

  @override
  Future<void> initialize() async {
    developer.log('⚠️ TFLite not supported on web - Skipping $name');
  }

  @override
  Future<DiseaseDetection?> detectDisease(String imagePath) async {
    developer.log('⚠️ TFLite detection skipped on web platform');
    return null;
  }

  @override
  void dispose() {
    // Nothing to dispose on web
  }
}

/// Model type enum (stub for web)
enum ModelType { quantized, fp16, fp32 }
