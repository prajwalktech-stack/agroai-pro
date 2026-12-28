import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config.dart';
import 'sentinel_models.dart';

class SentinelNdviPoint {
  final DateTime date;
  final double ndvi;
  SentinelNdviPoint(this.date, this.ndvi);
}

/// Minimal Sentinel Hub Process API caller for NDVI time series over a point/bbox.
class SentinelHubService {
  static const _processUrl = 'https://services.sentinel-hub.com/api/v1/process';

  String get _token => AppConfig.sentinelHubToken;

  Future<List<SentinelNdviPoint>> ndviTimeSeries({
    required double lat,
    required double lon,
    required DateTime from,
    required DateTime to,
    String collection = 'S2L2A',
    bool includeLai = false,
    bool includeChlorophyll = false,
  }) async {
    if (_token.isEmpty) {
      throw StateError(
        'SENTINEL_HUB_TOKEN is missing. Provide --dart-define=SENTINEL_HUB_TOKEN=...',
      );
    }

    // Simple 100m buffer bbox around point
    final d = 0.001; // ~111m
    final bbox = [lon - d, lat - d, lon + d, lat + d];

    final evalscript = includeLai || includeChlorophyll
        ? r'''/*VERSION=3*/
function setup(){
  return {
    input: [{ bands: ["B08","B04","B03","B05","B8A"], units: "REFLECTANCE" }],
    output: [
      { id: "ndvi", bands: 1, sampleType: "FLOAT32" },
      { id: "lai", bands: 1, sampleType: "FLOAT32" },
      { id: "chl", bands: 1, sampleType: "FLOAT32" }
    ]
  };
}
function evaluatePixel(s){
  var ndvi = (s.B08 + s.B04) > 0 ? (s.B08 - s.B04) / (s.B08 + s.B04) : 0;
  // Simple NDVI-based LAI proxy (for quick visualization; not a validated biophysical model).
  var lai = Math.max(0, ndvi * 2.0);
  // Chlorophyll proxy using red-edge band ratio (CIrededge ~ B8A/B05 - 1).
  var chl = (s.B8A > 0 && s.B05 > 0) ? (s.B8A / s.B05 - 1.0) : 0;
  return { ndvi: [ndvi], lai: [lai], chl: [chl] };
}'''
        : r'''/*VERSION=3*/
function setup(){return{input:[{bands:["B08","B04"],units:"REFLECTANCE"}],output:[{id:"ndvi",bands:1,sampleType:"FLOAT32"}]}}
function evaluatePixel(s){var ndvi=(s.B08-s.B04)/(s.B08+s.B04);return{ndvi:[ndvi]}}''';

    final body = {
      'input': {
        'bounds': {'bbox': bbox},
        'data': [
          {
            'type': collection,
            'dataFilter': {
              'timeRange': {
                'from': from.toUtc().toIso8601String(),
                'to': to.toUtc().toIso8601String(),
              },
            },
          },
        ],
      },
      'evalscript': evalscript,
      'aggregation': {
        'timeRange': {
          'from': from.toUtc().toIso8601String(),
          'to': to.toUtc().toIso8601String(),
        },
        'aggregationInterval': {
          'of': 'P10D', // every 10 days
        },
        'resx': 10,
        'resy': 10,
      },
    };

    final res = await http.post(
      Uri.parse(_processUrl),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $_token',
      },
      body: json.encode(body),
    );
    if (res.statusCode != 200) {
      throw Exception(
        'SentinelHub process failed: ${res.statusCode} ${res.body}',
      );
    }
    final j = json.decode(res.body) as Map<String, dynamic>;
    final features = (j['data'] as List?) ?? const [];
    final out = <SentinelNdviPoint>[];
    for (final f in features.cast<Map<String, dynamic>>()) {
      final t = DateTime.parse(f['interval']['from']).toLocal();
      final vals =
          (f['outputs']?['ndvi']?['bands']?[0]?['stats']?['mean'] as num?)
              ?.toDouble();
      if (vals != null) out.add(SentinelNdviPoint(t, vals));
    }
    return out;
  }

  /// Richer vegetation time series including NDVI and optional LAI/Chlorophyll.
  Future<List<SentinelVegPoint>> vegetationTimeSeries({
    required double lat,
    required double lon,
    required DateTime from,
    required DateTime to,
    String collection = 'S2L2A',
    bool includeLai = false,
    bool includeChlorophyll = false,
  }) async {
    if (_token.isEmpty) {
      throw StateError(
        'SENTINEL_HUB_TOKEN is missing. Provide --dart-define=SENTINEL_HUB_TOKEN=...',
      );
    }

    final d = 0.001; // ~111m
    final bbox = [lon - d, lat - d, lon + d, lat + d];

    final wantExtras = includeLai || includeChlorophyll;
    final evalscript = wantExtras
        ? r'''/*VERSION=3*/
function setup(){
  return {
    input: [{ bands: ["B08","B04","B03","B05","B8A"], units: "REFLECTANCE" }],
    output: [
      { id: "ndvi", bands: 1, sampleType: "FLOAT32" },
      { id: "lai", bands: 1, sampleType: "FLOAT32" },
      { id: "chl", bands: 1, sampleType: "FLOAT32" }
    ]
  };
}
function evaluatePixel(s){
  var ndvi = (s.B08 + s.B04) > 0 ? (s.B08 - s.B04) / (s.B08 + s.B04) : 0;
  var lai = Math.max(0, ndvi * 2.0);
  var chl = (s.B8A > 0 && s.B05 > 0) ? (s.B8A / s.B05 - 1.0) : 0;
  return { ndvi: [ndvi], lai: [lai], chl: [chl] };
}'''
        : r'''/*VERSION=3*/
function setup(){return{input:[{bands:["B08","B04"],units:"REFLECTANCE"}],output:[{id:"ndvi",bands:1,sampleType:"FLOAT32"}]}}
function evaluatePixel(s){var ndvi=(s.B08-s.B04)/(s.B08+s.B04);return{ndvi:[ndvi]}}''';

    final body = {
      'input': {
        'bounds': {'bbox': bbox},
        'data': [
          {
            'type': collection,
            'dataFilter': {
              'timeRange': {
                'from': from.toUtc().toIso8601String(),
                'to': to.toUtc().toIso8601String(),
              },
            },
          },
        ],
      },
      'evalscript': evalscript,
      'aggregation': {
        'timeRange': {
          'from': from.toUtc().toIso8601String(),
          'to': to.toUtc().toIso8601String(),
        },
        'aggregationInterval': {'of': 'P10D'},
        'resx': 10,
        'resy': 10,
      },
    };

    final res = await http.post(
      Uri.parse(_processUrl),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $_token',
      },
      body: json.encode(body),
    );
    if (res.statusCode != 200) {
      throw Exception(
        'SentinelHub process failed: ${res.statusCode} ${res.body}',
      );
    }
    final j = json.decode(res.body) as Map<String, dynamic>;
    final features = (j['data'] as List?) ?? const [];
    final out = <SentinelVegPoint>[];
    for (final f in features.cast<Map<String, dynamic>>()) {
      final t = DateTime.parse(f['interval']['from']).toLocal();
      final ndvi =
          (f['outputs']?['ndvi']?['bands']?[0]?['stats']?['mean'] as num?)
              ?.toDouble();
      if (ndvi == null) continue;
      final lai =
          (f['outputs']?['lai']?['bands']?[0]?['stats']?['mean'] as num?)
              ?.toDouble();
      final chl =
          (f['outputs']?['chl']?['bands']?[0]?['stats']?['mean'] as num?)
              ?.toDouble();
      out.add(
        SentinelVegPoint(
          date: t,
          ndvi: ndvi,
          lai: wantExtras ? lai : null,
          chlorophyll: wantExtras ? chl : null,
        ),
      );
    }
    return out;
  }
}
