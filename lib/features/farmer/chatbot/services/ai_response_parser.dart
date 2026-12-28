/// AI Response Parser - Extracts structured data from AI responses
/// Intelligently converts ANY AI text response into visual widgets
/// Used to detect and parse weather, crop, pest, farming tips, costs, and more
class AIResponseParser {
  /// Parse AI response and extract structured data
  static Map<String, dynamic> parseResponse(String response) {
    final result = <String, dynamic>{
      'rawText': response,
      'hasStructuredData': false,
      'visualTypes': <String>[], // Track which visuals to show
    };

    // Try to parse weather data
    final weatherData = _parseWeatherData(response);
    if (weatherData != null) {
      result['weather'] = weatherData;
      result['hasStructuredData'] = true;
      (result['visualTypes'] as List).add('weather');
    }

    // Try to parse crop data
    final cropData = _parseCropData(response);
    if (cropData != null) {
      result['crop'] = cropData;
      result['hasStructuredData'] = true;
      (result['visualTypes'] as List).add('crop');
    }

    // Try to parse pest/disease data
    final pestData = _parsePestDiseaseData(response);
    if (pestData != null) {
      result['pest'] = pestData;
      result['hasStructuredData'] = true;
      (result['visualTypes'] as List).add('pest');
    }

    // NEW: Parse farming tips (steps, bullet points)
    final tipsData = _parseFarmingTips(response);
    if (tipsData != null) {
      result['tips'] = tipsData;
      result['hasStructuredData'] = true;
      (result['visualTypes'] as List).add('tips');
    }

    // NEW: Parse cost/price information
    final costData = _parseCostInfo(response);
    if (costData != null) {
      result['cost'] = costData;
      result['hasStructuredData'] = true;
      (result['visualTypes'] as List).add('cost');
    }

    // NEW: Parse timeline/schedule information
    final timelineData = _parseTimeline(response);
    if (timelineData != null) {
      result['timeline'] = timelineData;
      result['hasStructuredData'] = true;
      (result['visualTypes'] as List).add('timeline');
    }

    // NEW: Parse comparison data (e.g., comparing crops)
    final comparisonData = _parseComparison(response);
    if (comparisonData != null) {
      result['comparison'] = comparisonData;
      result['hasStructuredData'] = true;
      (result['visualTypes'] as List).add('comparison');
    }

    // NEW: Parse equipment/product information (tractors, seeds, fertilizers, etc.)
    final equipmentData = _parseEquipmentData(response);
    if (equipmentData != null) {
      result['equipment'] = equipmentData;
      result['hasStructuredData'] = true;
      (result['visualTypes'] as List).add('equipment');
    }

    // NEW: Parse nearby locations (stores, showrooms, dealers)
    final locationData = _parseNearbyLocations(response);
    if (locationData != null) {
      result['locations'] = locationData;
      result['hasStructuredData'] = true;
      (result['visualTypes'] as List).add('locations');
    }

    return result;
  }

  /// Enhanced prompt to guide AI to provide structured responses
  static String enhancePromptForStructuredData(String originalPrompt) {
    return '''$originalPrompt

IMPORTANT: If your response involves weather, crops, pests/diseases, or products/equipment, please structure your response to include:

For WEATHER information:
- Current temperature (in Celsius)
- Humidity percentage
- Wind speed (km/h)
- Precipitation/rain probability
- Weather condition (sunny, cloudy, rainy, etc.)
- Location name
- Farming advice based on weather

For CROP information:
- Crop name (common and scientific name if available)
- Best growing season
- Soil type requirement
- Water requirement level (low, medium, high)
- Growth duration (days/months)
- Practical farming tips

For PEST/DISEASE information:
- Name of pest or disease
- Type (pest or disease)
- Severity level (low, medium, high)
- Visible symptoms
- Treatment recommendations
- Prevention methods

For PRODUCTS/EQUIPMENT (tractors, seeds, fertilizers, machinery):
- Product name and model (if applicable)
- Price range in INR (₹10,000, ₹5 lakh, etc.)
- Key specifications or features
- Popular brands or models
- Where to buy (mention showrooms, dealers, agricultural stores)
- Availability information

When users ask about WHERE TO BUY or NEARBY LOCATIONS:
- Mention that local dealers/stores can be found based on their location
- Suggest checking nearby agricultural showrooms, dealers, or markets
- Recommend visiting authorized dealers for genuine products

You can include these details naturally in your conversational response. The system will automatically create visual cards to help farmers understand better.''';
  }

