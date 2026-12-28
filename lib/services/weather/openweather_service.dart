import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config.dart';
import '../cost/cost_controls.dart';
import '../cost/persistent_cache.dart';
import '../cost/usage_limiter.dart';
import 'models.dart';
import 'weather_providers.dart';

class OpenWeatherMapClient implements WeatherClient {
  static const _base = 'https://api.openweathermap.org/data/2.5';

  String get _key => AppConfig.openWeatherApiKey;

  @override
  Future<WeatherBundle> fetch({
    required double lat,
    required double lon,
  }) async {
    final cacheKey = '$lat,$lon';
    final persisted = await PersistentCache.get('openweather_bundle', cacheKey);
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
        'OpenWeather API key missing. Pass --dart-define=OPENWEATHER_API_KEY=...',
      );
    }

    // One Call 3.0 replacement: using separate current+forecast endpoints (free tier limits)
    final forecastUri = Uri.parse(
      '$_base/forecast?lat=$lat&lon=$lon&units=metric&appid=$_key',
    );
    final currentUri = Uri.parse(
      '$_base/weather?lat=$lat&lon=$lon&units=metric&appid=$_key',
    );

    final responses = await Future.wait([
      http.get(currentUri),
      http.get(forecastUri),
    ]);
    final currentRes = responses[0];
    final forecastRes = responses[1];
    if (currentRes.statusCode != 200) {
      throw Exception('OpenWeather current failed: ${currentRes.statusCode}');
    }
    if (forecastRes.statusCode != 200) {
      throw Exception('OpenWeather forecast failed: ${forecastRes.statusCode}');
    }

    final current = json.decode(currentRes.body) as Map<String, dynamic>;
    final forecast = json.decode(forecastRes.body) as Map<String, dynamic>;

    final hourly = _parseHourlyFrom3hList(forecast['list'] as List);
    final daily = _aggregateDaily(hourly);

    // Optionally prepend current hour snapshot from current weather
    DateTime? sunrise;
    DateTime? sunset;
    try {
      final dt = DateTime.fromMillisecondsSinceEpoch(
        (current['dt'] as int) * 1000,
        isUtc: true,
      ).toLocal();
      final windMs = (current['wind']?['speed'] as num?)?.toDouble() ?? 0;
      final windKmh = windMs * 3.6;
      final humidity = (current['main']?['humidity'] as num?)?.toDouble() ?? 0;
      final temp = (current['main']?['temp'] as num?)?.toDouble() ?? 0;
      final rainMm = (current['rain']?['1h'] as num?)?.toDouble() ?? 0;
      final sr = (current['sys']?['sunrise'] as int?);
      final ss = (current['sys']?['sunset'] as int?);
      if (sr != null) {
        sunrise = DateTime.fromMillisecondsSinceEpoch(
          sr * 1000,
          isUtc: true,
        ).toLocal();
      }
      if (ss != null) {
        sunset = DateTime.fromMillisecondsSinceEpoch(
          ss * 1000,
          isUtc: true,
        ).toLocal();
      }
      hourly.insert(
        0,
        HourlyWeather(
          time: dt,
          temperatureC: temp,
          humidityPct: humidity,
          windKmh: windKmh,
          precipitationMm: rainMm,
        ),
      );
    } catch (_) {}

    // Attach sunrise/sunset to today's daily if we have them
    if (sunrise != null || sunset != null) {
      final todayKey = DateTime(
        DateTime.now().year,
        DateTime.now().month,
        DateTime.now().day,
      );
      for (var i = 0; i < daily.length; i++) {
        final d = daily[i];
        if (d.date == todayKey) {
          daily[i] = DailyWeather(
            date: d.date,
            maxTempC: d.maxTempC,
            precipitationSumMm: d.precipitationSumMm,
            sunrise: sunrise ?? d.sunrise,
            sunset: sunset ?? d.sunset,
          );
          break;
        }
      }
    }

    final bundle = WeatherBundle(hourly, daily);
    await UsageLimiter.increment('weather');
    await PersistentCache.set(
      'openweather_bundle',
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

  List<HourlyWeather> _parseHourlyFrom3hList(List list) {
    final out = <HourlyWeather>[];
    for (final item in list.cast<Map<String, dynamic>>()) {
      final dt = DateTime.parse(item['dt_txt'] as String).toLocal();
      final main = item['main'] as Map<String, dynamic>;
      final windMs = (item['wind']?['speed'] as num?)?.toDouble() ?? 0;
      final precip =
          ((item['rain']?['3h'] as num?) ?? (item['snow']?['3h'] as num?) ?? 0)
              .toDouble();
      final weatherArr =
          (item['weather'] as List?)?.cast<Map<String, dynamic>>() ?? const [];
      final weather = weatherArr.isNotEmpty ? weatherArr.first : const {};
      final code = (weather['id'] as num?)?.toInt();
      final group = weather['main'] as String?; // e.g., Rain/Clouds/Clear
      out.add(
        HourlyWeather(
          time: dt,
          temperatureC: (main['temp'] as num).toDouble(),
          humidityPct: (main['humidity'] as num).toDouble(),
          windKmh: windMs * 3.6,
          precipitationMm: precip,
          conditionCode: code,
          conditionGroup: group,
        ),
      );
    }
    return out;
  }

  List<DailyWeather> _aggregateDaily(List<HourlyWeather> hourly) {
    final map = <DateTime, List<HourlyWeather>>{};
    for (final h in hourly) {
      final day = DateTime(h.time.year, h.time.month, h.time.day);
      map.putIfAbsent(day, () => []).add(h);
    }
    final out = <DailyWeather>[];
    for (final entry in map.entries) {
      final temps = entry.value.map((e) => e.temperatureC);
      final max = temps.isEmpty ? 0.0 : temps.reduce((a, b) => a > b ? a : b);
      final prec = entry.value.fold<double>(0, (a, b) => a + b.precipitationMm);
      out.add(
        DailyWeather(
          date: entry.key,
          maxTempC: max,
          precipitationSumMm: prec,
          sunrise: null,
          sunset: null,
        ),
      );
    }
    out.sort((a, b) => a.date.compareTo(b.date));
    return out;
  }
}
