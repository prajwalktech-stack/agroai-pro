import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config.dart';

class NDVIRecord {
  final DateTime date;
  final double ndvi;
  NDVIRecord(this.date, this.ndvi);
}

class SoilMoistureRecord {
  final DateTime date;
  final double volumetricWaterContent; // m3/m3
  SoilMoistureRecord(this.date, this.volumetricWaterContent);
}

class AgroMonitoringService {
  static const _base = 'https://api.agromonitoring.com/agro/1.0';
  String get _key => AppConfig.agroMonitoringApiKey;

  // Create a polygon (GeoJSON) and return its id.
  // geoJson: {"type":"Feature","properties":{},"geometry":{"type":"Polygon","coordinates":[[[lon,lat], ...]]}}
  Future<String> createPolygon(Map<String, dynamic> geoJson) async {
    if (_key.isEmpty) {
      throw StateError(
        'AgroMonitoring API key missing. Pass --dart-define=AGROMONITORING_API_KEY=...',
      );
    }
    final uri = Uri.parse('$_base/polygons?appid=$_key');
    final res = await http.post(
      uri,
      headers: {'Content-Type': 'application/json'},
      body: json.encode(geoJson),
    );
    if (res.statusCode != 200 && res.statusCode != 201) {
      throw Exception(
        'AgroMonitoring create polygon failed: ${res.statusCode} ${res.body}',
      );
    }
    final m = json.decode(res.body) as Map<String, dynamic>;
    return (m['id'] ?? m['_id']) as String;
  }

  Future<List<Map<String, dynamic>>> listPolygons() async {
    if (_key.isEmpty) {
      throw StateError(
        'AgroMonitoring API key missing. Pass --dart-define=AGROMONITORING_API_KEY=...',
      );
    }
    final uri = Uri.parse('$_base/polygons?appid=$_key');
    final res = await http.get(uri);
    if (res.statusCode != 200) {
      throw Exception('AgroMonitoring list polygons failed: ${res.statusCode}');
    }
    final list = json.decode(res.body) as List;
    return list.cast<Map<String, dynamic>>();
  }

  // Example: NDVI for polygon within date range
  Future<List<NDVIRecord>> fetchNdvi({
    required String polygonId,
    required DateTime from,
    required DateTime to,
  }) async {
    if (_key.isEmpty) {
      throw StateError(
        'AgroMonitoring API key missing. Pass --dart-define=AGROMONITORING_API_KEY=...',
      );
    }
    final fromSec = (from.millisecondsSinceEpoch / 1000).floor();
    final toSec = (to.millisecondsSinceEpoch / 1000).floor();
    final uri = Uri.parse(
      '$_base/ndvi/history?polyid=$polygonId&start=$fromSec&end=$toSec&appid=$_key',
    );
    final res = await http.get(uri);
    if (res.statusCode != 200) {
      throw Exception('AgroMonitoring NDVI failed: ${res.statusCode}');
    }
    final list = json.decode(res.body) as List;
    return list
        .cast<Map<String, dynamic>>()
        .map(
          (m) => NDVIRecord(
            DateTime.fromMillisecondsSinceEpoch(
              (m['dt'] as int) * 1000,
              isUtc: true,
            ).toLocal(),
            (m['mean'] as num).toDouble(),
          ),
        )
        .toList();
  }

  // Example: soil moisture history for polygon
  Future<List<SoilMoistureRecord>> fetchSoilMoisture({
    required String polygonId,
    required DateTime from,
    required DateTime to,
  }) async {
    if (_key.isEmpty) {
      throw StateError(
        'AgroMonitoring API key missing. Pass --dart-define=AGROMONITORING_API_KEY=...',
      );
    }
    final fromSec = (from.millisecondsSinceEpoch / 1000).floor();
    final toSec = (to.millisecondsSinceEpoch / 1000).floor();
    final uri = Uri.parse(
      '$_base/soil/history?polyid=$polygonId&start=$fromSec&end=$toSec&appid=$_key',
    );
    final res = await http.get(uri);
    if (res.statusCode != 200) {
      throw Exception('AgroMonitoring soil failed: ${res.statusCode}');
    }
    final list = json.decode(res.body) as List;
    return list
        .cast<Map<String, dynamic>>()
        .map(
          (m) => SoilMoistureRecord(
            DateTime.fromMillisecondsSinceEpoch(
              (m['dt'] as int) * 1000,
              isUtc: true,
            ).toLocal(),
            (m['moisture'] as num).toDouble(),
          ),
        )
        .toList();
  }
}
