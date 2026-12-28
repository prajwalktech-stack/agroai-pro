import 'dart:developer' as developer;
import 'package:google_generative_ai/google_generative_ai.dart';
import '/config/api_keys.dart';

/// Service to generate AI-powered crop suggestions based on selected crops
class CropSuggestionsService {
  static String get _apiKey => ApiKeys.gemini;
  late final GenerativeModel _model;

  CropSuggestionsService() {
    _model = GenerativeModel(
      model: 'gemini-2.0-flash-exp',
      apiKey: _apiKey,
      generationConfig: GenerationConfig(
        temperature: 0.7,
        topK: 40,
        topP: 0.95,
        maxOutputTokens: 1024,
      ),
    );
  }

  /// Generate crop-specific suggestions
  /// Returns a list of suggestion objects with icon, title, description
  /// [language] should be language code: 'en', 'hi', 'kn', 'te', 'ta'
  Future<List<CropSuggestion>> generateSuggestions(
    List<String> selectedCrops, {
    String language = 'en',
  }) async {
    if (selectedCrops.isEmpty) {
      return _getDefaultSuggestions();
    }

    try {
      final cropList = selectedCrops.join(', ');

      // Map language codes to readable names
      final languageMap = {
        'en': 'English',
        'hi': 'Hindi',
        'kn': 'Kannada',
        'te': 'Telugu',
        'ta': 'Tamil',
      };
      final languageName = languageMap[language] ?? 'English';

      final prompt =
          '''
You are an expert agricultural advisor. The farmer has selected these crops: $cropList

IMPORTANT: Generate your response in $languageName language. All titles and descriptions must be in $languageName.

Generate exactly 5 practical, actionable suggestions for this farmer. For each suggestion, provide:
1. A specific category (one of: Planting, Irrigation, Fertilizer, Pest_Control, Harvesting, Marketing, Weather_Care, Soil_Health)
2. A short title in $languageName (max 8 words)
3. A brief description in $languageName (max 20 words)

Format your response as a JSON array with this structure:
[
  {
    "category": "Irrigation",
    "title": "Optimize water usage for rice paddies",
    "description": "Maintain 2-3 inches water level during vegetative stage to maximize yield"
  }
]

Keep suggestions specific to the crops mentioned. Make them actionable and practical.
Remember: RESPOND IN $languageName LANGUAGE ONLY.
''';

      final response = await _model.generateContent([Content.text(prompt)]);
      final text = response.text ?? '';

      // Parse JSON response
      final suggestions = _parseAiResponse(text);
      if (suggestions.isNotEmpty) {
        return suggestions;
      }
    } catch (e) {
      developer.log('Error generating crop suggestions: $e');
    }

    // Fallback to default suggestions
    return _getDefaultSuggestions();
  }

  List<CropSuggestion> _parseAiResponse(String response) {
    try {
      // Extract JSON from markdown code blocks if present
      String jsonText = response.trim();
      if (jsonText.contains('```json')) {
        final start = jsonText.indexOf('```json') + 7;
        final end = jsonText.lastIndexOf('```');
        if (start > 7 && end > start) {
          jsonText = jsonText.substring(start, end).trim();
        }
      } else if (jsonText.contains('```')) {
        final start = jsonText.indexOf('```') + 3;
        final end = jsonText.lastIndexOf('```');
        if (start > 3 && end > start) {
          jsonText = jsonText.substring(start, end).trim();
        }
      }

      // Try to find JSON array in the text
      final arrayStart = jsonText.indexOf('[');
      final arrayEnd = jsonText.lastIndexOf(']');
      if (arrayStart >= 0 && arrayEnd > arrayStart) {
        jsonText = jsonText.substring(arrayStart, arrayEnd + 1);
      }

      // Parse JSON manually to avoid import issues
      final suggestions = <CropSuggestion>[];
      final items = _extractJsonItems(jsonText);

      for (final item in items) {
        final category = _extractJsonValue(item, 'category') ?? 'General';
        final title = _extractJsonValue(item, 'title') ?? 'Tip';
        final description = _extractJsonValue(item, 'description') ?? '';

        suggestions.add(
          CropSuggestion(
            category: _normalizeCategoryName(category),
            title: title,
            description: description,
          ),
        );
      }

      return suggestions;
    } catch (e) {
      developer.log('Error parsing AI response: $e');
      return [];
    }
  }