  /// Parse weather data from response
  static Map<String, dynamic>? _parseWeatherData(String response) {
    final lowerResponse = response.toLowerCase();

    // Check if response contains weather information
    if (!_containsWeatherKeywords(lowerResponse)) return null;

    final weatherData = <String, dynamic>{};

    // Extract temperature
    final tempRegex = RegExp(r'(\d+)(?:°c|°f|degrees?|celsius|fahrenheit)');
    final tempMatch = tempRegex.firstMatch(lowerResponse);
    if (tempMatch != null) {
      weatherData['temperature'] = int.tryParse(tempMatch.group(1)!) ?? 25;
    }

    // Extract humidity
    final humidityRegex = RegExp(r'humidity[:\s]+(\d+)%?');
    final humidityMatch = humidityRegex.firstMatch(lowerResponse);
    if (humidityMatch != null) {
      weatherData['humidity'] = int.tryParse(humidityMatch.group(1)!) ?? 60;
    }

    // Extract wind speed
    final windRegex = RegExp(r'wind[:\s]+(\d+)(?:\s*km/h|kmph)?');
    final windMatch = windRegex.firstMatch(lowerResponse);
    if (windMatch != null) {
      weatherData['wind'] = int.tryParse(windMatch.group(1)!) ?? 10;
    }

    // Extract precipitation
    final precipRegex = RegExp(r'(?:rain|precipitation)[:\s]+(\d+)%?');
    final precipMatch = precipRegex.firstMatch(lowerResponse);
    if (precipMatch != null) {
      weatherData['precipitation'] = int.tryParse(precipMatch.group(1)!) ?? 0;
    }

    // Detect weather condition
    if (lowerResponse.contains('sunny') || lowerResponse.contains('clear')) {
      weatherData['condition'] = 'Sunny';
    } else if (lowerResponse.contains('cloudy') ||
        lowerResponse.contains('overcast')) {
      weatherData['condition'] = 'Cloudy';
    } else if (lowerResponse.contains('rain') ||
        lowerResponse.contains('drizzle')) {
      weatherData['condition'] = 'Rainy';
    } else if (lowerResponse.contains('storm') ||
        lowerResponse.contains('thunder')) {
      weatherData['condition'] = 'Stormy';
    } else {
      weatherData['condition'] = 'Clear Sky';
    }

    // Extract location (if mentioned)
    // This is a simple implementation - could be enhanced
    weatherData['location'] = 'Your Location';

    // Extract weather advice
    final adviceKeywords = [
      'advice',
      'recommend',
      'should',
      'better to',
      'good time',
    ];
    for (final keyword in adviceKeywords) {
      if (lowerResponse.contains(keyword)) {
        // Extract sentence containing advice
        final sentences = response.split(RegExp(r'[.!?]'));
        for (final sentence in sentences) {
          if (sentence.toLowerCase().contains(keyword)) {
            weatherData['advice'] = sentence.trim();
            break;
          }
        }
        break;
      }
    }

    // Only return if we have meaningful data
    if (weatherData.length >= 2) {
      return weatherData;
    }

    return null;
  }

