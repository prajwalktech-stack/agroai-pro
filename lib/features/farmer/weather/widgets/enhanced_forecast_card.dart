/// Enhanced 7-Day Forecast Card with Three-Tier Translation System
///
/// Translation Priority:
/// 1. Google Cloud Translation API (Primary) - Dynamic translation with caching
/// 2. Azure Translator API (Secondary) - Fallback if Google fails
/// 3. Offline Fallback Translations (Tertiary) - Static translations for offline support
///
/// This widget uses TranslationMixin which automatically leverages UnifiedTranslationService
/// for the three-tier translation chain. Weather descriptions use WeatherRecommendations service.
library;

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '/services/weather/models.dart';
import '../services/weather_recommendations.dart';
import '/services/translation/translation_mixin.dart';

/// Enhanced 7-Day Forecast Card - Shows daily forecasts with farming recommendations
class EnhancedForecastCard extends StatefulWidget {
  final List<DailyWeather> dailyWeather;

  const EnhancedForecastCard({super.key, required this.dailyWeather});

  @override
  State<EnhancedForecastCard> createState() => _EnhancedForecastCardState();
}

class _EnhancedForecastCardState extends State<EnhancedForecastCard>
    with TranslationMixin {
  @override
  void initState() {
    super.initState();
    preloadTranslations([
      'Week Overview',
      'Total Rain',
      'Avg Temp',
      'Rainy Days',
      '7-Day Forecast',
      'Rain',
      'Sunrise',
      'Sunset',
    ]);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Week Summary Card
        Card(
          color: Colors.blue.shade50,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  tr('Week Overview'),
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),
                Builder(
                  builder: (context) {
                    // Determine if it's night time for the icon
                    final now = DateTime.now();
                    final isNightTime = now.hour >= 18 || now.hour < 6;

                    return Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        _buildWeekStat(
                          Icons.water_drop,
                          tr('Total Rain'),
                          '${WeatherRecommendations.getTotalWeeklyRain(widget.dailyWeather).toStringAsFixed(1)}mm',
                          Colors.blue,
                        ),
                        _buildWeekStat(
                          isNightTime ? Icons.nights_stay : Icons.wb_sunny,
                          tr('Avg Temp'),
                          '${WeatherRecommendations.getAvgWeeklyTemp(widget.dailyWeather)}°C',
                          isNightTime ? Colors.indigo : Colors.orange,
                        ),
                        _buildWeekStat(
                          Icons.grain,
                          tr('Rainy Days'),
                          '${WeatherRecommendations.getRainyDaysCount(widget.dailyWeather)}',
                          Colors.indigo,
                        ),
                      ],
                    );
                  },
                ),
              ],
            ),
          ),
        ),

        const SizedBox(height: 16),

        // Daily Forecast Cards
        Text(
          tr('7-Day Forecast'),
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 16),

        ...widget.dailyWeather.take(7).map((day) => _buildDayCard(day)),
      ],
    );
  }

  Widget _buildWeekStat(
    IconData icon,
    String label,
    String value,
    Color color,
  ) {
    return Column(
      children: [
        Icon(icon, color: color, size: 28),
        const SizedBox(height: 8),
        Text(
          label,
          style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
      ],
    );
  }

  Widget _buildDayCard(DailyWeather day) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ExpansionTile(
        leading: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: Colors.blue.shade50,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(
            WeatherRecommendations.getDailyWeatherIcon(day),
            color: Colors.blue.shade700,
          ),
        ),
        title: Text(
          DateFormat('EEEE, MMM dd').format(day.date),
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Text(WeatherRecommendations.getDailyWeatherDescription(day)),
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              '${day.maxTempC.round()}°',
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            Text(
              '${(day.maxTempC - 7).round()}°',
              style: TextStyle(fontSize: 14, color: Colors.grey.shade600),
            ),
          ],
        ),
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _buildDayDetailItem(
                      Icons.water_drop,
                      tr('Rain'),
                      '${day.precipitationSumMm.toStringAsFixed(1)}mm',
                    ),
                    _buildDayDetailItem(
                      Icons.wb_sunny,
                      tr('Sunrise'),
                      day.sunrise != null
                          ? DateFormat('hh:mm a').format(day.sunrise!)
                          : '--',
                    ),
                    _buildDayDetailItem(
                      Icons.nights_stay,
                      tr('Sunset'),
                      day.sunset != null
                          ? DateFormat('hh:mm a').format(day.sunset!)
                          : '--',
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: WeatherRecommendations.getDayRecommendationColor(
                      day,
                    ),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        WeatherRecommendations.getDayRecommendationIcon(day),
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          WeatherRecommendations.getDayRecommendation(day),
                          style: const TextStyle(fontSize: 13),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDayDetailItem(IconData icon, String label, String value) {
    return Column(
      children: [
        Icon(icon, size: 20, color: Colors.grey.shade600),
        const SizedBox(height: 4),
        Text(
          label,
          style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
        ),
        Text(
          value,
          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
        ),
      ],
    );
  }
}
