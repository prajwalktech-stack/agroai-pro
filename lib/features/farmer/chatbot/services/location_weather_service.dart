import 'dart:convert';
import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';
import 'package:http/http.dart' as http;
import 'dart:developer' as developer;
import '../../../../services/config.dart';
import '../../../../services/cost/cost_controls.dart';
import '../../../../services/cost/persistent_cache.dart';
import '../../../../services/cost/usage_limiter.dart';

/// Location and Weather Service
/// Provides real-time location and weather data for user's current position
class LocationWeatherService {
  // OpenWeatherMap API Key (from centralized config)
  static String get _weatherApiKey => AppConfig.openWeatherApiKey;
  static const String _weatherBaseUrl =
      'https://api.openweathermap.org/data/2.5';

  /// Get current location
  Future<Position?> getCurrentLocation() async {
    try {
      // Check if location services are enabled
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        developer.log('Location services are disabled');
        // Try to open location settings
        await Geolocator.openLocationSettings();
        return null;
      }

      // Check location permissions
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        developer.log('Requesting location permission...');
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          developer.log('Location permissions are denied');
          return null;
        }
      }

      if (permission == LocationPermission.deniedForever) {
        developer.log('Location permissions are permanently denied');
        await Geolocator.openAppSettings();
        return null;
      }

      developer.log('Fetching current position...');

      // Get current position with timeout
      Position position =
          await Geolocator.getCurrentPosition(
            locationSettings: const LocationSettings(
              accuracy: LocationAccuracy.high,
              distanceFilter: 0,
              timeLimit: Duration(seconds: 10), // 10 second timeout
            ),
          ).timeout(
            const Duration(seconds: 15),
            onTimeout: () async {
              developer.log(
                'Location request timed out, trying last known position',
              );
              // Try to get last known position as fallback
              final lastPosition = await Geolocator.getLastKnownPosition();
              if (lastPosition != null) {
                return lastPosition;
              }
              throw Exception('Location request timed out');
            },
          );

      developer.log(
        'Got location: ${position.latitude}, ${position.longitude}',
      );
      return position;
    } catch (e) {
      developer.log('Error getting location: $e');
      // Try to get last known position as final fallback
      try {
        final lastPosition = await Geolocator.getLastKnownPosition();
        if (lastPosition != null) {
          developer.log(
            'Using last known position: ${lastPosition.latitude}, ${lastPosition.longitude}',
          );
          return lastPosition;
        }
      } catch (e2) {
        developer.log('Could not get last known position: $e2');
      }
      return null;
    }
  }

  /// Get location name from coordinates
  Future<Map<String, String>?> getLocationName(
    double latitude,
    double longitude,
  ) async {
    try {
      List<Placemark> placemarks = await placemarkFromCoordinates(
        latitude,
        longitude,
      );
      if (placemarks.isNotEmpty) {
        final place = placemarks.first;
        return {
          'city': place.locality ?? place.subAdministrativeArea ?? 'Unknown',
          'state': place.administrativeArea ?? '',
          'country': place.country ?? '',
          'area': place.subLocality ?? place.locality ?? '',
        };
      }
    } catch (e) {
      developer.log('Error getting location name: $e');
    }
    return null;
  }

  /// Get current weather for location
  Future<Map<String, dynamic>?> getCurrentWeather({
    double? latitude,
    double? longitude,
  }) async {
    try {
      // Get location if not provided
      if (latitude == null || longitude == null) {
        final position = await getCurrentLocation();
        if (position == null) return null;
        latitude = position.latitude;
        longitude = position.longitude;
      }

      if (_weatherApiKey.isEmpty) {
        developer.log('OpenWeather key missing');
        return null;
      }

      final cacheKey = 'current:$latitude,$longitude';
      final cached = await PersistentCache.get('weather_chatbot', cacheKey);
      if (cached != null) {
        final decoded = json.decode(cached) as Map<String, dynamic>;
        if (decoded['sunrise'] is String) {
          decoded['sunrise'] = DateTime.parse(decoded['sunrise'] as String);
        }
        if (decoded['sunset'] is String) {
          decoded['sunset'] = DateTime.parse(decoded['sunset'] as String);
        }
        if (decoded['timestamp'] is String) {
          decoded['timestamp'] = DateTime.parse(decoded['timestamp'] as String);
        }
        return decoded;
      }

      final allowed = await UsageLimiter.canUse(
        'weather',
        CostControls.dailyWeatherRequests,
      );
      if (!allowed) {
        developer.log('Daily weather quota reached');
        return null;
      }

      // Get location name
      final locationData = await getLocationName(latitude, longitude);

      // Fetch weather data from OpenWeatherMap
      final url = Uri.parse(
        '$_weatherBaseUrl/weather?lat=$latitude&lon=$longitude&appid=$_weatherApiKey&units=metric',
      );

      final response = await http.get(url);

      if (response.statusCode == 200) {
        final data = json.decode(response.body);

        final result = {
          'location': locationData?['city'] ?? 'Unknown Location',
          'state': locationData?['state'] ?? '',
          'country': locationData?['country'] ?? '',
          'latitude': latitude,
          'longitude': longitude,
          'temperature': (data['main']['temp'] as num).round(),
          'feelsLike': (data['main']['feels_like'] as num).round(),
          'minTemp': (data['main']['temp_min'] as num).round(),
          'maxTemp': (data['main']['temp_max'] as num).round(),
          'humidity': data['main']['humidity'],
          'pressure': data['main']['pressure'],
          'condition': data['weather'][0]['main'],
          'description': data['weather'][0]['description'],
          'icon': data['weather'][0]['icon'],
          'windSpeed': (data['wind']['speed'] as num).toDouble(),
          'windDegree': data['wind']['deg'],
          'clouds': data['clouds']['all'],
          'visibility': data['visibility'] / 1000, // Convert to km
          'sunrise': DateTime.fromMillisecondsSinceEpoch(
            data['sys']['sunrise'] * 1000,
            isUtc: true,
          ).toLocal(),
          'sunset': DateTime.fromMillisecondsSinceEpoch(
            data['sys']['sunset'] * 1000,
            isUtc: true,
          ).toLocal(),
          'timestamp': DateTime.now(),
        };
        await UsageLimiter.increment('weather');
        await PersistentCache.set(
          'weather_chatbot',
          cacheKey,
          json.encode({
            ...result,
            'sunrise': (result['sunrise'] as DateTime).toIso8601String(),
            'sunset': (result['sunset'] as DateTime).toIso8601String(),
            'timestamp': (result['timestamp'] as DateTime).toIso8601String(),
          }),
          ttl: Duration(minutes: CostControls.weatherCacheMinutes),
        );
        return result;
      } else {
        developer.log('Weather API error: ${response.statusCode}');
        return null;
      }
    } catch (e) {
      developer.log('Error fetching weather: $e');
      return null;
    }
  }

  /// Get weather forecast (5 days)
  Future<List<Map<String, dynamic>>?> getWeatherForecast({
    double? latitude,
    double? longitude,
  }) async {
    try {
      // Get location if not provided
      if (latitude == null || longitude == null) {
        final position = await getCurrentLocation();
        if (position == null) return null;
        latitude = position.latitude;
        longitude = position.longitude;
      }

      if (_weatherApiKey.isEmpty) return null;
      final cacheKey = 'forecast:$latitude,$longitude';
      final cached = await PersistentCache.get('weather_chatbot', cacheKey);
      if (cached != null) {
        final decoded = (json.decode(cached) as List)
            .cast<Map<String, dynamic>>()
            .map((item) {
              final out = Map<String, dynamic>.from(item);
              if (out['date'] is String) {
                out['date'] = DateTime.parse(out['date'] as String);
              }
              return out;
            })
            .toList();
        return decoded;
      }

      final allowed = await UsageLimiter.canUse(
        'weather',
        CostControls.dailyWeatherRequests,
      );
      if (!allowed) return null;

      final url = Uri.parse(
        '$_weatherBaseUrl/forecast?lat=$latitude&lon=$longitude&appid=$_weatherApiKey&units=metric',
      );

      final response = await http.get(url);

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final List forecasts = data['list'];

        final parsed = forecasts.map((item) {
          return {
            'date': DateTime.fromMillisecondsSinceEpoch(
              item['dt'] * 1000,
              isUtc: true,
            ).toLocal(),
            'temperature': (item['main']['temp'] as num).round(),
            'condition': item['weather'][0]['main'],
            'description': item['weather'][0]['description'],
            'icon': item['weather'][0]['icon'],
            'humidity': item['main']['humidity'],
            'windSpeed': (item['wind']['speed'] as num).toDouble(),
          };
        }).toList();
        await UsageLimiter.increment('weather');
        await PersistentCache.set(
          'weather_chatbot',
          cacheKey,
          json.encode(
            parsed
                .map(
                  (item) => {
                    ...item,
                    'date': (item['date'] as DateTime).toIso8601String(),
                  },
                )
                .toList(),
          ),
          ttl: Duration(minutes: CostControls.weatherCacheMinutes),
        );
        return parsed;
      }
    } catch (e) {
      developer.log('Error fetching forecast: $e');
    }
    return null;
  }

  /// Format weather data for AI context
  String formatWeatherForAI(Map<String, dynamic> weather) {
    return '''
Current Weather Information:
📍 Location: ${weather['location']}, ${weather['state']}, ${weather['country']}
🌡️ Temperature: ${weather['temperature']}°C (Feels like ${weather['feelsLike']}°C)
📊 Min/Max: ${weather['minTemp']}°C / ${weather['maxTemp']}°C
☁️ Condition: ${weather['condition']} (${weather['description']})
💧 Humidity: ${weather['humidity']}%
💨 Wind: ${weather['windSpeed']} m/s
🌅 Sunrise: ${_formatTime(weather['sunrise'])}
🌇 Sunset: ${_formatTime(weather['sunset'])}
''';
  }

  String _formatTime(DateTime time) {
    return '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
  }

  /// Get farming advice based on current weather
  String getFarmingAdvice(Map<String, dynamic> weather) {
    final temp = weather['temperature'] as int;
    final humidity = weather['humidity'] as int;
    final condition = weather['condition'] as String;
    final windSpeed = weather['windSpeed'] as double;

    final List<String> advice = [];

    // Temperature-based advice
    if (temp > 35) {
      advice.add(
        '🌡️ Very hot weather! Increase irrigation frequency and provide shade for sensitive crops.',
      );
    } else if (temp > 30) {
      advice.add(
        '☀️ Hot weather. Water crops early morning or evening. Monitor for heat stress.',
      );
    } else if (temp < 10) {
      advice.add(
        '❄️ Cold weather. Protect sensitive crops from frost. Consider mulching.',
      );
    }

    // Condition-based advice
    if (condition.toLowerCase().contains('rain')) {
      advice.add(
        '🌧️ Rainy weather. Skip irrigation. Good time for transplanting but avoid spraying pesticides.',
      );
    } else if (condition.toLowerCase().contains('clear') ||
        condition.toLowerCase().contains('sun')) {
      advice.add(
        '☀️ Clear weather. Perfect for spraying pesticides and fertilizers. Ensure adequate watering.',
      );
    } else if (condition.toLowerCase().contains('cloud')) {
      advice.add(
        '☁️ Cloudy weather. Good for transplanting and field work. Reduced water evaporation.',
      );
    }

    // Humidity-based advice
    if (humidity > 80) {
      advice.add(
        '💧 High humidity. Watch for fungal diseases. Improve air circulation in crops.',
      );
    } else if (humidity < 40) {
      advice.add(
        '🏜️ Low humidity. Increase watering. Monitor for pest activity.',
      );
    }

    // Wind-based advice
    if (windSpeed > 10) {
      advice.add(
        '💨 Strong winds. Avoid spraying. Provide support to tall crops.',
      );
    }

    return advice.isEmpty
        ? '✅ Weather conditions are favorable for normal farming activities.'
        : advice.join('\n');
  }
}
