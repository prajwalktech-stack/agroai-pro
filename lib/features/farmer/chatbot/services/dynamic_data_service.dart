import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:geolocator/geolocator.dart';
import '/app/local_store.dart';
import '/services/config.dart';

/// Dynamic Real-Time Data Service
/// Automatically fetches live data based on AI conversation context
/// Supports: Weather, Market Prices, Equipment Info, Nearby Locations
///
/// Location Priority: Village → City (Taluka) → District
class DynamicDataService {
  // API configuration
  static String get _openWeatherApiKey => AppConfig.openWeatherApiKey;
  static const String _weatherBaseUrl =
      'https://api.openweathermap.org/data/2.5';

  // Cache to avoid repeated API calls
  static final Map<String, dynamic> _dataCache = {};
  static DateTime? _lastWeatherFetch;
  static Position? _lastPosition;

  /// Get user's primary location with priority: Village → City → District
  static Future<String?> _getUserPrimaryLocation() async {
    try {
      final profile = await LocalStore.loadProfile();
      if (profile == null) return null;

      // Priority 1: Village (primary location)
      final village = profile['village'] as String?;
      if (village != null && village.trim().isNotEmpty) {
        debugPrint('📍 Using Village as primary location: $village');
        return village.trim();
      }

      // Priority 2: City (stored in taluka field)
      final city = profile['taluka'] as String?;
      if (city != null && city.trim().isNotEmpty) {
        debugPrint('📍 Using City as primary location: $city');
        return city.trim();
      }

      // Priority 3: District
      final district = profile['district'] as String?;
      if (district != null && district.trim().isNotEmpty) {
        debugPrint('📍 Using District as primary location: $district');
        return district.trim();
      }

      debugPrint('⚠️ No location found in user profile');
      return null;
    } catch (e) {
      debugPrint('❌ Error getting user location: $e');
      return null;
    }
  }

