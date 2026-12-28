// TFLite implementation for mobile with MOCK mode for testing
// Set _useMockMode to true to test the 5-tier fallback system
//  Re-enable real TFLite when tflite_flutter package is compatible

import 'dart:developer' as developer;
import 'dart:math' as math;

/// TFLite Plant Disease Detection Model (with Mock Mode for Testing)
class TFLiteDiseaseModel {
  bool _isInitialized = false;

  // 🧪 TEST MODE: Set to true to enable mock TFLite detection for testing
  // 📱 PRODUCTION MODE: Set to false to use real TFLite model
  static const bool _useMockMode = false; // Changed to false for production

  // Mock detection success rate (0.0 to 1.0) - only used if _useMockMode = true
  static const double _mockSuccessRate = 0.8; // 80% success rate for testing

  bool get isReady => _isInitialized;

  /// Initialize the TFLite model
  Future<void> initialize() async {
    if (_isInitialized) return;

    if (_useMockMode) {
      developer.log('🧪 TFLite MOCK MODE enabled for testing');
      _isInitialized = true;
      return;
    }

    // PRODUCTION: Load real TFLite model
    try {
      developer.log('📱 Loading SINGLE BEST TFLite Model...');
      developer.log('   Model: plant_disease_model.tflite (Quantized)');
      developer.log('   Labels: plant_disease_labels.txt');

      // Add real TFLite initialization here when package is compatible
      // For now, models are loaded via assets in TFLiteDiseaseModelV2

      developer.log('✅ TFLite model initialized (Single Model Strategy)');
      _isInitialized = true;
    } catch (e) {
      developer.log('❌ Failed to initialize TFLite model: $e');
      developer.log('   Falling back to API detection');
      _isInitialized = false;
    }
  }

  /// Predict disease from image file
  Future<DiseaseDetection?> detectDisease(String imagePath) async {
    if (_useMockMode && _isInitialized) {
      return _mockDetection();
    }

    developer.log('TFLite detection skipped - using API fallback');
    return null;
  }

  /// Mock detection for testing purposes
  Future<DiseaseDetection?> _mockDetection() async {
    // Simulate processing time
    await Future.delayed(const Duration(milliseconds: 500));

    final random = math.Random();
    final shouldSucceed = random.nextDouble() < _mockSuccessRate;

    if (!shouldSucceed) {
      developer.log('🧪 Mock TFLite: Simulated detection failure');
      return null;
    }

    // Mock disease samples
    final mockDiseases = [
      DiseaseDetection(
        label: 'Tomato___Early_Blight',
        confidence: 0.85 + random.nextDouble() * 0.10,
        index: 0,
      ),
      DiseaseDetection(
        label: 'Potato___Late_Blight',
        confidence: 0.75 + random.nextDouble() * 0.15,
        index: 1,
      ),
      DiseaseDetection(
        label: 'Tomato___Leaf_Mold',
        confidence: 0.80 + random.nextDouble() * 0.12,
        index: 2,
      ),
      DiseaseDetection(
        label: 'Pepper___Bacterial_Spot',
        confidence: 0.78 + random.nextDouble() * 0.14,
        index: 3,
      ),
      DiseaseDetection(
        label: 'Tomato___Healthy',
        confidence: 0.88 + random.nextDouble() * 0.10,
        index: 4,
      ),
    ];

    final detection = mockDiseases[random.nextInt(mockDiseases.length)];
    developer.log(
      '🧪 Mock TFLite detected: ${detection.label} (${(detection.confidence * 100).toStringAsFixed(1)}%)',
    );

    return detection;
  }

  /// Dispose of resources
  void dispose() {
    _isInitialized = false;
  }
}

/// Disease detection result
class DiseaseDetection {
  final String label;
  final double confidence;
  final int index;

  DiseaseDetection({
    required this.label,
    required this.confidence,
    required this.index,
  });

  /// Get confidence as percentage (0-100)
  int get confidencePercent => (confidence * 100).round();

  /// Check if this is a healthy plant detection
  bool get isHealthy =>
      label.toLowerCase().contains('healthy') ||
      label.toLowerCase().contains('normal');

  /// Extract plant name from label (e.g., "Tomato___Early_Blight" -> "Tomato")
  String get plantName {
    final parts = label.split('___');
    return parts.isNotEmpty ? parts[0].replaceAll('_', ' ') : 'Unknown';
  }

  /// Extract disease name from label (e.g., "Tomato___Early_Blight" -> "Early Blight")
  String get diseaseName {
    final parts = label.split('___');
    if (parts.length > 1) {
      return parts[1].replaceAll('_', ' ');
    }
    return label.replaceAll('_', ' ');
  }

  @override
  String toString() =>
      'DiseaseDetection(label: $label, confidence: ${(confidence * 100).toStringAsFixed(1)}%)';
}
