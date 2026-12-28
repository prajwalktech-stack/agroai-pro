/// AI Response Parser for Home Gardening
/// Extracts structured data from AI responses
class GardeningAIResponseParser {
  /// Parse response for structured gardening data
  static Map<String, dynamic> parseResponse(String response) {
    final Map<String, dynamic> result = {
      'hasStructuredData': false,
      'visualTypes': <String>[],
    };

    // Parse plant information
    final plantData = _extractPlantInfo(response);
    if (plantData != null) {
      result['plant'] = plantData;
      result['hasStructuredData'] = true;
      (result['visualTypes'] as List).add('plant');
    }

    // Parse pest/disease information
    final pestData = _extractPestInfo(response);
    if (pestData != null) {
      result['pest'] = pestData;
      result['hasStructuredData'] = true;
      (result['visualTypes'] as List).add('pest');
    }

    // Parse care tips
    final tipsData = _extractCareTips(response);
    if (tipsData != null) {
      result['tips'] = tipsData;
      result['hasStructuredData'] = true;
      (result['visualTypes'] as List).add('tips');
    }

    // Parse watering schedule
    final wateringData = _extractWateringSchedule(response);
    if (wateringData != null) {
      result['watering'] = wateringData;
      result['hasStructuredData'] = true;
      (result['visualTypes'] as List).add('watering');
    }

    return result;
  }

  /// Extract plant information from text
  static Map<String, dynamic>? _extractPlantInfo(String text) {
    final plantKeywords = [
      'plant',
      'herb',
      'vegetable',
      'flower',
      'tomato',
      'basil',
      'mint',
      'lettuce',
    ];

    for (final keyword in plantKeywords) {
      if (text.toLowerCase().contains(keyword)) {
        return {
          'name': _capitalizeFirst(keyword),
          'type': _getPlantType(keyword),
          'sunlight': _extractSunlight(text),
          'water': _extractWaterNeeds(text),
          'soil': _extractSoilType(text),
        };
      }
    }

    return null;
  }

  /// Extract pest/disease information
  static Map<String, dynamic>? _extractPestInfo(String text) {
    final pestKeywords = [
      'aphid',
      'pest',
      'disease',
      'fungus',
      'mold',
      'insect',
      'bug',
    ];

    for (final keyword in pestKeywords) {
      if (text.toLowerCase().contains(keyword)) {
        return {
          'name': _capitalizeFirst(keyword),
          'severity': _extractSeverity(text),
          'treatment': _extractTreatment(text),
          'prevention': _extractPrevention(text),
        };
      }
    }

    return null;
  }

  /// Extract care tips
  static List<String>? _extractCareTips(String text) {
    final tips = <String>[];

    // Look for numbered lists
    final numberedRegex = RegExp(r'\d+\.\s*([^\n]+)');
    final numberedMatches = numberedRegex.allMatches(text);

    for (final match in numberedMatches) {
      if (match.group(1) != null) {
        tips.add(match.group(1)!.trim());
      }
    }

    // Look for bullet points
    final bulletRegex = RegExp(r'[-•]\s*([^\n]+)');
    final bulletMatches = bulletRegex.allMatches(text);

    for (final match in bulletMatches) {
      if (match.group(1) != null) {
        tips.add(match.group(1)!.trim());
      }
    }

    return tips.isNotEmpty ? tips : null;
  }

  /// Extract watering schedule
  static Map<String, dynamic>? _extractWateringSchedule(String text) {
    if (text.toLowerCase().contains('water')) {
      return {
        'frequency': _extractWateringFrequency(text),
        'amount': _extractWateringAmount(text),
        'timing': _extractWateringTiming(text),
      };
    }
    return null;
  }

  // Helper methods
  static String _capitalizeFirst(String text) {
    if (text.isEmpty) return text;
    return text[0].toUpperCase() + text.substring(1);
  }

  static String _getPlantType(String keyword) {
    if (['basil', 'mint', 'oregano', 'thyme'].contains(keyword)) {
      return 'Herb';
    } else if (['tomato', 'lettuce', 'cucumber'].contains(keyword)) {
      return 'Vegetable';
    } else if (['rose', 'tulip', 'sunflower'].contains(keyword)) {
      return 'Flower';
    }
    return 'Plant';
  }