  /// Get current user location
  static Future<Position?> _getCurrentLocation() async {
    try {
      // Check cache (valid for 5 minutes)
      if (_lastPosition != null &&
          _lastWeatherFetch != null &&
          DateTime.now().difference(_lastWeatherFetch!).inMinutes < 5) {
        return _lastPosition;
      }

      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        debugPrint('⚠️ Location services disabled');
        return null;
      }

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          debugPrint('⚠️ Location permission denied');
          return null;
        }
      }

      if (permission == LocationPermission.deniedForever) {
        debugPrint('⚠️ Location permission denied forever');
        return null;
      }

      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.medium,
          timeLimit: Duration(seconds: 10),
        ),
      );

      _lastPosition = position;
      _lastWeatherFetch = DateTime.now();

      return position;
    } catch (e) {
      debugPrint('❌ Error getting location: $e');
      return null;
    }
  }

  /// Fetch real-time weather data
  /// Uses user's primary location (Village → City → District) if no location specified
  static Future<Map<String, dynamic>?> fetchWeatherData({
    String? cityName,
    double? lat,
    double? lon,
  }) async {
    try {
      // Priority 1: Use provided coordinates
      // Priority 2: Use user's primary location (Village → City → District)
      // Priority 3: Use GPS location
      if (lat == null || lon == null) {
        // Try to get user's primary location first
        final primaryLocation = await _getUserPrimaryLocation();
        if (primaryLocation != null) {
          debugPrint(
            '🌤️ Fetching weather for user location: $primaryLocation',
          );
          cityName = primaryLocation;
        }

        // If still no location, use GPS
        if (cityName == null) {
          final position = await _getCurrentLocation();
          if (position == null) return null;
          lat = position.latitude;
          lon = position.longitude;
        }
      }

      // Build cache key
      final cacheKey = cityName != null
          ? 'weather_city_$cityName'
          : 'weather_${lat}_$lon';

      // Check cache (valid for 10 minutes)
      if (_dataCache.containsKey(cacheKey)) {
        final cached = _dataCache[cacheKey];
        final cacheTime = cached['cacheTime'] as DateTime;
        if (DateTime.now().difference(cacheTime).inMinutes < 10) {
          debugPrint('✅ Using cached weather data');
          return cached['data'] as Map<String, dynamic>;
        }
      }

      if (_openWeatherApiKey.isEmpty) {
        debugPrint('⚠️ OpenWeather API key is not configured');
        return null;
      }

      // Build API URL
      final url = cityName != null
          ? Uri.parse(
              '$_weatherBaseUrl/weather?q=$cityName,IN&appid=$_openWeatherApiKey&units=metric',
            )
          : Uri.parse(
              '$_weatherBaseUrl/weather?lat=$lat&lon=$lon&appid=$_openWeatherApiKey&units=metric',
            );

      debugPrint(
        '🌐 Fetching weather data from: ${url.toString().replaceAll(_openWeatherApiKey, 'API_KEY')}',
      );

      final response = await http.get(url).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final data = json.decode(response.body);

        final weatherData = {
          'temperature': data['main']['temp'].toDouble(),
          'humidity': data['main']['humidity'],
          'wind': data['wind']['speed'].toDouble(),
          'precipitation': data['rain']?['1h'] ?? 0,
          'condition': data['weather'][0]['description'],
          'location': data['name'],
          'icon': data['weather'][0]['icon'],
          'feelsLike': data['main']['feels_like'].toDouble(),
          'pressure': data['main']['pressure'],
          'visibility': data['visibility'],
          'sunrise': DateTime.fromMillisecondsSinceEpoch(
            data['sys']['sunrise'] * 1000,
          ),
          'sunset': DateTime.fromMillisecondsSinceEpoch(
            data['sys']['sunset'] * 1000,
          ),
          'lat': lat,
          'lon': lon,
          'timestamp': DateTime.now(),
          'advice': _generateFarmingAdvice(data),
        };

        // Cache the data
        _dataCache[cacheKey] = {
          'data': weatherData,
          'cacheTime': DateTime.now(),
        };

        debugPrint('✅ Weather data fetched: ${weatherData['location']}');
        return weatherData;
      } else {
        debugPrint('❌ Weather API error: ${response.statusCode}');
        return null;
      }
    } catch (e) {
      debugPrint('❌ Error fetching weather: $e');
      return null;
    }
  }

  /// Generate farming advice based on weather
  static String _generateFarmingAdvice(Map<String, dynamic> weatherData) {
    final temp = weatherData['main']['temp'];
    final humidity = weatherData['main']['humidity'];
    final hasRain = weatherData['rain'] != null;

    if (hasRain) {
      return '☔ Rainy conditions - Avoid spraying pesticides. Good for young plants.';
    } else if (temp > 35) {
      return '🌡️ High temperature - Increase irrigation. Avoid transplanting.';
    } else if (temp < 15) {
      return '❄️ Cool weather - Protect sensitive crops. Good for leafy vegetables.';
    } else if (humidity > 80) {
      return '💧 High humidity - Watch for fungal diseases. Ensure good ventilation.';
    } else if (humidity < 30) {
      return '🌵 Low humidity - Increase watering frequency. Mulch soil to retain moisture.';
    } else {
      return '✅ Ideal conditions - Good time for most farming activities.';
    }
  }

  /// Fetch equipment prices and availability (Mock data - can integrate with real APIs)
  static Future<Map<String, dynamic>?> fetchEquipmentData(
    String category,
    String productName,
  ) async {
    try {
      final cacheKey = 'equipment_${category}_$productName';

      // Check cache
      if (_dataCache.containsKey(cacheKey)) {
        final cached = _dataCache[cacheKey];
        final cacheTime = cached['cacheTime'] as DateTime;
        if (DateTime.now().difference(cacheTime).inHours < 24) {
          return cached['data'] as Map<String, dynamic>;
        }
      }

      // Integrate with real equipment/marketplace APIs
      // For now, return structured mock data

      final equipmentData = _getMockEquipmentData(category, productName);

      // Cache the data
      _dataCache[cacheKey] = {
        'data': equipmentData,
        'cacheTime': DateTime.now(),
      };

      return equipmentData;
    } catch (e) {
      debugPrint('❌ Error fetching equipment data: $e');
      return null;
    }
  }

  /// Mock equipment data (to be replaced with real API)
  static Map<String, dynamic> _getMockEquipmentData(
    String category,
    String productName,
  ) {
    final mockData = {
      'tractor': [
        {
          'name': 'Mahindra 575 DI',
          'price': '₹4.5 lakh',
          'priceValue': 450000,
          'specs': '45 HP, 4 Cylinder, 1800 RPM',
          'rating': 4.5,
          'availability': 'In Stock',
          'image': 'tractor1.jpg',
        },
        {
          'name': 'John Deere 5050 D',
          'price': '₹4.8 lakh',
          'priceValue': 480000,
          'specs': '50 HP, 4 Cylinder, 2100 RPM',
          'rating': 4.7,
          'availability': 'In Stock',
          'image': 'tractor2.jpg',
        },
        {
          'name': 'Swaraj 744 FE',
          'price': '₹3.9 lakh',
          'priceValue': 390000,
          'specs': '42 HP, 3 Cylinder, 2000 RPM',
          'rating': 4.3,
          'availability': 'Pre-order',
          'image': 'tractor3.jpg',
        },
        {
          'name': 'Eicher 480',
          'price': '₹3.2 lakh',
          'priceValue': 320000,
          'specs': '38 HP, 3 Cylinder, 1900 RPM',
          'rating': 4.2,
          'availability': 'In Stock',
          'image': 'tractor4.jpg',
        },
      ],
      'seed': [
        {
          'name': 'Hybrid Rice Seeds (10kg)',
          'price': '₹1,200',
          'priceValue': 1200,
          'specs': 'High yield, Disease resistant',
          'rating': 4.6,
          'availability': 'In Stock',
        },
        {
          'name': 'Wheat Seeds (25kg)',
          'price': '₹800',
          'priceValue': 800,
          'specs': 'PBW-343 variety, High protein',
          'rating': 4.4,
          'availability': 'In Stock',
        },
        {
          'name': 'Corn Seeds (5kg)',
          'price': '₹950',
          'priceValue': 950,
          'specs': 'Hybrid variety, 90-day harvest',
          'rating': 4.5,
          'availability': 'In Stock',
        },
      ],
      'fertilizer': [
        {
          'name': 'NPK 20-20-20 (50kg)',
          'price': '₹1,500',
          'priceValue': 1500,
          'specs': 'Balanced nutrients for all crops',
          'rating': 4.5,
          'availability': 'In Stock',
        },
        {
          'name': 'Urea (50kg)',
          'price': '₹300',
          'priceValue': 300,
          'specs': '46% Nitrogen content',
          'rating': 4.3,
          'availability': 'In Stock',
        },
        {
          'name': 'DAP (50kg)',
          'price': '₹1,350',
          'priceValue': 1350,
          'specs': '18% Nitrogen, 46% Phosphorus',
          'rating': 4.4,
          'availability': 'In Stock',
        },
      ],
      'pesticide': [
        {
          'name': 'Bayer Confidor Insecticide',
          'price': '₹450',
          'priceValue': 450,
          'specs': '500ml, Controls aphids & whiteflies',
          'rating': 4.6,
          'availability': 'In Stock',
        },
        {
          'name': 'Syngenta Ampligo Insecticide',
          'price': '₹680',
          'priceValue': 680,
          'specs': '1L, Broad spectrum control',
          'rating': 4.5,
          'availability': 'In Stock',
        },
        {
          'name': 'Coragen Insecticide',
          'price': '₹820',
          'priceValue': 820,
          'specs': '100ml, Caterpillar control',
          'rating': 4.7,
          'availability': 'In Stock',
        },
      ],
      'equipment': [
        {
          'name': 'Rotavator 6ft',
          'price': '₹45,000',
          'priceValue': 45000,
          'specs': '6 feet width, 32 blades',
          'rating': 4.4,
          'availability': 'In Stock',
        },
        {
          'name': 'Disc Harrow',
          'price': '₹38,000',
          'priceValue': 38000,
          'specs': '20 discs, Heavy duty',
          'rating': 4.3,
          'availability': 'In Stock',
        },
        {
          'name': 'Cultivator 9 Tyne',
          'price': '₹22,000',
          'priceValue': 22000,
          'specs': '9 spring loaded tynes',
          'rating': 4.2,
          'availability': 'Pre-order',
        },
      ],
      'machinery': [
        {
          'name': 'Combine Harvester Mini',
          'price': '₹12.5 lakh',
          'priceValue': 1250000,
          'specs': '4.5ft cutter, 20 HP engine',
          'rating': 4.6,
          'availability': 'Pre-order',
        },
        {
          'name': 'Power Tiller',
          'price': '₹85,000',
          'priceValue': 85000,
          'specs': '8 HP diesel engine',
          'rating': 4.4,
          'availability': 'In Stock',
        },
        {
          'name': 'Sprayer Pump',
          'price': '₹12,500',
          'priceValue': 12500,
          'specs': 'Battery operated, 16L tank',
          'rating': 4.5,
          'availability': 'In Stock',
        },
      ],
      'irrigation': [
        {
          'name': 'Drip Irrigation Kit (1 acre)',
          'price': '₹35,000',
          'priceValue': 35000,
          'specs': 'Complete kit with laterals',
          'rating': 4.7,
          'availability': 'In Stock',
        },
        {
          'name': 'Sprinkler System',
          'price': '₹28,000',
          'priceValue': 28000,
          'specs': 'Rain gun with 50m pipe',
          'rating': 4.5,
          'availability': 'In Stock',
        },
        {
          'name': 'Submersible Pump 1HP',
          'price': '₹8,500',
          'priceValue': 8500,
          'specs': '1 HP, 25m head, 2 year warranty',
          'rating': 4.4,
          'availability': 'In Stock',
        },
      ],
      'tools': [
        {
          'name': 'Garden Tool Set',
          'price': '₹1,200',
          'priceValue': 1200,
          'specs': '10 pieces, Steel made',
          'rating': 4.3,
          'availability': 'In Stock',
        },
        {
          'name': 'Pruning Shears',
          'price': '₹450',
          'priceValue': 450,
          'specs': 'Japanese steel, Ergonomic grip',
          'rating': 4.6,
          'availability': 'In Stock',
        },
        {
          'name': 'Wheelbarrow',
          'price': '₹2,800',
          'priceValue': 2800,
          'specs': '100kg capacity, Steel frame',
          'rating': 4.4,
          'availability': 'In Stock',
        },
      ],
    };

    return {
      'category': category,
      'products': mockData[category.toLowerCase()] ?? [],
      'totalResults': (mockData[category.toLowerCase()] ?? []).length,
      'timestamp': DateTime.now(),
    };
  }

  /// Fetch nearby agricultural stores/showrooms
  /// Fetch nearby locations (stores, showrooms, dealers)
  /// Uses user's primary location (Village → City → District) with GPS fallback
  static Future<Map<String, dynamic>?> fetchNearbyLocations(
    String locationType,
  ) async {
    try {
      // Try to get user's primary location first
      final primaryLocation = await _getUserPrimaryLocation();

      // Get GPS position for accurate nearby search
      final position = await _getCurrentLocation();
      if (position == null) return null;

      final cacheKey =
          'locations_${locationType}_${position.latitude}_${position.longitude}';

      // Check cache
      if (_dataCache.containsKey(cacheKey)) {
        final cached = _dataCache[cacheKey];
        final cacheTime = cached['cacheTime'] as DateTime;
        if (DateTime.now().difference(cacheTime).inHours < 2) {
          return cached['data'] as Map<String, dynamic>;
        }
      }

      debugPrint(
        '📍 Fetching nearby $locationType near: ${primaryLocation ?? 'GPS location'}',
      );

      //  Integrate with Google Places API or similar
      // For now, return mock data with real GPS coordinates

      final locationData = _getMockNearbyLocations(
        locationType,
        position.latitude,
        position.longitude,
        primaryLocation,
      );

      // Cache the data
      _dataCache[cacheKey] = {
        'data': locationData,
        'cacheTime': DateTime.now(),
      };

      return locationData;
    } catch (e) {
      debugPrint('❌ Error fetching nearby locations: $e');
      return null;
    }
  }

  /// Mock nearby locations (to be replaced with Google Places API)
  static Map<String, dynamic> _getMockNearbyLocations(
    String locationType,
    double lat,
    double lon,
    String? primaryLocation,
  ) {
    final locationSuffix = primaryLocation != null
        ? ' near $primaryLocation'
        : '';

    return {
      'locationType': locationType,
      'userLocation': {'lat': lat, 'lon': lon},
      'primaryLocation': primaryLocation,
      'locations': [
        {
          'name': 'Agro Store & Equipment Center$locationSuffix',
          'distance': '2.3 km',
          'distanceValue': 2.3,
          'rating': 4.5,
          'address':
              'Main Market Road${primaryLocation != null ? ', $primaryLocation' : ', Near City Center'}',
          'phone': '+91 98765 43210',
          'lat': lat + 0.02,
          'lon': lon + 0.02,
          'isOpen': true,
          'openingHours': '9 AM - 8 PM',
        },
        {
          'name': 'Farm Equipment Dealer$locationSuffix',
          'distance': '3.7 km',
          'distanceValue': 3.7,
          'rating': 4.2,
          'address':
              'Highway Road${primaryLocation != null ? ', $primaryLocation' : ', Industrial Area'}',
          'phone': '+91 98765 43211',
          'lat': lat + 0.03,
          'lon': lon + 0.01,
          'isOpen': true,
          'openingHours': '8 AM - 7 PM',
        },
        {
          'name': 'Agricultural Products Showroom$locationSuffix',
          'distance': '5.1 km',
          'distanceValue': 5.1,
          'rating': 4.8,
          'address':
              'Station Road${primaryLocation != null ? ', $primaryLocation' : ', Commercial Complex'}',
          'phone': '+91 98765 43212',
          'lat': lat + 0.04,
          'lon': lon + 0.03,
          'isOpen': false,
          'openingHours': '10 AM - 6 PM',
        },
      ],
      'timestamp': DateTime.now(),
    };
  }

  /// Fetch real-time crop prices from market (Mock - integrate with mandi API)
  static Future<Map<String, dynamic>?> fetchCropPrices(String cropName) async {
    try {
      final cacheKey = 'crop_prices_$cropName';

      // Check cache
      if (_dataCache.containsKey(cacheKey)) {
        final cached = _dataCache[cacheKey];
        final cacheTime = cached['cacheTime'] as DateTime;
        if (DateTime.now().difference(cacheTime).inHours < 6) {
          return cached['data'] as Map<String, dynamic>;
        }
      }

      // Integrate with actual mandi/market price APIs
      final priceData = _getMockCropPrices(cropName);

      // Cache the data
      _dataCache[cacheKey] = {'data': priceData, 'cacheTime': DateTime.now()};

      return priceData;
    } catch (e) {
      debugPrint('❌ Error fetching crop prices: $e');
      return null;
    }
  }

  /// Mock crop prices (to be replaced with real API)
  static Map<String, dynamic> _getMockCropPrices(String cropName) {
    final prices = {
      'rice': {
        'currentPrice': 2100,
        'unit': 'per quintal',
        'change': '+50',
        'trend': 'up',
        'minPrice': 1900,
        'maxPrice': 2300,
        'modalPrice': 2100,
      },
      'wheat': {
        'currentPrice': 2000,
        'unit': 'per quintal',
        'change': '-30',
        'trend': 'down',
        'minPrice': 1850,
        'maxPrice': 2050,
        'modalPrice': 2000,
      },
      'cotton': {
        'currentPrice': 5500,
        'unit': 'per quintal',
        'change': '+100',
        'trend': 'up',
        'minPrice': 5200,
        'maxPrice': 5800,
        'modalPrice': 5500,
      },
    };

    final cropKey = cropName.toLowerCase();
    final priceInfo = prices[cropKey] ?? prices['rice'];

    return {
      'cropName': cropName,
      'currentPrice': priceInfo!['currentPrice'],
      'unit': priceInfo['unit'],
      'change': priceInfo['change'],
      'trend': priceInfo['trend'],
      'minPrice': priceInfo['minPrice'],
      'maxPrice': priceInfo['maxPrice'],
      'modalPrice': priceInfo['modalPrice'],
      'lastUpdated': DateTime.now(),
      'market': 'National Average',
    };
  }

  /// Clear all cached data
  static void clearCache() {
    _dataCache.clear();
    _lastWeatherFetch = null;
    _lastPosition = null;
    debugPrint('🗑️ Cache cleared');
  }

  /// Get cache statistics
  static Map<String, dynamic> getCacheStats() {
    return {
      'cacheSize': _dataCache.length,
      'lastWeatherFetch': _lastWeatherFetch,
      'hasLocation': _lastPosition != null,
    };
  }
}
