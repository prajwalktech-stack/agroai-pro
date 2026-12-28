/// Weather Intelligence Screen with Three-Tier Translation System
///
/// Translation Priority:
/// 1. Google Cloud Translation API (Primary) - Dynamic translation with caching
/// 2. Azure Translator API (Secondary) - Fallback if Google fails
/// 3. Offline Fallback Translations (Tertiary) - Static translations for offline support
///
/// This screen uses TranslationMixin which automatically leverages UnifiedTranslationService
/// for the three-tier translation chain. Phrases are preloaded for instant rendering.
library;

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'dart:async';
import 'package:geolocator/geolocator.dart';
import '/services/weather/weather_facade.dart';
import '/services/weather/models.dart';
import '/app/local_store.dart';
import '/services/translation/translation_mixin.dart';
import 'widgets/smart_alerts_card.dart';
import 'widgets/farming_conditions_card.dart';
import 'widgets/farm_guidance_card.dart';
import 'widgets/soil_moisture_card.dart';
import 'widgets/best_time_slots_card.dart';
import 'widgets/enhanced_forecast_card.dart';
import 'widgets/quick_actions_card.dart';
import 'widgets/weather_details_grid.dart';

/// Enhanced Agricultural Weather Screen with real farming intelligence
class WeatherIntelligenceScreen extends StatefulWidget {
  const WeatherIntelligenceScreen({super.key});

  @override
  State<WeatherIntelligenceScreen> createState() =>
      _WeatherIntelligenceScreenState();
}

