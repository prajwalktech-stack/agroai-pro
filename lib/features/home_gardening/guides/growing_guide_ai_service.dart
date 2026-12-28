import 'package:google_generative_ai/google_generative_ai.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '/services/config.dart';

/// AI Service for Growing Guides features
/// Generates personalized guides, tips, and answers gardening questions
class GrowingGuideAIService {
  static GenerativeModel? _model;
  static String _userLanguage = 'en';
  static String _userLanguageName = 'English';
  static bool _languageLoaded = false;

  /// Load user's selected language
  static Future<void> _loadUserLanguage() async {
    if (_languageLoaded) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      _userLanguage = prefs.getString('selected_language') ?? 'en';
      final languageNames = {
        'en': 'English',
        'hi': 'Hindi',
        'kn': 'Kannada',
        'te': 'Telugu',
        'ta': 'Tamil',
      };
      _userLanguageName = languageNames[_userLanguage] ?? 'English';
      _languageLoaded = true;
    } catch (e) {
      _userLanguage = 'en';
      _userLanguageName = 'English';
    }
  }

  /// Get language instruction for AI prompts
  static String _getLanguageInstruction() {
    if (_userLanguage == 'en') return '';
    return '\n\nIMPORTANT: Respond in $_userLanguageName language only. Provide all guide content, steps, tips, and advice in $_userLanguageName. Keep JSON keys in English.\n';
  }

  static GenerativeModel _getModel() {
    if (_model != null) return _model!;

    final apiKey = AppConfig.genAiApiKey;
    if (apiKey.isEmpty) {
      throw Exception('Gemini API key not configured');
    }

    final modelNames = [
      'gemini-2.0-flash-exp',
      'gemini-2.0-flash',
      'gemini-1.5-pro-latest',
      'gemini-1.5-pro',
      'gemini-pro',
    ];

    for (final modelName in modelNames) {
      try {
        _model = GenerativeModel(
          model: modelName,
          apiKey: apiKey,
          generationConfig: GenerationConfig(
            temperature: 0.7,
            topK: 40,
            topP: 0.95,
            maxOutputTokens: 2048,
          ),
        );
        return _model!;
      } catch (e) {
        continue;
      }
    }

    throw Exception('No available Gemini model found');
  }

  /// Generate a custom growing guide based on user inputs
  static Future<Map<String, dynamic>> generateCustomGuide({
    required String plantName,
    required String experienceLevel,
    required String climate,
    required String gardenType,
    String? specificGoal,
  }) async {
    try {
      await _loadUserLanguage();
      final model = _getModel();
      final languageInstruction = _getLanguageInstruction();
      final prompt =
          '''
You are an expert gardening instructor. Create a comprehensive growing guide.$languageInstruction

**User Details:**
- Plant: $plantName
- Experience: $experienceLevel
- Climate: $climate
- Garden Type: $gardenType
${specificGoal != null ? '- Goal: $specificGoal' : ''}

Create a detailed guide with:

**Title:** (catchy 4-6 word title)

**Difficulty:** (Beginner/Intermediate/Advanced)

**Duration:** (estimated time like "30 min", "2 hours", "Ongoing")

**Category:** (Planting/Care/Harvesting/Pest Control)

**Steps:** (8-12 detailed, actionable steps)

**Pro Tips:** (4-6 expert tips specific to their experience level and climate)

**Common Mistakes:** (3-5 mistakes to avoid)

**Success Indicators:** (3-4 signs their plant is thriving)

Format as JSON with keys: title, difficulty, duration, category, steps (array), tips (array), mistakes (array), successIndicators (array).

Focus on Indian climate conditions, locally available materials (with INR prices), and practical advice.
''';

      final content = [Content.text(prompt)];
      final response = await model.generateContent(content);
      final text = response.text ?? '';

      // Extract JSON from response
      final jsonMatch = RegExp(r'\{[\s\S]*\}').firstMatch(text);
      if (jsonMatch != null) {
        try {
          final jsonStr = jsonMatch.group(0)!;
          return {'success': true, 'guide': jsonStr};
        } catch (e) {
          return {'success': false, 'error': 'Failed to parse guide'};
        }
      }

      return {'success': false, 'error': 'Invalid response format'};
    } catch (e) {
      return {'success': false, 'error': 'Error generating guide: $e'};
    }
  }

  /// Get personalized tips for a specific guide
  static Future<String> getPersonalizedTips({
    required String guideTitle,
    required String guideCategory,
    required String userLocation,
    required String season,
    required String experienceLevel,
  }) async {
    try {
      await _loadUserLanguage();
      final model = _getModel();
      final languageInstruction = _getLanguageInstruction();
      final prompt =
          '''
You are a personalized gardening advisor. Provide customized tips for this guide.$languageInstruction

**Guide:** $guideTitle
**Category:** $guideCategory
**User Location:** $userLocation
**Current Season:** $season
**Experience:** $experienceLevel

Provide 5-7 personalized tips that:
1. Account for current season and local climate
2. Match their experience level
3. Include specific timing (time of day, moon phase if relevant)
4. Reference locally available products in India
5. Give practical, actionable advice

Format each tip starting with an emoji, then the tip. Keep tips concise (2-3 sentences each).
Focus on what they should do THIS WEEK for best results.
''';

      final content = [Content.text(prompt)];
      final response = await model.generateContent(content);
      return response.text ?? 'Unable to generate personalized tips';
    } catch (e) {
      return 'Error: Unable to get personalized tips. Please check your internet connection.';
    }
  }

  /// Troubleshoot common problems
  static Future<String> troubleshootProblem({
    required String plantName,
    required String problem,
    required String guideCategory,
  }) async {
    try {
      await _loadUserLanguage();
      final model = _getModel();
      final languageInstruction = _getLanguageInstruction();
      final prompt =
          '''
You are a plant doctor. Help diagnose and solve this gardening problem.$languageInstruction

**Plant:** $plantName
**Issue:** $problem
**Related to:** $guideCategory

Provide:

**🔍 Diagnosis** (What's likely causing this - 2-3 sentences)

**⚡ Immediate Action** (What to do RIGHT NOW - 3-4 bullet points)

**🌱 Long-term Solution** (How to prevent this - 3-4 bullet points)

**💊 Organic Treatments** (2-3 specific treatments available in India with INR prices)

**⚠️ Warning Signs** (When to take more drastic action)

Keep advice practical and specific to Indian gardening conditions.
''';

      final content = [Content.text(prompt)];
      final response = await model.generateContent(content);
      return response.text ?? 'Unable to diagnose problem';
    } catch (e) {
      return 'Error: Unable to get troubleshooting advice. Please check your internet connection.';
    }
  }

  /// Enhance existing guide with AI insights
  static Future<String> enhanceGuide({
    required String guideTitle,
    required List<String> existingSteps,
    required String difficulty,
  }) async {
    try {
      await _loadUserLanguage();
      final model = _getModel();
      final languageInstruction = _getLanguageInstruction();
      final stepsStr = existingSteps
          .asMap()
          .entries
          .map((e) => '${e.key + 1}. ${e.value}')
          .join('\n');

      final prompt =
          '''
You are a master gardener. Enhance this existing guide with advanced insights.$languageInstruction

**Guide:** $guideTitle
**Difficulty:** $difficulty

**Current Steps:**
$stepsStr

Provide:

**🎯 Optimization Tips** (How to do each step MORE efficiently - 3-4 tips)

**🌟 Advanced Techniques** (For experienced gardeners - 3-4 techniques)

**📅 Timing Secrets** (Best times for each critical step - moon phases, seasons)

**🛠️ Tool Recommendations** (Specific tools available in India that make this easier)

**💰 Budget Hacks** (How to do this cheaper without sacrificing quality)

Keep recommendations specific, practical, and focused on Indian gardening context.
''';

      final content = [Content.text(prompt)];
      final response = await model.generateContent(content);
      return response.text ?? 'Unable to enhance guide';
    } catch (e) {
      return 'Error: Unable to enhance guide. Please check your internet connection.';
    }
  }

  /// Answer specific gardening questions
  static Future<String> askQuestion({
    required String question,
    String? relatedGuide,
  }) async {
    try {
      final model = _getModel();
      final context = relatedGuide != null
          ? '\n**Related Guide:** $relatedGuide'
          : '';

      final prompt =
          '''
You are a knowledgeable gardening expert. Answer this question clearly and practically.$context

**Question:** $question

Provide:
- Direct answer to their question (2-3 sentences)
- Practical steps if applicable (numbered list)
- Specific recommendations for Indian climate
- Any relevant warnings or tips

Keep it concise but thorough. Use emojis to make it friendly and easy to scan.
''';

      final content = [Content.text(prompt)];
      final response = await model.generateContent(content);
      return response.text ?? 'Unable to answer question';
    } catch (e) {
      return 'Error: Unable to get answer. Please check your internet connection.';
    }
  }

  /// Get seasonal recommendations
  static Future<String> getSeasonalRecommendations({
    required String season,
    required String climate,
    required String gardenType,
  }) async {
    try {
      final model = _getModel();
      final prompt =
          '''
You are a seasonal gardening expert for India. Provide recommendations for this season.

**Season:** $season
**Climate:** $climate
**Garden Type:** $gardenType

Provide:

**🌱 Top 5 Plants to Start NOW**
(List with brief reason why and expected harvest time)

**🛠️ Essential Tasks This Month**
(5-7 specific maintenance tasks)

**⚠️ Common Issues to Watch For**
(3-4 seasonal problems and prevention)

**💡 Seasonal Pro Tips**
(4-5 insider tips for this exact season in Indian climate)

**📅 Next Month Preview**
(What to prepare for coming month)

Be specific, actionable, and focused on Indian gardening context with INR prices where relevant.
''';

      final content = [Content.text(prompt)];
      final response = await model.generateContent(content);
      return response.text ?? 'Unable to get seasonal recommendations';
    } catch (e) {
      return 'Error: Unable to get recommendations. Please check your internet connection.';
    }
  }
}
