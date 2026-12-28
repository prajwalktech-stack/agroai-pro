import 'dart:convert';
import 'dart:developer' as developer;

import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:http/http.dart' as http;

enum VehicleType { bike, tractor, truck, walking }

extension VehicleTypeExt on VehicleType {
  String get label {
    switch (this) {
      case VehicleType.bike:
        return 'Bike';
      case VehicleType.tractor:
        return 'Tractor';
      case VehicleType.truck:
        return 'Truck';
      case VehicleType.walking:
        return 'Walking';
    }
  }

  IconData get icon {
    switch (this) {
      case VehicleType.bike:
        return Icons.two_wheeler;
      case VehicleType.tractor:
        return Icons.agriculture;
      case VehicleType.truck:
        return Icons.local_shipping;
      case VehicleType.walking:
        return Icons.directions_walk;
    }
  }

  String get googleTravelMode {
    switch (this) {
      case VehicleType.bike:
        return 'bicycling';
      case VehicleType.tractor:
      case VehicleType.truck:
        return 'driving';
      case VehicleType.walking:
        return 'walking';
    }
  }

  List<String> get avoidFeatures {
    switch (this) {
      case VehicleType.bike:
        return [];
      case VehicleType.tractor:
        return ['highways', 'tolls'];
      case VehicleType.truck:
        return ['ferries'];
      case VehicleType.walking:
        return [];
    }
  }
}

class RouteStep {
  final String instruction;
  final double distanceMeters;
  final double durationSeconds;
  final LatLng startLocation;
  final LatLng endLocation;
  final String? maneuver;

  const RouteStep({
    required this.instruction,
    required this.distanceMeters,
    required this.durationSeconds,
    required this.startLocation,
    required this.endLocation,
    this.maneuver,
  });

  String get distanceLabel {
    if (distanceMeters >= 1000) {
      return '${(distanceMeters / 1000).toStringAsFixed(1)} km';
    }
    return '${distanceMeters.toStringAsFixed(0)} m';
  }

  String get durationLabel {
    final minutes = durationSeconds / 60;
    if (minutes < 1) {
      return '${durationSeconds.toStringAsFixed(0)} sec';
    }
    return '${minutes.toStringAsFixed(0)} min';
  }
}

class NavigationRoute {
  final String routeId;
  final List<LatLng> polylinePoints;
  final List<RouteStep> steps;
  final double totalDistanceMeters;
  final double totalDurationSeconds;
  final String summary;
  final VehicleType vehicleType;
  final LatLng startLocation;
  final LatLng endLocation;
  final List<String> warnings;

  const NavigationRoute({
    required this.routeId,
    required this.polylinePoints,
    required this.steps,
    required this.totalDistanceMeters,
    required this.totalDurationSeconds,
    required this.summary,
    required this.vehicleType,
    required this.startLocation,
    required this.endLocation,
    this.warnings = const [],
  });

  String get totalDistanceLabel {
    if (totalDistanceMeters >= 1000) {
      return '${(totalDistanceMeters / 1000).toStringAsFixed(1)} km';
    }
    return '${totalDistanceMeters.toStringAsFixed(0)} m';
  }

  String get totalDurationLabel {
    final minutes = totalDurationSeconds / 60;
    if (minutes < 60) {
      return '${minutes.toStringAsFixed(0)} min';
    }
    final hours = minutes ~/ 60;
    final remaining = (minutes - hours * 60).round();
    if (remaining == 0) {
      return '${hours}h';
    }
    return '${hours}h ${remaining}m';
  }

  String get etaLabel {
    final eta = DateTime.now().add(
      Duration(seconds: totalDurationSeconds.toInt()),
    );
    return '${eta.hour.toString().padLeft(2, '0')}:${eta.minute.toString().padLeft(2, '0')}';
  }
}

class NavigationService {
  final String apiKey;

  NavigationService({required this.apiKey});

  /// Get multiple route options from origin to destination
  Future<List<NavigationRoute>> getRouteOptions({
    required LatLng origin,
    required LatLng destination,
    VehicleType vehicleType = VehicleType.bike,
    bool alternatives = true,
  }) async {
    try {
      final url =
          Uri.https('maps.googleapis.com', '/maps/api/directions/json', {
            'origin': '${origin.latitude},${origin.longitude}',
            'destination': '${destination.latitude},${destination.longitude}',
            'mode': vehicleType.googleTravelMode,
            'alternatives': alternatives.toString(),
            if (vehicleType.avoidFeatures.isNotEmpty)
              'avoid': vehicleType.avoidFeatures.join('|'),
            'key': apiKey,
          });

      final response = await http.get(url);

      if (response.statusCode != 200) {
        developer.log('Directions API error: ${response.statusCode}');
        return [];
      }

      final data = json.decode(response.body) as Map<String, dynamic>;

      if (data['status'] != 'OK') {
        developer.log('Directions API status: ${data['status']}');
        return [];
      }

      final routes = data['routes'] as List<dynamic>;

      return routes.asMap().entries.map((entry) {
        final index = entry.key;
        final route = entry.value as Map<String, dynamic>;

        return _parseRoute(
          route: route,
          routeId: 'route_$index',
          vehicleType: vehicleType,
          origin: origin,
          destination: destination,
        );
      }).toList();
    } catch (e) {
      developer.log('Error getting routes: $e');
      return [];
    }
  }

