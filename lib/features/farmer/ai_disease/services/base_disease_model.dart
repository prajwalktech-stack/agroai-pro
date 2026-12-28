/// Abstract interface for plant disease detection models
abstract class BaseDiseaseModel {
  /// Model name for identification
  String get name;

  /// Check if model is ready
  bool get isReady;

  /// Initialize the model
  Future<void> initialize();

  /// Detect disease in an image
  Future<DiseaseDetection?> detectDisease(String imagePath);

  /// Dispose/cleanup resources
  void dispose();
}

/// Individual model detection result
class DiseaseDetection {
  final String label;
  final double confidence;
  final int index;
  final String modelName;
  final DateTime timestamp;

  DiseaseDetection({
    required this.label,
    required this.confidence,
    required this.index,
    String? modelName,
    DateTime? timestamp,
  }) : modelName = modelName ?? 'Unknown',
       timestamp = timestamp ?? DateTime.now();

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

  /// Extract disease name from label
  String get diseaseName {
    final parts = label.split('___');
    if (parts.length > 1) {
      return parts[1].replaceAll('_', ' ');
    }
    return label.replaceAll('_', ' ');
  }

  @override
  String toString() =>
      '$modelName: $label (${(confidence * 100).toStringAsFixed(1)}%)';
}
