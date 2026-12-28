/// Smart Alerts Card with Three-Tier Translation System
///
/// Translation Priority:
/// 1. Google Cloud Translation API (Primary) - Dynamic translation with caching
/// 2. Azure Translator API (Secondary) - Fallback if Google fails
/// 3. Offline Fallback Translations (Tertiary) - Static translations for offline support
///
/// This widget uses TranslationMixin which automatically leverages UnifiedTranslationService
/// for the three-tier translation chain. Alert content uses WeatherRecommendations service.
library;

import 'package:flutter/material.dart';
import '/services/weather/models.dart';
import '../services/weather_recommendations.dart';
import '/services/translation/translation_mixin.dart';

/// Smart Alerts Card - Shows weather-based farming alerts
/// Includes: Frost, Heat, Rain, Wind, Disease Risk, Ideal Farming Day
class SmartAlertsCard extends StatefulWidget {
  final HourlyWeather? currentWeather;

  const SmartAlertsCard({super.key, required this.currentWeather});

  @override
  State<SmartAlertsCard> createState() => _SmartAlertsCardState();
}

class _SmartAlertsCardState extends State<SmartAlertsCard>
    with TranslationMixin {
  @override
  void initState() {
    super.initState();
    preloadTranslations([
      'Smart Alerts',
      'No weather alerts. Normal farming conditions.',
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

    final alerts = WeatherRecommendations.getAllAlerts(
      temp: temp,
      rain: rain,
      wind: wind,
      humidity: humidity,
    );

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.warning_amber_rounded,
                  color: Colors.orange.shade700,
                ),
                const SizedBox(width: 8),
                Text(
                  tr('Smart Alerts'),
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const SizedBox(height: 16),
            if (alerts.isEmpty)
              Card(
                color: Colors.green.shade50,
                child: Padding(
                  padding: EdgeInsets.all(16),
                  child: Row(
                    children: [
                      Icon(Icons.check_circle, color: Colors.green),
                      SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          tr('No weather alerts. Normal farming conditions.'),
                          style: TextStyle(fontWeight: FontWeight.w500),
                        ),
                      ),
                    ],
                  ),
                ),
              )
            else
              ...alerts.map(
                (alert) => _buildAlertCard(
                  alert['title'] as String,
                  alert['message'] as String,
                  alert['icon'] as IconData,
                  alert['color'] as Color,
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildAlertCard(
    String title,
    String message,
    IconData icon,
    Color color,
  ) {
    return Card(
      color: color.withValues(alpha: 0.1),
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: color, size: 28),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                      color: color,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(message, style: const TextStyle(fontSize: 14)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
