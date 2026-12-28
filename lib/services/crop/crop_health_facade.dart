import '../config.dart';
import 'sentinelhub_service.dart';
import 'sentinel_models.dart';
import '../agro/agromonitoring_service.dart';

class CropHealthFacade {
  /// NDVI time series via Sentinel Hub; if missing token, fallback to AgroMonitoring NDVI if polygonId provided.
  static Future<List<SentinelNdviPoint>> ndviTimeSeriesPoint({
    required double lat,
    required double lon,
    required DateTime from,
    required DateTime to,
    String? agroPolygonId,
  }) async {
    if (AppConfig.sentinelHubToken.isNotEmpty) {
      final sh = SentinelHubService();
      return sh.ndviTimeSeries(lat: lat, lon: lon, from: from, to: to);
    }
    if (agroPolygonId != null && agroPolygonId.isNotEmpty) {
      final ag = AgroMonitoringService();
      final ndvi = await ag.fetchNdvi(
        polygonId: agroPolygonId,
        from: from,
        to: to,
      );
      return ndvi.map((e) => SentinelNdviPoint(e.date, e.ndvi)).toList();
    }
    throw StateError(
      'No Sentinel Hub token and no AgroMonitoring polygon provided for NDVI.',
    );
  }

  /// Extended: request additional vegetation metrics (LAI/Chlorophyll) when available.
  /// For now we return NDVI points as-is and use flags to switch evalscript server-side.
  static Future<List<SentinelVegPoint>> ndviWithExtras({
    required double lat,
    required double lon,
    required DateTime from,
    required DateTime to,
    bool includeLai = false,
    bool includeChlorophyll = false,
  }) async {
    if (AppConfig.sentinelHubToken.isEmpty) {
      // Fallback to plain NDVI if no token; extras unavailable.
      final pts = await ndviTimeSeriesPoint(
        lat: lat,
        lon: lon,
        from: from,
        to: to,
      );
      return pts
          .map((e) => SentinelVegPoint(date: e.date, ndvi: e.ndvi))
          .toList();
    }
    final sh = SentinelHubService();
    return sh.vegetationTimeSeries(
      lat: lat,
      lon: lon,
      from: from,
      to: to,
      includeLai: includeLai,
      includeChlorophyll: includeChlorophyll,
    );
  }
}