  /// Parse crop data from response
  static Map<String, dynamic>? _parseCropData(String response) {
    final lowerResponse = response.toLowerCase();

    // Check if response contains crop information
    if (!_containsCropKeywords(lowerResponse)) return null;

    final cropData = <String, dynamic>{};

    // Common crop names to detect
    final cropNames = [
      'rice',
      'wheat',
      'maize',
      'corn',
      'tomato',
      'potato',
      'onion',
      'cotton',
      'sugarcane',
      'soybean',
      'groundnut',
      'chickpea',
      'mustard',
      'millet',
      'barley',
    ];

    // Detect crop name
    for (final crop in cropNames) {
      if (lowerResponse.contains(crop)) {
        cropData['cropName'] =
            crop.substring(0, 1).toUpperCase() + crop.substring(1);
        break;
      }
    }

    // Extract season
    if (lowerResponse.contains('kharif') ||
        lowerResponse.contains('monsoon') ||
        lowerResponse.contains('rainy season')) {
      cropData['season'] = 'Kharif (Monsoon)';
    } else if (lowerResponse.contains('rabi') ||
        lowerResponse.contains('winter')) {
      cropData['season'] = 'Rabi (Winter)';
    } else if (lowerResponse.contains('zaid') ||
        lowerResponse.contains('summer')) {
      cropData['season'] = 'Zaid (Summer)';
    }

    // Extract soil type
    if (lowerResponse.contains('loamy') || lowerResponse.contains('loam')) {
      cropData['soilType'] = 'Loamy Soil';
    } else if (lowerResponse.contains('clay')) {
      cropData['soilType'] = 'Clay Soil';
    } else if (lowerResponse.contains('sandy')) {
      cropData['soilType'] = 'Sandy Soil';
    } else if (lowerResponse.contains('black soil')) {
      cropData['soilType'] = 'Black Soil';
    } else if (lowerResponse.contains('red soil')) {
      cropData['soilType'] = 'Red Soil';
    }

    // Extract water requirement
    if (lowerResponse.contains('high water') ||
        lowerResponse.contains('lots of water') ||
        lowerResponse.contains('heavy irrigation')) {
      cropData['waterRequirement'] = 'High';
    } else if (lowerResponse.contains('moderate water') ||
        lowerResponse.contains('medium water')) {
      cropData['waterRequirement'] = 'Medium';
    } else if (lowerResponse.contains('low water') ||
        lowerResponse.contains('drought resistant')) {
      cropData['waterRequirement'] = 'Low';
    }

    // Extract growth duration
    final durationRegex = RegExp(r'(\d+)[-\s]?(?:days?|months?|weeks?)');
    final durationMatch = durationRegex.firstMatch(lowerResponse);
    if (durationMatch != null) {
      cropData['growthDuration'] = durationMatch.group(0);
    }

    // Extract tips (look for bullet points or numbered lists)
    if (response.contains('•') ||
        response.contains('1.') ||
        response.contains('-')) {
      final lines = response.split('\n');
      final tips = <String>[];
      for (final line in lines) {
        if (line.trim().startsWith('•') ||
            line.trim().startsWith('-') ||
            RegExp(r'^\d+\.').hasMatch(line.trim())) {
          tips.add(line.trim().replaceFirst(RegExp(r'^[•\-\d.]+\s*'), ''));
        }
      }
      if (tips.isNotEmpty) {
        cropData['tips'] = tips.take(3).join('\n');
      }
    }

    // Only return if we have meaningful data
    if (cropData.length >= 2) {
      return cropData;
    }

    return null;
  }

