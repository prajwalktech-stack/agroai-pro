import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config.dart';

class OsmPoi {
  final String id;
  final String name;
  final double lat;
  final double lon;
  final Map<String, String> tags;
  OsmPoi({
    required this.id,
    required this.name,
    required this.lat,
    required this.lon,
    required this.tags,
  });
}

class OverpassService {
  final String baseUrl;
  OverpassService({String? baseUrl})
    : baseUrl = baseUrl ?? AppConfig.overpassApiUrl;

  Future<List<OsmPoi>> queryAround({
    required double lat,
    required double lon,
    required double radiusMeters,
    required String overpassQueryBody,
  }) async {
    // Wrap the body into a complete [out:json] query with around filter
    final body = '[out:json][timeout:25];($overpassQueryBody);out center;';
    final uri = Uri.parse(baseUrl);
    final res = await http.post(uri, body: {'data': body});
    if (res.statusCode != 200) {
      throw Exception('Overpass HTTP ${res.statusCode}');
    }
    final data = json.decode(res.body) as Map<String, dynamic>;
    final elements = (data['elements'] as List?) ?? const [];
    final List<OsmPoi> pois = [];
    for (final e in elements) {
      if (e is Map<String, dynamic>) {
        final tags =
            (e['tags'] as Map?)?.map(
              (k, v) => MapEntry(k.toString(), v.toString()),
            ) ??
            <String, String>{};
        // Prefer center for ways/relations, use lat/lon for nodes
        final lat = (e['lat'] ?? (e['center']?['lat']))?.toDouble();
        final lon = (e['lon'] ?? (e['center']?['lon']))?.toDouble();
        if (lat is double && lon is double) {
          pois.add(
            OsmPoi(
              id: (e['id'] ?? '').toString(),
              name:
                  (tags['name'] ??
                  tags['operator'] ??
                  tags['brand'] ??
                  'Unnamed'),
              lat: lat,
              lon: lon,
              tags: tags,
            ),
          );
        }
      }
    }
    return pois;
  }

  // Conveniences for categories
  Future<List<OsmPoi>> fetchMandis({
    required double lat,
    required double lon,
    double radiusMeters = 20000,
  }) {
    // Agri markets are often tagged as marketplace or wholesale; APMC-specific tags are inconsistent
    final r = radiusMeters.round();
    final body =
        'node[shop=wholesale](around:$r,$lat,$lon);node[amenity=marketplace](around:$r,$lat,$lon);way[amenity=marketplace](around:$r,$lat,$lon);';
    return queryAround(
      lat: lat,
      lon: lon,
      radiusMeters: radiusMeters,
      overpassQueryBody: body,
    );
  }

  Future<List<OsmPoi>> fetchWeatherStations({
    required double lat,
    required double lon,
    double radiusMeters = 50000,
  }) {
    // Common OSM tags for weather stations
    final r = radiusMeters.round();
    final body =
        'node[man_made=monitoring_station][monitoring=weather](around:$r,$lat,$lon);node[weather]=station(around:$r,$lat,$lon);';
    return queryAround(
      lat: lat,
      lon: lon,
      radiusMeters: radiusMeters,
      overpassQueryBody: body,
    );
  }

  Future<List<OsmPoi>> fetchFertilizerShops({
    required double lat,
    required double lon,
    double radiusMeters = 30000,
  }) {
    // Common OSM tags for agri input shops
    final r = radiusMeters.round();
    final body =
        'node[shop=agrarian](around:$r,$lat,$lon);node[shop=farm](around:$r,$lat,$lon);node[shop=garden_centre](around:$r,$lat,$lon);node[amenity=marketplace][description~"fertilizer",i](around:$r,$lat,$lon);';
    return queryAround(
      lat: lat,
      lon: lon,
      radiusMeters: radiusMeters,
      overpassQueryBody: body,
    );
  }

  Future<List<OsmPoi>> fetchAgriculturalStores({
    required double lat,
    required double lon,
    double radiusMeters = 25000,
  }) {
    // General agricultural stores and supply shops
    final r = radiusMeters.round();
    final body =
        'node[shop=agrarian](around:$r,$lat,$lon);node[shop=farm](around:$r,$lat,$lon);node[shop=garden_centre](around:$r,$lat,$lon);node[shop=trade]["trade"~"agricultural"](around:$r,$lat,$lon);node[shop=wholesale]["wholesale"~"agricultural"](around:$r,$lat,$lon);';
    return queryAround(
      lat: lat,
      lon: lon,
      radiusMeters: radiusMeters,
      overpassQueryBody: body,
    );
  }

