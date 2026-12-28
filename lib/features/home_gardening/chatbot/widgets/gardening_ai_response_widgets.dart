import 'package:flutter/material.dart';

/// Visual Widgets for Home Gardening AI Responses
/// Displays structured data in beautiful cards
class GardeningAIResponseWidgets {
  // Gardening color palette
  static const Color primaryGreen = Color(0xFF2E7D32);
  static const Color lightGreen = Color(0xFF66BB6A);
  static const Color leafGreen = Color(0xFF4CAF50);
  static const Color earthBrown = Color(0xFF795548);
  static const Color skyBlue = Color(0xFF03A9F4);
  static const Color sunYellow = Color(0xFFFFEB3B);

  /// Build response widgets based on parsed data
  static List<Widget> buildResponseWidgets(
    String responseText,
    BuildContext context, {
    Map<String, dynamic>? plantData,
    Map<String, dynamic>? pestData,
    List<String>? tipsData,
    Map<String, dynamic>? wateringData,
  }) {
    final List<Widget> widgets = [];

    // Plant Information Card
    if (plantData != null) {
      widgets.add(_buildPlantInfoCard(plantData, context));
      widgets.add(const SizedBox(height: 12));
    }

    // Pest/Disease Card
    if (pestData != null) {
      widgets.add(_buildPestDiseaseCard(pestData, context));
      widgets.add(const SizedBox(height: 12));
    }

    // Care Tips Card
    if (tipsData != null && tipsData.isNotEmpty) {
      widgets.add(_buildCareTipsCard(tipsData, context));
      widgets.add(const SizedBox(height: 12));
    }

    // Watering Schedule Card
    if (wateringData != null) {
      widgets.add(_buildWateringScheduleCard(wateringData, context));
      widgets.add(const SizedBox(height: 12));
    }

    // If no structured data, show plain text
    if (widgets.isEmpty) {
      widgets.add(_buildPlainTextResponse(responseText, context));
    }

    return widgets;
  }

  /// Plant Information Card
  static Widget _buildPlantInfoCard(
    Map<String, dynamic> data,
    BuildContext context,
  ) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              primaryGreen.withValues(alpha: 0.1),
              lightGreen.withValues(alpha: 0.05),
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(16),
        ),
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [primaryGreen, lightGreen],
                    ),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(
                    Icons.local_florist,
                    color: Colors.white,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        data['name'] ?? 'Plant Information',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: primaryGreen,
                        ),
                      ),
                      Text(
                        data['type'] ?? 'Home Garden Plant',
                        style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Plant details
            _buildInfoRow(
              Icons.wb_sunny,
              'Sunlight',
              data['sunlight'] ?? 'Varies',
              sunYellow,
            ),
            const SizedBox(height: 8),
            _buildInfoRow(
              Icons.water_drop,
              'Water',
              data['water'] ?? 'Regular',
              skyBlue,
            ),
            const SizedBox(height: 8),
            _buildInfoRow(
              Icons.grass,
              'Soil',
              data['soil'] ?? 'Well-draining',
              earthBrown,
            ),
          ],
        ),
      ),
    );
  }

  /// Pest/Disease Card
  static Widget _buildPestDiseaseCard(
    Map<String, dynamic> data,
    BuildContext context,
  ) {
    final severity = data['severity'] ?? 'Medium';
    final severityColor = severity == 'High'
        ? Colors.red
        : severity == 'Medium'
        ? Colors.orange
        : Colors.yellow;

    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              severityColor.withValues(alpha: 0.1),
              severityColor.withValues(alpha: 0.05),
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: severityColor.withValues(alpha: 0.3),
            width: 2,
          ),
        ),
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: severityColor,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(
                    Icons.bug_report,
                    color: Colors.white,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        data['name'] ?? 'Pest/Disease Detected',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: severityColor,
                        ),
                      ),
                      Row(
                        children: [
                          Text(
                            'Severity: ',
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.grey[600],
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: severityColor,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              severity,
                              style: const TextStyle(
                                fontSize: 11,
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Treatment
            _buildSectionHeader(Icons.medical_services, 'Treatment'),
            const SizedBox(height: 4),
            Text(
              data['treatment'] ?? 'Follow organic methods',
              style: const TextStyle(fontSize: 14),
            ),
            const SizedBox(height: 12),

            // Prevention
            _buildSectionHeader(Icons.shield, 'Prevention'),
            const SizedBox(height: 4),
            Text(
              data['prevention'] ?? 'Regular monitoring',
              style: const TextStyle(fontSize: 14),
            ),
          ],
        ),
      ),
    );
  }

  /// Care Tips Card
  static Widget _buildCareTipsCard(List<String> tips, BuildContext context) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              leafGreen.withValues(alpha: 0.1),
              lightGreen.withValues(alpha: 0.05),
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(16),
        ),
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [leafGreen, lightGreen],
                    ),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(
                    Icons.tips_and_updates,
                    color: Colors.white,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                const Text(
                  'Gardening Tips',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: leafGreen,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Tips list
            ...tips.asMap().entries.map((entry) {
              final index = entry.key;
              final tip = entry.value;
              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 24,
                      height: 24,
                      decoration: const BoxDecoration(
                        color: leafGreen,
                        shape: BoxShape.circle,
                      ),
                      child: Center(
                        child: Text(
                          '${index + 1}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(tip, style: const TextStyle(fontSize: 14)),
                    ),
                  ],
                ),
              );
            }),
          ],
        ),
      ),
    );
  }

  /// Watering Schedule Card
  static Widget _buildWateringScheduleCard(
    Map<String, dynamic> data,
    BuildContext context,
  ) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              skyBlue.withValues(alpha: 0.1),
              skyBlue.withValues(alpha: 0.05),
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(16),
        ),
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: skyBlue,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(
                    Icons.water_drop,
                    color: Colors.white,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                const Text(
                  'Watering Schedule',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: skyBlue,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Watering details
            _buildInfoRow(
              Icons.schedule,
              'Frequency',
              data['frequency'] ?? 'As needed',
              skyBlue,
            ),
            const SizedBox(height: 8),
            _buildInfoRow(
              Icons.opacity,
              'Amount',
              data['amount'] ?? 'Until moist',
              skyBlue,
            ),
            const SizedBox(height: 8),
            _buildInfoRow(
              Icons.access_time,
              'Best Time',
              data['timing'] ?? 'Early morning',
              skyBlue,
            ),
          ],
        ),
      ),
    );
  }

  /// Plain text response
  static Widget _buildPlainTextResponse(String text, BuildContext context) {
    return Text(
      text,
      style: TextStyle(
        fontSize: 15,
        color: Theme.of(context).colorScheme.onSurface,
        height: 1.6,
      ),
    );
  }

  /// Helper: Build info row
  static Widget _buildInfoRow(
    IconData icon,
    String label,
    String value,
    Color color,
  ) {
    return Row(
      children: [
        Icon(icon, size: 18, color: color),
        const SizedBox(width: 8),
        Text(
          '$label: ',
          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
        ),
        Expanded(child: Text(value, style: const TextStyle(fontSize: 13))),
      ],
    );
  }

  /// Helper: Build section header
  static Widget _buildSectionHeader(IconData icon, String title) {
    return Row(
      children: [
        Icon(icon, size: 16, color: primaryGreen),
        const SizedBox(width: 6),
        Text(
          title,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.bold,
            color: primaryGreen,
          ),
        ),
      ],
    );
  }
}
