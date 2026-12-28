import 'dart:convert';

enum DetectionStatus { treated, underTreatment, detected }

class DetectionResult {
  final String id;
  final String title; // e.g., "Tomato - Aphids"
  final int confidence; // 0-100
  final DetectionStatus status;
  final DateTime timestamp;
  final String? imagePath; // optional local path for preview
  // Optional metadata bag for provider-specific data (e.g., Plant.id details)
  final Map<String, dynamic>? meta;

  const DetectionResult({
    required this.id,
    required this.title,
    required this.confidence,
    required this.status,
    required this.timestamp,
    this.imagePath,
    this.meta,
  });

  DetectionResult copyWith({
    String? id,
    String? title,
    int? confidence,
    DetectionStatus? status,
    DateTime? timestamp,
    String? imagePath,
    Map<String, dynamic>? meta,
  }) => DetectionResult(
    id: id ?? this.id,
    title: title ?? this.title,
    confidence: confidence ?? this.confidence,
    status: status ?? this.status,
    timestamp: timestamp ?? this.timestamp,
    imagePath: imagePath ?? this.imagePath,
    meta: meta ?? this.meta,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'confidence': confidence,
    'status': status.name,
    'timestamp': timestamp.toIso8601String(),
    'imagePath': imagePath,
    'meta': meta,
  };

  static DetectionResult fromJson(Map<String, dynamic> json) => DetectionResult(
    id: json['id'] as String,
    title: json['title'] as String,
    confidence: json['confidence'] as int,
    status: DetectionStatus.values.firstWhere(
      (e) => e.name == json['status'],
      orElse: () => DetectionStatus.detected,
    ),
    timestamp: DateTime.parse(json['timestamp'] as String),
    imagePath: json['imagePath'] as String?,
    meta: json['meta'] as Map<String, dynamic>?,
  );

  static String encodeList(List<DetectionResult> list) =>
      jsonEncode(list.map((e) => e.toJson()).toList());
  static List<DetectionResult> decodeList(String raw) {
    final data = jsonDecode(raw) as List<dynamic>;
    return data.cast<Map<String, dynamic>>().map(fromJson).toList();
  }
}
