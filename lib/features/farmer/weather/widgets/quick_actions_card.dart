/// Quick Actions Card with Three-Tier Translation System
///
/// Translation Priority:
/// 1. Google Cloud Translation API (Primary) - Dynamic translation with caching
/// 2. Azure Translator API (Secondary) - Fallback if Google fails
/// 3. Offline Fallback Translations (Tertiary) - Static translations for offline support
///
/// This widget uses TranslationMixin which automatically leverages UnifiedTranslationService
/// for the three-tier translation chain. Action recommendations use WeatherRecommendations service.
library;

import 'package:flutter/material.dart';
import '/services/weather/models.dart';
import '../services/weather_recommendations.dart';
import '/services/translation/translation_mixin.dart';

/// Quick Actions Card - Shows actionable recommendations based on current weather
class QuickActionsCard extends StatefulWidget {
  final HourlyWeather? currentWeather;

  const QuickActionsCard({super.key, required this.currentWeather});

  @override
  State<QuickActionsCard> createState() => _QuickActionsCardState();
}

class _QuickActionsCardState extends State<QuickActionsCard>
    with TranslationMixin {
  @override
  void initState() {
    super.initState();
    preloadTranslations([
      'Quick Actions',
      'Monitor weather for farming opportunities',
    ]);
  }

  @override
  Widget build(BuildContext context) {
    if (widget.currentWeather == null) {
      return const SizedBox.shrink();
    }

    final temp = widget.currentWeather!.temperatureC;
    final rain = widget.currentWeather!.precipitationMm;
    final humidity = widget.currentWeather!.humidityPct;
    final wind = widget.currentWeather!.windKmh;

    final actions = WeatherRecommendations.getQuickActions(
      temp: temp,
      rain: rain,
      humidity: humidity,
      wind: wind,
    );

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.lightbulb, color: Colors.amber, size: 24),
                const SizedBox(width: 12),
                Text(
                  tr('Quick Actions'),
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const SizedBox(height: 16),
            if (actions.isEmpty)
              Center(
                child: Text(
                  tr('Monitor weather for farming opportunities'),
                  style: TextStyle(color: Colors.grey),
                ),
              )
            else
              ...actions.map(
                (action) => _buildActionItem(
                  action['action'] as String,
                  action['reason'] as String,
                  action['color'] as Color,
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildActionItem(String action, String reason, Color color) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 4,
            height: 40,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  action,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  reason,
                  style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
