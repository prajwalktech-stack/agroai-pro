import 'dart:convert';
// Import File only; avoid HttpException to keep web compatibility
import 'dart:io' show File;
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import 'plant_id_config.dart';
import 'plant_id_models.dart';

class PlantIdService {
  final http.Client _client;
  PlantIdService({http.Client? client}) : _client = client ?? http.Client();

  bool get isConfigured => PlantIdConfig.apiKey.isNotEmpty;

  Future<PlantIdResponse> identifyPlant(
    File image, {
    bool includeHealth = true,
  }) async {
    final bytes = await image.readAsBytes();
    return identifyBytes(bytes, includeHealth: includeHealth);
  }

  Future<PlantIdResponse> identifyBytes(
    Uint8List bytes, {
    bool includeHealth = true,
  }) async {
    final b64 = base64Encode(bytes);
    // Normalize base URL to support both 'https://api.plant.id/v3' and
    // accidental 'https://plant.id/api/v3' forms.
    String base = PlantIdConfig.baseUrl.trim();
    if (base.endsWith('/')) base = base.substring(0, base.length - 1);
    if (base.startsWith('https://plant.id/api/')) {
      base = base.replaceFirst(
        'https://plant.id/api/',
        'https://api.plant.id/',
      );
    } else if (base.startsWith('http://plant.id/api/')) {
      base = base.replaceFirst('http://plant.id/api/', 'https://api.plant.id/');
    }
    // Prefer health_assessment for disease/pest detection flows
    final primaryPath = includeHealth ? 'health_assessment' : 'identify';
    final fallbackPath = includeHealth ? 'identify' : 'health_assessment';
    final primaryUri = Uri.parse('$base/$primaryPath');

    // Build request bodies tailored to each endpoint
    final identifyBody = <String, dynamic>{
      'images': ['data:image/jpeg;base64,$b64'],
      'similar_images': true,
      'latitude': null,
      'longitude': null,
      'datetime': null,
      // Use supported modifiers
      'modifiers': ['classification_level=species', 'similar_images=true'],
      'plant_details': [
        'common_names',
        'url',
        'wiki_description',
        'taxonomy',
        'synonyms',
      ],
    };
    final healthBody = <String, dynamic>{
      'images': ['data:image/jpeg;base64,$b64'],
      // Use supported modifiers for health assessment
      'modifiers': ['health=all', 'similar_images=true', 'symptoms=true'],
      // Request details about detected diseases
      'disease_details': ['url', 'description'],
    };

    final headers = <String, String>{
      'Content-Type': 'application/json',
      'Accept': 'application/json',
      'Api-Key': PlantIdConfig.apiKey,
    };

    // First attempt: primary endpoint
    final resp = await _client.post(
      primaryUri,
      headers: headers,
      body: jsonEncode(
        primaryPath == 'health_assessment' ? healthBody : identifyBody,
      ),
    );
    if (resp.statusCode >= 200 && resp.statusCode < 300) {
      return PlantIdResponse.decode(resp.body);
    }

    // If 404, try the fallback endpoint (helps when base URL is correct but path differs)
    if (resp.statusCode == 404) {
      final fallbackUri = Uri.parse('$base/$fallbackPath');
      final resp2 = await _client.post(
        fallbackUri,
        headers: headers,
        body: jsonEncode(
          fallbackPath == 'health_assessment' ? healthBody : identifyBody,
        ),
      );
      if (resp2.statusCode >= 200 && resp2.statusCode < 300) {
        return PlantIdResponse.decode(resp2.body);
      }
      final hint =
          ' API endpoint not found. If you overrode PLANT_ID_API_BASE_URL, '
          'ensure it is https://api.plant.id/v3 (not https://plant.id/api/v3).';
      throw Exception(
        'Plant.id error: 404 ${resp.body} | tried=${primaryUri.path} then ${fallbackUri.path} | url=$base.$hint',
      );
    }

    // Other errors
    throw Exception(
      'Plant.id error: ${resp.statusCode} ${resp.body} | url=${primaryUri.toString()}',
    );
  }
}
