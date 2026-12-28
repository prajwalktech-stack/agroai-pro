/// Farming Conditions Card with Three-Tier Translation System
///
/// Translation Priority:
/// 1. Google Cloud Translation API (Primary) - Dynamic translation with caching
/// 2. Azure Translator API (Secondary) - Fallback if Google fails
/// 3. Offline Fallback Translations (Tertiary) - Static translations for offline support
///
/// This widget uses TranslationMixin which automatically leverages UnifiedTranslationService
/// for the three-tier translation chain. Condition assessments use WeatherRecommendations service.
library;

import 'package:flutter/material.dart';
import '/services/weather/models.dart';
import '../services/weather_recommendations.dart';
import '/services/translation/translation_mixin.dart';

/// Farming Conditions Card - Shows current conditions for field work, spraying, and irrigation
class FarmingConditionsCard extends StatefulWidget {
  final HourlyWeather? currentWeather;

  const FarmingConditionsCard({super.key, required this.currentWeather});

  @override
  State<FarmingConditionsCard> createState() => _FarmingConditionsCardState();
}

class _FarmingConditionsCardState extends State<FarmingConditionsCard>
    with TranslationMixin {
  @override
  void initState() {
    super.initState();
    preloadTranslations([
      'Farming Conditions Today',
      'Field Work',
      'Spraying',
      'Irrigation',
    ]);
  }

  @override
  Widget build(BuildContext context) {
    if (widget.currentWeather == null) {
      return const SizedBox.shrink();
    }

    final temp = widget.currentWeather!.temperatureC;
    final rain = widget.currentWeather!.precipitationMm;
    final wind = widget.currentWeather!.windKmh;
    final humidity = widget.currentWeather!.humidityPct;

    final fieldWorkCondition = WeatherRecommendations.getFieldWorkCondition(
      temp,
      rain,
      wind,
    );
    final sprayingCondition = WeatherRecommendations.getSprayingCondition(
      temp,
      rain,
      wind,
    );
    final irrigationCondition = WeatherRecommendations.getIrrigationCondition(
      temp,
      rain,
      humidity,
    );

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              tr('Farming Conditions Today'),
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            _buildConditionRow(
              tr('Field Work'),
              fieldWorkCondition,
              WeatherRecommendations.getFieldWorkIcon(fieldWorkCondition),
              WeatherRecommendations.getFieldWorkColor(fieldWorkCondition),
            ),
            const Divider(height: 20),
            _buildConditionRow(
              tr('Spraying'),
              sprayingCondition,
              WeatherRecommendations.getSprayingIcon(sprayingCondition),
              WeatherRecommendations.getSprayingColor(sprayingCondition),
            ),
            const Divider(height: 20),
            _buildConditionRow(
              tr('Irrigation'),
              irrigationCondition,
              Icons.water,
              WeatherRecommendations.getIrrigationColor(irrigationCondition),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildConditionRow(
    String label,
    String status,
    IconData icon,
    Color color,
  ) {
    return Row(
      children: [
        Icon(icon, color: color, size: 28),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(fontSize: 14, color: Colors.grey),
              ),
              Text(
                status,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: color,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
