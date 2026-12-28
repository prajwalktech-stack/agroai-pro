import 'dart:async';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '/services/weather/weather_facade.dart';
import '/services/weather/models.dart';
import '/app/local_store.dart';
import '/services/translation/translation_mixin.dart';

/// Weather Widget for Home Gardening Dashboard
/// Shows 7-day forecast, frost warnings, rainfall tracking
/// Uses same logic as farmer home screen
class GardeningWeatherWidget extends StatefulWidget {
  const GardeningWeatherWidget({super.key});

  @override
  State<GardeningWeatherWidget> createState() => _GardeningWeatherWidgetState();
}

class _GardeningWeatherWidgetState extends State<GardeningWeatherWidget>
    with TranslationMixin {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  String _userId = 'current_user';

  WeatherBundle? _weather;
  bool _loading = true;
  String? _error;
  String _place = 'Your Garden';
  DateTime? _lastUpdate;
  Timer? _autoRefreshTimer;

  // Weather data
  double? _currentTempC;
  double? _highTempC;
  double? _lowTempC;
  double? _humidity;
  double? _windSpeed;
  double? _precipitation;
  IconData _weatherIcon = Icons.wb_cloudy_rounded;

  // Forecasts
  List<DailyWeather> _dailyWeather = [];

  @override
  void initState() {
    super.initState();
    _initUser();
    _loadWeather();

    // Auto-refresh every 10 minutes
    _autoRefreshTimer = Timer.periodic(const Duration(minutes: 10), (_) {
      if (mounted) {
        _loadWeather(skipCache: true);
      }
    });
  }

  @override
  void dispose() {
    _autoRefreshTimer?.cancel();
    super.dispose();
  }

  Future<void> _initUser() async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        setState(() => _userId = user.uid);
      }
    } catch (e) {
      debugPrint('Error getting user: $e');
    }
  }

  Future<void> _loadWeather({bool skipCache = false}) async {
    if (!mounted) return;

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      // Get location from profile (same as farmer home screen)
      final j = await LocalStore.loadProfile();
      final city = (j?['village'] ?? j?['city'] ?? j?['district']) as String?;
      final lat = (j?['lat'] ?? j?['latitude']) as num?;
      final lon = (j?['lon'] ?? j?['longitude']) as num?;

      // Use fallback coordinates (Bangalore) if GPS not set
      final double finalLat = (lat?.toDouble()) ?? 12.9716;
      final double finalLon = (lon?.toDouble()) ?? 77.5946;

      if (!mounted) return;
      setState(() => _place = (city ?? 'Your Garden').trim());

      if (lat == null || lon == null) {
        debugPrint(
          '⚠️ No GPS coordinates in profile. Using default location (Bangalore) for weather.',
        );
      }

      // Fetch weather with rainfall priority (good for gardening)
      final bundle = await WeatherFacade.fetchSmart(
        lat: finalLat,
        lon: finalLon,
        rainfallPriority: true,
        skipCache: skipCache,
      );

      final now = DateTime.now();
      final next24 = bundle.hourly
          .where(
            (h) =>
                h.time.isAfter(now.subtract(const Duration(hours: 1))) &&
                h.time.isBefore(now.add(const Duration(hours: 24))),
          )
          .toList(growable: false);

      // Calculate high/low temps for today
      final today = bundle.hourly.where((h) {
        return h.time.year == now.year &&
            h.time.month == now.month &&
            h.time.day == now.day;
      }).toList();

      final highTemp = today.isNotEmpty
          ? today.map((h) => h.temperatureC).reduce((a, b) => a > b ? a : b)
          : null;
      final lowTemp = today.isNotEmpty
          ? today.map((h) => h.temperatureC).reduce((a, b) => a < b ? a : b)
          : null;

      // Get current weather details
      final currentWeather = next24.isNotEmpty ? next24.first : null;
      final humidity = currentWeather?.humidityPct;
      final wind = currentWeather?.windKmh;
      final precip = currentWeather?.precipitationMm;
      final tempNow = currentWeather?.temperatureC;
      final icon = _mapWeatherIcon(currentWeather);

      if (!mounted) return;

      setState(() {
        _weather = bundle;
        _currentTempC = tempNow;
        _highTempC = highTemp;
        _lowTempC = lowTemp;
        _humidity = humidity;
        _windSpeed = wind;
        _precipitation = precip;
        _weatherIcon = icon;
        _dailyWeather = bundle.daily;
        _loading = false;
        _lastUpdate = DateTime.now();
      });

      // Save to Firestore (non-blocking)
      _saveWeatherSnapshot(bundle, finalLat, finalLon).catchError((e) {
        debugPrint('Error saving weather: $e');
      });
    } catch (e) {
      debugPrint('❌ Weather load error: $e');
      if (mounted) {
        setState(() {
          _error = 'Unable to load weather. Using default location.';
          _loading = false;
        });
      }
    }
  }

  IconData _mapWeatherIcon(HourlyWeather? weather) {
    if (weather == null) return Icons.wb_cloudy_rounded;

    final temp = weather.temperatureC;
    final rain = weather.precipitationMm;

    if (rain > 5) return Icons.thunderstorm_rounded;
    if (rain > 0.5) return Icons.grain_rounded;
    if (temp > 30) return Icons.wb_sunny_rounded;
    if (temp < 10) return Icons.ac_unit_rounded;
    return Icons.wb_cloudy_rounded;
  }

  Future<void> _saveWeatherSnapshot(
    WeatherBundle weather,
    double lat,
    double lon,
  ) async {
    try {
      final current = weather.hourly.isNotEmpty ? weather.hourly.first : null;
      if (current == null) return;

      await _firestore.collection('gardening_weather_data').doc(_userId).set({
        'userId': _userId,
        'lastUpdated': FieldValue.serverTimestamp(),
        'location': {'latitude': lat, 'longitude': lon, 'name': _place},
        'current': {
          'temperature': current.temperatureC,
          'humidity': current.humidityPct,
          'precipitation': current.precipitationMm,
          'windSpeed': current.windKmh,
        },
        'forecast': weather.daily
            .take(7)
            .map(
              (day) => {
                'date': Timestamp.fromDate(day.date),
                'maxTemp': day.maxTempC,
                'precipitation': day.precipitationSumMm,
              },
            )
            .toList(),
      }, SetOptions(merge: true));
    } catch (e) {
      debugPrint('Error saving weather snapshot: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return _buildLoadingCard();
    }

    if (_error != null && _weather == null) {
      return _buildErrorCard();
    }

    return _buildWeatherCard();
  }

  Widget _buildLoadingCard() {
    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(32),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.green.shade50,
              shape: BoxShape.circle,
            ),
            child: CircularProgressIndicator(
              color: Colors.green.shade600,
              strokeWidth: 3,
            ),
          ),
          const SizedBox(height: 20),
          Text(
            tr('Loading Garden Weather'),
            style: TextStyle(
              color: Colors.grey[800],
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            tr('Getting forecast and care tips...'),
            style: TextStyle(color: Colors.grey[600], fontSize: 13),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorCard() {
    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.orange.shade200, width: 1.5),
        boxShadow: [
          BoxShadow(
            color: Colors.orange.withValues(alpha: 0.1),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.orange.shade50,
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.cloud_off,
              size: 36,
              color: Colors.orange.shade700,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            tr('Weather Unavailable'),
            style: TextStyle(
              color: Colors.grey[900],
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            _error ?? tr('Unable to fetch weather data'),
            style: TextStyle(color: Colors.grey[600], fontSize: 13),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 20),
          ElevatedButton.icon(
            onPressed: () => _loadWeather(skipCache: true),
            icon: const Icon(Icons.refresh, size: 18),
            label: Text(tr('Try Again')),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.green.shade600,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildWeatherCard() {
    if (_currentTempC == null) {
      return _buildErrorCard();
    }

    final temp = _currentTempC!;
    final high = _highTempC ?? temp;
    final low = _lowTempC ?? temp - 5;

    return Column(
      children: [
        // Compact header card
        Container(
          margin: const EdgeInsets.fromLTRB(16, 8, 16, 0),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.08),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Row(
            children: [
              // Weather icon with colored circle
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: _getAccentColor(temp).withValues(alpha: 0.15),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  _weatherIcon,
                  size: 32,
                  color: _getAccentColor(temp),
                ),
              ),
              const SizedBox(width: 14),
              // Temperature and location
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          '${temp.round()}°',
                          style: TextStyle(
                            color: Colors.grey[900],
                            fontSize: 36,
                            fontWeight: FontWeight.bold,
                            height: 1,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'H:${high.round()}°',
                              style: TextStyle(
                                color: Colors.grey[600],
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            Text(
                              'L:${low.round()}°',
                              style: TextStyle(
                                color: Colors.grey[600],
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Icon(
                          Icons.location_on,
                          size: 14,
                          color: Colors.grey[500],
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            _place,
                            style: TextStyle(
                              color: Colors.grey[600],
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              // Refresh button
              IconButton(
                icon: Icon(Icons.refresh, color: Colors.grey[700], size: 22),
                onPressed: () => _loadWeather(skipCache: true),
                tooltip: tr('Refresh'),
              ),
            ],
          ),
        ),

        const SizedBox(height: 12),

        // Quick stats cards
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              Expanded(
                child: _buildQuickStatCard(
                  icon: Icons.water_drop_outlined,
                  label: tr('Humidity'),
                  value: '${(_humidity ?? 0).round()}%',
                  color: Colors.blue,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _buildQuickStatCard(
                  icon: Icons.grain,
                  label: tr('Rain'),
                  value: '${(_precipitation ?? 0).toStringAsFixed(1)}mm',
                  color: Colors.indigo,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _buildQuickStatCard(
                  icon: Icons.air,
                  label: tr('Wind'),
                  value: '${(_windSpeed ?? 0).round()} km/h',
                  color: Colors.teal,
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 12),

        // Gardening recommendations (main focus)
        _buildGardeningRecommendations(),

        const SizedBox(height: 12),

        // Weather alerts (if any)
        if (_hasWeatherAlerts()) ...[
          _buildWeatherAlerts(),
          const SizedBox(height: 12),
        ],

        // 7-day forecast in horizontal cards
        if (_dailyWeather.length > 1) _build7DayForecast(),
      ],
    );
  }

  Widget _buildQuickStatCard({
    required IconData icon,
    required String label,
    required String value,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          Icon(icon, size: 24, color: color),
          const SizedBox(height: 6),
          Text(
            value,
            style: TextStyle(
              color: Colors.grey[900],
              fontSize: 14,
              fontWeight: FontWeight.bold,
            ),
          ),
          Text(
            label,
            style: TextStyle(
              color: Colors.grey[600],
              fontSize: 10,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGardeningRecommendations() {
    final temp = _currentTempC ?? 20;
    final precip = _precipitation ?? 0;
    final humidity = _humidity ?? 50;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [const Color(0xFF4CAF50), const Color(0xFF66BB6A)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.green.withValues(alpha: 0.3),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.25),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.eco, color: Colors.white, size: 24),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    tr('Garden Care Today'),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                if (_lastUpdate != null)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      _getTimeAgo(_lastUpdate!),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
              ],
            ),
          ),

          // Recommendations
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: Column(
              children: [
                // Watering recommendation
                _buildRecommendationItem(
                  icon: Icons.opacity,
                  title: _getWateringTitle(temp, precip, humidity),
                  description: _getWateringAdvice(temp, precip, humidity),
                  iconColor: Colors.lightBlue,
                ),
                const SizedBox(height: 10),

                // Planting/Activity recommendation
                _buildRecommendationItem(
                  icon: Icons.park,
                  title: _getActivityTitle(temp, precip),
                  description: _getActivityAdvice(temp, precip),
                  iconColor: Colors.amber,
                ),
                const SizedBox(height: 10),

                // Plant health tip
                _buildRecommendationItem(
                  icon: Icons.health_and_safety,
                  title: _getHealthTitle(temp, humidity, precip),
                  description: _getHealthAdvice(temp, humidity, precip),
                  iconColor: Colors.pink,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRecommendationItem({
    required IconData icon,
    required String title,
    required String description,
    required Color iconColor,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.95),
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: iconColor.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, color: iconColor, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    color: Colors.grey[900],
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  description,
                  style: TextStyle(
                    color: Colors.grey[700],
                    fontSize: 12,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // Watering recommendations
  String _getWateringTitle(double temp, double precip, double humidity) {
    if (precip > 10) return tr('💧 Skip Watering');
    if (precip > 2) return tr('💧 Light Watering');
    if (temp > 35) return tr('💧 Extra Watering Needed');
    if (humidity > 80) return tr('💧 Reduce Watering');
    return tr('💧 Regular Watering');
  }

  String _getWateringAdvice(double temp, double precip, double humidity) {
    if (precip > 10) {
      return tr(
        'Heavy rain expected. Your plants will get enough water naturally.',
      );
    }
    if (precip > 2) {
      return tr('Light rain coming. Water only if soil feels dry to touch.');
    }
    if (temp > 35) {
      return tr(
        'Very hot today! Water deeply in early morning or evening. Check potted plants twice.',
      );
    }
    if (humidity > 80) {
      return tr(
        'High humidity means slower evaporation. Water less to avoid root rot.',
      );
    }
    if (temp > 25) {
      return tr(
        'Warm weather. Water in morning or evening. Check soil moisture first.',
      );
    }
    return tr(
      'Maintain regular watering schedule. Water when top inch of soil is dry.',
    );
  }

  // Activity recommendations
  String _getActivityTitle(double temp, double precip) {
    if (precip > 10) return tr('🌧️ Indoor Garden Tasks');
    if (temp > 35) return tr('☀️ Protect from Heat');
    if (temp < 5) return tr('🥶 Frost Protection');
    if (temp >= 15 && temp <= 25 && precip < 2) {
      return tr('🌱 Perfect Planting Weather');
    }
    return tr('🌿 Garden Maintenance');
  }

  String _getActivityAdvice(double temp, double precip) {
    if (precip > 10) {
      return tr(
        'Plan indoor activities: seed starting, pruning tools, organizing supplies.',
      );
    }
    if (temp > 35) {
      return tr(
        'Move sensitive potted plants to shade. Apply mulch to retain moisture.',
      );
    }
    if (temp < 5) {
      return tr(
        'Cover tender plants with cloth or plastic. Bring potted plants indoors.',
      );
    }
    if (temp >= 15 && temp <= 25 && precip < 2) {
      return tr(
        'Ideal conditions for transplanting seedlings and sowing seeds outdoors!',
      );
    }
    if (temp > 25) {
      return tr(
        'Good day for pruning, weeding, and checking plant health. Work in shade when possible.',
      );
    }
    return tr(
      'Regular maintenance: check for pests, deadhead flowers, remove yellow leaves.',
    );
  }

  // Plant health tips
  String _getHealthTitle(double temp, double humidity, double precip) {
    if (humidity > 80 && temp > 20) return tr('🍄 Fungal Risk Alert');
    if (temp > 35) return tr('☀️ Heat Stress Watch');
    if (temp < 5) return tr('❄️ Cold Damage Risk');
    if (precip > 15) return tr('💦 Overwatering Risk');
    return tr('✅ Good Growing Conditions');
  }

  String _getHealthAdvice(double temp, double humidity, double precip) {
    if (humidity > 80 && temp > 20) {
      return tr(
        'High humidity + warm temps = fungal growth. Ensure good air circulation. Avoid wetting leaves.',
      );
    }
    if (temp > 35) {
      return tr(
        'Watch for wilting, leaf scorch. Provide shade cloth if needed. Mist leafy plants.',
      );
    }
    if (temp < 5) {
      return tr(
        'Cold can damage tropical plants. Monitor for browning leaves and stems.',
      );
    }
    if (precip > 15) {
      return tr(
        'Heavy rain can waterlog soil. Check drainage. Remove standing water around pots.',
      );
    }
    if (temp >= 15 && temp <= 28 && humidity >= 40 && humidity <= 70) {
      return tr(
        'Ideal conditions for healthy growth! Plants will thrive in this weather.',
      );
    }
    return tr(
      'Monitor plants daily. Check soil moisture, look for pests, and remove dead material.',
    );
  }

  bool _hasWeatherAlerts() {
    if (_currentTempC == null) return false;
    return _currentTempC! < 5 ||
        _currentTempC! > 35 ||
        (_precipitation ?? 0) > 10 ||
        (_windSpeed ?? 0) > 25;
  }

  Widget _buildWeatherAlerts() {
    final alerts = <Widget>[];
    final temp = _currentTempC ?? 20;
    final precip = _precipitation ?? 0;
    final wind = _windSpeed ?? 0;

    // Frost warning
    if (temp < 5) {
      alerts.add(
        _buildAlertCard(
          icon: Icons.ac_unit,
          title: tr('Frost Warning'),
          message: tr('Cover sensitive plants tonight'),
          action: tr('Protect Now'),
          color: Colors.blue,
        ),
      );
    }

    // Heat alert
    if (temp > 35) {
      alerts.add(
        _buildAlertCard(
          icon: Icons.wb_sunny,
          title: tr('Heat Alert'),
          message: tr('Water early morning or evening'),
          action: tr('Set Reminder'),
          color: Colors.orange,
        ),
      );
    }

    // Heavy rain
    if (precip > 10) {
      alerts.add(
        _buildAlertCard(
          icon: Icons.umbrella,
          title: tr('Heavy Rain Expected'),
          message: tr('Skip watering today'),
          action: tr('Got it'),
          color: Colors.indigo,
        ),
      );
    }

    // Strong wind
    if (wind > 25) {
      alerts.add(
        _buildAlertCard(
          icon: Icons.air,
          title: tr('Strong Winds'),
          message: tr('Secure potted plants and stakes'),
          action: tr('Check Garden'),
          color: Colors.teal,
        ),
      );
    }

    if (alerts.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.warning_amber_rounded,
                color: Colors.orange[700],
                size: 20,
              ),
              const SizedBox(width: 6),
              Text(
                tr('Weather Alerts'),
                style: TextStyle(
                  color: Colors.grey[800],
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ...alerts,
        ],
      ),
    );
  }

  Widget _buildAlertCard({
    required IconData icon,
    required String title,
    required String message,
    required String action,
    required Color color,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.3), width: 1.5),
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: 0.15),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: color, size: 24),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    color: Colors.grey[900],
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  message,
                  style: TextStyle(color: Colors.grey[700], fontSize: 12),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Icon(Icons.arrow_forward_ios, color: color, size: 16),
        ],
      ),
    );
  }

  Widget _build7DayForecast() {
    final forecastDays = _dailyWeather.length > 7 ? 7 : _dailyWeather.length;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.calendar_today, color: Colors.grey[800], size: 18),
              const SizedBox(width: 8),
              Text(
                tr('Weekly Forecast'),
                style: TextStyle(
                  color: Colors.grey[800],
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 130,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: forecastDays,
              itemBuilder: (context, index) {
                final day = _dailyWeather[index];
                final dayName = index == 0
                    ? tr('Today')
                    : index == 1
                    ? tr('Tomorrow')
                    : DateFormat('EEE').format(day.date); // Shorter day name
                final date = DateFormat('MMM d').format(day.date);
                final isToday = index == 0;

                return Container(
                  width: 90,
                  margin: const EdgeInsets.only(right: 10),
                  decoration: BoxDecoration(
                    gradient: isToday
                        ? LinearGradient(
                            colors: [
                              _getAccentColor(day.maxTempC),
                              _getAccentColor(
                                day.maxTempC,
                              ).withValues(alpha: 0.8),
                            ],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          )
                        : null,
                    color: isToday ? null : Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: isToday
                          ? _getAccentColor(day.maxTempC)
                          : Colors.grey.shade300,
                      width: isToday ? 2 : 1,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: isToday
                            ? _getAccentColor(
                                day.maxTempC,
                              ).withValues(alpha: 0.3)
                            : Colors.black.withValues(alpha: 0.06),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: 8,
                      horizontal: 6,
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          dayName,
                          style: TextStyle(
                            color: isToday ? Colors.white : Colors.grey[900],
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                          ),
                          textAlign: TextAlign.center,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        if (!isToday) ...[
                          const SizedBox(height: 2),
                          Text(
                            date,
                            style: TextStyle(
                              color: Colors.grey[600],
                              fontSize: 9,
                            ),
                          ),
                        ],
                        const SizedBox(height: 4),
                        Icon(
                          _getWeatherIcon(day.maxTempC, day.precipitationSumMm),
                          color: isToday
                              ? Colors.white
                              : _getAccentColor(day.maxTempC),
                          size: 28,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${day.maxTempC.round()}°',
                          style: TextStyle(
                            color: isToday ? Colors.white : Colors.grey[900],
                            fontSize: 17,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        if (day.precipitationSumMm > 0.5) ...[
                          const SizedBox(height: 2),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.water_drop,
                                size: 9,
                                color: isToday ? Colors.white70 : Colors.blue,
                              ),
                              const SizedBox(width: 2),
                              Text(
                                '${day.precipitationSumMm.toStringAsFixed(0)}mm',
                                style: TextStyle(
                                  color: isToday
                                      ? Colors.white70
                                      : Colors.grey[600],
                                  fontSize: 9,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  String _getTimeAgo(DateTime time) {
    final diff = DateTime.now().difference(time);
    if (diff.inMinutes < 1) return tr('Just now');
    if (diff.inMinutes < 60) {
      return tr(
        '{minutes}m ago',
      ).replaceAll('{minutes}', diff.inMinutes.toString());
    }
    if (diff.inHours < 24) {
      return tr('{hours}h ago').replaceAll('{hours}', diff.inHours.toString());
    }
    return tr('{days}d ago').replaceAll('{days}', diff.inDays.toString());
  }

  Color _getAccentColor(double temp) {
    if (temp < 10) {
      return Colors.blue.shade600;
    } else if (temp < 20) {
      return Colors.teal.shade600;
    } else if (temp < 28) {
      return Colors.green.shade600;
    } else if (temp < 35) {
      return Colors.orange.shade600;
    } else {
      return Colors.red.shade600;
    }
  }

  IconData _getWeatherIcon(double temp, double rain) {
    if (rain > 5) return Icons.thunderstorm_rounded;
    if (rain > 0.5) return Icons.grain_rounded;
    if (temp > 30) return Icons.wb_sunny_rounded;
    if (temp < 10) return Icons.ac_unit_rounded;
    return Icons.wb_cloudy_rounded;
  }
}