  static String _extractSunlight(String text) {
    if (text.toLowerCase().contains('full sun')) return 'Full Sun (6-8 hours)';
    if (text.toLowerCase().contains('partial')) {
      return 'Partial Sun (4-6 hours)';
    }
    if (text.toLowerCase().contains('shade')) return 'Shade (2-4 hours)';
    return 'Varies';
  }

  static String _extractWaterNeeds(String text) {
    if (text.toLowerCase().contains('frequent') ||
        text.toLowerCase().contains('daily')) {
      return 'Frequent (daily)';
    }
    if (text.toLowerCase().contains('moderate')) {
      return 'Moderate (2-3 times/week)';
    }
    if (text.toLowerCase().contains('minimal')) return 'Minimal (once/week)';
    return 'Regular watering';
  }

  static String _extractSoilType(String text) {
    if (text.toLowerCase().contains('well-drain')) return 'Well-draining';
    if (text.toLowerCase().contains('sandy')) return 'Sandy soil';
    if (text.toLowerCase().contains('clay')) return 'Clay soil';
    if (text.toLowerCase().contains('loam')) return 'Loamy soil';
    return 'Quality potting mix';
  }

  static String _extractSeverity(String text) {
    if (text.toLowerCase().contains('severe') ||
        text.toLowerCase().contains('serious')) {
      return 'High';
    }
    if (text.toLowerCase().contains('moderate')) return 'Medium';
    if (text.toLowerCase().contains('minor') ||
        text.toLowerCase().contains('mild')) {
      return 'Low';
    }
    return 'Medium';
  }

  static String _extractTreatment(String text) {
    final treatments = <String>[];

    if (text.toLowerCase().contains('neem oil')) treatments.add('Neem oil');
    if (text.toLowerCase().contains('insecticidal soap')) {
      treatments.add('Insecticidal soap');
    }
    if (text.toLowerCase().contains('prune')) treatments.add('Pruning');
    if (text.toLowerCase().contains('fungicide')) treatments.add('Fungicide');

    return treatments.isEmpty
        ? 'Follow organic methods'
        : treatments.join(', ');
  }

  static String _extractPrevention(String text) {
    final prevention = <String>[];

    if (text.toLowerCase().contains('spacing')) {
      prevention.add('Proper spacing');
    }
    if (text.toLowerCase().contains('circulation')) {
      prevention.add('Good air circulation');
    }
    if (text.toLowerCase().contains('mulch')) prevention.add('Apply mulch');

    return prevention.isEmpty ? 'Regular monitoring' : prevention.join(', ');
  }

  static String _extractWateringFrequency(String text) {
    if (text.toLowerCase().contains('daily')) return 'Daily';
    if (text.toLowerCase().contains('every other day')) {
      return 'Every other day';
    }
    if (text.toLowerCase().contains('twice a week')) return 'Twice a week';
    if (text.toLowerCase().contains('once a week')) return 'Once a week';
    return 'As needed';
  }

  static String _extractWateringAmount(String text) {
    if (text.toLowerCase().contains('deep')) return 'Deep watering';
    if (text.toLowerCase().contains('light')) return 'Light watering';
    if (text.toLowerCase().contains('moderate')) return 'Moderate amount';
    return 'Until moist';
  }

  static String _extractWateringTiming(String text) {
    if (text.toLowerCase().contains('morning')) return 'Early morning';
    if (text.toLowerCase().contains('evening')) return 'Evening';
    if (text.toLowerCase().contains('avoid midday')) return 'Avoid midday';
    return 'Best in morning';
  }

  /// Enhance prompt for structured data
  static String enhancePromptForStructuredData(String originalPrompt) {
    return '''$originalPrompt

IMPORTANT: When discussing plants, please format your response to include:
- **Plant Name**: Clear identification
- **Type**: Herb/Vegetable/Flower
- **Sunlight**: Sun requirements (Full Sun/Partial/Shade)
- **Water**: Watering frequency
- **Soil**: Soil type preference

For pest or disease issues:
- **Issue Name**: Specific pest or disease
- **Severity**: Low/Medium/High
- **Treatment**: Recommended solutions
- **Prevention**: How to prevent in future

For care tips, use numbered lists or bullet points for clarity.''';
  }
}
