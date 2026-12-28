import 'dart:convert';
import 'package:http/http.dart' as http;
import 'dart:math';
import '../config.dart';

class RouteResult {
  final List<dynamic>
  points; // For Google: polyline points; For OSRM: list of [lon,lat]
  final double distanceMeters;
  final double durationSeconds;
  RouteResult({
    required this.points,
    required this.distanceMeters,
    required this.durationSeconds,
  });
}

class RoutingService {
  // Google Directions API requires a server-side proxy typically; here we'll use the Maps SDK if available
  // For now, we implement only OSRM HTTP calls, and a placeholder for Google path distance via Distance Matrix alternative.

  Future<RouteResult?> osrmRoute({
    required double fromLat,
    required double fromLon,
    required double toLat,
    required double toLon,
  }) async {
    final base = AppConfig.osrmBaseUrl;
    final profile = 'car';
    final url = Uri.parse(
      '$base/route/v1/$profile/$fromLon,$fromLat;$toLon,$toLat?overview=full&geometries=polyline',
    );
    final res = await http.get(url);
    if (res.statusCode != 200) return null;
    final data = json.decode(res.body) as Map<String, dynamic>;
    final routes = (data['routes'] as List?) ?? const [];
    if (routes.isEmpty) return null;
    final r = routes.first as Map<String, dynamic>;
    return RouteResult(
      points: [r['geometry']],
      distanceMeters: (r['distance'] ?? 0).toDouble(),
      durationSeconds: (r['duration'] ?? 0).toDouble(),
    );
  }

  Future<RouteResult?> googleDistance({
    required double fromLat,
    required double fromLon,
    required double toLat,
    required double toLon,
  }) async {
    // Placeholder: use spherical law to estimate distance; duration rough estimate (rural avg 40km/h)
    const earthRadius = 6371000.0;
    double toRad(double d) => d * 3.141592653589793 / 180.0;
    final dLat = toRad(toLat - fromLat);
    final dLon = toRad(toLon - fromLon);
    final a =
        (sin(dLat / 2) * sin(dLat / 2)) +
        cos(toRad(fromLat)) *
            cos(toRad(toLat)) *
            (sin(dLon / 2) * sin(dLon / 2));
    final c = 2 * atan2(sqrt(a), sqrt(1 - a));
    final distance = earthRadius * c;
    final duration = distance / (40 * (1000 / 3600)); // 40 km/h to m/s
    return RouteResult(
      points: const [],
      distanceMeters: distance,
      durationSeconds: duration,
    );
  }
}
