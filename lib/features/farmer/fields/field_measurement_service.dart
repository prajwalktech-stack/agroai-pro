// Three-tier translation: Google Translation API → Azure Translation API → Offline Static Translations

import 'dart:math' as math;

import 'package:google_maps_flutter/google_maps_flutter.dart';

// Translation function type to be provided by UI layer
typedef TranslateFunction = String Function(String);

/// Service for field drawing, measurement, and calculations
class FieldMeasurementService {
  /// Calculate area of a polygon in square meters
  static double calculateArea(List<LatLng> boundary) {
    if (boundary.length < 3) return 0;

    double area = 0;
    final int n = boundary.length;

    for (int i = 0; i < n; i++) {
      final j = (i + 1) % n;
      final p1 = boundary[i];
      final p2 = boundary[j];

      // Convert to meters using spherical approximation
      final lat1 = p1.latitude * math.pi / 180;
      final lat2 = p2.latitude * math.pi / 180;
      final lon1 = p1.longitude * math.pi / 180;
      final lon2 = p2.longitude * math.pi / 180;

      area += (lon2 - lon1) * (2 + math.sin(lat1) + math.sin(lat2));
    }

    area = area.abs() * 6378137 * 6378137 / 2; // Earth radius in meters
    return area;
  }

  /// Calculate perimeter of a polygon in meters
  static double calculatePerimeter(List<LatLng> boundary) {
    if (boundary.length < 2) return 0;

    double perimeter = 0;
    for (int i = 0; i < boundary.length; i++) {
      final j = (i + 1) % boundary.length;
      perimeter += _calculateDistance(boundary[i], boundary[j]);
    }

    return perimeter;
  }

