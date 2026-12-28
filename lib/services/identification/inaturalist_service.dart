import 'dart:convert';
import 'dart:io' show HttpException;
import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart' as http_parser;
import 'package:shared_preferences/shared_preferences.dart';

import 'inaturalist_models.dart';

class INaturalistService {
  final http.Client _client;
  INaturalistService({http.Client? client}) : _client = client ?? http.Client();

  static const _base = 'https://api.inaturalist.org/v1';
  static final Map<String, List<dynamic>> _cache = {};
  static String _key(Uri uri) => uri.toString();
  static const _prefsPrefix = 'inat_cache_';

  Future<void> _persistCache(String key, List<dynamic> jsonList) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_prefsPrefix + key, jsonEncode(jsonList));
    } catch (_) {}
  }

  Future<List<dynamic>?> _loadPersisted(String key) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final s = prefs.getString(_prefsPrefix + key);
      if (s == null) return null;
      final data = jsonDecode(s) as List<dynamic>;
      return data;
    } catch (_) {
      return null;
    }
  }

  Future<List<INatTaxon>> searchTaxa(String query, {int perPage = 10}) async {
    final uri = Uri.parse(
      '$_base/taxa?q=${Uri.encodeQueryComponent(query)}&per_page=$perPage',
    );
    final k = _key(uri);
    if (_cache.containsKey(k)) {
      return (_cache[k] as List)
          .map((e) => INatTaxon.fromJson(e as Map<String, dynamic>))
          .toList();
    }
    final persisted = await _loadPersisted(k);
    if (persisted != null) {
      _cache[k] = persisted;
      return persisted
          .map((e) => INatTaxon.fromJson(e as Map<String, dynamic>))
          .toList();
    }
    final resp = await _client.get(
      uri,
      headers: {'Accept': 'application/json'},
    );
    if (resp.statusCode != 200) {
      throw HttpException('iNaturalist taxa error: ${resp.statusCode}');
    }
    final json = jsonDecode(resp.body) as Map<String, dynamic>;
    final raw = (json['results'] as List? ?? const []);
    _cache[k] = raw;
    // Fire-and-forget cache persist
    // ignore: discarded_futures
    _persistCache(k, raw);
    final results = raw
        .map((e) => INatTaxon.fromJson(e as Map<String, dynamic>))
        .toList();
    return results;
  }

  Future<List<INatObservation>> nearbyObservations({
    required double latitude,
    required double longitude,
    int perPage = 20,
    String? taxonName,
    List<int>? taxonIds, // allow filtering specific taxa (e.g., pests)
    int? radiusKm,
  }) async {
    final params = <String, String>{
      'lat': latitude.toString(),
      'lng': longitude.toString(),
      'per_page': perPage.toString(),
      'order_by': 'observed_on',
      'order': 'desc',
    };
    if (taxonName != null && taxonName.isNotEmpty) {
      params['taxon_name'] = taxonName;
    }
    if (taxonIds != null && taxonIds.isNotEmpty) {
      params['taxon_id'] = taxonIds.join(',');
    }
    if (radiusKm != null && radiusKm > 0) {
      params['radius'] = radiusKm.toString();
    }
    final uri = Uri.parse(
      '$_base/observations',
    ).replace(queryParameters: params);
    final k = _key(uri);
    if (_cache.containsKey(k)) {
      return (_cache[k] as List)
          .map((e) => INatObservation.fromJson(e as Map<String, dynamic>))
          .toList();
    }
    final persisted = await _loadPersisted(k);
    if (persisted != null) {
      _cache[k] = persisted;
      return persisted
          .map((e) => INatObservation.fromJson(e as Map<String, dynamic>))
          .toList();
    }
    final resp = await _client.get(
      uri,
      headers: {'Accept': 'application/json'},
    );
    if (resp.statusCode != 200) {
      throw HttpException('iNaturalist observations error: ${resp.statusCode}');
    }
    final json = jsonDecode(resp.body) as Map<String, dynamic>;
    final raw = (json['results'] as List? ?? const []);
    _cache[k] = raw;
    // Fire-and-forget cache persist
    // ignore: discarded_futures
    _persistCache(k, raw);
    final results = raw
        .map((e) => INatObservation.fromJson(e as Map<String, dynamic>))
        .toList();
    return results;
  }

  static String taxonWebUrl(int taxonId) =>
      'https://www.inaturalist.org/taxa/$taxonId';

  // Placeholder for iNaturalist Computer Vision upload/identify flow.
  // iNaturalist CV typically requires posting to their inference service
  // with an image and receiving taxon predictions. Auth/scopes may apply.
  // Implementing the full flow would require a separate endpoint and token.
  Future<List<INatTaxon>> identifyImageBytes(
    Uint8List bytes, {
    String? token,
    int perPage = 5,
  }) async {
    // See iNaturalist API docs: /v1/computervision/score_image
    // We'll upload as multipart with field name 'image' and optional per_page
    final uri = Uri.parse(
      '$_base/computervision/score_image?per_page=$perPage',
    );
    final req = http.MultipartRequest('POST', uri);
    req.headers['Accept'] = 'application/json';
    if (token != null && token.isNotEmpty) {
      req.headers['Authorization'] = 'Bearer $token';
    }
    req.files.add(
      http.MultipartFile.fromBytes(
        'image',
        bytes,
        filename: 'photo.jpg',
        contentType: http_parser.MediaType('image', 'jpeg'),
      ),
    );
    final respStream = await _client.send(req);
    final resp = await http.Response.fromStream(respStream);
    if (resp.statusCode != 200) {
      throw HttpException(
        'iNaturalist CV error: ${resp.statusCode} ${resp.body}',
      );
    }
    final json = jsonDecode(resp.body) as Map<String, dynamic>;
    final results = (json['results'] as List? ?? const [])
        .cast<Map>()
        .map((e) => e['taxon'] as Map<String, dynamic>?)
        .where((t) => t != null)
        .cast<Map<String, dynamic>>()
        .map((t) => INatTaxon.fromJson(t))
        .toList();
    return results;
  }
}
