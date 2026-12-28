import 'base_disease_model.dart';

/// Result from ensemble model detection
class EnsembleDetection {
  final String label;
  final double confidence;
  final double modelAgreement;
  final List<DiseaseDetection> individualPredictions;
  final DateTime timestamp;

  EnsembleDetection({
    required this.label,
    required this.confidence,
    required this.modelAgreement,
    required this.individualPredictions,
    DateTime? timestamp,
  }) : timestamp = timestamp ?? DateTime.now();

  /// Get confidence as percentage (0-100)
  int get confidencePercent => (confidence * 100).round();

  /// Get agreement as percentage (0-100)
  int get agreementPercent => (modelAgreement * 100).round();

  /// High confidence detection = multiple models agree with high scores
  bool get isHighConfidence => confidence > 0.7 && modelAgreement > 0.6;

  /// All models agree on the same label
  bool get unanimousAgreement => modelAgreement == 1.0;

  /// Get number of models that agreed
  int get agreeingModelsCount =>
      (modelAgreement * individualPredictions.length).round();

  /// Check if this is a healthy plant detection
  bool get isHealthy =>
      label.toLowerCase().contains('healthy') ||
      label.toLowerCase().contains('normal');

  /// Extract plant name
  String get plantName {
    final parts = label.split('___');
    return parts.isNotEmpty ? parts[0].replaceAll('_', ' ') : 'Unknown';
  }

  /// Extract disease name
  String get diseaseName {
    final parts = label.split('___');
    if (parts.length > 1) {
      return parts[1].replaceAll('_', ' ');
    }
    return label.replaceAll('_', ' ');
  }

  /// Get confidence level description
  String get confidenceLevel {
    if (confidence >= 0.9) return 'Very High';
    if (confidence >= 0.75) return 'High';
    if (confidence >= 0.6) return 'Moderate';
    if (confidence >= 0.4) return 'Low';
    return 'Very Low';
  }

  /// Get agreement description
  String get agreementDescription {
    if (unanimousAgreement) return 'All models agree';
    if (modelAgreement >= 0.8) return 'Strong consensus';
    if (modelAgreement >= 0.6) return 'Moderate agreement';
    if (modelAgreement >= 0.4) return 'Weak agreement';
    return 'Models disagree';
  }

  @override
  String toString() =>
      'Ensemble: $label (Confidence: $confidencePercent%, Agreement: $agreementPercent%)';
}