  /// Calculate distance between two points in meters
  static double _calculateDistance(LatLng point1, LatLng point2) {
    const earthRadius = 6371000.0; // meters

    final lat1 = point1.latitude * math.pi / 180;
    final lat2 = point2.latitude * math.pi / 180;
    final dLat = (point2.latitude - point1.latitude) * math.pi / 180;
    final dLon = (point2.longitude - point1.longitude) * math.pi / 180;

    final a =
        math.sin(dLat / 2) * math.sin(dLat / 2) +
        math.cos(lat1) *
            math.cos(lat2) *
            math.sin(dLon / 2) *
            math.sin(dLon / 2);

    final c = 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));

    return earthRadius * c;
  }

  /// Convert area in square meters to various units
  static FieldAreaMeasurement convertArea(double areaSqMeters) {
    return FieldAreaMeasurement(
      squareMeters: areaSqMeters,
      hectares: areaSqMeters / 10000,
      acres: areaSqMeters / 4046.86,
      guntas: areaSqMeters / 101.17, // 1 gunta ≈ 101.17 sq meters
      squareFeet: areaSqMeters * 10.7639,
    );
  }

  /// Calculate center point of a polygon
  static LatLng calculateCenter(List<LatLng> boundary) {
    if (boundary.isEmpty) return const LatLng(0, 0);

    double totalLat = 0;
    double totalLng = 0;

    for (final point in boundary) {
      totalLat += point.latitude;
      totalLng += point.longitude;
    }

    return LatLng(totalLat / boundary.length, totalLng / boundary.length);
  }

  /// Check if a point is inside a polygon
  static bool isPointInPolygon(LatLng point, List<LatLng> polygon) {
    if (polygon.length < 3) return false;

    bool inside = false;
    final x = point.latitude;
    final y = point.longitude;

    for (int i = 0, j = polygon.length - 1; i < polygon.length; j = i++) {
      final xi = polygon[i].latitude;
      final yi = polygon[i].longitude;
      final xj = polygon[j].latitude;
      final yj = polygon[j].longitude;

      final intersect =
          ((yi > y) != (yj > y)) && (x < (xj - xi) * (y - yi) / (yj - yi) + xi);

      if (intersect) inside = !inside;
    }

    return inside;
  }

  /// Calculate bounding box of a polygon
  static LatLngBounds calculateBounds(List<LatLng> boundary) {
    if (boundary.isEmpty) {
      return LatLngBounds(
        southwest: const LatLng(0, 0),
        northeast: const LatLng(0, 0),
      );
    }

    double minLat = boundary[0].latitude;
    double maxLat = boundary[0].latitude;
    double minLng = boundary[0].longitude;
    double maxLng = boundary[0].longitude;

    for (final point in boundary) {
      if (point.latitude < minLat) minLat = point.latitude;
      if (point.latitude > maxLat) maxLat = point.latitude;
      if (point.longitude < minLng) minLng = point.longitude;
      if (point.longitude > maxLng) maxLng = point.longitude;
    }

    return LatLngBounds(
      southwest: LatLng(minLat, minLng),
      northeast: LatLng(maxLat, maxLng),
    );
  }

  /// Estimate seed quantity needed based on area and seed rate
  static SeedEstimate estimateSeedQuantity({
    required double areaSqMeters,
    required String cropType,
    double? customSeedRatePerHectare,
  }) {
    final areaHectares = areaSqMeters / 10000;
    final seedRate = customSeedRatePerHectare ?? _getDefaultSeedRate(cropType);
    final quantity = areaHectares * seedRate;

    return SeedEstimate(
      cropType: cropType,
      areaHectares: areaHectares,
      seedRatePerHectare: seedRate,
      totalQuantityKg: quantity,
      unit: 'kg',
    );
  }

  /// Get default seed rate for common crops (kg per hectare)
  static double _getDefaultSeedRate(String cropType) {
    final rates = {
      'rice': 40.0,
      'wheat': 125.0,
      'maize': 25.0,
      'cotton': 15.0,
      'soybean': 75.0,
      'sugarcane': 3750.0, // sets
      'potato': 2500.0,
      'tomato': 0.2,
      'onion': 8.0,
      'groundnut': 100.0,
    };

    return rates[cropType.toLowerCase()] ?? 50.0; // Default 50 kg/ha
  }

  /// Estimate fertilizer quantity based on area and soil requirements
  static FertilizerEstimate estimateFertilizer({
    required double areaSqMeters,
    required String cropType,
    required String fertilizerType,
    double? customRatePerHectare,
  }) {
    final areaHectares = areaSqMeters / 10000;
    final rate =
        customRatePerHectare ??
        _getDefaultFertilizerRate(cropType, fertilizerType);
    final quantity = areaHectares * rate;

    return FertilizerEstimate(
      cropType: cropType,
      fertilizerType: fertilizerType,
      areaHectares: areaHectares,
      ratePerHectare: rate,
      totalQuantityKg: quantity,
      unit: 'kg',
    );
  }

  /// Get default fertilizer rate (kg per hectare)
  static double _getDefaultFertilizerRate(
    String cropType,
    String fertilizerType,
  ) {
    final rates = {
      'rice': {'urea': 217.0, 'dap': 125.0, 'mop': 33.0},
      'wheat': {'urea': 217.0, 'dap': 125.0, 'mop': 33.0},
      'maize': {'urea': 250.0, 'dap': 150.0, 'mop': 50.0},
      'cotton': {'urea': 200.0, 'dap': 100.0, 'mop': 40.0},
      'sugarcane': {'urea': 375.0, 'dap': 180.0, 'mop': 90.0},
    };

    final crop = cropType.toLowerCase();
    final fert = fertilizerType.toLowerCase();

    return rates[crop]?[fert] ?? 100.0; // Default 100 kg/ha
  }

  /// Estimate irrigation water requirement
  static IrrigationEstimate estimateIrrigation({
    required double areaSqMeters,
    required String cropType,
    required String season,
    int daysInGrowthPeriod = 120,
  }) {
    final areaHectares = areaSqMeters / 10000;

    // Water requirement in mm per day (crop water requirement)
    final dailyRequirement = _getDailyWaterRequirement(cropType, season);
    final totalRequirementMM = dailyRequirement * daysInGrowthPeriod;

    // Convert to cubic meters (1 mm over 1 hectare = 10 cubic meters)
    final totalWaterCubicMeters = totalRequirementMM * areaHectares * 10;

    return IrrigationEstimate(
      cropType: cropType,
      areaHectares: areaHectares,
      dailyRequirementMM: dailyRequirement,
      growthPeriodDays: daysInGrowthPeriod,
      totalWaterCubicMeters: totalWaterCubicMeters,
      totalWaterLiters: totalWaterCubicMeters * 1000,
    );
  }

  /// Get daily water requirement in mm
  static double _getDailyWaterRequirement(String cropType, String season) {
    final requirements = {
      'rice': {'kharif': 7.5, 'rabi': 6.0, 'summer': 8.5},
      'wheat': {'rabi': 4.5, 'summer': 5.5},
      'maize': {'kharif': 5.5, 'rabi': 4.5, 'summer': 6.5},
      'cotton': {'kharif': 6.0, 'summer': 7.0},
      'sugarcane': {'all': 7.5},
    };

    final crop = cropType.toLowerCase();
    final seas = season.toLowerCase();

    return requirements[crop]?[seas] ??
        requirements[crop]?['all'] ??
        5.0; // Default 5 mm/day
  }
}

