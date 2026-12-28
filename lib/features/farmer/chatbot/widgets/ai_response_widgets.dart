import 'package:flutter/material.dart';

/// Visual widget components for AI responses
/// Converts text responses into visual, farmer-friendly widgets

class AIResponseWidgets {
  /// Parse AI response and build appropriate visual widgets
  static List<Widget> buildResponseWidgets(
    String response,
    BuildContext context, {
    Map<String, dynamic>? weatherData,
    Map<String, dynamic>? cropData,
    Map<String, dynamic>? pestData,
    Map<String, dynamic>? tipsData,
    Map<String, dynamic>? costData,
    Map<String, dynamic>? timelineData,
    Map<String, dynamic>? comparisonData,
    Map<String, dynamic>? equipmentData,
    Map<String, dynamic>? locationData,
  }) {
    final widgets = <Widget>[];

    // Detect response type and add appropriate visual widget
    final lowerResponse = response.toLowerCase();

    // Weather widget
    if (_isWeatherResponse(lowerResponse) && weatherData != null) {
      widgets.add(_buildWeatherCard(context, weatherData));
      widgets.add(const SizedBox(height: 16));
    }

    // Crop information widget
    if (_isCropResponse(lowerResponse) && cropData != null) {
      widgets.add(_buildCropInfoCard(context, cropData));
      widgets.add(const SizedBox(height: 16));
    }

    // Pest/Disease widget
    if (_isPestOrDiseaseResponse(lowerResponse) && pestData != null) {
      widgets.add(_buildPestDiseaseCard(context, pestData));
      widgets.add(const SizedBox(height: 16));
    }

    // NEW: Farming tips widget
    if (tipsData != null) {
      widgets.add(_buildFarmingTipsCard(context, tipsData));
      widgets.add(const SizedBox(height: 16));
    }

    // NEW: Cost information widget
    if (costData != null) {
      widgets.add(_buildCostCard(context, costData));
      widgets.add(const SizedBox(height: 16));
    }

    // NEW: Timeline widget
    if (timelineData != null) {
      widgets.add(_buildTimelineCard(context, timelineData));
      widgets.add(const SizedBox(height: 16));
    }

    // NEW: Equipment/Products widget
    if (equipmentData != null && equipmentData['hasProductInfo'] == true) {
      widgets.add(_buildEquipmentCard(context, equipmentData));
      widgets.add(const SizedBox(height: 16));
    }

    // NEW: Nearby locations widget
    if (locationData != null && locationData['hasLocationRequest'] == true) {
      widgets.add(_buildNearbyLocationsCard(context, locationData));
      widgets.add(const SizedBox(height: 16));
    }

    // Always include text response
    widgets.add(_buildTextResponse(context, response));

    return widgets;
  }

  /// Check if response is about weather
  static bool _isWeatherResponse(String response) {
    final weatherKeywords = [
      'weather',
      'temperature',
      'rain',
      'humidity',
      'wind',
      'forecast',
      'climate',
      'sunny',
      'cloudy',
      'precipitation',
      'celsius',
      'fahrenheit',
    ];
    return weatherKeywords.any((keyword) => response.contains(keyword));
  }

  /// Check if response is about crops
  static bool _isCropResponse(String response) {
    final cropKeywords = [
      'crop',
      'plant',
      'grow',
      'seed',
      'harvest',
      'fertilizer',
      'irrigation',
      'soil',
      'farming',
      'agriculture',
    ];
    return cropKeywords.any((keyword) => response.contains(keyword));
  }

  /// Check if response is about pests or diseases
  static bool _isPestOrDiseaseResponse(String response) {
    final pestKeywords = [
      'pest',
      'disease',
      'insect',
      'bug',
      'fungus',
      'infection',
      'treatment',
      'pesticide',
      'spray',
      'control',
    ];
    return pestKeywords.any((keyword) => response.contains(keyword));
  }

