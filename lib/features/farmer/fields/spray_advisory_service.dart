// Three-tier translation: Google Translation API → Azure Translation API → Offline Static Translations

import 'package:agroai_pro/services/weather/weather_facade.dart';
import 'field_models.dart';
import 'field_repository.dart';

/// Compute spray advisory for next 12 hours.
/// Status rules (simple heuristic):
/// - Unfavourable: precipitation > 0.5mm OR wind > 15 km/h OR humidity > 90%
/// - Moderate: (precipitation > 0 && <=0.5) OR wind 10-15 OR humidity 80-90
/// - Optimal: otherwise
Future<FieldProfile?> computeSprayAdvisory(FieldProfile field) async {
  if (field.boundary.isEmpty) return field;
  // Use centroid (average) of boundary
  double lat = 0, lng = 0;
  for (final p in field.boundary) {
    lat += p.lat;
    lng += p.lng;
  }
  lat /= field.boundary.length;
  lng /= field.boundary.length;
  final bundle = await WeatherFacade.fetch(lat: lat, lon: lng);
  final now = DateTime.now();
  final cutoff = now.add(const Duration(hours: 12));
  final map = <String, String>{};
  for (final h in bundle.hourly) {
    if (h.time.isBefore(now) || h.time.isAfter(cutoff)) continue;
    final status = _classify(h.precipitationMm, h.windKmh, h.humidityPct);
    map[h.time.toUtc().toIso8601String()] = status;
  }
  final updated = field.copyWith(
    sprayAdvisory: map,
    sprayAdvisoryFetchedAt: DateTime.now(),
  );
  await FieldRepository.updateField(updated);
  return updated;
}

String _classify(double rain, double wind, double humidity) {
  if (rain > 0.5 || wind > 15 || humidity > 90) return 'unfavourable';
  if ((rain > 0 && rain <= 0.5) ||
      (wind >= 10 && wind <= 15) ||
      (humidity >= 80 && humidity <= 90)) {
    return 'moderate';
  }
  return 'optimal';
}

bool isAdvisoryStale(FieldProfile f) {
  final ts = f.sprayAdvisoryFetchedAt;
  if (ts == null) return true;
  return DateTime.now().difference(ts) > const Duration(hours: 2);
}
