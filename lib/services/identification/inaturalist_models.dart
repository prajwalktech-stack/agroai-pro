class INatTaxon {
  final int id;
  final String name; // scientific name
  final String? commonName;
  final String? iconicTaxonName;
  final String? defaultImageUrl;

  INatTaxon({
    required this.id,
    required this.name,
    this.commonName,
    this.iconicTaxonName,
    this.defaultImageUrl,
  });

  factory INatTaxon.fromJson(Map<String, dynamic> json) {
    final defaultImg =
        (json['default_photo'] as Map<String, dynamic>?)?['medium_url']
            as String?;
    return INatTaxon(
      id: (json['id'] as num).toInt(),
      name: json['name'] as String? ?? 'Unknown',
      commonName: (json['preferred_common_name'] as String?),
      iconicTaxonName: json['iconic_taxon_name'] as String?,
      defaultImageUrl: defaultImg,
    );
  }
}

class INatObservation {
  final int id;
  final INatTaxon? taxon;
  final DateTime? observedOn;
  final double? latitude;
  final double? longitude;

  INatObservation({
    required this.id,
    this.taxon,
    this.observedOn,
    this.latitude,
    this.longitude,
  });

  factory INatObservation.fromJson(Map<String, dynamic> json) {
    final taxonJson = json['taxon'] as Map<String, dynamic>?;
    DateTime? observed;
    final obsStr =
        json['observed_on_details']?['date'] as String? ??
        json['observed_on'] as String?;
    if (obsStr != null) {
      observed = DateTime.tryParse(obsStr);
    }
    final lat = (json['geojson']?['coordinates'] is List)
        ? (json['geojson']['coordinates'][1] as num?)?.toDouble()
        : (json['location'] is String
              ? double.tryParse((json['location'] as String).split(',').first)
              : null);
    final lon = (json['geojson']?['coordinates'] is List)
        ? (json['geojson']['coordinates'][0] as num?)?.toDouble()
        : (json['location'] is String
              ? double.tryParse((json['location'] as String).split(',').last)
              : null);
    return INatObservation(
      id: (json['id'] as num).toInt(),
      taxon: taxonJson != null ? INatTaxon.fromJson(taxonJson) : null,
      observedOn: observed,
      latitude: lat,
      longitude: lon,
    );
  }
}
