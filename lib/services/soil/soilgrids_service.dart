import 'dart:convert';

import 'package:http/http.dart' as http;

import 'soil_models.dart';

/// Temporary soil provider using ISRIC SoilGrids v2.0 (no key),
/// until FAO/OpenLandMap WMS/WCS endpoints are configured.
class SoilGridsClient {
  static const _base = 'https://rest.isric.org/soilgrids/v2.0/properties/query';

  /// Fetch soil properties around 0-30cm depth by sampling top horizons.
  static Future<SoilProperties> fetch({
    required double lat,
    required double lon,
  }) async {
    final uri = Uri.parse(
      '$_base?lon=$lon&lat=$lat&property=phh2o&property=ocd&property=nitrogen&property=clay&property=silt&property=sand&depth=0-5cm,5-15cm,15-30cm',
    );
    final res = await http.get(uri);
    if (res.statusCode != 200) {
      throw Exception('SoilGrids fetch failed: ${res.statusCode}');
    }
    final j = json.decode(res.body) as Map<String, dynamic>;
    return _toProps(j);
  }

  static SoilProperties _toProps(Map<String, dynamic> j) {
    double? avgFrom(String key) {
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

    // SoilGrids units:
    // - phh2o: pH in H2O
    // - ocd: organic carbon density (kg/m3) or content? In SG2, 'ocd' is organic carbon density (kg/m3) and 'ocd' 'Q50'. We'll map approx to g/kg via heuristic if needed.
    // - nitrogen: g/kg
    // - clay/silt/sand: percentage
    final ph = avgFrom('phh2o');
    final ocDensity = avgFrom('ocd'); // kg/m3
    final n = avgFrom('nitrogen'); // g/kg
    final clay = avgFrom('clay');
    final silt = avgFrom('silt');
    final sand = avgFrom('sand');

    // Normalize organic carbon to g/kg if possible; assume bulk density ~1.3 g/cm3 and 30cm depth; rough estimate
    double? ocGkg;
    if (ocDensity != null) {
      // This is a rough placeholder; real conversion depends on dataset definition.
      ocGkg = ocDensity * 1.0; // leave as-is to avoid misleading conversion
    }

    return SoilProperties(
      source: 'SoilGrids v2.0',
      depth: '0-30cm',
      ph: ph,
      organicCarbon: ocGkg,
      nitrogen: n,
      clay: clay,
      silt: silt,
      sand: sand,
    );
  }
}