  List<String> _extractJsonItems(String jsonArray) {
    final items = <String>[];
    int braceCount = 0;
    int startIndex = -1;

    for (int i = 0; i < jsonArray.length; i++) {
      if (jsonArray[i] == '{') {
        if (braceCount == 0) startIndex = i;
        braceCount++;
      } else if (jsonArray[i] == '}') {
        braceCount--;
        if (braceCount == 0 && startIndex >= 0) {
          items.add(jsonArray.substring(startIndex, i + 1));
          startIndex = -1;
        }
      }
    }

    return items;
  }

  String? _extractJsonValue(String json, String key) {
    final pattern = '"$key"\\s*:\\s*"([^"]*)"';
    final regex = RegExp(pattern);
    final match = regex.firstMatch(json);
    return match?.group(1);
  }

  SuggestionCategory _normalizeCategoryName(String category) {
    final normalized = category
        .toLowerCase()
        .replaceAll('_', '')
        .replaceAll(' ', '');

    if (normalized.contains('plant')) return SuggestionCategory.planting;
    if (normalized.contains('irrigat') || normalized.contains('water')) {
      return SuggestionCategory.irrigation;
    }
    if (normalized.contains('fertil') || normalized.contains('nutrient')) {
      return SuggestionCategory.fertilizer;
    }
    if (normalized.contains('pest') || normalized.contains('disease')) {
      return SuggestionCategory.pestControl;
    }
    if (normalized.contains('harvest')) return SuggestionCategory.harvesting;
    if (normalized.contains('market') || normalized.contains('price')) {
      return SuggestionCategory.marketing;
    }
    if (normalized.contains('weather') || normalized.contains('climate')) {
      return SuggestionCategory.weatherCare;
    }
    if (normalized.contains('soil')) return SuggestionCategory.soilHealth;

    return SuggestionCategory.general;
  }

  List<CropSuggestion> _getDefaultSuggestions() {
    return [
      CropSuggestion(
        category: SuggestionCategory.planting,
        title: 'Check soil health before planting',
        description:
            'Test pH levels and nutrient content for optimal crop selection',
      ),
      CropSuggestion(
        category: SuggestionCategory.irrigation,
        title: 'Install drip irrigation system',
        description:
            'Save up to 60% water while improving crop yield significantly',
      ),
      CropSuggestion(
        category: SuggestionCategory.pestControl,
        title: 'Use integrated pest management',
        description:
            'Combine biological controls with minimal pesticide use for safety',
      ),
      CropSuggestion(
        category: SuggestionCategory.marketing,
        title: 'Connect with local buyers',
        description:
            'Join farmer cooperatives to get better prices for your produce',
      ),
      CropSuggestion(
        category: SuggestionCategory.weatherCare,
        title: 'Monitor weather forecasts daily',
        description:
            'Plan irrigation and spraying activities based on upcoming conditions',
      ),
    ];
  }
}

/// Suggestion categories with associated icons and colors
enum SuggestionCategory {
  planting,
  irrigation,
  fertilizer,
  pestControl,
  harvesting,
  marketing,
  weatherCare,
  soilHealth,
  general,
}

/// Extension to get UI properties for each category
extension SuggestionCategoryExtension on SuggestionCategory {
  String get icon {
    switch (this) {
      case SuggestionCategory.planting:
        return '🌱';
      case SuggestionCategory.irrigation:
        return '💧';
      case SuggestionCategory.fertilizer:
        return '🧪';
      case SuggestionCategory.pestControl:
        return '🐛';
      case SuggestionCategory.harvesting:
        return '🌾';
      case SuggestionCategory.marketing:
        return '💰';
      case SuggestionCategory.weatherCare:
        return '🌤️';
      case SuggestionCategory.soilHealth:
        return '🌍';
      case SuggestionCategory.general:
        return '💡';
    }
  }

  String get colorHex {
    switch (this) {
      case SuggestionCategory.planting:
        return '#4CAF50';
      case SuggestionCategory.irrigation:
        return '#2196F3';
      case SuggestionCategory.fertilizer:
        return '#9C27B0';
      case SuggestionCategory.pestControl:
        return '#FF5722';
      case SuggestionCategory.harvesting:
        return '#FF9800';
      case SuggestionCategory.marketing:
        return '#4CAF50';
      case SuggestionCategory.weatherCare:
        return '#03A9F4';
      case SuggestionCategory.soilHealth:
        return '#795548';
      case SuggestionCategory.general:
        return '#607D8B';
    }
  }
}

/// Crop suggestion model
class CropSuggestion {
  final SuggestionCategory category;
  final String title;
  final String description;

  CropSuggestion({
    required this.category,
    required this.title,
    required this.description,
  });
}
