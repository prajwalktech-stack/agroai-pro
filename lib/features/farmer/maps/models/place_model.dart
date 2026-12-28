import 'package:google_maps_flutter/google_maps_flutter.dart';

/// Place model from Google Places API
class Place {
  final String placeId;
  final String name;
  final String? address;
  final LatLng location;
  final double? rating;
  final int? userRatingsTotal;
  final List<String> types;
  final bool isOpen;
  final String? photoReference;
  final String? vicinity;
  final int? priceLevel;

  const Place({
    required this.placeId,
    required this.name,
    this.address,
    required this.location,
    this.rating,
    this.userRatingsTotal,
    this.types = const [],
    this.isOpen = false,
    this.photoReference,
    this.vicinity,
    this.priceLevel,
  });

  factory Place.fromJson(Map<String, dynamic> json) {
    final geometry = json['geometry'] as Map<String, dynamic>;
    final locationData = geometry['location'] as Map<String, dynamic>;

    final photos = json['photos'] as List<dynamic>?;
    String? photoRef;
    if (photos != null && photos.isNotEmpty) {
      photoRef = photos[0]['photo_reference'] as String?;
    }

    final openingHours = json['opening_hours'] as Map<String, dynamic>?;

    return Place(
      placeId: json['place_id'] as String,
      name: json['name'] as String,
      address: json['formatted_address'] as String?,
      location: LatLng(
        locationData['lat'] as double,
        locationData['lng'] as double,
      ),
      rating: (json['rating'] as num?)?.toDouble(),
      userRatingsTotal: json['user_ratings_total'] as int?,
      types: (json['types'] as List<dynamic>?)?.cast<String>() ?? [],
      isOpen: openingHours?['open_now'] as bool? ?? false,
      photoReference: photoRef,
      vicinity: json['vicinity'] as String?,
      priceLevel: json['price_level'] as int?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'place_id': placeId,
      'name': name,
      'formatted_address': address,
      'geometry': {
        'location': {'lat': location.latitude, 'lng': location.longitude},
      },
      'rating': rating,
      'user_ratings_total': userRatingsTotal,
      'types': types,
      'opening_hours': {'open_now': isOpen},
      'vicinity': vicinity,
      'price_level': priceLevel,
    };
  }

  String get displayAddress => vicinity ?? address ?? 'No address';

  String get displayRating {
    if (rating == null) return 'No rating';
    return '${rating!.toStringAsFixed(1)} ⭐ ($userRatingsTotal reviews)';
  }

  String get primaryType {
    if (types.isEmpty) return 'Place';
    return types.first.replaceAll('_', ' ').toUpperCase();
  }
}

/// Autocomplete prediction model
class AutocompletePrediction {
  final String placeId;
  final String description;
  final String mainText;
  final String secondaryText;
  final List<String> types;

  const AutocompletePrediction({
    required this.placeId,
    required this.description,
    required this.mainText,
    required this.secondaryText,
    this.types = const [],
  });

  factory AutocompletePrediction.fromJson(Map<String, dynamic> json) {
    final structuredFormatting =
        json['structured_formatting'] as Map<String, dynamic>?;

    return AutocompletePrediction(
      placeId: json['place_id'] as String,
      description: json['description'] as String,
      mainText: structuredFormatting?['main_text'] as String? ?? '',
      secondaryText: structuredFormatting?['secondary_text'] as String? ?? '',
      types: (json['types'] as List<dynamic>?)?.cast<String>() ?? [],
    );
  }
}

/// Detailed place information
class PlaceDetails {
  final String placeId;
  final String name;
  final String? formattedAddress;
  final String? phoneNumber;
  final String? website;
  final LatLng location;
  final double? rating;
  final int? userRatingsTotal;
  final List<String> types;
  final OpeningHoursDetail? openingHours;
  final List<PlacePhoto> photos;
  final int? priceLevel;

  const PlaceDetails({
    required this.placeId,
    required this.name,
    this.formattedAddress,
    this.phoneNumber,
    this.website,
    required this.location,
    this.rating,
    this.userRatingsTotal,
    this.types = const [],
    this.openingHours,
    this.photos = const [],
    this.priceLevel,
  });

  factory PlaceDetails.fromJson(Map<String, dynamic> json) {
    final geometry = json['geometry'] as Map<String, dynamic>;
    final locationData = geometry['location'] as Map<String, dynamic>;

    final photosData = json['photos'] as List<dynamic>?;
    final photos =
        photosData
            ?.map((p) => PlacePhoto.fromJson(p as Map<String, dynamic>))
            .toList() ??
        [];

    final openingHoursData = json['opening_hours'] as Map<String, dynamic>?;
    OpeningHoursDetail? openingHours;
    if (openingHoursData != null) {
      openingHours = OpeningHoursDetail.fromJson(openingHoursData);
    }

    return PlaceDetails(
      placeId: json['place_id'] as String? ?? '',
      name: json['name'] as String,
      formattedAddress: json['formatted_address'] as String?,
      phoneNumber: json['formatted_phone_number'] as String?,
      website: json['website'] as String?,
      location: LatLng(
        locationData['lat'] as double,
        locationData['lng'] as double,
      ),
      rating: (json['rating'] as num?)?.toDouble(),
      userRatingsTotal: json['user_ratings_total'] as int?,
      types: (json['types'] as List<dynamic>?)?.cast<String>() ?? [],
      openingHours: openingHours,
      photos: photos,
      priceLevel: json['price_level'] as int?,
    );
  }

  String get displayRating {
    if (rating == null) return 'No rating';
    return '${rating!.toStringAsFixed(1)} ⭐';
  }

  String get displayPriceLevel {
    if (priceLevel == null) return 'Price not available';
    return '₹' * priceLevel!;
  }
}

/// Opening hours detail
class OpeningHoursDetail {
  final bool openNow;
  final List<String> weekdayText;

  const OpeningHoursDetail({
    required this.openNow,
    this.weekdayText = const [],
  });

  factory OpeningHoursDetail.fromJson(Map<String, dynamic> json) {
    return OpeningHoursDetail(
      openNow: json['open_now'] as bool? ?? false,
      weekdayText:
          (json['weekday_text'] as List<dynamic>?)?.cast<String>() ?? [],
    );
  }

  String get statusText => openNow ? 'Open Now' : 'Closed';
}

/// Place photo
class PlacePhoto {
  final int height;
  final int width;
  final String photoReference;

  const PlacePhoto({
    required this.height,
    required this.width,
    required this.photoReference,
  });

  factory PlacePhoto.fromJson(Map<String, dynamic> json) {
    return PlacePhoto(
      height: json['height'] as int,
      width: json['width'] as int,
      photoReference: json['photo_reference'] as String,
    );
  }
}
