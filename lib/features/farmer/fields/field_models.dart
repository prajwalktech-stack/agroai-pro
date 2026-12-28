// Three-tier translation: Google Translation API → Azure Translation API → Offline Static Translations

import 'dart:convert';
import 'dart:math' as math;

/// Basic polygon point (lat/lng) for a field boundary.
class FieldPoint {
  final double lat;
  final double lng;
  const FieldPoint(this.lat, this.lng);

  Map<String, dynamic> toJson() => {'lat': lat, 'lng': lng};
  factory FieldPoint.fromJson(Map<String, dynamic> json) => FieldPoint(
    (json['lat'] as num).toDouble(),
    (json['lng'] as num).toDouble(),
  );
}

/// Lightweight field entity stored locally (SharedPreferences JSON list for now).
class FieldProfile {
  final String id; // uuid
  final String? name;
  final List<FieldPoint> boundary;
  final double areaGunta; // canonical unit (1 gunta ~ 1/40 acre). Simplified.
  final String? locationName; // locality / village
  final String? crop; // single crop assigned
  final DateTime createdAt;
  // Persisted computed nutrient requirements (kg total for field)
  final double? nutrientN;
  final double? nutrientP;
  final double? nutrientK;
  // Persisted basic fertilizer plan (fertilizer -> kg)
  final Map<String, double>? fertilizerPlan;
  // Multiple alternative fertilizer plans (planName -> component->kg)
  final Map<String, Map<String, double>>? fertilizerPlans;
  final String? selectedPlan; // key in fertilizerPlans
  // Cached spray advisory (hour -> status string: optimal|moderate|unfavourable) + timestamp
  final Map<String, String>? sprayAdvisory;
  final DateTime? sprayAdvisoryFetchedAt;

  const FieldProfile({
    required this.id,
    required this.boundary,
    required this.areaGunta,
    required this.createdAt,
    this.name,
    this.locationName,
    this.crop,
    this.nutrientN,
    this.nutrientP,
    this.nutrientK,
    this.fertilizerPlan,
    this.fertilizerPlans,
    this.selectedPlan,
    this.sprayAdvisory,
    this.sprayAdvisoryFetchedAt,
  });

  FieldProfile copyWith({
    String? name,
    List<FieldPoint>? boundary,
    double? areaGunta,
    String? locationName,
    String? crop,
    double? nutrientN,
    double? nutrientP,
    double? nutrientK,
    Map<String, double>? fertilizerPlan,
    Map<String, Map<String, double>>? fertilizerPlans,
    String? selectedPlan,
    Map<String, String>? sprayAdvisory,
    DateTime? sprayAdvisoryFetchedAt,
  }) => FieldProfile(
    id: id,
    boundary: boundary ?? this.boundary,
    areaGunta: areaGunta ?? this.areaGunta,
    createdAt: createdAt,
    name: name ?? this.name,
    locationName: locationName ?? this.locationName,
    crop: crop ?? this.crop,
    nutrientN: nutrientN ?? this.nutrientN,
    nutrientP: nutrientP ?? this.nutrientP,
    nutrientK: nutrientK ?? this.nutrientK,
    fertilizerPlan: fertilizerPlan ?? this.fertilizerPlan,
    fertilizerPlans: fertilizerPlans ?? this.fertilizerPlans,
    selectedPlan: selectedPlan ?? this.selectedPlan,
    sprayAdvisory: sprayAdvisory ?? this.sprayAdvisory,
    sprayAdvisoryFetchedAt:
        sprayAdvisoryFetchedAt ?? this.sprayAdvisoryFetchedAt,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'boundary': boundary.map((e) => e.toJson()).toList(),
    'areaGunta': areaGunta,
    'locationName': locationName,
    'crop': crop,
    'createdAt': createdAt.toIso8601String(),
    'nutrientN': nutrientN,
    'nutrientP': nutrientP,
    'nutrientK': nutrientK,
    'fertilizerPlan': fertilizerPlan,
    'fertilizerPlans': fertilizerPlans,
    'selectedPlan': selectedPlan,
    'sprayAdvisory': sprayAdvisory,
    'sprayAdvisoryFetchedAt': sprayAdvisoryFetchedAt?.toIso8601String(),
  };
  factory FieldProfile.fromJson(Map<String, dynamic> json) => FieldProfile(
    id: json['id'] as String,
    name: json['name'] as String?,
    boundary: (json['boundary'] as List<dynamic>)
        .whereType<Map<String, dynamic>>()
        .map(FieldPoint.fromJson)
        .toList(),
    areaGunta: (json['areaGunta'] as num).toDouble(),
    locationName: json['locationName'] as String?,
    crop: json['crop'] as String?,
    createdAt: DateTime.parse(json['createdAt'] as String),
    nutrientN: (json['nutrientN'] as num?)?.toDouble(),
    nutrientP: (json['nutrientP'] as num?)?.toDouble(),
    nutrientK: (json['nutrientK'] as num?)?.toDouble(),
    fertilizerPlan: (json['fertilizerPlan'] as Map?)?.map(
      (k, v) => MapEntry(k.toString(), (v as num).toDouble()),
    ),
    fertilizerPlans: (json['fertilizerPlans'] as Map?)?.map(
      (k, v) => MapEntry(
        k.toString(),
        (v as Map).map(
          (ck, cv) => MapEntry(ck.toString(), (cv as num).toDouble()),
        ),
      ),
    ),
    selectedPlan: json['selectedPlan'] as String?,
    sprayAdvisory: (json['sprayAdvisory'] as Map?)?.map(
      (k, v) => MapEntry(k.toString(), v.toString()),
    ),
    sprayAdvisoryFetchedAt: json['sprayAdvisoryFetchedAt'] == null
        ? null
        : DateTime.parse(json['sprayAdvisoryFetchedAt'] as String),
  );
}

