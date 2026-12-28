import 'dart:convert';
import 'package:http/http.dart' as http;
import 'config.dart';

/// Google Maps Geocoding API service for accurate location detection
class GoogleGeocodingService {
  static const String _baseUrl =
      'https://maps.googleapis.com/maps/api/geocode/json';

  /// Reverse geocode: Convert lat/lon to address
  static Future<Map<String, dynamic>?> reverseGeocode({
    required double lat,
    required double lon,
  }) async {
    try {
      final url = Uri.parse(
        '$_baseUrl?latlng=$lat,$lon&key=${AppConfig.googleMapsApiKey}',
      );

      final response = await http.get(url);

      if (response.statusCode == 200) {
        final data = json.decode(response.body);

        if (data['status'] == 'OK' && data['results'] != null) {
          final results = data['results'] as List;
          if (results.isEmpty) return null;

          final result = results.first;
          final components = result['address_components'] as List;

          // Parse address components
          String? village;
          String? subLocality;
          String? locality;
          String? city;
          String? district;
          String? state;
          String? country;
          String? postalCode;

          for (var component in components) {
            final types = component['types'] as List;
            final name = component['long_name'] as String;

            if (types.contains('sublocality_level_1') ||
                types.contains('sublocality')) {
              subLocality = name;
            } else if (types.contains('locality')) {
              locality = name;
            } else if (types.contains('administrative_area_level_3')) {
              village = name;
            } else if (types.contains('administrative_area_level_2')) {
              district = name;
            } else if (types.contains('administrative_area_level_1')) {
              state = name;
            } else if (types.contains('country')) {
              country = name;
            } else if (types.contains('postal_code')) {
              postalCode = name;
            }
          }

          // Determine best city/village values
          city = locality ?? subLocality;
          village = subLocality ?? village ?? locality;

          return {
            'village': village ?? '',
            'city': city ?? '',
            'district': district ?? '',
            'state': state ?? '',
            'country': country ?? '',
            'postalCode': postalCode ?? '',
            'formattedAddress': result['formatted_address'] ?? '',
            'lat': lat,
            'lon': lon,
          };
        } else {
          throw Exception('Geocoding API error: ${data['status']}');
        }
      } else {
        throw Exception('HTTP ${response.statusCode}: ${response.body}');
      }
    } catch (e) {
      throw Exception('Google Geocoding failed: $e');
    }
  }

  /// Forward geocode: Convert address to lat/lon
  static Future<Map<String, dynamic>?> forwardGeocode({
    required String address,
  }) async {
    try {
      final url = Uri.parse(
        '$_baseUrl?address=${Uri.encodeComponent(address)}&key=${AppConfig.googleMapsApiKey}',
      );

      final response = await http.get(url);

      if (response.statusCode == 200) {
        final data = json.decode(response.body);

        if (data['status'] == 'OK' && data['results'] != null) {
          final results = data['results'] as List;
          if (results.isEmpty) return null;

          final result = results.first;
          final location = result['geometry']['location'];

          return {
            'lat': location['lat'],
            'lon': location['lng'],
            'formattedAddress': result['formatted_address'],
          };
        } else {
          throw Exception('Geocoding API error: ${data['status']}');
        }
      } else {
        throw Exception('HTTP ${response.statusCode}: ${response.body}');
      }
    } catch (e) {
      throw Exception('Google Geocoding failed: $e');
    }
  }
}
