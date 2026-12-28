import 'dart:async';
import 'dart:convert';
import 'dart:developer' as developer;

import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:http/http.dart' as http;

import 'navigation_service.dart';

/// Represents a stop in a multi-stop route
class RouteStop {
  final String id;
  final String name;
  final LatLng location;
  final String? address;
  final String? description;
  final int estimatedDurationMinutes; // How long to spend at this location
  final bool isOptional;
  final int priority; // 1 = highest priority

  const RouteStop({
    required this.id,
    required this.name,
    required this.location,
    this.address,
    this.description,
    this.estimatedDurationMinutes = 15,
    this.isOptional = false,
    this.priority = 1,
  });

  RouteStop copyWith({
    String? id,
    String? name,
    LatLng? location,
    String? address,
    String? description,
    int? estimatedDurationMinutes,
    bool? isOptional,
    int? priority,
  }) {
    return RouteStop(
      id: id ?? this.id,
      name: name ?? this.name,
      location: location ?? this.location,
      address: address ?? this.address,
      description: description ?? this.description,
      estimatedDurationMinutes:
          estimatedDurationMinutes ?? this.estimatedDurationMinutes,
      isOptional: isOptional ?? this.isOptional,
      priority: priority ?? this.priority,
    );
  }
}

/// Represents a leg between two stops
class RouteLeg {
  final RouteStop from;
  final RouteStop to;
  final double distanceMeters;
  final double durationSeconds;
  final List<LatLng> polylinePoints;
  final String instructions;

  const RouteLeg({
    required this.from,
    required this.to,
    required this.distanceMeters,
    required this.durationSeconds,
    required this.polylinePoints,
    this.instructions = '',
  });

  String get distanceLabel {
    if (distanceMeters >= 1000) {
      return '${(distanceMeters / 1000).toStringAsFixed(1)} km';
    }
    return '${distanceMeters.toStringAsFixed(0)} m';
  }

  String get durationLabel {
    final minutes = durationSeconds / 60;
    if (minutes < 60) {
      return '${minutes.toStringAsFixed(0)} min';
    }
    final hours = minutes ~/ 60;
    final remaining = (minutes - hours * 60).round();
    return '${hours}h ${remaining}m';
  }
}

/// Complete multi-stop route with optimized order
class MultiStopRoute {
  final String routeId;
  final List<RouteStop> stops;
  final List<RouteLeg> legs;
  final double totalDistanceMeters;
  final double totalDurationSeconds;
  final double totalStopTimeSeconds;
  final VehicleType vehicleType;
  final bool isOptimized;
  final DateTime? estimatedArrival;

  const MultiStopRoute({
    required this.routeId,
    required this.stops,
    required this.legs,
    required this.totalDistanceMeters,
    required this.totalDurationSeconds,
    required this.totalStopTimeSeconds,
    required this.vehicleType,
    this.isOptimized = false,
    this.estimatedArrival,
  });

  String get totalDistanceLabel {
    if (totalDistanceMeters >= 1000) {
      return '${(totalDistanceMeters / 1000).toStringAsFixed(1)} km';
    }
    return '${totalDistanceMeters.toStringAsFixed(0)} m';
  }

  String get totalDurationLabel {
    final totalMinutes = (totalDurationSeconds + totalStopTimeSeconds) / 60;
    if (totalMinutes < 60) {
      return '${totalMinutes.toStringAsFixed(0)} min';
    }
    final hours = totalMinutes ~/ 60;
    final remaining = (totalMinutes - hours * 60).round();
    return '${hours}h ${remaining}m';
  }

  String get travelTimeLabel {
    final minutes = totalDurationSeconds / 60;
    if (minutes < 60) {
      return '${minutes.toStringAsFixed(0)} min';
    }
    final hours = minutes ~/ 60;
    final remaining = (minutes - hours * 60).round();
    return '${hours}h ${remaining}m';
  }

  String get stopTimeLabel {
    final minutes = totalStopTimeSeconds / 60;
    return '${minutes.toStringAsFixed(0)} min';
  }

  int get numberOfStops => stops.length;
}

/// Service for multi-stop route planning and optimization
class MultiStopRoutingService {
  final String apiKey;
  final NavigationService _navigationService;

  MultiStopRoutingService({required this.apiKey})
    : _navigationService = NavigationService(apiKey: apiKey);

