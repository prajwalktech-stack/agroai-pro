/// Soil Moisture Card with Three-Tier Translation System
///
/// Translation Priority:
/// 1. Google Cloud Translation API (Primary) - Dynamic translation with caching
/// 2. Azure Translator API (Secondary) - Fallback if Google fails
/// 3. Offline Fallback Translations (Tertiary) - Static translations for offline support
///
/// This widget uses TranslationMixin which automatically leverages UnifiedTranslationService
/// for the three-tier translation chain. Moisture estimates use WeatherRecommendations service.
library;

import 'package:flutter/material.dart';
import '/services/weather/models.dart';
import '../services/weather_recommendations.dart';
import '/services/translation/translation_mixin.dart';

/// Soil Moisture Card - Shows estimated soil moisture based on rainfall and humidity
class SoilMoistureCard extends StatefulWidget {
  final HourlyWeather? currentWeather;

  const SoilMoistureCard({super.key, required this.currentWeather});

  @override
  State<SoilMoistureCard> createState() => _SoilMoistureCardState();
}

class _SoilMoistureCardState extends State<SoilMoistureCard>
    with TranslationMixin {
  @override
  void initState() {
    super.initState();
    preloadTranslations([
      'Soil Moisture Estimation',
      'Recent Rainfall',
      'Humidity',
      'Waterlogging risk. Avoid irrigation and field work.',
      'Sufficient moisture. No irrigation needed.',
      'Optimal soil conditions. Perfect for planting.',
      'Monitor crops. Plan irrigation soon.',
      'Immediate irrigation required. Crops under stress.',
      'Unable to estimate.',
    ]);
  }

  @override
  Widget build(BuildContext context) {
    if (widget.currentWeather == null) {
      return const SizedBox.shrink();
    }

    final rain = widget.currentWeather!.precipitationMm;
    final humidity = widget.currentWeather!.humidityPct.round();

    final soilMoisture = WeatherRecommendations.estimateSoilMoisture(
      rain,
      humidity,
    );

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.opacity, color: Colors.brown, size: 24),
                const SizedBox(width: 12),
                Text(
                  tr('Soil Moisture Estimation'),
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: _getMoistureColor(soilMoisture).withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: _getMoistureColor(soilMoisture).withValues(alpha: 0.3),
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    _getMoistureIcon(soilMoisture),
                    color: _getMoistureColor(soilMoisture),
                    size: 32,
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          soilMoisture,
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: _getMoistureColor(soilMoisture),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          _getMoistureAdvice(soilMoisture),
                          style: const TextStyle(fontSize: 13),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            _buildDetailRow(
              tr('Recent Rainfall'),
              '${rain.toStringAsFixed(1)} mm',
            ),
            const SizedBox(height: 8),
            _buildDetailRow(tr('Humidity'), '$humidity%'),
          ],
        ),
      ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: const TextStyle(color: Colors.grey, fontSize: 14)),
        Text(
          value,
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
        ),
      ],
    );
  }

  Color _getMoistureColor(String moisture) {
    switch (moisture) {
      case 'Saturated':
        return Colors.blue.shade700;
      case 'Wet':
        return Colors.blue;
      case 'Moist':
        return Colors.green;
      case 'Moderate':
        return Colors.orange;
      case 'Dry':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  IconData _getMoistureIcon(String moisture) {
    switch (moisture) {
      case 'Saturated':
        return Icons.water;
      case 'Wet':
        return Icons.water_drop;
      case 'Moist':
        return Icons.opacity;
      case 'Moderate':
        return Icons.grain;
      case 'Dry':
        return Icons.warning;
      default:
        return Icons.help_outline;
    }
  }

  String _getMoistureAdvice(String moisture) {
    switch (moisture) {
      case 'Saturated':
        return tr('Waterlogging risk. Avoid irrigation and field work.');
      case 'Wet':
        return tr('Sufficient moisture. No irrigation needed.');
      case 'Moist':
        return tr('Optimal soil conditions. Perfect for planting.');
      case 'Moderate':
        return tr('Monitor crops. Plan irrigation soon.');
      case 'Dry':
        return tr('Immediate irrigation required. Crops under stress.');
      default:
        return tr('Unable to estimate.');
    }
  }
}
