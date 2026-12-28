import 'package:google_generative_ai/google_generative_ai.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '/services/config.dart';

/// AI Service for Resource Calculator features
/// Provides intelligent recommendations for soil, fertilizer, budget, and garden layout
class ResourceCalculatorAIService {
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
    return '\n\nIMPORTANT: Respond in $_userLanguageName language only. Provide all recommendations, tips, and advice in $_userLanguageName. Keep prices in INR.\n';
  }

  static GenerativeModel _getModel() {
    if (_model != null) return _model!;

    final apiKey = AppConfig.genAiApiKey;
    if (apiKey.isEmpty) {
      throw Exception('Gemini API key not configured');
    }

    // Try models in priority order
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

  /// Get AI-powered soil recommendation
  static Future<String> getSoilRecommendation({
    required String plantType,
    required String gardenType,
    required double area,
    required String climate,
    required String currentSoilType,
  }) async {
    try {
      await _loadUserLanguage();
      final model = _getModel();
      final languageInstruction = _getLanguageInstruction();
      final prompt =
          '''
You are an expert agricultural soil consultant. Provide a detailed soil recommendation.$languageInstruction

**Garden Details:**
- Plant Type: $plantType
- Garden Type: $gardenType
- Area: $area sq ft
- Climate: $climate
- Current Soil: $currentSoilType

Provide:
1. **Best Soil Mix** (2-3 sentences about the ideal composition)
2. **pH Requirements** (specific range with explanation)
3. **Amendments Needed** (specific products and quantities in INR)
4. **Drainage Tips** (1-2 practical tips)
5. **Cost Optimization** (1 money-saving tip)

Keep it concise, practical, and focused on Indian gardening context. Use INR for prices.
''';

      final content = [Content.text(prompt)];
      final response = await model.generateContent(content);
      return response.text ?? 'Unable to generate soil recommendation';
    } catch (e) {
      return 'Error: Unable to get AI recommendation. Please check your internet connection.';
    }
  }

  /// Get smart fertilizer timing and application advice
  static Future<String> getFertilizerTiming({
    required String plantType,
    required String growthStage,
    required double area,
    required String season,
    required Map<String, double> npkNeeds,
  }) async {
    try {
      await _loadUserLanguage();
      final model = _getModel();
      final languageInstruction = _getLanguageInstruction();
      final prompt =
          '''
You are an expert in plant nutrition and fertilizer management. Provide smart fertilizer advice.$languageInstruction

**Details:**
- Plant: $plantType
- Growth Stage: $growthStage
- Area: $area sq ft
- Season: $season
- NPK Needs: N=${npkNeeds['N']}lbs, P=${npkNeeds['P']}lbs, K=${npkNeeds['K']}lbs

Provide:
1. **Best Application Time** (specific time of day and frequency)
2. **Application Method** (how to apply for best absorption)
3. **Organic Alternatives** (2-3 Indian-available organic options with NPK values)
4. **Timing Schedule** (week-by-week schedule for this growth stage)
5. **Warning Signs** (what to watch for with over/under-fertilization)

Be specific, practical, and focused on Indian gardening. Use INR for prices if mentioning products.
''';

      final content = [Content.text(prompt)];
      final response = await model.generateContent(content);
      return response.text ?? 'Unable to generate fertilizer timing advice';
    } catch (e) {
      return 'Error: Unable to get AI recommendation. Please check your internet connection.';
    }
  }

  /// Optimize budget with AI-powered cost-saving recommendations
  static Future<String> optimizeBudget({
    required String gardenType,
    required int numPlants,
    required double totalCost,
    required Map<String, double> breakdown,
    required String experienceLevel,
  }) async {
    try {
      await _loadUserLanguage();
      final model = _getModel();
      final languageInstruction = _getLanguageInstruction();
      final breakdownStr = breakdown.entries
          .map((e) => '${e.key}: ₹${e.value}')
          .join(', ');
      final prompt =
          '''
You are a budget-conscious gardening expert. Help optimize this garden budget.$languageInstruction

**Budget Details:**
- Garden Type: $gardenType
- Number of Plants: $numPlants
- Total Cost: ₹$totalCost
- Breakdown: $breakdownStr
- Experience Level: $experienceLevel

Provide:
1. **Biggest Savings Opportunity** (which item to reduce and how)
2. **DIY Alternatives** (2-3 things they can make themselves with cost savings)
3. **Phased Approach** (what to buy now vs later, with prioritization)
4. **Money-Saving Timeline** (how much they could save over 6 months)
5. **Free Resources** (2-3 free/cheap alternatives in Indian context)

Focus on practical, achievable savings for Indian gardeners. All costs in INR.
''';

      final content = [Content.text(prompt)];
      final response = await model.generateContent(content);
      return response.text ?? 'Unable to generate budget optimization';
    } catch (e) {
      return 'Error: Unable to get AI recommendation. Please check your internet connection.';
    }
  }

  /// Optimize garden bed layout with companion planting and efficiency
  static Future<String> optimizeGardenLayout({
    required double length,
    required double width,
    required String selectedPlant,
    required int calculatedPlants,
    required String sunlightPattern,
    required String accessSide,
  }) async {
    try {
      await _loadUserLanguage();
      final model = _getModel();
      final languageInstruction = _getLanguageInstruction();
      final prompt =
          '''
You are a garden layout optimization expert. Create the perfect layout plan.$languageInstruction

**Bed Details:**
- Dimensions: $length" x $width"
- Main Plant: $selectedPlant
- Calculated Capacity: $calculatedPlants plants
- Sunlight: $sunlightPattern
- Access: $accessSide side

Provide:
1. **Optimal Layout Pattern** (row arrangement, spacing optimization)
2. **Companion Plants** (3-4 specific plants to interplant with quantities)
3. **Succession Planting** (what to plant when for continuous harvest)
4. **Space Maximization** (vertical growing or intercropping tips)
5. **Access Path** (how to arrange for easy maintenance)

Be specific with measurements and plant quantities. Focus on Indian gardening.
''';

      final content = [Content.text(prompt)];
      final response = await model.generateContent(content);
      return response.text ?? 'Unable to generate layout optimization';
    } catch (e) {
      return 'Error: Unable to get AI recommendation. Please check your internet connection.';
    }
  }

  /// Get personalized watering schedule with weather integration
  static Future<String> getPersonalizedWateringSchedule({
    required String plantType,
    required double area,
    required String season,
    required double weeklyGallons,
    required String soilType,
    required String containerOrGround,
    String? weatherCondition,
    double? expectedRainInches,
  }) async {
    try {
      await _loadUserLanguage();
      final model = _getModel();
      final languageInstruction = _getLanguageInstruction();
      final weatherInfo = weatherCondition != null
          ? 'Weather: $weatherCondition, Expected Rain: ${expectedRainInches?.toStringAsFixed(1)}"'
          : 'No weather data available';

      final prompt =
          '''
You are a precision watering expert. Create a personalized watering schedule.$languageInstruction

**Garden Details:**
- Plant Type: $plantType
- Area: $area sq ft
- Season: $season
- Weekly Need: $weeklyGallons gallons
- Soil Type: $soilType
- Growing In: $containerOrGround
- $weatherInfo

Provide:
1. **This Week's Schedule** (specific days and times to water)
2. **Amount Per Session** (gallons per watering with measurement tips)
3. **Adjustment Factors** (how to adjust based on plant response)
4. **Water-Saving Techniques** (2-3 practical methods to reduce water use)
5. **Warning Signs** (signs of over/under watering specific to this plant)

Be precise, practical, and consider Indian climate conditions.
''';

      final content = [Content.text(prompt)];
      final response = await model.generateContent(content);
      return response.text ?? 'Unable to generate watering schedule';
    } catch (e) {
      return 'Error: Unable to get AI recommendation. Please check your internet connection.';
    }
  }

  /// Troubleshoot garden resource issues
  static Future<String> troubleshootGardenIssue({
    required String issue,
    required String calculatorType,
    required Map<String, dynamic> context,
  }) async {
    try {
      await _loadUserLanguage();
      final model = _getModel();
      final languageInstruction = _getLanguageInstruction();
      final contextStr = context.entries
          .map((e) => '${e.key}: ${e.value}')
          .join(', ');

      final prompt =
          '''
You are a garden troubleshooting expert. Help solve this issue.$languageInstruction

**Problem:**
$issue

**Calculator Type:** $calculatorType
**Context:** $contextStr

Provide:
1. **Root Cause** (what's likely causing this issue)
2. **Immediate Fix** (what to do right now)
3. **Long-term Solution** (prevent it from happening again)
4. **Related Issues** (what else to check)
5. **Success Indicators** (how to know it's fixed)

Be specific, actionable, and focused on Indian gardening conditions.
''';

      final content = [Content.text(prompt)];
      final response = await model.generateContent(content);
      return response.text ?? 'Unable to generate troubleshooting advice';
    } catch (e) {
      return 'Error: Unable to get AI recommendation. Please check your internet connection.';
    }
  }

  /// Ask general gardening questions
  static Future<String> askQuestion({
    required String question,
    required String calculatorContext,
  }) async {
    try {
      await _loadUserLanguage();
      final model = _getModel();
      final languageInstruction = _getLanguageInstruction();
      final prompt =
          '''
You are a helpful garden resource planning expert. Answer this question.$languageInstruction

**Context:** Currently using $calculatorContext calculator
**Question:** $question

Provide a clear, practical answer focused on:
- Specific to Indian gardening conditions and available products
- Actionable steps they can take
- Cost estimates in INR if relevant
- Safety and best practices

Keep it concise but thorough (3-5 sentences max).
''';

      final content = [Content.text(prompt)];
      final response = await model.generateContent(content);
      return response.text ?? 'Unable to generate answer';
    } catch (e) {
      return 'Error: Unable to get AI answer. Please check your internet connection.';
    }
  }
}