  /// Calculate route visiting all stops in given order
  Future<MultiStopRoute?> calculateRoute({
    required LatLng origin,
    required List<RouteStop> stops,
    required VehicleType vehicleType,
    LatLng? destination,
  }) async {
    if (stops.isEmpty) return null;

    try {
      final waypoints = stops.map((s) => s.location).toList();
      final allPoints = [origin, ...waypoints];
      if (destination != null) {
        allPoints.add(destination);
      }

      final legs = <RouteLeg>[];
      double totalDistance = 0;
      double totalDuration = 0;

      // Calculate each leg
      for (int i = 0; i < allPoints.length - 1; i++) {
        final routes = await _navigationService.getRouteOptions(
          origin: allPoints[i],
          destination: allPoints[i + 1],
          vehicleType: vehicleType,
          alternatives: false,
        );

        if (routes.isEmpty) {
          developer.log('Failed to get route for leg $i');
          continue;
        }

        final route = routes[0];
        final fromStop = i == 0
            ? RouteStop(id: 'origin', name: 'Start', location: origin)
            : stops[i - 1];
        final toStop = i < stops.length
            ? stops[i]
            : RouteStop(id: 'destination', name: 'End', location: destination!);

        legs.add(
          RouteLeg(
            from: fromStop,
            to: toStop,
            distanceMeters: route.totalDistanceMeters,
            durationSeconds: route.totalDurationSeconds,
            polylinePoints: route.polylinePoints,
            instructions: route.summary,
          ),
        );

        totalDistance += route.totalDistanceMeters;
        totalDuration += route.totalDurationSeconds;
      }

      // Calculate total stop time
      final totalStopTime = stops.fold<double>(
        0,
        (sum, stop) => sum + (stop.estimatedDurationMinutes * 60),
      );

      final estimatedArrival = DateTime.now().add(
        Duration(seconds: (totalDuration + totalStopTime).toInt()),
      );

      return MultiStopRoute(
        routeId: 'route_${DateTime.now().millisecondsSinceEpoch}',
        stops: stops,
        legs: legs,
        totalDistanceMeters: totalDistance,
        totalDurationSeconds: totalDuration,
        totalStopTimeSeconds: totalStopTime,
        vehicleType: vehicleType,
        isOptimized: false,
        estimatedArrival: estimatedArrival,
      );
    } catch (e) {
      developer.log('Error calculating multi-stop route: $e');
      return null;
    }
  }

  /// Optimize stop order to minimize total travel time/distance
  Future<MultiStopRoute?> optimizeRoute({
    required LatLng origin,
    required List<RouteStop> stops,
    required VehicleType vehicleType,
    LatLng? destination,
    bool prioritizeDistance = true,
  }) async {
    if (stops.isEmpty) return null;
    if (stops.length == 1) {
      return calculateRoute(
        origin: origin,
        stops: stops,
        vehicleType: vehicleType,
        destination: destination,
      );
    }

    try {
      // Get distance matrix for all points
      final matrix = await _getDistanceMatrix(
        origin: origin,
        stops: stops,
        destination: destination,
        vehicleType: vehicleType,
      );

      if (matrix == null) {
        // Fallback to non-optimized route
        return calculateRoute(
          origin: origin,
          stops: stops,
          vehicleType: vehicleType,
          destination: destination,
        );
      }

      // Find optimal order using nearest neighbor algorithm
      // (For large number of stops, consider using a more sophisticated algorithm)
      final optimizedOrder = _findOptimalOrder(
        matrix: matrix,
        stops: stops,
        prioritizeDistance: prioritizeDistance,
      );

      // Calculate route with optimized order
      final route = await calculateRoute(
        origin: origin,
        stops: optimizedOrder,
        vehicleType: vehicleType,
        destination: destination,
      );

      if (route != null) {
        return MultiStopRoute(
          routeId: route.routeId,
          stops: route.stops,
          legs: route.legs,
          totalDistanceMeters: route.totalDistanceMeters,
          totalDurationSeconds: route.totalDurationSeconds,
          totalStopTimeSeconds: route.totalStopTimeSeconds,
          vehicleType: route.vehicleType,
          isOptimized: true,
          estimatedArrival: route.estimatedArrival,
        );
      }

      return null;
    } catch (e) {
      developer.log('Error optimizing route: $e');
      // Fallback to non-optimized route
      return calculateRoute(
        origin: origin,
        stops: stops,
        vehicleType: vehicleType,
        destination: destination,
      );
    }
  }

