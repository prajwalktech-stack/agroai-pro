/// Farm Guidance Card with Three-Tier Translation System
///
/// Translation Priority:
/// 1. Google Cloud Translation API (Primary) - Dynamic translation with caching
/// 2. Azure Translator API (Secondary) - Fallback if Google fails
/// 3. Offline Fallback Translations (Tertiary) - Static translations for offline support
///
/// This widget uses TranslationMixin which automatically leverages UnifiedTranslationService
/// for the three-tier translation chain. Farming recommendations use WeatherRecommendations service.
library;

import 'package:flutter/material.dart';
import '/services/weather/models.dart';
import '../services/weather_recommendations.dart';
import '/services/translation/translation_mixin.dart';

/// Farm Guidance Card - Shows detailed recommendations for irrigation, spraying, harvesting, and disease risk
class FarmGuidanceCard extends StatefulWidget {
  final HourlyWeather? currentWeather;

  const FarmGuidanceCard({super.key, required this.currentWeather});

  @override
  State<FarmGuidanceCard> createState() => _FarmGuidanceCardState();
}

class _FarmGuidanceCardState extends State<FarmGuidanceCard>
    with TranslationMixin {
  @override
  void initState() {
    super.initState();
    preloadTranslations([
      'Irrigation',
      'Spraying',
      'Harvesting',
      'Disease Risk',
    ]);
  }

  @override
  Widget build(BuildContext context) {
    if (widget.currentWeather == null) {
      return const SizedBox.shrink();
    }

    final temp = widget.currentWeather!.temperatureC;
    final humidity = widget.currentWeather!.humidityPct;
    final rain = widget.currentWeather!.precipitationMm;

    return Column(
      children: [
        // Irrigation Recommendation
        _buildGuidanceCard(
          tr('Irrigation'),
          Icons.water_drop,
          Colors.blue,
          WeatherRecommendations.getIrrigationAdvice(temp, humidity, rain),
          WeatherRecommendations.getIrrigationStatus(rain),
        ),
        const SizedBox(height: 12),

        // Spraying Recommendation
        _buildGuidanceCard(
          tr('Spraying'),
          Icons.pest_control,
          Colors.green,
          WeatherRecommendations.getSprayingAdvice(temp, humidity, rain),
          WeatherRecommendations.getSprayingStatus(temp, rain),
        ),
        const SizedBox(height: 12),

        // Harvesting Recommendation
        _buildGuidanceCard(
          tr('Harvesting'),
          Icons.agriculture,
          Colors.orange,
          WeatherRecommendations.getHarvestingAdvice(temp, humidity, rain),
          WeatherRecommendations.getHarvestingStatus(rain),
        ),
        const SizedBox(height: 12),

        // Disease Risk
        _buildGuidanceCard(
          tr('Disease Risk'),
          Icons.bug_report,
          Colors.red,
          WeatherRecommendations.getDiseaseRiskAdvice(temp, humidity),
          WeatherRecommendations.getDiseaseRiskStatus(humidity),
        ),
      ],
    );
  }

  Widget _buildGuidanceCard(
    String title,
    IconData icon,
    Color color,
    String advice,
    String status,
  ) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: color, size: 24),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: color.withValues(alpha: 0.3)),
                  ),
                  child: Text(
                    status,
                    style: TextStyle(
                      color: color,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(advice, style: const TextStyle(fontSize: 14, height: 1.5)),
          ],
        ),
      ),
    );
  }
}
