/// Weather Details Grid with Three-Tier Translation System
///
/// Translation Priority:
/// 1. Google Cloud Translation API (Primary) - Dynamic translation with caching
/// 2. Azure Translator API (Secondary) - Fallback if Google fails
/// 3. Offline Fallback Translations (Tertiary) - Static translations for offline support
///
/// This widget uses TranslationMixin which automatically leverages UnifiedTranslationService
/// for the three-tier translation chain. Soil moisture uses WeatherRecommendations service.
library;

import 'package:flutter/material.dart';
import '/services/weather/models.dart';
import '../services/weather_recommendations.dart';
import '/services/translation/translation_mixin.dart';

/// Weather Details Grid - Shows current weather stats including soil moisture
class WeatherDetailsGrid extends StatefulWidget {
  final HourlyWeather? currentWeather;

  const WeatherDetailsGrid({super.key, required this.currentWeather});

  @override
  State<WeatherDetailsGrid> createState() => _WeatherDetailsGridState();
}

class _WeatherDetailsGridState extends State<WeatherDetailsGrid>
    with TranslationMixin {
  @override
  void initState() {
    super.initState();
    preloadTranslations([
      'Humidity',
      'Wind Speed',
      'Precipitation',
      'Soil Moisture',
    ]);
  }

  @override
  Widget build(BuildContext context) {
    if (widget.currentWeather == null) {
      return const SizedBox.shrink();
    }

    final humidity = widget.currentWeather!.humidityPct.round();
    final wind = widget.currentWeather!.windKmh.round();
    final rain = widget.currentWeather!.precipitationMm;
    final soilMoisture = WeatherRecommendations.estimateSoilMoisture(
      rain,
      humidity,
    );

    return GridView.count(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisCount: 2,
      mainAxisSpacing: 12,
      crossAxisSpacing: 12,
      childAspectRatio: 1.5,
      children: [
        _buildDetailCard(
          Icons.water_drop,
          tr('Humidity'),
          '$humidity%',
          Colors.blue,
        ),
        _buildDetailCard(
          Icons.air,
          tr('Wind Speed'),
          '$wind km/h',
          Colors.cyan,
        ),
        _buildDetailCard(
          Icons.grain,
          tr('Precipitation'),
          '${rain.toStringAsFixed(1)} mm',
          Colors.indigo,
        ),
        _buildDetailCard(
          Icons.opacity,
          tr('Soil Moisture'),
          soilMoisture,
          Colors.brown,
        ),
      ],
    );
  }

  Widget _buildDetailCard(
    IconData icon,
    String label,
    String value,
    Color color,
  ) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: color, size: 28),
            const SizedBox(height: 8),
            Text(
              label,
              style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 4),
            Text(
              value,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