class _WeatherIntelligenceScreenState extends State<WeatherIntelligenceScreen>
    with SingleTickerProviderStateMixin, TranslationMixin {
  WeatherBundle? _weatherData;
  bool _isLoading = true;
  String? _error;
  String _location = 'Loading...';
  late TabController _tabController;
  Timer? _clockTimer;
  Timer? _autoRefreshTimer; // Auto-refresh timer (same as home dashboard)
  double? _currentLat;
  double? _currentLon;
  bool _usingGPS = false;
  DateTime? _lastRefreshTime; // Track last refresh time
  bool _refreshing = false; // Track manual refresh state

  @override
  void initState() {
    super.initState();
    preloadTranslations([
      'Weather Intelligence',
      'Refresh Weather',
      'Using real-time GPS location',
      'Using saved location',
      'Current',
      '7-Day',
      'Farm Guide',
      'Error:',
      'Retry',
      'Weather Details',
      'Today\'s Hourly Forecast',
      'Now',
      'No forecast data available',
      'Farm Guidance',
      'Location Info',
      'Using Real-Time GPS',
      'Using Saved Location',
      'Location',
      'Latitude',
      'Longitude',
      'Enable GPS for accurate weather at your current location',
      'Use GPS',
      'Close',
      'Updated:',
      'just now',
      'm ago',
      'h ago',
      // Weather conditions
      'Thundery outbreaks',
      'Thunderstorm',
      'Patchy rain',
      'Light rain',
      'Moderate rain',
      'Heavy rain',
      'Freezing rain',
      'Rain showers',
      'Drizzle',
      'Snow',
      'Snow showers',
      'Sleet',
      'Mist',
      'Fog',
      'Partly cloudy',
      'Cloudy',
      'Overcast',
      'Sunny',
      'Clear',
      'Heavy Rain',
      'Moderate Rain',
      'Light Rain',
      'Clear Night',
    ]);
    _tabController = TabController(length: 3, vsync: this);
    _loadWeatherData();
    // Update UI every minute to refresh time-dependent recommendations
    _clockTimer = Timer.periodic(const Duration(minutes: 1), (_) {
      if (mounted) {
        setState(() {}); // Rebuild to update time-sensitive content
      }
    });
    // Auto-refresh every 10 minutes (same as home dashboard)
    _autoRefreshTimer = Timer.periodic(const Duration(minutes: 10), (_) {
      if (mounted) {
        _loadWeatherData(skipCache: true);
      }
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    _clockTimer?.cancel();
    _autoRefreshTimer?.cancel();
    super.dispose();
  }

  Future<void> _loadWeatherData({bool skipCache = false}) async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      double lat = 12.9716; // Default: Bangalore
      double lon = 77.5946;
      String locationName = 'Bangalore';
      bool gpsUsed = false;

      // STEP 1: Try to get real-time GPS location first
      try {
        // Check if location services are enabled
        bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
        if (serviceEnabled) {
          // Check location permissions
          LocationPermission permission = await Geolocator.checkPermission();

          if (permission == LocationPermission.denied) {
            permission = await Geolocator.requestPermission();
          }

          if (permission == LocationPermission.whileInUse ||
              permission == LocationPermission.always) {
            // Get current position with updated API
            final position = await Geolocator.getCurrentPosition(
              locationSettings: const LocationSettings(
                accuracy: LocationAccuracy.high,
                timeLimit: Duration(seconds: 10),
              ),
            );

            lat = position.latitude;
            lon = position.longitude;
            gpsUsed = true;
            locationName = 'Current Location';

            debugPrint('✅ GPS Location: $lat, $lon');
          }
        }
      } catch (gpsError) {
        debugPrint(
          '⚠️ GPS failed: $gpsError - Falling back to profile location',
        );
      }

      // STEP 2: Fallback to profile location if GPS failed
      if (!gpsUsed) {
        final profile = await LocalStore.loadProfile();
        if (profile != null) {
          if (profile['lat'] != null && profile['lon'] != null) {
            lat = profile['lat'] as double;
            lon = profile['lon'] as double;
          }
          if (profile['city'] != null &&
              profile['city'].toString().isNotEmpty) {
            locationName = profile['city'] as String;
          } else if (profile['village'] != null &&
              profile['village'].toString().isNotEmpty) {
            locationName = profile['village'] as String;
          }
          debugPrint('📍 Using profile location: $locationName ($lat, $lon)');
        } else {
          debugPrint('📍 Using default location: $locationName');
        }
      }

      // STEP 3: Fetch weather data using the same logic as home dashboard
      // Using smart provider selection with rainfall priority for farming accuracy
      final bundle = await WeatherFacade.fetchSmart(
        lat: lat,
        lon: lon,
        rainfallPriority:
            true, // Prioritize rainfall accuracy (same as home dashboard)
        skipCache: skipCache, // Use cache when available for better performance
      );

      // Debug: Log the first hourly weather data to verify accuracy
      if (bundle.hourly.isNotEmpty) {
        final current = bundle.hourly.first;
        debugPrint('🌤️ Weather Data Received:');
        debugPrint('   Temperature: ${current.temperatureC}°C');
        debugPrint('   Condition Code: ${current.conditionCode}');
        debugPrint('   Condition: ${current.conditionGroup}');
        debugPrint('   Precipitation: ${current.precipitationMm}mm');
        debugPrint('   Humidity: ${current.humidityPct}%');
        debugPrint('   Is Day: ${current.isDay}');
        debugPrint('   Time: ${current.time}');
      }

      if (mounted) {
        setState(() {
          _weatherData = bundle;
          _location = gpsUsed ? '📍 $locationName' : locationName;
          _currentLat = lat;
          _currentLon = lon;
          _usingGPS = gpsUsed;
          _isLoading = false;
          _lastRefreshTime =
              DateTime.now(); // Track last refresh time (same as home dashboard)
        });
      }

      debugPrint('✅ Weather data loaded successfully for $locationName');
    } catch (e) {
      debugPrint('❌ Weather fetch error: $e');
      if (mounted) {
        setState(() {
          _error = e.toString();
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            const Icon(Icons.wb_sunny_outlined),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                tr('Weather Intelligence'),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: tr('Refresh Weather'),
            onPressed: _refreshing
                ? null
                : () async {
                    setState(() => _refreshing = true);
                    WeatherFacade.clearCache(); // Clear cache for fresh data (same as home dashboard)
                    await _loadWeatherData(skipCache: true);
                    if (mounted) setState(() => _refreshing = false);
                  },
            icon: _refreshing
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.refresh),
          ),
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ActionChip(
              avatar: Icon(
                _usingGPS ? Icons.my_location : Icons.location_on_outlined,
                size: 18,
                color: _usingGPS ? Colors.green : null,
              ),
              label: Text(
                _location,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: _usingGPS ? FontWeight.w600 : FontWeight.normal,
                ),
              ),
              onPressed: () => _showLocationInfo(),
              tooltip: _usingGPS
                  ? tr('Using real-time GPS location')
                  : tr('Using saved location'),
            ),
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          labelColor: cs.primary,
          unselectedLabelColor: cs.onSurfaceVariant,
          indicatorColor: cs.primary,
          tabs: [
            Tab(icon: Icon(Icons.wb_sunny), text: tr('Current')),
            Tab(icon: Icon(Icons.calendar_today), text: tr('7-Day')),
            Tab(icon: Icon(Icons.agriculture), text: tr('Farm Guide')),
          ],
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.error_outline, size: 64, color: Colors.red),
                  const SizedBox(height: 16),
                  Text('${tr('Error:')} $_error'),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: _loadWeatherData,
                    child: Text(tr('Retry')),
                  ),
                ],
              ),
            )
          : TabBarView(
              controller: _tabController,
              children: [
                _buildCurrentTab(),
                _buildSevenDayTab(),
                _buildFarmGuideTab(),
              ],
            ),
    );
  }

  // ============================================================================
  // TAB 1: CURRENT WEATHER
  // ============================================================================

  Widget _buildCurrentTab() {
    final currentHour = _weatherData?.hourly.first;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Main Weather Card
        _buildMainWeatherCard(currentHour),
        const SizedBox(height: 16),

        // Smart Alerts Card
        SmartAlertsCard(currentWeather: currentHour),
        const SizedBox(height: 16),

        // Quick Actions
        QuickActionsCard(currentWeather: currentHour),
        const SizedBox(height: 16),

        // Weather Details Grid
        Text(
          tr('Weather Details'),
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        WeatherDetailsGrid(currentWeather: currentHour),
        const SizedBox(height: 16),

        // Farming Conditions Today
        FarmingConditionsCard(currentWeather: currentHour),
        const SizedBox(height: 16),

        // Best Time Slots
        const BestTimeSlotsCard(),
        const SizedBox(height: 16),

        // Hourly Forecast
        _buildHourlyForecast(),
      ],
    );
  }

  Widget _buildMainWeatherCard(HourlyWeather? currentHour) {
    if (currentHour == null) {
      return const SizedBox.shrink();
    }

    return Card(
      elevation: 4,
      child: Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Colors.blue.shade400, Colors.blue.shade700],
          ),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: [
            Text(
              DateFormat('EEEE, MMMM dd').format(DateTime.now()),
              style: const TextStyle(color: Colors.white70, fontSize: 16),
            ),
            const SizedBox(height: 8),
            Text(
              '${currentHour.temperatureC.round()}°C',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 64,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Weather emoji for better visual representation
                Text(
                  _getWeatherEmoji(currentHour),
                  style: const TextStyle(fontSize: 32),
                ),
                const SizedBox(width: 12),
                Icon(
                  _getWeatherIcon(currentHour),
                  color: Colors.white,
                  size: 32,
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    _getWeatherCondition(currentHour),
                    style: const TextStyle(color: Colors.white, fontSize: 20),
                    textAlign: TextAlign.center,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Text(
              _lastRefreshTime != null
                  ? '${tr('Updated:')} ${_getLastUpdateText()}'
                  : '${tr('Updated:')} ${DateFormat('hh:mm a').format(DateTime.now())}',
              style: const TextStyle(color: Colors.white70, fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }

  /// Get last update text in relative format (same as home dashboard)
  String _getLastUpdateText() {
    if (_lastRefreshTime == null) return tr('just now');
    final diff = DateTime.now().difference(_lastRefreshTime!);
    if (diff.inMinutes < 1) return tr('just now');
    if (diff.inMinutes < 60) return '${diff.inMinutes}${tr('m ago')}';
    if (diff.inHours < 24) return '${diff.inHours}${tr('h ago')}';
    return DateFormat('h:mm a').format(_lastRefreshTime!);
  }

  Widget _buildHourlyForecast() {
    if (_weatherData == null || _weatherData!.hourly.isEmpty) {
      return const SizedBox.shrink();
    }

    // Get sequential hourly forecast (Now + next 11 hours = 12 total)
    final sequentialHours = _getSequentialHourlyForecast(
      _weatherData!.hourly,
      count: 12,
    );

    if (sequentialHours.isEmpty) {
      return const SizedBox.shrink();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          tr('Today\'s Hourly Forecast'),
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 16),
        SizedBox(
          height: 120,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            itemCount: sequentialHours.length,
            itemBuilder: (context, index) {
              return _buildHourlyCard(sequentialHours[index], index);
            },
          ),
        ),
      ],
    );
  }

  Widget _buildHourlyCard(HourlyWeather? hour, int index) {
    if (hour == null) {
      return const SizedBox.shrink();
    }

    final now = DateTime.now();

    // Check if this hour is actually the current hour
    final isCurrentHour =
        hour.time.year == now.year &&
        hour.time.month == now.month &&
        hour.time.day == now.day &&
        hour.time.hour == now.hour;

    return Container(
      width: 80,
      margin: const EdgeInsets.only(right: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.blue.shade50,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.blue.shade200),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          Text(
            isCurrentHour
                ? tr('Now')
                : DateFormat('ha').format(hour.time).toLowerCase(),
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
          ),
          Text(_getWeatherEmoji(hour), style: const TextStyle(fontSize: 24)),
          Text(
            '${hour.temperatureC.round()}°',
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }

  // ============================================================================
  // TAB 2: 7-DAY FORECAST
  // ============================================================================

  Widget _buildSevenDayTab() {
    if (_weatherData == null || _weatherData!.daily.isEmpty) {
      return Center(child: Text(tr('No forecast data available')));
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: EnhancedForecastCard(dailyWeather: _weatherData!.daily),
    );
  }

  // ============================================================================
  // TAB 3: FARM GUIDANCE
  // ============================================================================

  Widget _buildFarmGuideTab() {
    final currentHour = _weatherData?.hourly.first;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          tr('Farm Guidance'),
          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 16),

        // Farm Guidance Cards (Irrigation, Spraying, Harvesting, Disease Risk)
        FarmGuidanceCard(currentWeather: currentHour),
        const SizedBox(height: 16),

        // Soil Moisture Estimation
        SoilMoistureCard(currentWeather: currentHour),
        const SizedBox(height: 16),

        // Best Time Slots
        const BestTimeSlotsCard(),
      ],
    );
  }

  // ============================================================================
  // HELPER METHODS
  // ============================================================================

  /// Get sequential hourly forecast starting from current hour
  /// This ensures we show: Now, 10pm, 11pm, 12am, 1am, 2am, etc. (no gaps)
  List<HourlyWeather> _getSequentialHourlyForecast(
    List<HourlyWeather> hourlyData, {
    int count = 12,
  }) {
    if (hourlyData.isEmpty) return [];

    final now = DateTime.now();
    final List<HourlyWeather> result = [];

    // Create a map of hour data for quick lookup
    final Map<String, HourlyWeather> dataMap = {};
    for (final hour in hourlyData) {
      final key =
          '${hour.time.year}-${hour.time.month}-${hour.time.day}-${hour.time.hour}';
      dataMap[key] = hour;
    }

    // Generate sequential hours starting from current hour
    DateTime currentHour = DateTime(now.year, now.month, now.day, now.hour);

    for (int i = 0; i < count; i++) {
      final targetHour = currentHour.add(Duration(hours: i));
      final key =
          '${targetHour.year}-${targetHour.month}-${targetHour.day}-${targetHour.hour}';

      // Try to find exact match
      if (dataMap.containsKey(key)) {
        result.add(dataMap[key]!);
      } else {
        // Find closest available hour data (interpolate if needed)
        HourlyWeather? closest;
        Duration? smallestDiff;

        for (final hour in hourlyData) {
          final diff = hour.time.difference(targetHour).abs();
          if (smallestDiff == null || diff < smallestDiff) {
            smallestDiff = diff;
            closest = hour;
          }
        }

        if (closest != null) {
          // Create a modified copy with the target hour time
          result.add(
            HourlyWeather(
              time: targetHour,
              temperatureC: closest.temperatureC,
              humidityPct: closest.humidityPct,
              windKmh: closest.windKmh,
              precipitationMm: closest.precipitationMm,
              conditionCode: closest.conditionCode,
              conditionGroup: closest.conditionGroup,
              isDay: closest.isDay,
            ),
          );
        }
      }
    }

    return result;
  }

  /// Get weather emoji based on condition for better visual feedback
  String _getWeatherEmoji(HourlyWeather? hour) {
    if (hour == null) return '☁️';

    // Use condition code for accurate emoji selection
    if (hour.conditionCode != null) {
      final code = hour.conditionCode!;

      // Thunderstorm
      if (code == 1087 || (code >= 1273 && code <= 1282)) return '⛈️';

      // Rain
      if (code == 1063 ||
          (code >= 1180 && code <= 1201) ||
          (code >= 1240 && code <= 1246)) {
        if (code == 1195 || code == 1201 || code == 1243 || code == 1246) {
          return '🌧️'; // Heavy rain
        }
        return '🌦️'; // Light/moderate rain
      }

      // Drizzle
      if (code >= 1150 && code <= 1153) return '🌦️';

      // Snow
      if (code == 1066 ||
          code == 1114 ||
          (code >= 1210 && code <= 1237) ||
          (code >= 1249 && code <= 1264)) {
        return '❄️';
      }

      // Fog/Mist
      if (code == 1030 || code == 1135 || code == 1147) return '🌫️';

      // Cloudy
      if (code == 1003) return hour.isDay == true ? '⛅' : '☁️';
      if (code == 1006 || code == 1009) return '☁️';

      // Clear/Sunny
      if (code == 1000) return hour.isDay == true ? '☀️' : '🌙';
    }

    // Fallback: use condition text
    final condition = hour.conditionGroup?.toLowerCase() ?? '';
    if (condition.contains('thunder') || condition.contains('storm')) {
      return '⛈️';
    }
    if (condition.contains('rain')) {
      return '🌧️';
    }
    if (condition.contains('drizzle')) {
      return '🌦️';
    }
    if (condition.contains('snow')) {
      return '❄️';
    }
    if (condition.contains('fog') || condition.contains('mist')) {
      return '🌫️';
    }
    if (condition.contains('cloud')) {
      return '☁️';
    }
    if (condition.contains('clear') || condition.contains('sunny')) {
      return hour.isDay == true ? '☀️' : '🌙';
    }

    // Priority 3: Check precipitation before defaulting
    if (hour.precipitationMm > 5) {
      return '🌧️'; // Heavy rain
    }
    if (hour.precipitationMm > 0.5) {
      return '🌦️'; // Light rain
    }

    // Default - only if no precipitation
    final isDaytime =
        hour.isDay ?? (hour.time.hour >= 6 && hour.time.hour < 19);
    return isDaytime ? '☀️' : '🌙';
  }

  IconData _getWeatherIcon(HourlyWeather? hour) {
    if (hour == null) return Icons.wb_cloudy;

    // Priority 1: Use WeatherAPI condition codes for accurate icons
    // Reference: https://www.weatherapi.com/docs/weather_conditions.json
    if (hour.conditionCode != null) {
      final code = hour.conditionCode!;

      // Thunderstorm (1087, 1273-1282)
      if (code == 1087 || (code >= 1273 && code <= 1282)) {
        return Icons.thunderstorm;
      }

      // Rain (1063, 1150-1201, 1240-1246)
      if (code == 1063 ||
          (code >= 1150 && code <= 1201) ||
          (code >= 1240 && code <= 1246)) {
        // Heavy rain
        if (code == 1195 || code == 1201 || code == 1243 || code == 1246) {
          return Icons.thunderstorm;
        }
        // Moderate/light rain
        return Icons.grain;
      }

      // Snow (1066, 1114, 1210-1237, 1249-1264)
      if (code == 1066 ||
          code == 1114 ||
          (code >= 1210 && code <= 1237) ||
          (code >= 1249 && code <= 1264)) {
        return Icons.ac_unit;
      }

      // Fog/Mist (1030, 1135, 1147)
      if (code == 1030 || code == 1135 || code == 1147) {
        return Icons.cloud;
      }

      // Cloudy (1003-1009)
      if (code >= 1003 && code <= 1009) {
        // Partly cloudy
        if (code == 1003) {
          return hour.isDay == true ? Icons.wb_cloudy : Icons.nights_stay;
        }
        // Overcast
        return Icons.wb_cloudy;
      }

      // Clear/Sunny (1000)
      if (code == 1000) {
        return hour.isDay == true ? Icons.wb_sunny : Icons.nights_stay;
      }
    }

    // Priority 2: Use condition text from weather API
    final condition = hour.conditionGroup?.toLowerCase() ?? '';
    if (condition.isNotEmpty) {
      if (condition.contains('thunder') || condition.contains('storm')) {
        return Icons.thunderstorm;
      }
      if (condition.contains('rain') || condition.contains('drizzle')) {
        if (condition.contains('heavy') || condition.contains('torrential')) {
          return Icons.thunderstorm;
        }
        return Icons.grain;
      }
      if (condition.contains('snow') ||
          condition.contains('sleet') ||
          condition.contains('blizzard')) {
        return Icons.ac_unit;
      }
      if (condition.contains('fog') ||
          condition.contains('mist') ||
          condition.contains('hazy')) {
        return Icons.cloud;
      }
      if (condition.contains('cloud') || condition.contains('overcast')) {
        if (condition.contains('partly')) {
          return hour.isDay == true ? Icons.wb_cloudy : Icons.nights_stay;
        }
        return Icons.wb_cloudy;
      }
      if (condition.contains('clear') || condition.contains('sunny')) {
        return hour.isDay == true ? Icons.wb_sunny : Icons.nights_stay;
      }
    }

    // Priority 3: Precipitation-based fallback
    if (hour.precipitationMm > 10) return Icons.thunderstorm;
    if (hour.precipitationMm > 0.5) return Icons.grain;

    // Priority 4: Default based on day/night
    final isDaytime =
        hour.isDay ?? (hour.time.hour >= 6 && hour.time.hour < 19);
    return isDaytime ? Icons.wb_sunny : Icons.nights_stay;
  }

  String _getWeatherCondition(HourlyWeather? hour) {
    if (hour == null) return 'Cloudy';

    // Priority 1: Use actual condition from WeatherAPI (most accurate)
    if (hour.conditionGroup != null && hour.conditionGroup!.isNotEmpty) {
      // Return the exact weather condition from API
      return hour.conditionGroup!;
    }

    // Priority 2: Use condition code to determine weather
    if (hour.conditionCode != null) {
      final code = hour.conditionCode!;

      // Thunderstorm
      if (code == 1087) return tr('Thundery outbreaks');
      if (code >= 1273 && code <= 1282) return tr('Thunderstorm');

      // Rain
      if (code == 1063) return tr('Patchy rain');
      if (code == 1180 || code == 1183) return tr('Light rain');
      if (code == 1186 || code == 1189) return tr('Moderate rain');
      if (code == 1192 || code == 1195) return tr('Heavy rain');
      if (code == 1198 || code == 1201) return tr('Freezing rain');
      if (code >= 1240 && code <= 1246) return tr('Rain showers');
      if (code >= 1150 && code <= 1153) return tr('Drizzle');

      // Snow
      if (code == 1066 || code == 1114) return tr('Snow');
      if (code >= 1210 && code <= 1237) return tr('Snow showers');
      if (code >= 1249 && code <= 1264) return tr('Sleet');

      // Fog/Mist
      if (code == 1030) return tr('Mist');
      if (code == 1135 || code == 1147) return tr('Fog');

      // Cloudy
      if (code == 1003) return tr('Partly cloudy');
      if (code == 1006) return tr('Cloudy');
      if (code == 1009) return tr('Overcast');

      // Clear
      if (code == 1000) {
        return hour.isDay == true ? tr('Sunny') : tr('Clear');
      }
    }

    // Priority 3: Precipitation-based fallback
    if (hour.precipitationMm > 10) return tr('Heavy Rain');
    if (hour.precipitationMm > 5) return tr('Moderate Rain');
    if (hour.precipitationMm > 0.5) return tr('Light Rain');
    if (hour.precipitationMm > 0) return tr('Drizzle');

    // Priority 4: Default based on day/night
    final isDaytime =
        hour.isDay ?? (hour.time.hour >= 6 && hour.time.hour < 19);
    return isDaytime ? tr('Clear') : tr('Clear Night');
  }

  // ============================================================================
  // LOCATION MANAGEMENT
  // ============================================================================

  void _showLocationInfo() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            Icon(
              _usingGPS ? Icons.my_location : Icons.location_on,
              color: _usingGPS ? Colors.green : Colors.orange,
            ),
            const SizedBox(width: 8),
            Text(tr('Location Info')),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              _usingGPS
                  ? tr('Using Real-Time GPS')
                  : tr('Using Saved Location'),
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
            const SizedBox(height: 12),
            _buildInfoRow(tr('Location'), _location),
            if (_currentLat != null && _currentLon != null) ...[
              _buildInfoRow(tr('Latitude'), _currentLat!.toStringAsFixed(4)),
              _buildInfoRow(tr('Longitude'), _currentLon!.toStringAsFixed(4)),
            ],
            const SizedBox(height: 12),
            if (!_usingGPS)
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.orange.shade50,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.orange.shade200),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.info_outline,
                      color: Colors.orange.shade700,
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        tr(
                          'Enable GPS for accurate weather at your current location',
                        ),
                        style: const TextStyle(fontSize: 12),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
        actions: [
          if (!_usingGPS)
            TextButton.icon(
              onPressed: () {
                Navigator.pop(context);
                _loadWeatherData(); // Retry with GPS
              },
              icon: const Icon(Icons.my_location),
              label: Text(tr('Use GPS')),
            ),
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(tr('Close')),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            '$label:',
            style: const TextStyle(
              fontWeight: FontWeight.w600,
              color: Colors.black54,
            ),
          ),
          Text(value, style: const TextStyle(fontWeight: FontWeight.w500)),
        ],
      ),
    );
  }
}