/// Area measurement in different units
class FieldAreaMeasurement {
  final double squareMeters;
  final double hectares;
  final double acres;
  final double guntas;
  final double squareFeet;

  const FieldAreaMeasurement({
    required this.squareMeters,
    required this.hectares,
    required this.acres,
    required this.guntas,
    required this.squareFeet,
  });

  String get displayText => getDisplayText((text) => text);

  String getDisplayText(TranslateFunction tr) {
    if (hectares >= 1) {
      return '${hectares.toStringAsFixed(2)} ${tr('hectares')}';
    } else if (acres >= 1) {
      return '${acres.toStringAsFixed(2)} ${tr('acres')}';
    } else if (guntas >= 1) {
      return '${guntas.toStringAsFixed(2)} ${tr('guntas')}';
    } else {
      return '${squareMeters.toStringAsFixed(2)} ${tr('sq m')}';
    }
  }
}

/// Seed quantity estimate
class SeedEstimate {
  final String cropType;
  final double areaHectares;
  final double seedRatePerHectare;
  final double totalQuantityKg;
  final String unit;

  const SeedEstimate({
    required this.cropType,
    required this.areaHectares,
    required this.seedRatePerHectare,
    required this.totalQuantityKg,
    required this.unit,
  });

  String get displayText => getDisplayText((text) => text);
  String get rateText => getRateText((text) => text);

  String getDisplayText(TranslateFunction tr) {
    return '${totalQuantityKg.toStringAsFixed(2)} ${tr(unit)} ${tr('of')} $cropType ${tr('seeds needed')}';
  }

  String getRateText(TranslateFunction tr) {
    return '${tr('Rate')}: ${seedRatePerHectare.toStringAsFixed(1)} ${tr(unit)}/${tr('hectare')}';
  }
}

/// Fertilizer quantity estimate
class FertilizerEstimate {
  final String cropType;
  final String fertilizerType;
  final double areaHectares;
  final double ratePerHectare;
  final double totalQuantityKg;
  final String unit;

  const FertilizerEstimate({
    required this.cropType,
    required this.fertilizerType,
    required this.areaHectares,
    required this.ratePerHectare,
    required this.totalQuantityKg,
    required this.unit,
  });

  String get displayText => getDisplayText((text) => text);
  String get rateText => getRateText((text) => text);

  String getDisplayText(TranslateFunction tr) {
    return '${totalQuantityKg.toStringAsFixed(2)} ${tr(unit)} ${tr('of')} $fertilizerType';
  }

  String getRateText(TranslateFunction tr) {
    return '${tr('Rate')}: ${ratePerHectare.toStringAsFixed(1)} ${tr(unit)}/${tr('hectare')}';
  }
}

/// Irrigation water requirement estimate
class IrrigationEstimate {
  final String cropType;
  final double areaHectares;
  final double dailyRequirementMM;
  final int growthPeriodDays;
  final double totalWaterCubicMeters;
  final double totalWaterLiters;

  const IrrigationEstimate({
    required this.cropType,
    required this.areaHectares,
    required this.dailyRequirementMM,
    required this.growthPeriodDays,
    required this.totalWaterCubicMeters,
    required this.totalWaterLiters,
  });

  String get displayText => getDisplayText((text) => text);
  String get dailyText => getDailyText((text) => text);

  String getDisplayText(TranslateFunction tr) {
    if (totalWaterCubicMeters >= 1000) {
      return '${(totalWaterCubicMeters / 1000).toStringAsFixed(2)} ${tr('ML')}';
    }
    return '${totalWaterCubicMeters.toStringAsFixed(2)} ${tr('cubic meters')}';
  }

  String getDailyText(TranslateFunction tr) {
    return '${dailyRequirementMM.toStringAsFixed(1)} ${tr('mm/day')}';
  }
}