  NavigationRoute _parseRoute({
    required Map<String, dynamic> route,
    required String routeId,
    required VehicleType vehicleType,
    required LatLng origin,
    required LatLng destination,
  }) {
    final legs = route['legs'] as List<dynamic>;
    final firstLeg = legs[0] as Map<String, dynamic>;

    final steps = <RouteStep>[];
    final allSteps = firstLeg['steps'] as List<dynamic>;

    for (final step in allSteps) {
      final stepData = step as Map<String, dynamic>;
      final startLoc = stepData['start_location'] as Map<String, dynamic>;
      final endLoc = stepData['end_location'] as Map<String, dynamic>;

      steps.add(
        RouteStep(
          instruction: _stripHtml(
            stepData['html_instructions'] as String? ?? '',
          ),
          distanceMeters:
              (stepData['distance']?['value'] as num?)?.toDouble() ?? 0.0,
          durationSeconds:
              (stepData['duration']?['value'] as num?)?.toDouble() ?? 0.0,
          startLocation: LatLng(
            startLoc['lat'] as double,
            startLoc['lng'] as double,
          ),
          endLocation: LatLng(endLoc['lat'] as double, endLoc['lng'] as double),
          maneuver: stepData['maneuver'] as String?,
        ),
      );
    }

    final polylinePoints = _decodePolyline(
      route['overview_polyline']?['points'] as String? ?? '',
    );

    final warnings =
        (route['warnings'] as List<dynamic>?)
            ?.map((w) => w.toString())
            .toList() ??
        [];

    return NavigationRoute(
      routeId: routeId,
      polylinePoints: polylinePoints,
      steps: steps,
      totalDistanceMeters:
          (firstLeg['distance']?['value'] as num?)?.toDouble() ?? 0.0,
      totalDurationSeconds:
          (firstLeg['duration']?['value'] as num?)?.toDouble() ?? 0.0,
      summary: route['summary'] as String? ?? '',
      vehicleType: vehicleType,
      startLocation: origin,
      endLocation: destination,
      warnings: warnings,
    );
  }

  /// Decode Google Maps polyline string to list of LatLng points
  List<LatLng> _decodePolyline(String encoded) {
    final points = <LatLng>[];
    int index = 0;
    int lat = 0;
    int lng = 0;

    while (index < encoded.length) {
      int shift = 0;
      int result = 0;
      int byte;

      do {
        byte = encoded.codeUnitAt(index++) - 63;
        result |= (byte & 0x1f) << shift;
        shift += 5;
      } while (byte >= 0x20);

      int dlat = ((result & 1) != 0 ? ~(result >> 1) : (result >> 1));
      lat += dlat;

      shift = 0;
      result = 0;

      do {
        byte = encoded.codeUnitAt(index++) - 63;
        result |= (byte & 0x1f) << shift;
        shift += 5;
      } while (byte >= 0x20);

      int dlng = ((result & 1) != 0 ? ~(result >> 1) : (result >> 1));
      lng += dlng;

      points.add(LatLng(lat / 1E5, lng / 1E5));
    }

    return points;
  }

  /// Strip HTML tags from instructions
  String _stripHtml(String html) {
    return html
        .replaceAll(RegExp(r'<[^>]*>'), '')
        .replaceAll('&nbsp;', ' ')
        .replaceAll('&amp;', '&')
        .replaceAll('&lt;', '<')
        .replaceAll('&gt;', '>')
        .trim();
  }

  /// Get estimated time of arrival
  DateTime getETA(NavigationRoute route) {
    return DateTime.now().add(
      Duration(seconds: route.totalDurationSeconds.toInt()),
    );
  }

  /// Open navigation in external apps
  Future<Uri> getGoogleMapsUrl({
    required LatLng destination,
    LatLng? origin,
    VehicleType vehicleType = VehicleType.bike,
  }) async {
    final originParam = origin != null
        ? '${origin.latitude},${origin.longitude}'
        : 'My+Location';

    return Uri.parse(
      'https://www.google.com/maps/dir/?api=1'
      '&origin=$originParam'
      '&destination=${destination.latitude},${destination.longitude}'
      '&travelmode=${vehicleType.googleTravelMode}',
    );
  }
}