  /// Parse pest/disease data from response
  static Map<String, dynamic>? _parsePestDiseaseData(String response) {
    final lowerResponse = response.toLowerCase();

    // Check if response contains pest/disease information
    if (!_containsPestDiseaseKeywords(lowerResponse)) return null;

    final pestData = <String, dynamic>{};

    // Determine type
    if (lowerResponse.contains('disease') ||
        lowerResponse.contains('blight') ||
        lowerResponse.contains('fungus') ||
        lowerResponse.contains('rot') ||
        lowerResponse.contains('wilt')) {
      pestData['type'] = 'disease';
    } else if (lowerResponse.contains('pest') ||
        lowerResponse.contains('insect') ||
        lowerResponse.contains('bug') ||
        lowerResponse.contains('aphid') ||
        lowerResponse.contains('caterpillar')) {
      pestData['type'] = 'pest';
    }

    // Extract name
    final commonPests = [
      'aphid',
      'whitefly',
      'bollworm',
      'stem borer',
      'leafhopper',
      'thrips',
      'mite',
    ];
    final commonDiseases = [
      'blight',
      'rust',
      'mildew',
      'wilt',
      'leaf spot',
      'mosaic',
      'rot',
      'smut',
    ];

    for (final pest in commonPests) {
      if (lowerResponse.contains(pest)) {
        pestData['name'] =
            pest.substring(0, 1).toUpperCase() + pest.substring(1);
        pestData['type'] = 'pest';
        break;
      }
    }

    for (final disease in commonDiseases) {
      if (lowerResponse.contains(disease)) {
        pestData['name'] =
            disease.substring(0, 1).toUpperCase() + disease.substring(1);
        pestData['type'] = 'disease';
        break;
      }
    }

    // Extract severity
    if (lowerResponse.contains('severe') ||
        lowerResponse.contains('serious') ||
        lowerResponse.contains('critical')) {
      pestData['severity'] = 'High';
    } else if (lowerResponse.contains('moderate') ||
        lowerResponse.contains('medium')) {
      pestData['severity'] = 'Medium';
    } else if (lowerResponse.contains('mild') ||
        lowerResponse.contains('low') ||
        lowerResponse.contains('minor')) {
      pestData['severity'] = 'Low';
    }

    // Extract symptoms
    if (lowerResponse.contains('symptom')) {
      final sentences = response.split(RegExp(r'[.!?]'));
      for (final sentence in sentences) {
        if (sentence.toLowerCase().contains('symptom')) {
          pestData['symptoms'] = sentence.trim();
          break;
        }
      }
    }

    // Extract treatment
    if (lowerResponse.contains('treat') ||
        lowerResponse.contains('control') ||
        lowerResponse.contains('spray')) {
      final sentences = response.split(RegExp(r'[.!?]'));
      for (final sentence in sentences) {
        final lower = sentence.toLowerCase();
        if (lower.contains('treat') ||
            lower.contains('control') ||
            lower.contains('spray')) {
          pestData['treatment'] = sentence.trim();
          break;
        }
      }
    }

    // Extract prevention
    if (lowerResponse.contains('prevent') || lowerResponse.contains('avoid')) {
      final sentences = response.split(RegExp(r'[.!?]'));
      for (final sentence in sentences) {
        final lower = sentence.toLowerCase();
        if (lower.contains('prevent') || lower.contains('avoid')) {
          pestData['prevention'] = sentence.trim();
          break;
        }
      }
    }

    // Only return if we have meaningful data
    if (pestData.length >= 2) {
      return pestData;
    }

    return null;
  }

  /// Check if response contains weather keywords
  static bool _containsWeatherKeywords(String response) {
    final keywords = [
      'weather',
      'temperature',
      'rain',
      'humidity',
      'wind',
      'sunny',
      'cloudy',
      'forecast',
      'climate',
    ];
    return keywords.any((keyword) => response.contains(keyword));
  }

  /// Check if response contains crop keywords
  static bool _containsCropKeywords(String response) {
    final keywords = [
      'crop',
      'plant',
      'grow',
      'seed',
      'harvest',
      'season',
      'soil',
      'irrigation',
    ];
    return keywords.any((keyword) => response.contains(keyword));
  }

  /// Check if response contains pest/disease keywords
  static bool _containsPestDiseaseKeywords(String response) {
    final keywords = [
      'pest',
      'disease',
      'insect',
      'bug',
      'fungus',
      'infection',
      'treatment',
      'spray',
      'blight',
      'wilt',
      'rot',
    ];
    return keywords.any((keyword) => response.contains(keyword));
  }

