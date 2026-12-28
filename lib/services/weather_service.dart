import 'dart:convert';

import 'package:http/http.dart' as http;

class HourlyWeather {
  final DateTime time;
  final double temperatureC;
  final double humidityPct;
  final double windKmh;
  final double precipitationMm;
  HourlyWeather({
    required this.time,
    required this.temperatureC,
    required this.humidityPct,
    required this.windKmh,
    required this.precipitationMm,
  });
}

class DailyWeather {
  final DateTime date;
  final double maxTempC;
  final double precipitationSumMm;
  DailyWeather({
    required this.date,
    required this.maxTempC,
    required this.precipitationSumMm,
  });
}

class WeatherBundle {
  final List<HourlyWeather> hourly;
  final List<DailyWeather> daily;
  WeatherBundle(this.hourly, this.daily);
}

class WeatherService {
  static const _base = 'https://api.open-meteo.com/v1/forecast';

  /// Fetches hourly weather for the next 48 hours and daily max temps.
  static Future<WeatherBundle> fetch({
    required double lat,
    required double lon,
  }) async {
    final uri = Uri.parse(
      '$_base?latitude=$lat&longitude=$lon&hourly=temperature_2m,relative_humidity_2m,wind_speed_10m,precipitation&daily=temperature_2m_max,precipitation_sum&forecast_days=7&timezone=auto',
    );
    final res = await http.get(uri);
    if (res.statusCode != 200) {
      throw Exception('Weather fetch failed: ${res.statusCode}');
    }
    final j = json.decode(res.body) as Map<String, dynamic>;
    final hourly = _parseHourly(j['hourly'] as Map<String, dynamic>);
    final daily = _parseDaily(j['daily'] as Map<String, dynamic>);
    return WeatherBundle(hourly, daily);
  }

  static List<HourlyWeather> _parseHourly(Map<String, dynamic> m) {
    final times = (m['time'] as List).cast<String>();
    final temp = (m['temperature_2m'] as List).cast<num>();
    final rh = (m['relative_humidity_2m'] as List).cast<num>();
    final wind = (m['wind_speed_10m'] as List).cast<num>();
    final prec = (m['precipitation'] as List).cast<num>();
    final out = <HourlyWeather>[];
    for (var i = 0; i < times.length; i++) {
      out.add(
        HourlyWeather(
          time: DateTime.parse(times[i]).toLocal(),
          temperatureC: temp[i].toDouble(),
          humidityPct: rh[i].toDouble(),
          windKmh: wind[i].toDouble(),
          precipitationMm: prec[i].toDouble(),
        ),
      );
    }
    return out;
  }

  static List<DailyWeather> _parseDaily(Map<String, dynamic> m) {
    final times = (m['time'] as List).cast<String>();
    final tempMax = (m['temperature_2m_max'] as List).cast<num>();
    final precSum =
        (m['precipitation_sum'] as List?)?.cast<num>() ??
        List.filled(times.length, 0);
    final out = <DailyWeather>[];
    for (var i = 0; i < times.length; i++) {
      out.add(
        DailyWeather(
          date: DateTime.parse(times[i]).toLocal(),
          maxTempC: tempMax[i].toDouble(),
          precipitationSumMm: precSum[i].toDouble(),
        ),
      );
    }
    return out;
  }
}

// Note: For provider selection (OpenWeatherMap/WeatherAPI/Open-Meteo), prefer using
// WeatherFacade in services/weather/weather_facade.dart which reads AppConfig.WEATHER_PROVIDER.
// This file remains for backward compatibility with existing imports.
