// Stub implementation for web platform
// This file is used when TFLite is not available (web platform)

import 'dart:developer' as developer;

/// Stub TFLite Model for Web Platform
/// Returns null for all operations since TFLite doesn't work on web
class TFLiteDiseaseModel {
  bool get isReady => false;

  Future<void> initialize() async {
    developer.log(
      'TFLite not available on web platform - using fallback methods',
    );
  }

  Future<DiseaseDetection?> detectDisease(String imagePath) async {
    developer.log('TFLite detection skipped on web');
    return null;
  }

  void dispose() {
    // Nothing to dispose on web
  }
}

/// Disease detection result (stub for web)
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
