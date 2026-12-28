import 'package:agroai_pro/services/config.dart';

import '../weather_service.dart' as open_meteo; // existing implementation
import 'openweather_service.dart';
import 'weather_providers.dart';
import 'weatherapi_service.dart';
import 'models.dart';

class WeatherFacade {
  // Simple in-memory cache for quick subsequent loads.
  static final Map<String, WeatherBundle> _cache = {};

  static void clearCache() => _cache.clear();

  static WeatherClient _client() {
    switch (AppConfig.weatherProvider.toLowerCase()) {
      case 'openweather':
        return OpenWeatherMapClient();
      case 'weatherapi':
        return WeatherApiComClient();
      case 'open_meteo':
      default:
        // Adapt existing WeatherService to WeatherClient via adapter
        return _OpenMeteoAdapter();
    }
  }

  static Future<WeatherBundle> fetch({
    required double lat,
    required double lon,
    bool skipCache = false,
  }) {
    final key =
        '${lat.toStringAsFixed(4)},${lon.toStringAsFixed(4)},${AppConfig.weatherProvider}';
    if (!skipCache && _cache.containsKey(key)) {
      return Future.value(_cache[key]!);
    }
    return _client().fetch(lat: lat, lon: lon).then((b) {
      _cache[key] = b;
      return b;
    });
  }

  // Choose provider based on use case:
  // - Historical or AQI needs -> WeatherAPI
  // - Rainfall-first ops -> OpenWeatherMap
  // - Otherwise -> Open-Meteo (default)
  static WeatherProvider chooseProviderForUseCase({
    bool needsHistorical = false,
    bool needsAQI = false,
    bool rainfallPriority = false,
  }) {
    if (needsHistorical || needsAQI) return WeatherProvider.weatherApi;
    if (rainfallPriority) return WeatherProvider.openWeatherMap;
    return WeatherProvider.openMeteo;
  }

  // Try providers in order, skipping when keys are missing or a call fails.
  static Future<WeatherBundle> fetchWithFallback({
    required double lat,
    required double lon,
    required List<WeatherProvider> preferredOrder,
    bool skipCache = false,
  }) async {
    final key =
        '${lat.toStringAsFixed(4)},${lon.toStringAsFixed(4)},order:${preferredOrder.map((e) => e.name).join('>')}';
    if (!skipCache && _cache.containsKey(key)) return _cache[key]!;
    final errors = <String>[];
    for (final p in preferredOrder) {
      final client = _clientForProvider(p);
      try {
        final b = await client.fetch(lat: lat, lon: lon);
        _cache[key] = b;
        return b;
      } catch (e) {
        errors.add('${p.name}: $e');
      }
    }
    throw Exception('All weather providers failed: ${errors.join(' | ')}');
  }

  // Convenience method aligning with the recommendation in the app:
  // - If historical/AQI: try WeatherAPI -> OpenWeather -> Open-Meteo
  // - If rainfall-first: OpenWeather -> WeatherAPI -> Open-Meteo
  // - Else: Open-Meteo -> WeatherAPI -> OpenWeather
  static Future<WeatherBundle> fetchSmart({
    required double lat,
    required double lon,
    bool needsHistorical = false,
    bool needsAQI = false,
    bool rainfallPriority = false,
    bool skipCache = false,
  }) {
    final provider = chooseProviderForUseCase(
      needsHistorical: needsHistorical,
      needsAQI: needsAQI,
      rainfallPriority: rainfallPriority,
    );
    List<WeatherProvider> order;
    switch (provider) {
      case WeatherProvider.weatherApi:
        order = const [
          WeatherProvider.weatherApi,
          WeatherProvider.openWeatherMap,
          WeatherProvider.openMeteo,
        ];
        break;
      case WeatherProvider.openWeatherMap:
        order = const [
          WeatherProvider.openWeatherMap,
          WeatherProvider.weatherApi,
          WeatherProvider.openMeteo,
        ];
        break;
      case WeatherProvider.openMeteo:
        order = const [
          WeatherProvider.openMeteo,
          WeatherProvider.weatherApi,
          WeatherProvider.openWeatherMap,
        ];
    }
    return fetchWithFallback(
      lat: lat,
      lon: lon,
      preferredOrder: order,
      skipCache: skipCache,
    );
  }

  static WeatherClient _clientForProvider(WeatherProvider p) {
    switch (p) {
      case WeatherProvider.openWeatherMap:
        return OpenWeatherMapClient();
      case WeatherProvider.weatherApi:
        return WeatherApiComClient();
      case WeatherProvider.openMeteo:
        return _OpenMeteoAdapter();
    }
  }
}

class _OpenMeteoAdapter implements WeatherClient {
  @override
  Future<WeatherBundle> fetch({
    required double lat,
    required double lon,
  }) async {
    final bundle = await open_meteo.WeatherService.fetch(lat: lat, lon: lon);
    // Convert existing types to shared models.
    final hourly = bundle.hourly
        .map(
          (h) => HourlyWeather(
            time: h.time,
            temperatureC: h.temperatureC,
            humidityPct: h.humidityPct,
            windKmh: h.windKmh,
            precipitationMm: h.precipitationMm,
          ),
        )
        .toList();
    final daily = bundle.daily
        .map(
          (d) => DailyWeather(
            date: d.date,
            maxTempC: d.maxTempC,
            precipitationSumMm: d.precipitationSumMm,
            sunrise: null,
            sunset: null,
          ),
        )
        .toList();
    return WeatherBundle(hourly, daily);
  }
}
