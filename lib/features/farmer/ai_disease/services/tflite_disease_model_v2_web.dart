import 'dart:developer' as developer;
import 'base_disease_model.dart';

/// Web Stub for TFLite Disease Model
/// TFLite is not supported on web, this is a stub implementation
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
    developer.log('⚠️ TFLite is not supported on web platform');
    developer.log('   Model: $name will not be available');
  }

  @override
  Future<DiseaseDetection?> detectDisease(String imagePath) async {
    developer.log(
      '⚠️ Disease detection not available on web (TFLite not supported)',
    );
    return null;
  }

  @override
  void dispose() {
    developer.log('🗑️ $name disposed (web stub)');
  }
}

/// Model type enumeration
enum ModelType {
  quantized, // uint8 quantized model
  fp16, // 16-bit float model
  fp32, // 32-bit float model
}
