import 'dart:convert';
import 'dart:math';
import 'package:flutter/services.dart' show rootBundle;
import 'overpass_service.dart';

class CuratedLocationsService {
  Future<List<OsmPoi>> _loadFromAsset(String assetPath) async {
    try {
      final data = await rootBundle.loadString(assetPath);
      final jsonList = json.decode(data) as List<dynamic>;
      return jsonList.map((e) {
        final m = e as Map<String, dynamic>;
        return OsmPoi(
          id: (m['id'] ?? m['code'] ?? m['name'] ?? '').toString(),
          name: (m['name'] ?? 'Unnamed').toString(),
          lat: (m['lat'] as num).toDouble(),
          lon: (m['lon'] as num).toDouble(),
          tags: {
            if (m['address'] != null) 'address': m['address'].toString(),
            if (m['opening_hours'] != null)
              'opening_hours': m['opening_hours'].toString(),
            if (m['type'] != null) 'type': m['type'].toString(),
          },
        );
      }).toList();
    } catch (_) {
      return const <OsmPoi>[];
    }
  }

  double _distMeters(double lat1, double lon1, double lat2, double lon2) {
    const r = 6371000.0;
    double toRad(double d) => d * pi / 180.0;
    final dLat = toRad(lat2 - lat1);
    final dLon = toRad(lon2 - lon1);
    final a =
        sin(dLat / 2) * sin(dLat / 2) +
        cos(toRad(lat1)) * cos(toRad(lat2)) * sin(dLon / 2) * sin(dLon / 2);
    final c = 2 * atan2(sqrt(a), sqrt(1 - a));
    return r * c;
  }

  Future<List<OsmPoi>> apmcNearby(
    double lat,
    double lon, {
    double radiusMeters = 50000,
  }) async {
    final all = await _loadFromAsset('assets/data/apmc_markets.json');
    return all
        .where((p) => _distMeters(lat, lon, p.lat, p.lon) <= radiusMeters)
        .toList();
  }

  Future<List<OsmPoi>> imdStationsNearby(
    double lat,
    double lon, {
    double radiusMeters = 70000,
  }) async {
    final all = await _loadFromAsset('assets/data/imd_stations.json');
    return all
        .where((p) => _distMeters(lat, lon, p.lat, p.lon) <= radiusMeters)
        .toList();
  }

  Future<List<OsmPoi>> fertilizerShopsNearby(
    double lat,
    double lon, {
    double radiusMeters = 40000,
  }) async {
    final all = await _loadFromAsset('assets/data/fertilizer_shops.json');
    return all
        .where((p) => _distMeters(lat, lon, p.lat, p.lon) <= radiusMeters)
        .toList();
  }

  Future<List<OsmPoi>> agriculturalStoresNearby(
    double lat,
    double lon, {
    double radiusMeters = 30000,
  }) async {
    final all = await _loadFromAsset('assets/data/agricultural_stores.json');
    return all
        .where((p) => _distMeters(lat, lon, p.lat, p.lon) <= radiusMeters)
        .toList();
  }

  Future<List<OsmPoi>> machineryStoresNearby(
    double lat,
    double lon, {
    double radiusMeters = 50000,
  }) async {
    final all = await _loadFromAsset('assets/data/machinery_stores.json');
    return all
        .where((p) => _distMeters(lat, lon, p.lat, p.lon) <= radiusMeters)
        .toList();
  }

  Future<List<OsmPoi>> seedStoresNearby(
    double lat,
    double lon, {
    double radiusMeters = 35000,
  }) async {
    final all = await _loadFromAsset('assets/data/seed_stores.json');
    return all
        .where((p) => _distMeters(lat, lon, p.lat, p.lon) <= radiusMeters)
        .toList();
  }

  Future<List<OsmPoi>> pesticideStoresNearby(
    double lat,
    double lon, {
    double radiusMeters = 30000,
  }) async {
    final all = await _loadFromAsset('assets/data/pesticide_stores.json');
    return all
        .where((p) => _distMeters(lat, lon, p.lat, p.lon) <= radiusMeters)
        .toList();
  }

  Future<List<OsmPoi>> irrigationStoresNearby(
    double lat,
    double lon, {
    double radiusMeters = 35000,
  }) async {
    final all = await _loadFromAsset('assets/data/irrigation_stores.json');
    return all
        .where((p) => _distMeters(lat, lon, p.lat, p.lon) <= radiusMeters)
        .toList();
  }

  Future<List<OsmPoi>> organicStoresNearby(
    double lat,
    double lon, {
    double radiusMeters = 30000,
  }) async {
    final all = await _loadFromAsset('assets/data/organic_stores.json');
    return all
        .where((p) => _distMeters(lat, lon, p.lat, p.lon) <= radiusMeters)
        .toList();
  }

  Future<List<OsmPoi>> dairyEquipmentNearby(
    double lat,
    double lon, {
    double radiusMeters = 45000,
  }) async {
    final all = await _loadFromAsset('assets/data/dairy_equipment.json');
    return all
        .where((p) => _distMeters(lat, lon, p.lat, p.lon) <= radiusMeters)
        .toList();
  }

  Future<List<OsmPoi>> poultryEquipmentNearby(
    double lat,
    double lon, {
    double radiusMeters = 40000,
  }) async {
    final all = await _loadFromAsset('assets/data/poultry_equipment.json');
    return all
        .where((p) => _distMeters(lat, lon, p.lat, p.lon) <= radiusMeters)
        .toList();
  }

  Future<List<OsmPoi>> greenhouseSuppliesNearby(
    double lat,
    double lon, {
    double radiusMeters = 35000,
  }) async {
    final all = await _loadFromAsset('assets/data/greenhouse_supplies.json');
    return all
        .where((p) => _distMeters(lat, lon, p.lat, p.lon) <= radiusMeters)
        .toList();
  }

  Future<List<OsmPoi>> farmToolsNearby(
    double lat,
    double lon, {
    double radiusMeters = 30000,
  }) async {
    final all = await _loadFromAsset('assets/data/farm_tools.json');
    return all
        .where((p) => _distMeters(lat, lon, p.lat, p.lon) <= radiusMeters)
        .toList();
  }

  Future<List<OsmPoi>> storageSolutionsNearby(
    double lat,
    double lon, {
    double radiusMeters = 40000,
  }) async {
    final all = await _loadFromAsset('assets/data/storage_solutions.json');
    return all
        .where((p) => _distMeters(lat, lon, p.lat, p.lon) <= radiusMeters)
        .toList();
  }

  Future<List<OsmPoi>> soilTestingLabsNearby(
    double lat,
    double lon, {
    double radiusMeters = 50000,
  }) async {
    final all = await _loadFromAsset('assets/data/soil_testing_labs.json');
    return all
        .where((p) => _distMeters(lat, lon, p.lat, p.lon) <= radiusMeters)
        .toList();
  }

  Future<List<OsmPoi>> cropInsuranceNearby(
    double lat,
    double lon, {
    double radiusMeters = 25000,
  }) async {
    final all = await _loadFromAsset('assets/data/crop_insurance.json');
    return all
        .where((p) => _distMeters(lat, lon, p.lat, p.lon) <= radiusMeters)
        .toList();
  }
}