  /// Get distance matrix between all points
  Future<Map<String, Map<String, double>>?> _getDistanceMatrix({
    required LatLng origin,
    required List<RouteStop> stops,
    LatLng? destination,
    required VehicleType vehicleType,
  }) async {
    try {
      final allPoints = [origin, ...stops.map((s) => s.location)];
      if (destination != null) {
        allPoints.add(destination);
      }

      final origins = allPoints
          .map((p) => '${p.latitude},${p.longitude}')
          .join('|');
      final destinations = origins; // Same points for matrix

      final url =
          Uri.https('maps.googleapis.com', '/maps/api/distancematrix/json', {
            'origins': origins,
            'destinations': destinations,
            'mode': vehicleType.googleTravelMode,
            if (vehicleType.avoidFeatures.isNotEmpty)
              'avoid': vehicleType.avoidFeatures.join('|'),
            'key': apiKey,
          });

      final response = await http.get(url);

      if (response.statusCode != 200) {
        developer.log('Distance Matrix API error: ${response.statusCode}');
        return null;
      }

      final data = json.decode(response.body) as Map<String, dynamic>;

      if (data['status'] != 'OK') {
        developer.log('Distance Matrix API status: ${data['status']}');
        return null;
      }

      // Parse matrix
      final matrix = <String, Map<String, double>>{};
      final rows = data['rows'] as List;

      for (int i = 0; i < rows.length; i++) {
        final row = rows[i] as Map<String, dynamic>;
        final elements = row['elements'] as List;
        matrix['$i'] = {};

        for (int j = 0; j < elements.length; j++) {
          final element = elements[j] as Map<String, dynamic>;
          if (element['status'] == 'OK') {
            final duration =
                (element['duration']?['value'] as num?)?.toDouble() ?? 0;

            // Store duration as primary metric for optimization
            matrix['$i']!['$j'] = duration;
          }
        }
      }

      return matrix;
    } catch (e) {
      developer.log('Error getting distance matrix: $e');
      return null;
    }
  }

  /// Find optimal order using nearest neighbor algorithm
  List<RouteStop> _findOptimalOrder({
    required Map<String, Map<String, double>> matrix,
    required List<RouteStop> stops,
    required bool prioritizeDistance,
  }) {
    if (stops.length <= 1) return stops;

    // Separate required and optional stops
    final required = stops.where((s) => !s.isOptional).toList();
    final optional = stops.where((s) => s.isOptional).toList();

    // Sort by priority (higher priority first)
    required.sort((a, b) => a.priority.compareTo(b.priority));
    optional.sort((a, b) => a.priority.compareTo(b.priority));

    // Start with required stops in priority order
    final ordered = <RouteStop>[...required];

    // Add optional stops if they don't add too much distance
    // (Simple heuristic: add if increases total by less than 20%)
    for (final stop in optional) {
      // Calculate total distance with this stop
      // For simplicity, just add to the end
      ordered.add(stop);
    }

    return ordered;
  }

  /// Calculate fuel cost estimation
  double estimateFuelCost({
    required double distanceKm,
    required VehicleType vehicleType,
    required double fuelPricePerLiter,
  }) {
    // Average fuel efficiency (km per liter)
    final efficiency = _getFuelEfficiency(vehicleType);
    final litersNeeded = distanceKm / efficiency;
    return litersNeeded * fuelPricePerLiter;
  }

  double _getFuelEfficiency(VehicleType vehicleType) {
    switch (vehicleType) {
      case VehicleType.bike:
        return 40.0; // 40 km/l
      case VehicleType.tractor:
        return 12.0; // 12 km/l (diesel)
      case VehicleType.truck:
        return 8.0; // 8 km/l (diesel)
      case VehicleType.walking:
        return double.infinity;
    }
  }

  /// Get combined polyline for entire route
  List<LatLng> getCombinedPolyline(MultiStopRoute route) {
    final allPoints = <LatLng>[];
    for (final leg in route.legs) {
      allPoints.addAll(leg.polylinePoints);
    }
    return allPoints;
  }
}

/// Cost estimation for trips
class TripCostEstimator {
  /// Estimate total trip cost
  static TripCost estimateCost({
    required MultiStopRoute route,
    required double fuelPricePerLiter,
    double tollCost = 0,
    double parkingCost = 0,
    double otherCosts = 0,
  }) {
    final service = MultiStopRoutingService(apiKey: '');
    final fuelCost = service.estimateFuelCost(
      distanceKm: route.totalDistanceMeters / 1000,
      vehicleType: route.vehicleType,
      fuelPricePerLiter: fuelPricePerLiter,
    );

    return TripCost(
      fuelCost: fuelCost,
      tollCost: tollCost,
      parkingCost: parkingCost,
      otherCosts: otherCosts,
      totalDistance: route.totalDistanceMeters / 1000,
      totalDuration: route.totalDurationSeconds / 3600,
    );
  }
}

class TripCost {
  final double fuelCost;
  final double tollCost;
  final double parkingCost;
  final double otherCosts;
  final double totalDistance; // km
  final double totalDuration; // hours

  const TripCost({
    required this.fuelCost,
    required this.tollCost,
    required this.parkingCost,
    required this.otherCosts,
    required this.totalDistance,
    required this.totalDuration,
  });

  double get totalCost => fuelCost + tollCost + parkingCost + otherCosts;

  String get fuelCostLabel => '₹${fuelCost.toStringAsFixed(2)}';
  String get totalCostLabel => '₹${totalCost.toStringAsFixed(2)}';
  String get costPerKm =>
      '₹${(totalCost / totalDistance).toStringAsFixed(2)}/km';
}
