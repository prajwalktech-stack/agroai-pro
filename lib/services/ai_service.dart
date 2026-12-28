import 'dart:convert';

import 'package:http/http.dart' as http;

/// Backend AI service facade.
///
/// IMPORTANT: Set [AiService.baseUrl] to your backend origin. All API keys and
/// third‑party provider logic must live on the server, not in the app.
class AiService {
  AiService._();

  /// Backend base URL. Leave empty for local/dev or tests to disable network.
  static const String baseUrl = '';

  static bool get isConfigured => baseUrl.isNotEmpty;

  /// Ask the backend AI for an answer.
  /// Backend endpoint: POST {baseUrl}/api/ai/ask
  /// Body: { prompt: string, imageBase64?: string }
  /// Response: { answer: string }
  static Future<String> ask({
    required String prompt,
    String? imageBase64,
  }) async {
    if (!isConfigured) {
      throw StateError('AI backend is not configured');
    }
    final uri = Uri.parse('$baseUrl/api/ai/ask');
    final resp = await http.post(
      uri,
      headers: const {'Content-Type': 'application/json'},
      body: jsonEncode({
        'prompt': prompt,
        if (imageBase64 != null) 'image': imageBase64,
      }),
    );
    if (resp.statusCode < 200 || resp.statusCode >= 300) {
      throw Exception('AI ask failed: ${resp.statusCode} ${resp.body}');
    }
    final m = jsonDecode(resp.body) as Map<String, dynamic>;
    return (m['answer'] as String?)?.trim().isNotEmpty == true
        ? m['answer'] as String
        : resp.body;
  }

  /// Analyze a plant photo on the backend (e.g., using Plant.id or Google Vision).
  /// Backend endpoint: POST {baseUrl}/api/vision/analyze
  /// Body: { image: base64String }
  /// Response example:
  /// {
  ///   "labels": [{"name": "leaf", "score": 0.98}],
  ///   "diseases": [
  ///     {"name": "Powdery mildew", "probability": 0.83,
  ///      "symptoms": ["white powdery spots"],
  ///      "treatments": ["remove leaves", "potassium bicarbonate 1% weekly"]}
  ///   ]
  /// }
  static Future<VisionResult> analyze({required String imageBase64}) async {
    if (!isConfigured) {
      throw StateError('Vision backend is not configured');
    }
    final uri = Uri.parse('$baseUrl/api/vision/analyze');
    final resp = await http.post(
      uri,
      headers: const {'Content-Type': 'application/json'},
      body: jsonEncode({'image': imageBase64}),
    );
    if (resp.statusCode < 200 || resp.statusCode >= 300) {
      throw Exception('Vision analyze failed: ${resp.statusCode} ${resp.body}');
    }
    final m = jsonDecode(resp.body) as Map<String, dynamic>;
    return VisionResult.fromJson(m);
  }
}

class VisionResult {
  final List<VisionLabel> labels;
  final List<VisionDisease> diseases;
  VisionResult({this.labels = const [], this.diseases = const []});
  factory VisionResult.fromJson(Map<String, dynamic> m) {
    final labels = ((m['labels'] as List?) ?? const [])
        .whereType<Map>()
        .map((e) => VisionLabel.fromJson(e.cast<String, dynamic>()))
        .toList();
    final diseases = ((m['diseases'] as List?) ?? const [])
        .whereType<Map>()
        .map((e) => VisionDisease.fromJson(e.cast<String, dynamic>()))
        .toList();
    return VisionResult(labels: labels, diseases: diseases);
  }
}

class VisionLabel {
  final String name;
  final double score; // 0..1
  VisionLabel({required this.name, required this.score});
  factory VisionLabel.fromJson(Map<String, dynamic> m) => VisionLabel(
    name: (m['name'] ?? '').toString(),
    score: (m['score'] as num?)?.toDouble() ?? 0,
  );
}

class VisionDisease {
  final String name;
  final double probability; // 0..1
  final List<String> symptoms;
  final List<String> treatments;
  VisionDisease({
    required this.name,
    required this.probability,
    this.symptoms = const [],
    this.treatments = const [],
  });
  factory VisionDisease.fromJson(Map<String, dynamic> m) => VisionDisease(
    name: (m['name'] ?? '').toString(),
    probability: (m['probability'] as num?)?.toDouble() ?? 0,
    symptoms: ((m['symptoms'] as List?) ?? const [])
        .map((e) => e.toString())
        .toList(),
    treatments: ((m['treatments'] as List?) ?? const [])
        .map((e) => e.toString())
        .toList(),
  );
}
