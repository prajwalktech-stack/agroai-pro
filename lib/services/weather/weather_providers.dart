import 'models.dart';

enum WeatherProvider { openMeteo, openWeatherMap, weatherApi }

abstract class WeatherClient {
  Future<WeatherBundle> fetch({required double lat, required double lon});
}