  Future<List<OsmPoi>> fetchMachineryStores({
    required double lat,
    required double lon,
    double radiusMeters = 35000,
  }) {
    // Farm machinery and equipment stores
    final r = radiusMeters.round();
    final body =
        'node[shop=farm]["farm"~"machinery"](around:$r,$lat,$lon);node[shop=trade]["trade"~"machinery"](around:$r,$lat,$lon);node[shop=car_repair]["service"~"tractor"](around:$r,$lat,$lon);node[craft=agricultural_engines](around:$r,$lat,$lon);';
    return queryAround(
      lat: lat,
      lon: lon,
      radiusMeters: radiusMeters,
      overpassQueryBody: body,
    );
  }

  Future<List<OsmPoi>> fetchSeedStores({
    required double lat,
    required double lon,
    double radiusMeters = 25000,
  }) {
    // Seed and plant stores
    final r = radiusMeters.round();
    final body =
        'node[shop=garden_centre](around:$r,$lat,$lon);node[shop=agrarian]["agrarian"~"seed"](around:$r,$lat,$lon);node[shop=farm]["farm"~"seed"](around:$r,$lat,$lon);node[amenity=marketplace]["marketplace"~"seed"](around:$r,$lat,$lon);';
    return queryAround(
      lat: lat,
      lon: lon,
      radiusMeters: radiusMeters,
      overpassQueryBody: body,
    );
  }

  Future<List<OsmPoi>> fetchPesticideStores({
    required double lat,
    required double lon,
    double radiusMeters = 30000,
  }) {
    // Pesticide and chemical stores
    final r = radiusMeters.round();
    final body =
        'node[shop=agrarian]["agrarian"~"pesticide"](around:$r,$lat,$lon);node[shop=farm]["farm"~"chemical"](around:$r,$lat,$lon);node[shop=chemist]["chemist"~"agricultural"](around:$r,$lat,$lon);node[shop=trade]["trade"~"pesticide"](around:$r,$lat,$lon);';
    return queryAround(
      lat: lat,
      lon: lon,
      radiusMeters: radiusMeters,
      overpassQueryBody: body,
    );
  }

  Future<List<OsmPoi>> fetchVeterinaryStores({
    required double lat,
    required double lon,
    double radiusMeters = 40000,
  }) {
    // Veterinary shops and animal feed stores
    final r = radiusMeters.round();
    final body =
        'node[amenity=veterinary](around:$r,$lat,$lon);node[shop=pet]["pet"~"feed"](around:$r,$lat,$lon);node[shop=agrarian]["agrarian"~"animal"](around:$r,$lat,$lon);node[shop=farm]["farm"~"animal"](around:$r,$lat,$lon);';
    return queryAround(
      lat: lat,
      lon: lon,
      radiusMeters: radiusMeters,
      overpassQueryBody: body,
    );
  }

  Future<List<OsmPoi>> fetchIrrigationStores({
    required double lat,
    required double lon,
    double radiusMeters = 35000,
  }) {
    // Irrigation equipment and water management stores
    final r = radiusMeters.round();
    final body =
        'node[shop=trade]["trade"~"irrigation"](around:$r,$lat,$lon);node[shop=hardware]["hardware"~"irrigation"](around:$r,$lat,$lon);node[shop=farm]["farm"~"irrigation"](around:$r,$lat,$lon);node[shop=plumbing](around:$r,$lat,$lon);';
    return queryAround(
      lat: lat,
      lon: lon,
      radiusMeters: radiusMeters,
      overpassQueryBody: body,
    );
  }

  Future<List<OsmPoi>> fetchOrganicStores({
    required double lat,
    required double lon,
    double radiusMeters = 30000,
  }) {
    // Organic fertilizers, pesticides, and products
    final r = radiusMeters.round();
    final body =
        'node[shop=organic](around:$r,$lat,$lon);node[shop=farm]["farm"~"organic"](around:$r,$lat,$lon);node[shop=agrarian]["agrarian"~"organic"](around:$r,$lat,$lon);node[shop=health_food](around:$r,$lat,$lon);';
    return queryAround(
      lat: lat,
      lon: lon,
      radiusMeters: radiusMeters,
      overpassQueryBody: body,
    );
  }

