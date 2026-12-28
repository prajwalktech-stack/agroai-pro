import 'dart:developer' as developer;

import 'gemini_service.dart';

/// Agricultural Q&A Service
/// Enhanced Gemini AI prompts specifically for agricultural questions
class AgriculturalQAService {
  final GeminiService _farmerAi;
  String? _userCrop;
  String? _userLocation;
  String? _currentSeason;

  AgriculturalQAService({
    required String apiKey,
    String? userCrop,
    String? userLocation,
    String? currentSeason,
  }) : _farmerAi = GeminiService(),
       _userCrop = userCrop,
       _userLocation = userLocation,
       _currentSeason = currentSeason;

  /// Set user context
  void setUserContext({String? crop, String? location, String? season}) {
    _userCrop = crop ?? _userCrop;
    _userLocation = location ?? _userLocation;
    _currentSeason = season ?? _currentSeason;
  }

  /// Clean AI response by removing markdown formatting while preserving readability
  String _cleanResponse(String response) {
    // Remove all asterisks used for bold/italic in markdown
    String cleaned = response.replaceAll('**', '');
    cleaned = cleaned.replaceAll('*', '');

    // Preserve line breaks but normalize them
    cleaned = cleaned.replaceAll('\r\n', '\n');
    cleaned = cleaned.replaceAll('\r', '\n');

    // Remove excessive line breaks (more than 2)
    cleaned = cleaned.replaceAll(RegExp(r'\n{3,}'), '\n\n');

    // Clean up spacing around punctuation (but preserve line breaks)
    cleaned = cleaned.replaceAllMapped(
      RegExp(r'\s+([.,!?:])'),
      (match) => match.group(1)!,
    );

    // Trim whitespace from each line
    final lines = cleaned.split('\n');
    cleaned = lines.map((line) => line.trim()).join('\n');

    // Trim overall whitespace
    cleaned = cleaned.trim();

    return cleaned;
  }

  /// Get agricultural answer
  Future<String> getAnswer(String question, {String? userLanguage}) async {
    try {
      developer.log('Asking Qwen farmer assistant: $question');

      if (userLanguage != null && userLanguage.isNotEmpty) {
        if (userLanguage.contains('Hindi')) {
          _farmerAi.setLanguage('hi');
        } else if (userLanguage.contains('Kannada')) {
          _farmerAi.setLanguage('kn');
        } else if (userLanguage.contains('Telugu')) {
          _farmerAi.setLanguage('te');
        } else if (userLanguage.contains('Tamil')) {
          _farmerAi.setLanguage('ta');
        } else {
          _farmerAi.setLanguage('en');
        }
      }

      final answer = await _farmerAi.sendTextQuery(question);

      // Clean the response to remove asterisks
      final cleanedAnswer = _cleanResponse(answer);

      developer.log(
        'Qwen response: ${cleanedAnswer.substring(0, cleanedAnswer.length > 100 ? 100 : cleanedAnswer.length)}...',
      );

      return cleanedAnswer;
    } catch (e) {
      developer.log('Error getting AI response: $e');
      // If API key is missing or the network failed, fall back to a helpful guidance message
      return _getFallbackAnswer(question);
    }
  }

  /// Reset chat session (useful for starting fresh conversation)
  void resetChatSession() {
    _farmerAi.clearChat();
    developer.log('Chat session reset');
  }

