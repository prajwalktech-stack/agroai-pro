import 'dart:convert';
import 'dart:developer' as developer;

import 'package:http/http.dart' as http;
import 'package:google_maps_flutter/google_maps_flutter.dart';
import '../../../../services/cost/cost_controls.dart';
import '../../../../services/cost/persistent_cache.dart';
import '../../../../services/cost/usage_limiter.dart';

import '../models/place_model.dart';
import '../../../../services/config.dart';

/// Google Places API Service
/// Provides nearby search, text search, place details, and autocomplete
class GooglePlacesService {
  static const String _baseUrl = 'https://maps.googleapis.com/maps/api/place';
  static const String _apiKey = AppConfig.googleMapsApiKey;

  /// Search for places using text query (like "nearby cow hospital", "ATM near me")
  /// This is the main search method - works like Google Maps search bar
  Future<List<Place>> searchPlaces({
    required String query,
    required LatLng location,
    int radius = 5000, // 5km default
    String? type, // restaurant, hospital, atm, store, etc.
  }) async {
    try {
      final cacheKey =
          'text:$query:${location.latitude},${location.longitude}:$radius:${type ?? ''}';
      final persisted = await PersistentCache.get('maps_places', cacheKey);
      if (persisted != null) {
        final list = (json.decode(persisted) as List)
            .cast<Map<String, dynamic>>()
            .map((json) => Place.fromJson(json))
            .toList();
        return list;
      }

      final allowed = await UsageLimiter.canUse(
        'maps',
        CostControls.dailyMapsRequests,
      );
      if (!allowed) return const [];

      final url = Uri.parse('$_baseUrl/textsearch/json').replace(
        queryParameters: {
          'query': query,
          'location': '${location.latitude},${location.longitude}',
          'radius': radius.toString(),
          if (type != null) 'type': type,
          'key': _apiKey,
        },
      );

      developer.log('Searching places: $query');
      final response = await http.get(url);

      if (response.statusCode == 200) {
        final data = json.decode(response.body);

        if (data['status'] == 'OK' || data['status'] == 'ZERO_RESULTS') {
          final results = data['results'] as List<dynamic>? ?? [];
          final parsed = results.map((json) => Place.fromJson(json)).toList();
          await UsageLimiter.increment('maps');
          await PersistentCache.set(
            'maps_places',
            cacheKey,
            jsonEncode(results),
            ttl: Duration(minutes: CostControls.mapsCacheMinutes),
          );
          return parsed;
        } else {
          throw Exception('Places API error: ${data['status']}');
        }
      } else {
        throw Exception('HTTP error: ${response.statusCode}');
      }
    } catch (e) {
      developer.log('Error searching places: $e');
      rethrow;
    }
  }

  /// Search for nearby places by type (hospital, atm, restaurant, store, etc.)
  Future<List<Place>> searchNearbyPlaces({
    required LatLng location,
    int radius = 5000,
    String? type, // See Google Places API types
    String? keyword,
  }) async {
    try {
      final cacheKey =
          'nearby:${location.latitude},${location.longitude}:$radius:${type ?? ''}:${keyword ?? ''}';
      final persisted = await PersistentCache.get('maps_places', cacheKey);
      if (persisted != null) {
        final list = (json.decode(persisted) as List)
            .cast<Map<String, dynamic>>()
            .map((json) => Place.fromJson(json))
            .toList();
        return list;
      }

      final allowed = await UsageLimiter.canUse(
        'maps',
        CostControls.dailyMapsRequests,
      );
      if (!allowed) return const [];

      final url = Uri.parse('$_baseUrl/nearbysearch/json').replace(
        queryParameters: {
          'location': '${location.latitude},${location.longitude}',
          'radius': radius.toString(),
          if (type != null) 'type': type,
          if (keyword != null) 'keyword': keyword,
          'key': _apiKey,
        },
      );

      developer.log('Nearby search: type=$type, keyword=$keyword');
      final response = await http.get(url);

      if (response.statusCode == 200) {
        final data = json.decode(response.body);

        if (data['status'] == 'OK' || data['status'] == 'ZERO_RESULTS') {
          final results = data['results'] as List<dynamic>? ?? [];
          final parsed = results.map((json) => Place.fromJson(json)).toList();
          await UsageLimiter.increment('maps');
          await PersistentCache.set(
            'maps_places',
            cacheKey,
            jsonEncode(results),
            ttl: Duration(minutes: CostControls.mapsCacheMinutes),
          );
          return parsed;
        } else {
          throw Exception('Places API error: ${data['status']}');
        }
      } else {
        throw Exception('HTTP error: ${response.statusCode}');
      }
    } catch (e) {
      developer.log('Error in nearby search: $e');
      rethrow;
    }
  }

