/// Best Time Slots Card with Three-Tier Translation System
///
/// Translation Priority:
/// 1. Google Cloud Translation API (Primary) - Dynamic translation with caching
/// 2. Azure Translator API (Secondary) - Fallback if Google fails
/// 3. Offline Fallback Translations (Tertiary) - Static translations for offline support
///
/// This widget uses TranslationMixin which automatically leverages UnifiedTranslationService
/// for the three-tier translation chain. Translations are handled by WeatherRecommendations service.
library;

import 'package:flutter/material.dart';
import '../services/weather_recommendations.dart';
import '/services/translation/translation_mixin.dart';

/// Best Time Slots Card - Shows optimal timing for farming activities
class BestTimeSlotsCard extends StatefulWidget {
  const BestTimeSlotsCard({super.key});

  @override
  State<BestTimeSlotsCard> createState() => _BestTimeSlotsCardState();
}

class _BestTimeSlotsCardState extends State<BestTimeSlotsCard>
    with TranslationMixin {
  @override
  Widget build(BuildContext context) {
    final timeSlots = WeatherRecommendations.getBestTimeSlots();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.schedule, color: Colors.indigo, size: 24),
                const SizedBox(width: 12),
                Text(
                  tr('Best Time Slots'),
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const SizedBox(height: 16),
            ...timeSlots.map(
              (slot) => _buildTimeSlot(
                slot['activity'] as String,
                slot['time'] as String,
                slot['reason'] as String,
                slot['color'] as Color,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTimeSlot(
    String activity,
    String time,
    String reason,
    Color color,
  ) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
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
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      activity,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      time,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: color,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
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