  /// NEW: Parse farming tips and actionable steps from response
  static Map<String, dynamic>? _parseFarmingTips(String response) {
    final tips = <String>[];

    // Look for numbered lists (1. 2. 3.)
    final numberedRegex = RegExp(r'^\d+[\.\)]\s*(.+)$', multiLine: true);
    final numberedMatches = numberedRegex.allMatches(response);
    for (final match in numberedMatches) {
      final tip = match.group(1)?.trim();
      if (tip != null && tip.length > 10) {
        tips.add(tip);
      }
    }

    // Look for bullet points (• - *)
    final bulletRegex = RegExp(r'^[•\-\*]\s*(.+)$', multiLine: true);
    final bulletMatches = bulletRegex.allMatches(response);
    for (final match in bulletMatches) {
      final tip = match.group(1)?.trim();
      if (tip != null && tip.length > 10) {
        tips.add(tip);
      }
    }

    // Look for step-by-step indicators
    final stepKeywords = [
      'first',
      'second',
      'third',
      'then',
      'next',
      'finally',
      'lastly',
    ];
    final sentences = response.split(RegExp(r'[.!?]\s+'));
    for (final sentence in sentences) {
      final lowerSentence = sentence.toLowerCase();
      if (stepKeywords.any((kw) => lowerSentence.startsWith(kw))) {
        if (sentence.trim().length > 15) {
          tips.add(sentence.trim());
        }
      }
    }

    if (tips.isEmpty) return null;

    return {
      'steps': tips.take(6).toList(), // Limit to 6 steps
      'title': 'Farming Steps',
      'icon': 'steps',
    };
  }

  /// NEW: Parse cost and price information
  static Map<String, dynamic>? _parseCostInfo(String response) {
    final lowerResponse = response.toLowerCase();

    // Check if response contains cost/price keywords
    if (!_containsCostKeywords(lowerResponse)) return null;

    final costData = <String, dynamic>{};
    final items = <Map<String, String>>[];

    // Extract rupee amounts (₹100, Rs 200, 100 rupees)
    final rupeeRegex = RegExp(
      r'(?:₹|rs\.?|rupees?)\s*(\d+(?:,\d{3})*(?:\.\d{2})?)\s*(?:per|\/)?([a-z\s]+)?',
      caseSensitive: false,
    );

    final matches = rupeeRegex.allMatches(response);
    for (final match in matches) {
      final amount = match.group(1);
      final unit = match.group(2)?.trim();

      if (amount != null) {
        // Find context around this price
        final matchIndex = match.start;
        final contextStart = (matchIndex - 50).clamp(0, response.length);
        final contextEnd = (matchIndex + 100).clamp(0, response.length);
        final context = response.substring(contextStart, contextEnd);

        // Extract item name from context
        String itemName = 'Item';
        final itemRegex = RegExp(
          r'([a-z\s]+?)(?:\s+(?:costs?|prices?|₹|rs))',
          caseSensitive: false,
        );
        final itemMatch = itemRegex.firstMatch(context);
        if (itemMatch != null) {
          itemName = itemMatch.group(1)?.trim() ?? 'Item';
        }

        items.add({'item': itemName, 'price': '₹$amount', 'unit': unit ?? ''});
      }
    }

    if (items.isEmpty) return null;

    costData['items'] = items.take(5).toList(); // Limit to 5 items
    costData['title'] = 'Cost Information';
    costData['currency'] = '₹';

    return costData;
  }

  static bool _containsCostKeywords(String response) {
    final keywords = [
      '₹',
      'rupee',
      'rs',
      'cost',
      'price',
      'expensive',
      'cheap',
      'buy',
      'purchase',
    ];
    return keywords.any((keyword) => response.contains(keyword));
  }

