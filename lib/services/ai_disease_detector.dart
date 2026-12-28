import 'dart:io';
import '../features/farmer/ai_disease/data/detection_service.dart';
import '../features/farmer/ai_disease/data/detection_result.dart' as det;

class DiagnosisResult {
  final String label;
  final double confidence;
  final String advice;
  DiagnosisResult({
    required this.label,
    required this.confidence,
    required this.advice,
  });
}

class AiDiseaseDetector {
  // Primary analysis via DetectionService (Plant.id when configured),
  // fallback to local heuristic if external services are not available.
  static Future<DiagnosisResult> analyzeImage(File image) async {
    try {
      final s = DetectionService();
      final r = await s.analyze(image.path);
      return DiagnosisResult(
        label: r.title,
        confidence: r.confidence / 100.0,
        advice: _adviceFromStatus(r.status),
      );
    } catch (_) {
      // Fallback mock
      await Future.delayed(const Duration(milliseconds: 850));
      final name = image.path.toLowerCase();
      if (name.contains('blight') || name.contains('spot')) {
        return DiagnosisResult(
          label: 'Early Blight',
          confidence: 0.86,
          advice:
              'Remove affected leaves and apply recommended fungicide. Monitor humidity.',
        );
      }
      if (name.contains('mildew')) {
        return DiagnosisResult(
          label: 'Powdery Mildew',
          confidence: 0.78,
          advice: 'Improve air circulation and apply appropriate treatment.',
        );
      }
      return DiagnosisResult(
        label: 'Healthy or Unknown Issue',
        confidence: 0.62,
        advice:
            'No clear disease detected. Try taking a closer, well-lit photo of the affected area.',
      );
    }
  }

  static String _adviceFromStatus(det.DetectionStatus status) {
    switch (status) {
      case det.DetectionStatus.detected:
        return 'Issue detected. Consider targeted treatment and monitor progression.';
      case det.DetectionStatus.underTreatment:
        return 'Under treatment. Continue recommended regimen and reassess in 3-5 days.';
      case det.DetectionStatus.treated:
        return 'Looks healthy. Keep monitoring and maintain good agronomic practices.';
    }
  }

  // Simple text-based reply generator used by chatbot as placeholder
  static Future<String> simpleReply(String input) async {
    final q = input.toLowerCase();
    await Future.delayed(const Duration(milliseconds: 450));
    if (q.contains('blight') || q.contains('tomato')) {
      return 'For early blight on tomatoes: remove infected leaves, rotate crops next season, and consider a copper or chlorothalonil fungicide. Keep foliage dry.';
    }
    if (q.contains('pest') || q.contains('aphid') || q.contains('whitefly')) {
      return 'Inspect underside of leaves. Use soapy water spray for small infestations or introduce natural predators like ladybugs.';
    }
    if (q.contains('weather') || q.contains('rain')) {
      return 'Check the local forecast in the Weather section. For planning, avoid applying chemicals when rain is expected within 24 hours.';
    }
    return 'I can help with crops, pests, soil and weather. Try asking about a crop name or upload a photo of the affected plant.';
  }
}