  /// Get fallback answer for common questions
  String _getFallbackAnswer(String question) {
    final lowerQuestion = question.toLowerCase();

    // Crop disease patterns
    if (lowerQuestion.contains('yellow') && lowerQuestion.contains('leaves')) {
      return '''Yellow leaves can indicate:
1. Nitrogen deficiency - Apply urea (200-250 kg/hectare)
2. Overwatering - Reduce irrigation
3. Fungal infection - Spray fungicide
4. Pest damage - Check for insects

Solution: Apply balanced NPK fertilizer and ensure proper drainage. If persists, consult local agricultural officer.''';
    }

    // Fertilizer questions
    if (lowerQuestion.contains('fertilizer')) {
      return '''For healthy crop growth:
- Basal dose: Apply DAP (100 kg/acre) before sowing
- Top dressing: Urea (50 kg/acre) at 30-40 days
- Organic option: Vermicompost (2-3 tons/acre)
- Micronutrients: Zinc sulfate if deficiency observed

Always test soil pH before application. Cost: ₹800-1500/acre depending on crop.''';
    }

    // Pest management
    if (lowerQuestion.contains('pest') || lowerQuestion.contains('insect')) {
      return '''For pest control:
1. Monitor regularly - Check leaves morning & evening
2. Organic methods: Neem oil spray (5ml/liter water)
3. Chemical: Use recommended pesticides (consult dealer)
4. Biological: Introduce natural predators
5. Crop rotation helps prevent buildup

Always wear protective gear when spraying. Spray early morning or evening.''';
    }

    // Weather-related
    if (lowerQuestion.contains('weather') || lowerQuestion.contains('rain')) {
      return '''Check the Weather Intelligence section in the app for:
- 7-day rainfall forecast
- Temperature trends
- Humidity levels
- Wind speed
- Best days for spraying and irrigation

Plan farming activities based on forecast to save water and optimize yields.''';
    }

    // Market prices
    if (lowerQuestion.contains('price') || lowerQuestion.contains('market')) {
      return '''Check the Marketplace section in the app for:
- Current mandi prices
- Price trends
- Best selling locations
- Government MSP rates

Prices vary by region, quality, and season. Always compare multiple mandis before selling.''';
    }

    // Default response
    return '''I'm here to help with agricultural questions! Ask me about:
- Crop diseases and treatments
- Fertilizer recommendations
- Pest management
- Weather forecasts
- Market prices
- Government schemes
- Best farming practices

You can also use voice commands like:
- "Open crop disease detection"
- "Find fertilizer shop near me"
- "Show government schemes"''';
  }

  /// Quick answer for simple questions
  String getQuickAnswer(String question) {
    final lowerQuestion = question.toLowerCase();

    // Simple greetings
    if (lowerQuestion.contains('hello') ||
        lowerQuestion.contains('hi') ||
        lowerQuestion.contains('hey')) {
      return 'Namaste! I\'m Agro AI, your farming assistant. How can I help you today?';
    }

    // Thank you
    if (lowerQuestion.contains('thank') || lowerQuestion.contains('thanks')) {
      return 'You\'re welcome! Happy farming! 🌾';
    }

    // Help
    if (lowerQuestion == 'help' || lowerQuestion.contains('what can you do')) {
      return '''I can help you with:
🌾 Crop diseases & treatments
💧 Irrigation & fertilizers
🐛 Pest management
🌦️ Weather forecasts
💰 Market prices
🏛️ Government schemes
📱 Voice commands

Just ask your question!''';
    }

    // Return empty for complex questions (will use full AI)
    return '';
  }

  /// Get suggested questions
  static List<String> getSuggestedQuestions() {
    return [
      'Why are my tomato leaves turning yellow?',
      'What fertilizer should I use for wheat?',
      'How do I treat fungal infection?',
      'What\'s the best time to irrigate crops?',
      'How to control aphids naturally?',
      'When should I harvest paddy?',
      'What are government schemes for farmers?',
      'Find fertilizer shop near me',
    ];
  }

  /// Get category-specific questions
  static List<String> getQuestionsForCategory(String category) {
    switch (category.toLowerCase()) {
      case 'diseases':
        return [
          'Why are leaves turning yellow?',
          'How to treat blight disease?',
          'Signs of fungal infection',
          'Prevent leaf spot disease',
        ];

      case 'fertilizers':
        return [
          'Best fertilizer for tomatoes',
          'Organic fertilizer options',
          'When to apply NPK',
          'Micronutrient deficiency symptoms',
        ];

      case 'pests':
        return [
          'How to control aphids?',
          'Natural pest control methods',
          'Identify pest damage',
          'Best time for pesticide spray',
        ];

      case 'weather':
        return [
          'Best time to irrigate',
          'Will it rain this week?',
          'Temperature forecast',
          'When to spray pesticides?',
        ];

      default:
        return getSuggestedQuestions();
    }
  }
}