  Future<List<OsmPoi>> fetchDairyEquipmentStores({
    required double lat,
    required double lon,
    double radiusMeters = 45000,
  }) {
    // Dairy equipment and milking machinery
    final r = radiusMeters.round();
    final body =
        'node[shop=farm]["farm"~"dairy"](around:$r,$lat,$lon);node[shop=trade]["trade"~"dairy"](around:$r,$lat,$lon);node[craft=dairy](around:$r,$lat,$lon);node[shop=agrarian]["agrarian"~"dairy"](around:$r,$lat,$lon);';
    return queryAround(
      lat: lat,
      lon: lon,
      radiusMeters: radiusMeters,
      overpassQueryBody: body,
    );
  }

  Future<List<OsmPoi>> fetchPoultryEquipmentStores({
    required double lat,
    required double lon,
    double radiusMeters = 40000,
  }) {
    // Poultry equipment and feed stores
    final r = radiusMeters.round();
    final body =
        'node[shop=farm]["farm"~"poultry"](around:$r,$lat,$lon);node[shop=pet]["pet"~"poultry"](around:$r,$lat,$lon);node[shop=agrarian]["agrarian"~"poultry"](around:$r,$lat,$lon);node[craft=poultry](around:$r,$lat,$lon);';
    return queryAround(
      lat: lat,
      lon: lon,
      radiusMeters: radiusMeters,
      overpassQueryBody: body,
    );
  }

  Future<List<OsmPoi>> fetchGreenhouseSupplies({
    required double lat,
    required double lon,
    double radiusMeters = 35000,
  }) {
    // Greenhouse and protected cultivation supplies
    final r = radiusMeters.round();
    final body =
        'node[shop=garden_centre]["garden_centre"~"greenhouse"](around:$r,$lat,$lon);node[shop=farm]["farm"~"greenhouse"](around:$r,$lat,$lon);node[shop=trade]["trade"~"greenhouse"](around:$r,$lat,$lon);node[landuse=greenhouse](around:$r,$lat,$lon);';
    return queryAround(
      lat: lat,
      lon: lon,
      radiusMeters: radiusMeters,
      overpassQueryBody: body,
    );
  }

  Future<List<OsmPoi>> fetchFarmTools({
    required double lat,
    required double lon,
    double radiusMeters = 30000,
  }) {
    // Hand tools and small farm implements
    final r = radiusMeters.round();
    final body =
        'node[shop=hardware](around:$r,$lat,$lon);node[shop=doityourself](around:$r,$lat,$lon);node[shop=trade]["trade"~"tools"](around:$r,$lat,$lon);node[shop=farm]["farm"~"tools"](around:$r,$lat,$lon);';
    return queryAround(
      lat: lat,
      lon: lon,
      radiusMeters: radiusMeters,
      overpassQueryBody: body,
    );
  }

  Future<List<OsmPoi>> fetchStorageSolutions({
    required double lat,
    required double lon,
    double radiusMeters = 40000,
  }) {
    // Storage silos, warehouses, and grain storage
    final r = radiusMeters.round();
    final body =
        'node[man_made=silo](around:$r,$lat,$lon);node[building=warehouse](around:$r,$lat,$lon);node[shop=trade]["trade"~"storage"](around:$r,$lat,$lon);node[amenity=marketplace]["marketplace"~"storage"](around:$r,$lat,$lon);';
    return queryAround(
      lat: lat,
      lon: lon,
      radiusMeters: radiusMeters,
      overpassQueryBody: body,
    );
  }

  Future<List<OsmPoi>> fetchSoilTestingLabs({
    required double lat,
    required double lon,
    double radiusMeters = 50000,
  }) {
    // Soil testing laboratories and agricultural research centers
    final r = radiusMeters.round();
    final body =
        'node[amenity=laboratory](around:$r,$lat,$lon);node[amenity=research_institute]["research_institute"~"agricultural"](around:$r,$lat,$lon);node[office=research](around:$r,$lat,$lon);node[amenity=university]["university"~"agricultural"](around:$r,$lat,$lon);';
    return queryAround(
      lat: lat,
      lon: lon,
      radiusMeters: radiusMeters,
      overpassQueryBody: body,
    );
  }

  Future<List<OsmPoi>> fetchCropInsurance({
    required double lat,
    required double lon,
    double radiusMeters = 25000,
  }) {
    // Crop insurance offices and agricultural banks
    final r = radiusMeters.round();
    final body =
        'node[office=insurance](around:$r,$lat,$lon);node[amenity=bank]["bank"~"agricultural"](around:$r,$lat,$lon);node[office=government]["government"~"agricultural"](around:$r,$lat,$lon);node[amenity=social_facility]["social_facility"~"agricultural"](around:$r,$lat,$lon);';
    return queryAround(
      lat: lat,
      lon: lon,
      radiusMeters: radiusMeters,
      overpassQueryBody: body,
    );
  }
}
