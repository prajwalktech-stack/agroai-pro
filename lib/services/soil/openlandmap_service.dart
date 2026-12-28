import 'dart:convert';

import 'package:http/http.dart' as http;

import 'soil_models.dart';

/// OpenLandMap service placeholder: many layers are accessed via tiled WMTS/WMS.
/// For point sampling, the recommended approach is to use ISRIC or prepare a backend to sample rasters.
class OpenLandMapService {
  Future<SoilProperties> approximateAt({
    required double lat,
    required double lon,
  }) async {
    // Placeholder: In production, implement a WCS/coverage/point query pipeline or use SoilGrids as fallback.
    // For now, defer to SoilGrids client to provide data; mark source.
    final props = await _proxySoilGrids(lat: lat, lon: lon);
    return SoilProperties(
      source: 'OpenLandMap (via SoilGrids fallback)',
      depth: props.depth,
      ph: props.ph,
      organicCarbon: props.organicCarbon,
      nitrogen: props.nitrogen,
      clay: props.clay,
      silt: props.silt,
      sand: props.sand,
      cec: props.cec,
      bulkDensity: props.bulkDensity,
    );
  }

  Future<SoilProperties> _proxySoilGrids({
    required double lat,
    required double lon,
  }) async {
    final uri = Uri.parse(
      'https://rest.isric.org/soilgrids/v2.0/properties/query?lon=$lon&lat=$lat&property=phh2o&property=ocd&property=nitrogen&property=clay&property=silt&property=sand&depth=0-5cm,5-15cm,15-30cm',
    );
    final res = await http.get(uri);
    if (res.statusCode != 200) {
      throw Exception('Fallback SoilGrids failed: ${res.statusCode}');
    }
    final j = json.decode(res.body) as Map<String, dynamic>;
    // Very similar mapping as in SoilGrids client
    double? avgFrom(Map<String, dynamic> j, String key) {
      final p = j['properties']?[key];
      if (p == null) return null;
      final depths = (p['depths'] as List?) ?? const [];
      final vals = <double>[];
      for (final d in depths.cast<Map<String, dynamic>>()) {
        final v = (d['values']?['Q50'] as num?)?.toDouble();
        if (v != null) vals.add(v);
      }
      if (vals.isEmpty) return null;
      return vals.reduce((a, b) => a + b) / vals.length;
    }

    final ph = avgFrom(j, 'phh2o');
    final ocDensity = avgFrom(j, 'ocd');
    final n = avgFrom(j, 'nitrogen');
    final clay = avgFrom(j, 'clay');
    final silt = avgFrom(j, 'silt');
    final sand = avgFrom(j, 'sand');
    return SoilProperties(
      source: 'SoilGrids v2.0',
      depth: '0-30cm',
      ph: ph,
      organicCarbon: ocDensity,
      nitrogen: n,
      clay: clay,
      silt: silt,
      sand: sand,
    );
  }
}
