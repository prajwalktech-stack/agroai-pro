class HourlyWeather {
  final DateTime time;
  final double temperatureC;
  final double humidityPct;
  final double windKmh;
  final double precipitationMm;
  // Optional provider-specific condition fields for richer icon mapping
  final int? conditionCode; // e.g., OpenWeather 'id', WeatherAPI 'code'
  final String? conditionGroup; // e.g., 'Rain', 'Clouds', or WeatherAPI text
  final bool? isDay; // some providers expose day/night on hourly
  HourlyWeather({
    required this.time,
    required this.temperatureC,
    required this.humidityPct,
    required this.windKmh,
    required this.precipitationMm,
    this.conditionCode,
    this.conditionGroup,
    this.isDay,
  });
}

class DailyWeather {
  final DateTime date;
  final double maxTempC;
  final double precipitationSumMm;
  final DateTime? sunrise;
  final DateTime? sunset;
  DailyWeather({
    required this.date,
    required this.maxTempC,
    required this.precipitationSumMm,
    this.sunrise,
    this.sunset,
  });
}

class WeatherBundle {
  final List<HourlyWeather> hourly;
  final List<DailyWeather> daily;
  WeatherBundle(this.hourly, this.daily);
}