/// Very simplified nutrient recommendation store per crop (per gunta basis) — placeholder.
class CropNutrientRec {
  final double nPerGunta;
  final double pPerGunta;
  final double kPerGunta;
  const CropNutrientRec(this.nPerGunta, this.pPerGunta, this.kPerGunta);
}

/// Mock dataset – extend as needed. Numbers are examples (per gunta) NOT agronomic authoritative.
const Map<String, CropNutrientRec> kCropRecs = {
  'Capsicum & Chilli': CropNutrientRec(1, 0.5, 0.5),
  'Banana': CropNutrientRec(1.2, 0.6, 1.5),
  'Rice': CropNutrientRec(0.8, 0.4, 0.4),
  'Maize': CropNutrientRec(0.9, 0.45, 0.45),
  'Wheat': CropNutrientRec(0.85, 0.4, 0.4),
  'Tomato': CropNutrientRec(1.1, 0.55, 0.7),
  'Potato': CropNutrientRec(1.3, 0.6, 0.9),
  'Onion': CropNutrientRec(1.0, 0.5, 0.6),
  'Sugarcane': CropNutrientRec(1.4, 0.7, 1.2),
  'Cotton': CropNutrientRec(1.0, 0.5, 0.5),
};

/// Fertilizer composition constants (fraction of elemental nutrient).
class FertilizerDef {
  final String name;
  final double n; // fraction N
  final double p2o5; // fraction P2O5
  final double k2o; // fraction K2O
  const FertilizerDef(this.name, {this.n = 0, this.p2o5 = 0, this.k2o = 0});
}

const urea = FertilizerDef('Urea', n: 0.46);
const tsp = FertilizerDef('TSP', p2o5: 0.46);
const mop = FertilizerDef('MOP', k2o: 0.60);
const dap = FertilizerDef('DAP', n: 0.18, p2o5: 0.46);
const grade10_26_26 = FertilizerDef('10-26-26', n: 0.10, p2o5: 0.26, k2o: 0.26);
const grade19_19_19 = FertilizerDef('19-19-19', n: 0.19, p2o5: 0.19, k2o: 0.19);

/// Convert required elemental P to required P2O5.
double _pToP2O5(double p) => p / 0.436; // 43.6% elemental P in P2O5
/// Convert required elemental K to required K2O.
double _kToK2O(double k) => k / 0.83; // 83% elemental K in K2O (approx)

/// Very naive fertilizer plan using Urea/TSP/MOP only.
Map<String, double> basicFertilizerPlan({
  required double totalN,
  required double totalP,
  required double totalK,
}) {
  final p2o5Needed = _pToP2O5(totalP);
  final k2oNeeded = _kToK2O(totalK);
  final ureaKg = totalN / urea.n;
  final tspKg = p2o5Needed / tsp.p2o5;
  final mopKg = k2oNeeded / mop.k2o;
  return {urea.name: ureaKg, tsp.name: tspKg, mop.name: mopKg};
}