  /// NEW: Parse timeline and schedule information
  static Map<String, dynamic>? _parseTimeline(String response) {
    final lowerResponse = response.toLowerCase();

    // Check for time-related keywords
    if (!_containsTimelineKeywords(lowerResponse)) return null;

    final timelineData = <String, dynamic>{};
    final events = <Map<String, String>>[];

    // Extract day-based timelines (1-5 days, day 1, day 2)
    final dayRegex = RegExp(
      r'(?:day|after)\s+(\d+)(?:\s*days?)?[:\s]+([^.!?]+)',
      caseSensitive: false,
    );
    final dayMatches = dayRegex.allMatches(response);
    for (final match in dayMatches) {
      final day = match.group(1);
      final activity = match.group(2)?.trim();
      if (day != null && activity != null) {
        events.add({'time': 'Day $day', 'activity': activity});
      }
    }

    // Extract week-based timelines
    final weekRegex = RegExp(
      r'(?:week|after)\s+(\d+)(?:\s*weeks?)?[:\s]+([^.!?]+)',
      caseSensitive: false,
    );
    final weekMatches = weekRegex.allMatches(response);
    for (final match in weekMatches) {
      final week = match.group(1);
      final activity = match.group(2)?.trim();
      if (week != null && activity != null) {
        events.add({'time': 'Week $week', 'activity': activity});
      }
    }

    // Extract month-based timelines
    final monthRegex = RegExp(
      r'(?:month|after)\s+(\d+)(?:\s*months?)?[:\s]+([^.!?]+)',
      caseSensitive: false,
    );
    final monthMatches = monthRegex.allMatches(response);
    for (final match in monthMatches) {
      final month = match.group(1);
      final activity = match.group(2)?.trim();
      if (month != null && activity != null) {
        events.add({'time': 'Month $month', 'activity': activity});
      }
    }

    // Extract specific month names (January, February, etc.)
    final monthNames = [
      'january',
      'february',
      'march',
      'april',
      'may',
      'june',
      'july',
      'august',
      'september',
      'october',
      'november',
      'december',
    ];
    for (final month in monthNames) {
      if (lowerResponse.contains(month)) {
        final monthRegex = RegExp(
          r'$month[:\ s]+([^.!?]+)',
          caseSensitive: false,
        );
        final match = monthRegex.firstMatch(response);
        if (match != null) {
          final activity = match.group(1)?.trim();
          if (activity != null) {
            events.add({
              'time': month[0].toUpperCase() + month.substring(1),
              'activity': activity,
            });
          }
        }
      }
    }

    if (events.isEmpty) return null;

    timelineData['events'] = events.take(6).toList(); // Limit to 6 events
    timelineData['title'] = 'Timeline';

    return timelineData;
  }

  static bool _containsTimelineKeywords(String response) {
    final keywords = [
      'day',
      'week',
      'month',
      'after',
      'schedule',
      'timeline',
      'january',
      'february',
      'march',
      'april',
      'harvest',
      'sowing',
      'planting',
    ];
    return keywords.any((keyword) => response.contains(keyword));
  }

  /// NEW: Parse comparison data (comparing multiple items)
  static Map<String, dynamic>? _parseComparison(String response) {
    final lowerResponse = response.toLowerCase();

    // Check for comparison keywords
    if (!_containsComparisonKeywords(lowerResponse)) return null;

    // Look for "X vs Y" or "X versus Y" patterns
    final vsRegex = RegExp(
      r'(\w+)\s+(?:vs|versus|compared to)\s+(\w+)',
      caseSensitive: false,
    );
    final vsMatch = vsRegex.firstMatch(response);

    if (vsMatch != null) {
      final item1 = vsMatch.group(1);
      final item2 = vsMatch.group(2);

      if (item1 != null && item2 != null) {
        return {
          'type': 'comparison',
          'item1': item1,
          'item2': item2,
          'title': 'Comparison',
        };
      }
    }

    // Look for better/worse/more/less comparisons
    final comparisonWords = [
      'better',
      'worse',
      'more',
      'less',
      'higher',
      'lower',
      'faster',
      'slower',
    ];

    for (final word in comparisonWords) {
      if (lowerResponse.contains(word)) {
        return {
          'type': 'comparison',
          'hasComparison': true,
          'title': 'Comparison',
        };
      }
    }

    return null;
  }

