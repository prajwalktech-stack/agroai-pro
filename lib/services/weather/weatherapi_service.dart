import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';

import '../config.dart';
import '../cost/cost_controls.dart';
import '../cost/persistent_cache.dart';
import '../cost/usage_limiter.dart';
import 'models.dart';
import 'weather_providers.dart';

class WeatherApiComClient implements WeatherClient {
  static const _base = 'https://api.weatherapi.com/v1';

  String get _key => AppConfig.weatherApiComKey;

  @override
  Future<WeatherBundle> fetch({
    required double lat,
    required double lon,
  }) async {
    final cacheKey = '$lat,$lon';
    final persisted = await PersistentCache.get('weatherapi_bundle', cacheKey);
    if (persisted != null) {
      final decoded = json.decode(persisted) as Map<String, dynamic>;
      return _bundleFromJson(decoded);
    }

    final allowed = await UsageLimiter.canUse(
      'weather',
      CostControls.dailyWeatherRequests,
    );
    if (!allowed) {
      throw StateError('Daily weather quota reached.');
    }

    if (_key.isEmpty) {
      throw StateError(
        'WeatherAPI key missing. Pass --dart-define=WEATHERAPI_API_KEY=...',
      );
    }
    // forecast.json provides current + forecast
    final uri = Uri.parse(
      '$_base/forecast.json?key=$_key&q=$lat,$lon&aqi=yes&days=7&alerts=no',
    );
    final res = await http.get(uri);
    if (res.statusCode != 200) {
      throw Exception('WeatherAPI fetch failed: ${res.statusCode}');
    }
    final j = json.decode(res.body) as Map<String, dynamic>;
    final hourly = _parseHourly(j);
    final daily = _parseDaily(j);
    final bundle = WeatherBundle(hourly, daily);
    await UsageLimiter.increment('weather');
    await PersistentCache.set(
      'weatherapi_bundle',
      cacheKey,
      json.encode(_bundleToJson(bundle)),
      ttl: Duration(minutes: CostControls.weatherCacheMinutes),
    );
    return bundle;
  }

  Map<String, dynamic> _bundleToJson(WeatherBundle bundle) {
    return {
      'hourly': bundle.hourly
          .map(
            (h) => {
              'time': h.time.toIso8601String(),
              'temperatureC': h.temperatureC,
              'humidityPct': h.humidityPct,
              'windKmh': h.windKmh,
              'precipitationMm': h.precipitationMm,
              'conditionCode': h.conditionCode,
              'conditionGroup': h.conditionGroup,
              'isDay': h.isDay,
            },
          )
          .toList(),
      'daily': bundle.daily
          .map(
            (d) => {
              'date': d.date.toIso8601String(),
              'maxTempC': d.maxTempC,
              'precipitationSumMm': d.precipitationSumMm,
              'sunrise': d.sunrise?.toIso8601String(),
              'sunset': d.sunset?.toIso8601String(),
            },
          )
          .toList(),
    };
  }

  WeatherBundle _bundleFromJson(Map<String, dynamic> raw) {
    final hourly = ((raw['hourly'] as List?) ?? const [])
        .cast<Map<String, dynamic>>()
        .map(
          (h) => HourlyWeather(
            time: DateTime.parse(h['time'] as String).toLocal(),
            temperatureC: (h['temperatureC'] as num).toDouble(),
            humidityPct: (h['humidityPct'] as num).toDouble(),
            windKmh: (h['windKmh'] as num).toDouble(),
            precipitationMm: (h['precipitationMm'] as num).toDouble(),
            conditionCode: (h['conditionCode'] as num?)?.toInt(),
            conditionGroup: h['conditionGroup'] as String?,
            isDay: h['isDay'] as bool?,
          ),
        )
        .toList();

    final daily = ((raw['daily'] as List?) ?? const [])
        .cast<Map<String, dynamic>>()
        .map(
          (d) => DailyWeather(
            date: DateTime.parse(d['date'] as String).toLocal(),
            maxTempC: (d['maxTempC'] as num).toDouble(),
            precipitationSumMm: (d['precipitationSumMm'] as num).toDouble(),
            sunrise: d['sunrise'] == null
                ? null
                : DateTime.parse(d['sunrise'] as String).toLocal(),
            sunset: d['sunset'] == null
                ? null
                : DateTime.parse(d['sunset'] as String).toLocal(),
          ),
        )
        .toList();

    return WeatherBundle(hourly, daily);
  }

  List<HourlyWeather> _parseHourly(Map<String, dynamic> j) {
    final out = <HourlyWeather>[];
    final days = (j['forecast']?['forecastday'] as List?) ?? const [];
    for (final d in days.cast<Map<String, dynamic>>()) {
      final hours = (d['hour'] as List?) ?? const [];
      for (final h in hours.cast<Map<String, dynamic>>()) {
        final time = DateTime.parse(h['time'] as String).toLocal();
        final cond = (h['condition'] as Map<String, dynamic>?) ?? const {};
        final condCode = (cond['code'] as num?)?.toInt();
        final condText = cond['text'] as String?;
        final isDay = (h['is_day'] as num?) == 1;
        out.add(
          HourlyWeather(
            time: time,
            temperatureC: (h['temp_c'] as num).toDouble(),
            humidityPct: (h['humidity'] as num).toDouble(),
            windKmh: (h['wind_kph'] as num).toDouble(),
            precipitationMm: (h['precip_mm'] as num).toDouble(),
            conditionCode: condCode,
            conditionGroup: condText,
            isDay: isDay,
          ),
        );
      }
    }
    return out;
  }

  List<DailyWeather> _parseDaily(Map<String, dynamic> j) {
    final out = <DailyWeather>[];
    final days = (j['forecast']?['forecastday'] as List?) ?? const [];
    for (final d in days.cast<Map<String, dynamic>>()) {
      final date = DateTime.parse(d['date'] as String).toLocal();
      final day = d['day'] as Map<String, dynamic>;
      final astro = (d['astro'] as Map<String, dynamic>?) ?? const {};
      DateTime? parseTimeLocal(String? s) {
        if (s == null || s.isEmpty) return null;
        // WeatherAPI returns like "06:13 AM"; join with date for local parse
        try {
          final raw = DateFormat('yyyy-MM-dd hh:mm a')
              .parse('${DateFormat('yyyy-MM-dd').format(date)} $s', true)
              .toLocal();
          return raw;
        } catch (_) {
          return null;
        }
      }

      out.add(
        DailyWeather(
          date: date,
          maxTempC: (day['maxtemp_c'] as num).toDouble(),
          precipitationSumMm: (day['totalprecip_mm'] as num).toDouble(),
          sunrise: parseTimeLocal(astro['sunrise'] as String?),
          sunset: parseTimeLocal(astro['sunset'] as String?),
        ),
      );
    }
    return out;
  }
}