/// Field drawing validation and helper methods
class FieldDrawingHelper {
  /// Validate if a field boundary is valid
  static FieldValidation validateField(
    List<LatLng> boundary, [
    TranslateFunction? tr,
  ]) {
    final translate = tr ?? (text) => text;
    final errors = <String>[];

    if (boundary.length < 3) {
      errors.add(translate('A field must have at least 3 points'));
    }

    // Check for self-intersection
    if (boundary.length >= 4) {
      if (_hasSelfIntersection(boundary)) {
        errors.add(translate('Field boundary cannot intersect itself'));
      }
    }

    // Check for very small area
    if (boundary.length >= 3) {
      final area = FieldMeasurementService.calculateArea(boundary);
      if (area < 100) {
        // Less than 100 square meters
        errors.add(translate('Field area is too small (< 100 sq m)'));
      }
      if (area > 10000000) {
        // More than 1000 hectares
        errors.add(translate('Field area is too large (> 1000 hectares)'));
      }
    }

    return FieldValidation(isValid: errors.isEmpty, errors: errors);
  }

  /// Check if polygon has self-intersection
  static bool _hasSelfIntersection(List<LatLng> boundary) {
    for (int i = 0; i < boundary.length; i++) {
      final p1 = boundary[i];
      final p2 = boundary[(i + 1) % boundary.length];

      for (int j = i + 2; j < boundary.length; j++) {
        if (j == boundary.length - 1 && i == 0) continue; // Skip adjacent edges

        final p3 = boundary[j];
        final p4 = boundary[(j + 1) % boundary.length];

        if (_doSegmentsIntersect(p1, p2, p3, p4)) {
          return true;
        }
      }
    }
    return false;
  }

  /// Check if two line segments intersect
  static bool _doSegmentsIntersect(LatLng p1, LatLng p2, LatLng p3, LatLng p4) {
    final d1 = _direction(p3, p4, p1);
    final d2 = _direction(p3, p4, p2);
    final d3 = _direction(p1, p2, p3);
    final d4 = _direction(p1, p2, p4);

    if (((d1 > 0 && d2 < 0) || (d1 < 0 && d2 > 0)) &&
        ((d3 > 0 && d4 < 0) || (d3 < 0 && d4 > 0))) {
      return true;
    }

    return false;
  }

  /// Calculate direction (cross product)
  static double _direction(LatLng pi, LatLng pj, LatLng pk) {
    return (pk.latitude - pi.latitude) * (pj.longitude - pi.longitude) -
        (pj.latitude - pi.latitude) * (pk.longitude - pi.longitude);
  }

  /// Simplify polygon by removing unnecessary points
  static List<LatLng> simplifyPolygon(
    List<LatLng> boundary, {
    double tolerance = 0.0001,
  }) {
    if (boundary.length <= 3) return boundary;

    // Douglas-Peucker algorithm
    return _douglasPeucker(boundary, tolerance);
  }

  static List<LatLng> _douglasPeucker(List<LatLng> points, double tolerance) {
    if (points.length <= 2) return points;

    double maxDistance = 0;
    int index = 0;

    for (int i = 1; i < points.length - 1; i++) {
      final distance = _perpendicularDistance(
        points[i],
        points[0],
        points[points.length - 1],
      );

      if (distance > maxDistance) {
        maxDistance = distance;
        index = i;
      }
    }

    if (maxDistance > tolerance) {
      final left = _douglasPeucker(points.sublist(0, index + 1), tolerance);
      final right = _douglasPeucker(points.sublist(index), tolerance);

      return [...left.sublist(0, left.length - 1), ...right];
    } else {
      return [points[0], points[points.length - 1]];
    }
  }

  static double _perpendicularDistance(
    LatLng point,
    LatLng lineStart,
    LatLng lineEnd,
  ) {
    final dx = lineEnd.latitude - lineStart.latitude;
    final dy = lineEnd.longitude - lineStart.longitude;

    final mag = math.sqrt(dx * dx + dy * dy);
    if (mag > 0) {
      final u =
          ((point.latitude - lineStart.latitude) * dx +
              (point.longitude - lineStart.longitude) * dy) /
          (mag * mag);

      final intersectionLat = lineStart.latitude + u * dx;
      final intersectionLng = lineStart.longitude + u * dy;

      final dLat = point.latitude - intersectionLat;
      final dLng = point.longitude - intersectionLng;

      return math.sqrt(dLat * dLat + dLng * dLng);
    }

    return 0;
  }
}

/// Field validation result
class FieldValidation {
  final bool isValid;
  final List<String> errors;

  const FieldValidation({required this.isValid, required this.errors});
}