  /// Build weather card widget
  static Widget _buildWeatherCard(
    BuildContext context,
    Map<String, dynamic> data,
  ) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [Colors.blue.shade400, Colors.blue.shade600],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.blue.withValues(alpha: 0.3),
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Row(
            children: [
              Icon(
                _getWeatherIcon(data['condition'] ?? 'clear'),
                color: Colors.white,
                size: 32,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      data['location'] ?? 'Current Location',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      data['condition'] ?? 'Clear Sky',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.9),
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                '${data['temperature'] ?? 25}°C',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 36,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),

          const SizedBox(height: 20),

          // Weather details grid
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildWeatherDetail(
                icon: Icons.water_drop,
                label: 'Humidity',
                value: '${data['humidity'] ?? 60}%',
              ),
              _buildWeatherDetail(
                icon: Icons.air,
                label: 'Wind',
                value: '${data['wind'] ?? 10} km/h',
              ),
              _buildWeatherDetail(
                icon: Icons.umbrella,
                label: 'Rain',
                value: '${data['precipitation'] ?? 0}%',
              ),
            ],
          ),

          if (data['advice'] != null) ...[
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.lightbulb_outline,
                    color: Colors.white,
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      data['advice'],
                      style: const TextStyle(color: Colors.white, fontSize: 13),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  static Widget _buildWeatherDetail({
    required IconData icon,
    required String label,
    required String value,
  }) {
    return Column(
      children: [
        Icon(icon, color: Colors.white.withValues(alpha: 0.9), size: 24),
        const SizedBox(height: 4),
        Text(
          label,
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.8),
            fontSize: 12,
          ),
        ),
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }

  static IconData _getWeatherIcon(String condition) {
    final conditionLower = condition.toLowerCase();
    if (conditionLower.contains('rain') || conditionLower.contains('drizzle')) {
      return Icons.water_drop;
    } else if (conditionLower.contains('cloud')) {
      return Icons.cloud;
    } else if (conditionLower.contains('sun') ||
        conditionLower.contains('clear')) {
      return Icons.wb_sunny;
    } else if (conditionLower.contains('storm') ||
        conditionLower.contains('thunder')) {
      return Icons.thunderstorm;
    } else if (conditionLower.contains('snow')) {
      return Icons.ac_unit;
    } else if (conditionLower.contains('fog') ||
        conditionLower.contains('mist')) {
      return Icons.foggy;
    }
    return Icons.wb_sunny;
  }

  /// Build crop information card
  static Widget _buildCropInfoCard(
    BuildContext context,
    Map<String, dynamic> data,
  ) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [Colors.green.shade400, Colors.green.shade600],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.green.withValues(alpha: 0.3),
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.agriculture,
                  color: Colors.white,
                  size: 28,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      data['cropName'] ?? 'Crop Information',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    if (data['scientificName'] != null)
                      Text(
                        data['scientificName'],
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.8),
                          fontSize: 13,
                          fontStyle: FontStyle.italic,
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 16),

          // Crop details
          if (data['season'] != null)
            _buildCropDetailRow(
              icon: Icons.calendar_today,
              label: 'Best Season',
              value: data['season'],
            ),
          if (data['soilType'] != null)
            _buildCropDetailRow(
              icon: Icons.terrain,
              label: 'Soil Type',
              value: data['soilType'],
            ),
          if (data['waterRequirement'] != null)
            _buildCropDetailRow(
              icon: Icons.water,
              label: 'Water Need',
              value: data['waterRequirement'],
            ),
          if (data['growthDuration'] != null)
            _buildCropDetailRow(
              icon: Icons.schedule,
              label: 'Growth Duration',
              value: data['growthDuration'],
            ),

          if (data['tips'] != null) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.tips_and_updates,
                    color: Colors.white,
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      data['tips'],
                      style: const TextStyle(color: Colors.white, fontSize: 13),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  static Widget _buildCropDetailRow({
    required IconData icon,
    required String label,
    required String value,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Icon(icon, color: Colors.white.withValues(alpha: 0.9), size: 18),
          const SizedBox(width: 8),
          Text(
            '$label: ',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.8),
              fontSize: 14,
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Build pest/disease card
  static Widget _buildPestDiseaseCard(
    BuildContext context,
    Map<String, dynamic> data,
  ) {
    final isDisease = data['type'] == 'disease';

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: isDisease
              ? [Colors.orange.shade400, Colors.orange.shade600]
              : [Colors.red.shade400, Colors.red.shade600],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: (isDisease ? Colors.orange : Colors.red).withValues(
              alpha: 0.3,
            ),
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  isDisease ? Icons.coronavirus : Icons.bug_report,
                  color: Colors.white,
                  size: 28,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      data['name'] ?? 'Pest/Disease Alert',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      isDisease ? 'Plant Disease' : 'Pest Attack',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.8),
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
              if (data['severity'] != null)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    data['severity'],
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
            ],
          ),

          const SizedBox(height: 16),

          // Symptoms
          if (data['symptoms'] != null) ...[
            _buildInfoSection(
              icon: Icons.error_outline,
              title: 'Symptoms',
              content: data['symptoms'],
            ),
            const SizedBox(height: 12),
          ],

          // Treatment
          if (data['treatment'] != null) ...[
            _buildInfoSection(
              icon: Icons.medical_services,
              title: 'Treatment',
              content: data['treatment'],
            ),
            const SizedBox(height: 12),
          ],

          // Prevention
          if (data['prevention'] != null) ...[
            _buildInfoSection(
              icon: Icons.shield,
              title: 'Prevention',
              content: data['prevention'],
            ),
          ],
        ],
      ),
    );
  }

  static Widget _buildInfoSection({
    required IconData icon,
    required String title,
    required String content,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: Colors.white, size: 18),
              const SizedBox(width: 8),
              Text(
                title,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            content,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 13,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }

  /// NEW: Build farming tips card with step-by-step actions
  static Widget _buildFarmingTipsCard(
    BuildContext context,
    Map<String, dynamic> data,
  ) {
    final steps = data['steps'] as List<dynamic>? ?? [];
    if (steps.isEmpty) return const SizedBox.shrink();

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [Colors.teal.shade400, Colors.teal.shade600],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.teal.withValues(alpha: 0.3),
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.checklist_rounded,
                  color: Colors.white,
                  size: 28,
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Text(
                  'Action Steps',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Steps list
          ...steps.asMap().entries.map((entry) {
            final index = entry.key;
            final step = entry.value.toString();
            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Step number circle
                  Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.3),
                      shape: BoxShape.circle,
                    ),
                    child: Center(
                      child: Text(
                        '${index + 1}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  // Step content
                  Expanded(
                    child: Text(
                      step,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 14,
                        height: 1.4,
                      ),
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  /// NEW: Build cost information card
  static Widget _buildCostCard(
    BuildContext context,
    Map<String, dynamic> data,
  ) {
    final items = data['items'] as List<dynamic>? ?? [];
    if (items.isEmpty) return const SizedBox.shrink();

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [Colors.purple.shade400, Colors.purple.shade600],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.purple.withValues(alpha: 0.3),
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.currency_rupee,
                  color: Colors.white,
                  size: 28,
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Text(
                  'Cost Information',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Cost items
          ...items.map<Widget>((item) {
            final itemMap = item as Map<String, dynamic>;
            final itemName = itemMap['item']?.toString() ?? 'Item';
            final price = itemMap['price']?.toString() ?? '';
            final unit = itemMap['unit']?.toString() ?? '';

            return Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.shopping_basket,
                    color: Colors.white,
                    size: 20,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          itemName,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        if (unit.isNotEmpty)
                          Text(
                            unit,
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.8),
                              fontSize: 12,
                            ),
                          ),
                      ],
                    ),
                  ),
                  Text(
                    price,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  /// NEW: Build timeline card
  static Widget _buildTimelineCard(
    BuildContext context,
    Map<String, dynamic> data,
  ) {
    final events = data['events'] as List<dynamic>? ?? [];
    if (events.isEmpty) return const SizedBox.shrink();

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [Colors.indigo.shade400, Colors.indigo.shade600],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.indigo.withValues(alpha: 0.3),
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.timeline,
                  color: Colors.white,
                  size: 28,
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Text(
                  'Timeline',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Timeline events
          ...events.asMap().entries.map((entry) {
            final index = entry.key;
            final event = entry.value as Map<String, dynamic>;
            final time = event['time']?.toString() ?? '';
            final activity = event['activity']?.toString() ?? '';
            final isLast = index == events.length - 1;

            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Timeline indicator
                Column(
                  children: [
                    Container(
                      width: 16,
                      height: 16,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 3),
                      ),
                    ),
                    if (!isLast)
                      Container(
                        width: 2,
                        height: 40,
                        color: Colors.white.withValues(alpha: 0.5),
                      ),
                  ],
                ),
                const SizedBox(width: 16),
                // Event content
                Expanded(
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 16),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          time,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          activity,
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.9),
                            fontSize: 13,
                            height: 1.4,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            );
          }),
        ],
      ),
    );
  }

  /// Build equipment/products card widget
  static Widget _buildEquipmentCard(
    BuildContext context,
    Map<String, dynamic> data,
  ) {
    // Support both parsed data and real-time API data
    final category = data['category'] ?? 'equipment';

    // Handle both List<String> and List<Map> formats
    List<Map<String, dynamic>> products = [];

    final productsRaw = data['products'];
    if (productsRaw != null && productsRaw is List) {
      for (var product in productsRaw) {
        if (product is Map) {
          // Real-time API data structure - store full product data
          products.add({
            'name': product['name']?.toString() ?? 'Product',
            'price': product['price']?.toString() ?? 'Contact for price',
            'specs': product['specs']?.toString(),
            'rating': product['rating'],
            'availability': product['availability']?.toString(),
          });
        } else if (product is String) {
          // Parsed text data structure
          products.add({'name': product, 'price': 'Price on request'});
        }
      }
    }

    // Fallback: Get prices if they're separate (from parsed data)
    if (products.isEmpty && data['prices'] != null) {
      final names = data['productNames'] ?? [];
      final pricesRaw = data['prices'];
      if (names is List && pricesRaw is List) {
        for (int i = 0; i < names.length; i++) {
          products.add({
            'name': names[i].toString(),
            'price': i < pricesRaw.length ? pricesRaw[i].toString() : 'N/A',
          });
        }
      }
    }

    if (products.isEmpty) return const SizedBox.shrink();

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [Colors.orange.shade400, Colors.deepOrange.shade600],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.orange.withValues(alpha: 0.3),
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  _getEquipmentIcon(category),
                  color: Colors.white,
                  size: 28,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${category[0].toUpperCase()}${category.substring(1)} Options',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      'Available products & prices',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.9),
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 20),

          // Products list - display up to 3 products
          ...List.generate(products.length > 3 ? 3 : products.length, (index) {
            final product = products[index];
            final productName = product['name'] ?? 'Product';
            final price = product['price'] ?? 'Price on request';
            final specs = product['specs'];
            final rating = product['rating'];
            final availability = product['availability'];
            final imageUrl = product['image'];

            return Container(
              margin: const EdgeInsets.only(bottom: 16),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.3),
                  width: 1.5,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Product image section
                  if (imageUrl != null && imageUrl.toString().isNotEmpty)
                    ClipRRect(
                      borderRadius: const BorderRadius.only(
                        topLeft: Radius.circular(16),
                        topRight: Radius.circular(16),
                      ),
                      child: Container(
                        height: 140,
                        width: double.infinity,
                        color: Colors.white.withValues(alpha: 0.1),
                        child: Stack(
                          children: [
                            // Placeholder icon (shown if image fails to load)
                            Center(
                              child: Icon(
                                Icons.agriculture,
                                size: 48,
                                color: Colors.white.withValues(alpha: 0.3),
                              ),
                            ),
                            // Actual image (will be implemented with network image)
                            Center(
                              child: Icon(
                                _getEquipmentIcon(category),
                                size: 64,
                                color: Colors.white.withValues(alpha: 0.6),
                              ),
                            ),
                            // "Real-time" badge
                            Positioned(
                              top: 8,
                              right: 8,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.green.shade400,
                                  borderRadius: BorderRadius.circular(12),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withValues(
                                        alpha: 0.2,
                                      ),
                                      blurRadius: 4,
                                    ),
                                  ],
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.fiber_manual_record,
                                      size: 8,
                                      color: Colors.white,
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      'LIVE',
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 10,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                  else
                    // Fallback icon container if no image
                    Container(
                      height: 100,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.1),
                        borderRadius: const BorderRadius.only(
                          topLeft: Radius.circular(16),
                          topRight: Radius.circular(16),
                        ),
                      ),
                      child: Center(
                        child: Icon(
                          _getEquipmentIcon(category),
                          size: 48,
                          color: Colors.white.withValues(alpha: 0.6),
                        ),
                      ),
                    ),

                  // Product details section
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Product name
                        Text(
                          productName,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 17,
                            fontWeight: FontWeight.bold,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),

                        // Specs
                        if (specs != null && specs.toString().isNotEmpty) ...[
                          const SizedBox(height: 6),
                          Row(
                            children: [
                              Icon(
                                Icons.info_outline,
                                size: 14,
                                color: Colors.white.withValues(alpha: 0.7),
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  specs.toString(),
                                  style: TextStyle(
                                    color: Colors.white.withValues(alpha: 0.8),
                                    fontSize: 12,
                                  ),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ],

                        const SizedBox(height: 12),

                        // Price, rating, and availability row
                        Row(
                          children: [
                            // Price
                            Expanded(
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.2),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.currency_rupee,
                                      color: Colors.white,
                                      size: 14,
                                    ),
                                    const SizedBox(width: 2),
                                    Flexible(
                                      child: Text(
                                        price.replaceAll('₹', '').trim(),
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontSize: 15,
                                          fontWeight: FontWeight.bold,
                                        ),
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),

                            const SizedBox(width: 8),

                            // Rating
                            if (rating != null)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.amber.withValues(alpha: 0.3),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.star,
                                      color: Colors.amber.shade300,
                                      size: 14,
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      rating.toString(),
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                          ],
                        ),

                        // Availability badge
                        if (availability != null &&
                            availability.toString().isNotEmpty) ...[
                          const SizedBox(height: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color:
                                  availability.toString().toLowerCase() ==
                                      'in stock'
                                  ? Colors.green.withValues(alpha: 0.3)
                                  : Colors.orange.withValues(alpha: 0.3),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color:
                                    availability.toString().toLowerCase() ==
                                        'in stock'
                                    ? Colors.green.shade300
                                    : Colors.orange.shade300,
                                width: 1,
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  availability.toString().toLowerCase() ==
                                          'in stock'
                                      ? Icons.check_circle
                                      : Icons.schedule,
                                  size: 12,
                                  color: Colors.white,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  availability.toString(),
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            );
          }),

          // Show "more products" indicator
          if (products.length > 3) ...[
            const SizedBox(height: 8),
            Center(
              child: Text(
                '+${products.length - 3} more products available',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.8),
                  fontSize: 13,
                  fontStyle: FontStyle.italic,
                ),
              ),
            ),
          ],

          const SizedBox(height: 16),

          // Action button
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 14),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.info_outline, color: Colors.white, size: 20),
                const SizedBox(width: 8),
                Text(
                  'Tap products for more details',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Get icon for equipment category
  static IconData _getEquipmentIcon(String category) {
    switch (category.toLowerCase()) {
      case 'tractor':
        return Icons.agriculture;
      case 'seed':
      case 'seeds':
        return Icons.eco;
      case 'fertilizer':
      case 'fertilizers':
        return Icons.science;
      case 'pesticide':
      case 'pesticides':
        return Icons.pest_control;
      case 'irrigation':
        return Icons.water_drop;
      default:
        return Icons.construction;
    }
  }

  /// Build nearby locations card widget
  static Widget _buildNearbyLocationsCard(
    BuildContext context,
    Map<String, dynamic> data,
  ) {
    final locationType = data['locationType'] ?? 'store';
    final needsGPS = data['needsGPS'] ?? true;

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [Colors.green.shade400, Colors.teal.shade600],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.green.withValues(alpha: 0.3),
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  _getLocationIcon(locationType),
                  color: Colors.white,
                  size: 28,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Nearby ${locationType[0].toUpperCase()}${locationType.substring(1)}s',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      needsGPS
                          ? 'Finding locations near you...'
                          : 'Popular locations',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.9),
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.2),
                  shape: BoxShape.circle,
                ),
                child: Icon(Icons.location_on, color: Colors.white, size: 24),
              ),
            ],
          ),

          const SizedBox(height: 20),

          // Sample locations (placeholder - will be real API data later)
          ..._buildSampleLocations(locationType),

          const SizedBox(height: 16),

          // Action buttons
          Row(
            children: [
              Expanded(
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.map_outlined, color: Colors.white, size: 20),
                      const SizedBox(width: 8),
                      Text(
                        'View Map',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.directions,
                        color: Colors.green.shade700,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'Get Directions',
                        style: TextStyle(
                          color: Colors.green.shade700,
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),

          if (needsGPS) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.info_outline,
                    color: Colors.white.withValues(alpha: 0.9),
                    size: 18,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Using your location to find nearest ${locationType}s',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.9),
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  /// Build sample location cards
  static List<Widget> _buildSampleLocations(String locationType) {
    final locations = [
      {'name': 'Agro Store A', 'distance': '2.3 km', 'rating': '4.5'},
      {'name': 'Farm Equipment B', 'distance': '3.7 km', 'rating': '4.2'},
      {'name': 'Agricultural Center C', 'distance': '5.1 km', 'rating': '4.8'},
    ];

    return locations.map((location) {
      return Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.3),
            width: 1,
          ),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(Icons.store, color: Colors.white, size: 20),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    location['name']!,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Icon(
                        Icons.location_on,
                        color: Colors.white.withValues(alpha: 0.8),
                        size: 14,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        location['distance']!,
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.8),
                          fontSize: 13,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Icon(Icons.star, color: Colors.amber, size: 14),
                      const SizedBox(width: 4),
                      Text(
                        location['rating']!,
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.8),
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Icon(
              Icons.arrow_forward_ios,
              color: Colors.white.withValues(alpha: 0.7),
              size: 16,
            ),
          ],
        ),
      );
    }).toList();
  }

  /// Get icon for location type
  static IconData _getLocationIcon(String locationType) {
    switch (locationType.toLowerCase()) {
      case 'showroom':
        return Icons.storefront;
      case 'dealer':
        return Icons.handshake;
      case 'market':
        return Icons.shopping_cart;
      case 'store':
        return Icons.store;
      default:
        return Icons.place;
    }
  }

  /// Build text response (always included)
  static Widget _buildTextResponse(BuildContext context, String response) {
    final cs = Theme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cs.surfaceContainerHighest.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: cs.outline.withValues(alpha: 0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.auto_awesome, size: 18, color: cs.primary),
              const SizedBox(width: 8),
              Text(
                'AI Response',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: cs.primary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            response,
            style: TextStyle(fontSize: 15, color: cs.onSurface, height: 1.6),
          ),
        ],
      ),
    );
  }
}
