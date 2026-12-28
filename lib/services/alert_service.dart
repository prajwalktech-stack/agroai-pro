import 'package:timezone/timezone.dart' as tz;
import '/services/weather/weather_facade.dart';
import '/services/weather/models.dart';
import '/services/notification_helper.dart';
import '/services/voice_assistant.dart';

class AlertService {
  // simple thresholds
  static const heavyRainThresholdMm = 50.0; // daily
  static const drought7DayThresholdMm = 5.0; // total week
  static const heatwaveThresholdC = 40.0; // daily max

  // Check weather and notify immediately for any detected extreme alerts.
  static Future<List<Map<String, dynamic>>> checkAndNotify({
    required double lat,
    required double lon,
    required String locale,
    bool voice = false,
  }) async {
    // General alerts: prefer default provider (Open-Meteo) with graceful fallbacks
    final bundle = await WeatherFacade.fetchSmart(lat: lat, lon: lon);

    final alerts = detectAlerts(bundle);

    if (alerts.isEmpty) return [];

    await NotificationHelper.ensureInit();

    final now = tz.TZDateTime.now(tz.local);
    int base = DateTime.now().millisecondsSinceEpoch.remainder(1000000);
    int id = base;

    final persisted = <Map<String, dynamic>>[];

    for (final a in alerts) {
      final title = a['title'] as String;
      final body = a['body'] as String;
      final when = now.add(const Duration(seconds: 2));
      await NotificationHelper.scheduleOnce(
        id: id,
        when: when,
        title: title,
        body: body,
      );
      persisted.add({
        'id': id,
        'when': when.toIso8601String(),
        'title': title,
        'body': body,
      });
      id++;
      if (voice) {
        try {
          await VoiceAssistant.instance.speak(body, locale: locale);
        } catch (_) {}
      }
    }

    // persist last alerts
    final metaKey = 'weather::alerts::last';
    await NotificationHelper.persistMetadata(metaKey, {
      'createdAt': DateTime.now().toIso8601String(),
      'alerts': persisted,
    });

    return alerts;
  }

  static List<Map<String, String>> detectAlerts(WeatherBundle bundle) {
    final out = <Map<String, String>>[];

    // Heavy rain: any daily precipitation >= threshold
    for (final d in bundle.daily) {
      if (d.precipitationSumMm >= heavyRainThresholdMm) {
        out.add({
          'title': 'Heavy rain expected',
          'body':
              'Heavy rain (${d.precipitationSumMm.toStringAsFixed(0)} mm) expected on ${d.date.toLocal().toIso8601String().split('T').first}',
        });
        break;
      }
    }

    // Drought: 7-day sum low
    final weekSum = bundle.daily.fold<double>(
      0.0,
      (p, e) => p + e.precipitationSumMm,
    );
    if (weekSum <= drought7DayThresholdMm) {
      out.add({
        'title': 'Dry spell detected',
        'body':
            'Low rainfall forecast over the next week (${weekSum.toStringAsFixed(1)} mm). Consider irrigation planning.',
      });
    }

    // Heatwave: any daily max >= threshold
    for (final d in bundle.daily) {
      if (d.maxTempC >= heatwaveThresholdC) {
        out.add({
          'title': 'Heatwave alert',
          'body':
              'High temperatures (${d.maxTempC.toStringAsFixed(0)}°C) expected on ${d.date.toLocal().toIso8601String().split('T').first}',
        });
        break;
      }
    }

    return out;
  }
}
