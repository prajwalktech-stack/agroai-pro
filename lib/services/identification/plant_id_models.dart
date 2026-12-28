import 'dart:convert';

class PlantIdSuggestion {
  final String name; // scientific name
  final String? commonName;
  final double probability;
  final String? wikiUrl;
  final List<String> similarImages;
  final String? wikiDescription;
  final Map<String, String>? taxonomy; // kingdom->..., phylum->..., etc.

  PlantIdSuggestion({
    required this.name,
    required this.probability,
    this.commonName,
    this.wikiUrl,
    this.similarImages = const [],
    this.wikiDescription,
    this.taxonomy,
  });

  factory PlantIdSuggestion.fromJson(Map<String, dynamic> json) {
    final name =
        (json['name'] as String?) ??
        (json['plant_name'] as String?) ??
        'Unknown';
    final prob =
        (json['probability'] as num?)?.toDouble() ??
        (json['score'] as num?)?.toDouble() ??
        0.0;
    final details = json['details'] as Map<String, dynamic>?;
    final common = details?['common_names'] is List
        ? (details!['common_names'] as List).cast<String>().firstOrNull
        : (json['common_name'] as String?);
    final wiki = details?['url'] as String? ?? json['wiki_url'] as String?;
    final wikiDesc =
        (details?['wiki_description'] as Map<String, dynamic>?)?['value']
            as String?;
    final tax = details?['taxonomy'] is Map<String, dynamic>
        ? (details!['taxonomy'] as Map<String, dynamic>).map(
            (k, v) => MapEntry(k.toString(), v?.toString() ?? ''),
          )
        : null;
    final images =
        (json['similar_images'] as List?)
            ?.map((e) => (e as Map<String, dynamic>)['url'] as String? ?? '')
            .whereType<String>()
            .toList() ??
        const [];
    return PlantIdSuggestion(
      name: name,
      probability: prob,
      commonName: common,
      wikiUrl: wiki,
      similarImages: images,
      wikiDescription: wikiDesc,
      taxonomy: tax,
    );
  }
}

class PlantIdResponse {
  final String id;
  final List<PlantIdSuggestion> suggestions;
  final String? healthStatus; // for disease endpoint
  final List<String> diseases; // names
  final List<PlantIdDisease> diseaseDetails;

  PlantIdResponse({
    required this.id,
    required this.suggestions,
    this.healthStatus,
    this.diseases = const [],
    this.diseaseDetails = const [],
  });

  factory PlantIdResponse.fromJson(Map<String, dynamic> json) {
    final id = (json['id'] ?? json['request_id'] ?? '').toString();
    final suggestions = (json['suggestions'] as List? ?? const [])
        .map((e) => PlantIdSuggestion.fromJson((e as Map<String, dynamic>)))
        .toList();
    final health =
        (json['health_assessment'] as Map<String, dynamic>?)?['is_healthy']
            ?.toString();
    final diseaseList =
        ((json['health_assessment'] as Map<String, dynamic>?)?['diseases']
                as List?)
            ?.map((e) => (e as Map<String, dynamic>)['name'] as String? ?? '')
            .where((e) => e.isNotEmpty)
            .toList() ??
        const [];
    final diseaseDetails =
        ((json['health_assessment'] as Map<String, dynamic>?)?['diseases']
                as List?)
            ?.map((e) => PlantIdDisease.fromJson(e as Map<String, dynamic>))
            .toList() ??
        const <PlantIdDisease>[];
    return PlantIdResponse(
      id: id,
      suggestions: suggestions,
      healthStatus: health,
      diseases: diseaseList,
      diseaseDetails: diseaseDetails,
    );
  }

  static PlantIdResponse decode(String body) =>
      PlantIdResponse.fromJson(jsonDecode(body) as Map<String, dynamic>);
}

class PlantIdDisease {
  final String name;
  final double probability;
  final String? wikiUrl;
  final String? description;

  PlantIdDisease({
    required this.name,
    required this.probability,
    this.wikiUrl,
    this.description,
  });

  factory PlantIdDisease.fromJson(Map<String, dynamic> json) {
    final details = json['details'] as Map<String, dynamic>?;
    return PlantIdDisease(
      name: (json['name'] as String?) ?? 'Unknown',
      probability: (json['probability'] as num?)?.toDouble() ?? 0.0,
      wikiUrl: (details?['url'] as String?) ?? (json['wiki_url'] as String?),
      description:
          (details?['description'] as String?) ??
          (details?['local_name'] as String?),
    );
  }
}

extension FirstOrNull<T> on List<T> {
  T? get firstOrNull => isEmpty ? null : first;
}