  /// Get autocomplete suggestions as user types
  Future<List<AutocompletePrediction>> getAutocompleteSuggestions({
    required String input,
    required LatLng location,
    int radius = 50000, // 50km for suggestions
  }) async {
    try {
      final cacheKey = 'auto:$input:${location.latitude},${location.longitude}:$radius';
      final persisted = await PersistentCache.get('maps_auto', cacheKey);
      if (persisted != null) {
        final predictions = (json.decode(persisted) as List)
            .cast<Map<String, dynamic>>()
            .map((json) => AutocompletePrediction.fromJson(json))
            .toList();
        return predictions;
      }

      final allowed = await UsageLimiter.canUse(
        'maps',
        CostControls.dailyMapsRequests,
      );
      if (!allowed) return const [];

      final url = Uri.parse('$_baseUrl/autocomplete/json').replace(
        queryParameters: {
          'input': input,
          'location': '${location.latitude},${location.longitude}',
          'radius': radius.toString(),
          'key': _apiKey,
        },
      );

      final response = await http.get(url);

      if (response.statusCode == 200) {
        final data = json.decode(response.body);

        if (data['status'] == 'OK' || data['status'] == 'ZERO_RESULTS') {
          final predictions = data['predictions'] as List<dynamic>? ?? [];
          final parsed = predictions
              .map((json) => AutocompletePrediction.fromJson(json))
              .toList();
          await UsageLimiter.increment('maps');
          await PersistentCache.set(
            'maps_auto',
            cacheKey,
            jsonEncode(predictions),
            ttl: Duration(minutes: CostControls.mapsCacheMinutes),
          );
          return parsed;
        } else {
          return [];
        }
      } else {
        return [];
      }
    } catch (e) {
      developer.log('Error in autocomplete: $e');
      return [];
    }
  }

  /// Get detailed information about a specific place
  Future<PlaceDetails?> getPlaceDetails(String placeId) async {
    try {
      final url = Uri.parse('$_baseUrl/details/json').replace(
        queryParameters: {
          'place_id': placeId,
          'fields':
              'name,formatted_address,formatted_phone_number,opening_hours,rating,user_ratings_total,geometry,photos,website,types,price_level',
          'key': _apiKey,
        },
      );

      developer.log('Fetching place details: $placeId');
      final response = await http.get(url);

      if (response.statusCode == 200) {
        final data = json.decode(response.body);

        if (data['status'] == 'OK') {
          return PlaceDetails.fromJson(data['result']);
        }
      }
      return null;
    } catch (e) {
      developer.log('Error fetching place details: $e');
      return null;
    }
  }

  /// Get photo URL for a place photo
  String getPhotoUrl(String photoReference, {int maxWidth = 400}) {
    return '$_baseUrl/photo?maxwidth=$maxWidth&photo_reference=$photoReference&key=$_apiKey';
  }

  /// Search with different categories
  Future<List<Place>> searchByCategory({
    required String category,
    required LatLng location,
    int radius = 5000,
  }) async {
    // Map common search terms to Google Places types
    final categoryMap = {
      'hospital': 'hospital',
      'cow hospital': 'veterinary_care',
      'veterinary': 'veterinary_care',
      'atm': 'atm',
      'bank': 'bank',
      'store': 'store',
      'agricultural store': 'store',
      'fertilizer shop': 'store',
      'restaurant': 'restaurant',
      'gas station': 'gas_station',
      'pharmacy': 'pharmacy',
      'market': 'supermarket',
      'mechanic': 'car_repair',
      'tractor repair': 'car_repair',
    };

    final type = categoryMap[category.toLowerCase()];

    if (type != null) {
      return searchNearbyPlaces(
        location: location,
        radius: radius,
        type: type,
        keyword: category,
      );
    } else {
      // Fallback to text search
      return searchPlaces(query: category, location: location, radius: radius);
    }
  }

  /// Search multiple categories at once
  Future<Map<String, List<Place>>> searchMultipleCategories({
    required List<String> categories,
    required LatLng location,
    int radius = 5000,
  }) async {
    final results = <String, List<Place>>{};

    for (final category in categories) {
      try {
        final places = await searchByCategory(
          category: category,
          location: location,
          radius: radius,
        );
        results[category] = places;
      } catch (e) {
        developer.log('Error searching category $category: $e');
        results[category] = [];
      }
    }

    return results;
  }
}

/// Common place types for quick access
class PlaceTypes {
  static const String hospital = 'hospital';
  static const String veterinaryCare = 'veterinary_care';
  static const String atm = 'atm';
  static const String bank = 'bank';
  static const String store = 'store';
  static const String restaurant = 'restaurant';
  static const String gasStation = 'gas_station';
  static const String pharmacy = 'pharmacy';
  static const String supermarket = 'supermarket';
  static const String carRepair = 'car_repair';
  static const String cafe = 'cafe';
  static const String school = 'school';
  static const String postOffice = 'post_office';
  static const String policeStation = 'police';

  static List<String> get agriculturalTypes => [
    veterinaryCare,
    store,
    carRepair,
    gasStation,
  ];
}