  static bool _containsComparisonKeywords(String response) {
    final keywords = [
      'vs',
      'versus',
      'compared',
      'comparison',
      'better',
      'worse',
      'difference',
      'advantage',
      'disadvantage',
    ];
    return keywords.any((keyword) => response.contains(keyword));
  }

  /// NEW: Parse equipment/product information (tractors, seeds, fertilizers, machinery, etc.)
  static Map<String, dynamic>? _parseEquipmentData(String response) {
    final lowerResponse = response.toLowerCase();

    // Equipment/product keywords
    final equipmentKeywords = {
      'tractor': ['tractor', 'tractors'],
      'seed': ['seed', 'seeds', 'seedling'],
      'fertilizer': ['fertilizer', 'fertilizers', 'manure', 'compost'],
      'pesticide': ['pesticide', 'insecticide', 'herbicide', 'fungicide'],
      'equipment': ['equipment', 'machinery', 'tools', 'implements'],
      'irrigation': ['irrigation', 'sprinkler', 'drip system', 'pump'],
    };

    String? detectedCategory;
    for (final entry in equipmentKeywords.entries) {
      if (entry.value.any((kw) => lowerResponse.contains(kw))) {
        detectedCategory = entry.key;
        break;
      }
    }

    if (detectedCategory == null) return null;

    // Extract product names/models (looking for capitalized words or numbers)
    final productRegex = RegExp(
      r'([A-Z][a-z]+ ?\d*|(?:model|type) ?[\w-]+)',
      multiLine: true,
    );
    final products = productRegex
        .allMatches(response)
        .map((m) => m.group(0))
        .where((p) => p != null && p.length > 2)
        .toList();

    // Extract prices (₹, Rs, INR)
    final priceRegex = RegExp(
      r'(?:₹|Rs\.?|INR)\s*(\d+(?:,\d+)*(?:\.\d+)?)\s*(?:lakh|lakhs|thousand|crore)?',
      caseSensitive: false,
    );
    final prices = priceRegex
        .allMatches(response)
        .map((m) => m.group(0))
        .where((p) => p != null)
        .toList();

    return {
      'category': detectedCategory,
      'products': products.isNotEmpty ? products : null,
      'prices': prices.isNotEmpty ? prices : null,
      'hasProductInfo': products.isNotEmpty || prices.isNotEmpty,
    };
  }

  /// NEW: Parse nearby locations (stores, showrooms, dealers, markets)
  static Map<String, dynamic>? _parseNearbyLocations(String response) {
    final lowerResponse = response.toLowerCase();

    // Location keywords
    final locationKeywords = [
      'near',
      'nearby',
      'closest',
      'location',
      'address',
      'shop',
      'store',
      'showroom',
      'dealer',
      'market',
      'vendor',
      'supplier',
      'outlet',
      'center',
      'available at',
      'buy from',
      'purchase from',
    ];

    if (!locationKeywords.any((kw) => lowerResponse.contains(kw))) {
      return null;
    }

    // Determine location type
    String locationType = 'store';
    if (lowerResponse.contains('showroom')) {
      locationType = 'showroom';
    } else if (lowerResponse.contains('dealer')) {
      locationType = 'dealer';
    } else if (lowerResponse.contains('market')) {
      locationType = 'market';
    }

    return {
      'hasLocationRequest': true,
      'locationType': locationType,
      'needsGPS': true, // Signal that we need user's location
    };
  }
}