/// Generate alternative fertilizer plan options using mixed grades.
/// Returns map planName -> (fertilizer -> kg)
Map<String, Map<String, double>> generateFertilizerPlans({
  required double totalN,
  required double totalP,
  required double totalK,
}) {
  final base = basicFertilizerPlan(
    totalN: totalN,
    totalP: totalP,
    totalK: totalK,
  );
  final p2o5Needed = _pToP2O5(totalP);
  final k2oNeeded = _kToK2O(totalK);

  Map<String, double> planFrom(List<(FertilizerDef fert, double kg)> items) => {
    for (final (f, kg) in items) f.name: kg,
  };

  // Attempt DAP to satisfy as much P (and some N), remainder by urea + MOP
  double dapKg = p2o5Needed / dap.p2o5; // cover all P with DAP
  double nFromDap = dapKg * dap.n;
  double remainingN = (totalN - nFromDap).clamp(0, double.infinity);
  double ureaKg = remainingN > 0 ? remainingN / urea.n : 0;
  double mopKg = k2oNeeded / mop.k2o;
  final dapPlan = planFrom([
    if (dapKg > 0) (dap, dapKg),
    if (ureaKg > 0) (urea, ureaKg),
    if (mopKg > 0) (mop, mopKg),
  ]);

  // 10-26-26 heavy P & K; use it to cover P need then fill N residual with urea
  double grade10Needed = p2o5Needed / grade10_26_26.p2o5;
  double nFrom10 = grade10Needed * grade10_26_26.n;
  double kFrom10 = grade10Needed * grade10_26_26.k2o;
  double remainingN2 = (totalN - nFrom10).clamp(0, double.infinity);
  double remainingK2o2 = (k2oNeeded - kFrom10).clamp(0, double.infinity);
  double ureaKg2 = remainingN2 > 0 ? remainingN2 / urea.n : 0;
  double mopKg2 = remainingK2o2 > 0 ? remainingK2o2 / mop.k2o : 0;
  final grade10Plan = planFrom([
    (grade10_26_26, grade10Needed),
    if (ureaKg2 > 0) (urea, ureaKg2),
    if (mopKg2 > 0) (mop, mopKg2),
  ]);

  // Balanced 19-19-19 to jointly cover N & P first, then fill K.
  double grade19Needed = p2o5Needed / grade19_19_19.p2o5;
  double nFrom19 = grade19Needed * grade19_19_19.n;
  double remainingN3 = (totalN - nFrom19).clamp(0, double.infinity);
  double ureaKg3 = remainingN3 > 0 ? remainingN3 / urea.n : 0;
  double kFrom19 = grade19Needed * grade19_19_19.k2o;
  double remainingK3 = (k2oNeeded - kFrom19).clamp(0, double.infinity);
  double mopKg3 = remainingK3 > 0 ? remainingK3 / mop.k2o : 0;
  final grade19Plan = planFrom([
    (grade19_19_19, grade19Needed),
    if (ureaKg3 > 0) (urea, ureaKg3),
    if (mopKg3 > 0) (mop, mopKg3),
  ]);

  return {
    'Straight sources': base,
    'DAP based': dapPlan,
    '10-26-26 based': grade10Plan,
    '19-19-19 based': grade19Plan,
  };
}

/// Utility to compute area from polygon points using the Shoelace formula on a sphere approximation.
/// For now we assume small field -> planar. Points should be in order.
double computeAreaSqMeters(List<FieldPoint> pts) {
  if (pts.length < 3) return 0;
  // Convert lat/lng to meters using equirectangular approximation relative to first point.
  final rad = 3.141592653589793 / 180.0;
  final lat0 = pts.first.lat * rad;
  final cosLat0 = math.cos(lat0);
  double sum = 0;
  for (int i = 0; i < pts.length; i++) {
    final p1 = pts[i];
    final p2 = pts[(i + 1) % pts.length];
    final x1 = (p1.lng - pts.first.lng) * rad * 6378137.0 * cosLat0;
    final y1 = (p1.lat - pts.first.lat) * rad * 6378137.0;
    final x2 = (p2.lng - pts.first.lng) * rad * 6378137.0 * cosLat0;
    final y2 = (p2.lat - pts.first.lat) * rad * 6378137.0;
    sum += (x1 * y2 - x2 * y1);
  }
  final area = (sum.abs()) / 2.0; // m^2
  return area;
}

/// Geodesic area (spherical excess) – more accurate for larger polygons.
double computeGeodesicAreaSqMeters(List<FieldPoint> pts) {
  if (pts.length < 3) return 0;
  const double radius = 6378137.0; // WGS84
  final rad = math.pi / 180.0;
  double total = 0;
  for (int i = 0; i < pts.length; i++) {
    final p1 = pts[i];
    final p2 = pts[(i + 1) % pts.length];
    final lon1 = p1.lng * rad;
    final lon2 = p2.lng * rad;
    final lat1 = p1.lat * rad;
    final lat2 = p2.lat * rad;
    total += (lon2 - lon1) * (2 + math.sin(lat1) + math.sin(lat2));
  }
  final area = (total * radius * radius / 2.0).abs();
  return area;
}

/// Choose geodesic for large polygons else planar for speed.
double computeBestAreaSqMeters(List<FieldPoint> pts) {
  final planar = computeAreaSqMeters(pts);
  if (planar > 500000) {
    // ~50 ha threshold
    return computeGeodesicAreaSqMeters(pts);
  }
  return planar;
}

/// Convert sq meters to gunta (1 acre = 4046.86 m2, 1 acre = 40 guntas).
const double kSqMetersPerGunta = 4046.86 / 40.0;

/// Serialize a list of fields.
String encodeFields(List<FieldProfile> fields) =>
    jsonEncode(fields.map((f) => f.toJson()).toList());

List<FieldProfile> decodeFields(String jsonStr) {
  final raw = jsonDecode(jsonStr);
  if (raw is List) {
    return raw
        .whereType<Map<String, dynamic>>()
        .map(FieldProfile.fromJson)
        .toList();
  }
  return const [];
}
