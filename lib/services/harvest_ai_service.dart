import 'dart:convert';
import 'package:google_generative_ai/google_generative_ai.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'config.dart';

/// AI-powered harvest management service using Gemini
class HarvestAIService {
  static GenerativeModel? _model;
  static const List<String> _modelPriority = [
    'gemini-2.0-flash-exp',
    'gemini-2.0-flash',
    'gemini-1.5-pro-latest',
    'gemini-1.5-pro',
    'gemini-pro',
  ];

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
    return '\n\nIMPORTANT: Please respond in $_userLanguageName language only. Provide the entire response including all advice, tips, and content in $_userLanguageName. Keep technical terms in English only when necessary.\n';
  }

  static Future<GenerativeModel> _getModel() async {
    if (_model != null) return _model!;

    for (final modelName in _modelPriority) {
      try {
        _model = GenerativeModel(
          model: modelName,
          apiKey: AppConfig.genAiApiKey,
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

    throw Exception('No available AI model');
  }

  /// Get comprehensive harvest advice for specific plant
  static Future<String> getHarvestAdvice({
    required String plantName,
    required String growthStage,
    String climate = 'Tropical',
    String gardenType = 'Container Garden',
  }) async {
    try {
      await _loadUserLanguage();
      final model = await _getModel();
      final languageInstruction = _getLanguageInstruction();
      final prompt =
          '''
You are an expert harvest advisor for Indian gardeners. Provide comprehensive advice about harvesting $plantName.$languageInstruction

Plant: $plantName
Growth Stage: $growthStage
Climate: $climate
Garden Type: $gardenType

Provide detailed harvest advice:

🕐 **OPTIMAL HARVEST TIMING**
• Best time of day to harvest
• How to identify peak ripeness
• Signs plant is ready

🔧 **HARVESTING TECHNIQUE**
• Proper tools needed
• Step-by-step cutting/picking method
• How to avoid damaging plant

📊 **QUALITY INDICATORS**
• What excellent quality looks like
• Color, size, firmness indicators
• Common defects to avoid

💡 **POST-HARVEST TIPS**
• Immediate handling steps
• Cleaning and preparation
• Curing requirements (if any)

🌱 **PLANT CARE AFTER HARVEST**
• How to encourage continued production
• Fertilizing recommendations
• Pruning advice

⚠️ **COMMON MISTAKES**
• What NOT to do
• Storage errors to avoid
• Quality preservation tips

Use Indian context, INR pricing where relevant, and include emojis for visual appeal.
''';

      final response = await model.generateContent([Content.text(prompt)]);
      return response.text ?? 'Unable to generate harvest advice';
    } catch (e) {
      return 'Error: Unable to get harvest advice. Please check your connection.';
    }
  }

  /// Predict optimal harvest time based on planting date and conditions
  static Future<Map<String, dynamic>> predictOptimalHarvestTime({
    required String plantName,
    required DateTime plantingDate,
    String climate = 'Tropical',
    String soilQuality = 'Good',
    String wateringFrequency = 'Regular',
  }) async {
    try {
      final model = await _getModel();
      final daysSincePlanting = DateTime.now().difference(plantingDate).inDays;

      final prompt =
          '''
Predict optimal harvest time for this plant:

Plant: $plantName
Days since planting: $daysSincePlanting
Planting date: ${plantingDate.toString().split(' ')[0]}
Climate: $climate
Soil quality: $soilQuality
Watering: $wateringFrequency

Provide prediction in JSON format:
{
  "daysUntilHarvest": "estimate in days (number or range like 10-15)",
  "estimatedHarvestDate": "approximate date",
  "readinessIndicators": ["sign1", "sign2", "sign3"],
  "confidence": "high/medium/low",
  "factors": "key factors affecting timing",
  "earlyWarning": "signs if harvesting too early",
  "lateWarning": "signs if harvesting too late",
  "weekByWeekGuide": ["week1 progress", "week2 progress", "week3 progress"]
}

Consider Indian climate patterns. Return only valid JSON, no markdown.
''';

      final response = await model.generateContent([Content.text(prompt)]);
      final text = response.text ?? '';

      // Clean JSON response
      final cleanText = text
          .replaceAll('```json', '')
          .replaceAll('```', '')
          .trim();

      // Parse as dynamic and return as Map
      final dynamic parsed = _parseJson(cleanText);
      if (parsed is Map) {
        return Map<String, dynamic>.from(parsed);
      }

      return {
        'error': 'Unable to parse prediction',
        'daysUntilHarvest': 'Unknown',
        'estimatedHarvestDate': 'Check plant regularly',
      };
    } catch (e) {
      return {'error': 'Prediction error: $e', 'daysUntilHarvest': 'Unknown'};
    }
  }

  /// Analyze factors affecting harvest quality
  static Future<Map<String, dynamic>> analyzeQualityFactors({
    required String plantName,
    required List<Map<String, dynamic>> recentHarvests,
    String climate = 'Tropical',
  }) async {
    try {
      final model = await _getModel();
      final harvestSummary = recentHarvests
          .take(10)
          .map((h) => '${h['quality']}: ${h['amount']} ${h['unit']}')
          .join(', ');

      final prompt =
          '''
Analyze harvest quality for $plantName based on recent data:
$harvestSummary

Climate: $climate

Provide comprehensive quality analysis in JSON format:
{
  "overallTrend": "improving/stable/declining",
  "averageQuality": "quality rating",
  "keyFactors": {
    "positive": ["factor1", "factor2"],
    "negative": ["factor1", "factor2"]
  },
  "recommendations": {
    "immediate": ["action1", "action2", "action3"],
    "longTerm": ["strategy1", "strategy2"]
  },
  "soilHealth": "assessment and advice",
  "wateringAdjustment": "recommendation",
  "fertilizingAdvice": "NPK recommendations with INR pricing",
  "pestIssues": "potential pest/disease indicators",
  "weatherImpact": "how weather affects quality",
  "harvestTiming": "is timing optimal?",
  "yieldOptimization": ["tip1", "tip2", "tip3"]
}

Provide actionable advice for Indian gardeners with INR pricing. Return only valid JSON, no markdown.
''';

      final response = await model.generateContent([Content.text(prompt)]);
      final text = response.text ?? '';

      final cleanText = text
          .replaceAll('```json', '')
          .replaceAll('```', '')
          .trim();

      final dynamic parsed = _parseJson(cleanText);
      if (parsed is Map) {
        return Map<String, dynamic>.from(parsed);
      }

      return {'error': 'Unable to analyze quality factors'};
    } catch (e) {
      return {'error': 'Analysis error: $e'};
    }
  }

  /// Get soil health recommendations based on harvest performance
  static Future<String> getSoilHealthRecommendations({
    required String plantName,
    required String currentYield,
    required String qualityTrend,
    String soilType = 'Loamy',
  }) async {
    try {
      final model = await _getModel();
      final prompt =
          '''
You are a soil health expert. Analyze soil health based on harvest performance:

Plant: $plantName
Current yield: $currentYield
Quality trend: $qualityTrend
Soil type: $soilType

Provide detailed soil health recommendations:

🌍 **SOIL ASSESSMENT**
• Current soil health indicators
• Nutrient deficiency signs
• pH level recommendations

🌱 **IMPROVEMENT PLAN**
• Organic amendments (compost, manure, etc.)
• Specific fertilizers with NPK ratios and INR pricing
• Application schedule and quantities

💧 **MOISTURE MANAGEMENT**
• Optimal watering schedule
• Mulching recommendations
• Drainage improvements

🦠 **BIOLOGICAL HEALTH**
• Beneficial microorganisms
• Vermicomposting benefits
• Crop rotation suggestions

🧪 **TESTING & MONITORING**
• DIY soil tests you can do at home
• Professional testing options in India (with cost)
• Key indicators to watch

📅 **MAINTENANCE SCHEDULE**
• Weekly tasks
• Monthly soil care
• Seasonal adjustments

💰 **COST-EFFECTIVE SOLUTIONS**
• Free/low-cost organic options
• Kitchen waste utilization
• Natural soil conditioners

Use Indian context, suggest products available in India with INR pricing, and include emojis.
''';

      final response = await model.generateContent([Content.text(prompt)]);
      return response.text ?? 'Unable to generate soil recommendations';
    } catch (e) {
      return 'Error: Unable to get soil recommendations. Please check your connection.';
    }
  }

  /// Get preservation guide for harvested produce
  static Future<Map<String, dynamic>> getPreservationGuide({
    required String plantName,
    required String amount,
    required String unit,
  }) async {
    try {
      final model = await _getModel();
      final prompt =
          '''
Provide comprehensive preservation guide for freshly harvested $plantName ($amount $unit).

Generate detailed preservation methods in JSON format:
{
  "immediateSteps": ["step1", "step2", "step3"],
  "shortTermStorage": {
    "method": "storage method",
    "temperature": "optimal temp",
    "humidity": "humidity level",
    "duration": "how long it lasts",
    "container": "best container type"
  },
  "longTermPreservation": [
    {
      "method": "freezing/canning/drying/pickling",
      "difficulty": "easy/medium/hard",
      "shelfLife": "duration",
      "steps": ["step1", "step2", "step3"],
      "equipment": ["item1", "item2"],
      "costEstimate": "INR range",
      "tips": ["tip1", "tip2"]
    }
  ],
  "recipes": [
    {
      "name": "recipe name",
      "type": "preserve/sauce/pickle",
      "shelfLife": "duration",
      "quickSteps": ["step1", "step2", "step3"]
    }
  ],
  "qualityMaintenance": ["tip1", "tip2", "tip3"],
  "commonMistakes": ["mistake1", "mistake2"],
  "indianMethods": "traditional Indian preservation techniques",
  "seasonalTips": "preservation advice for Indian climate",
  "wasteReduction": "how to use every part of the harvest"
}

Include traditional Indian methods, INR costs, and climate-appropriate advice. Return only valid JSON, no markdown.
''';

      final response = await model.generateContent([Content.text(prompt)]);
      final text = response.text ?? '';

      final cleanText = text
          .replaceAll('```json', '')
          .replaceAll('```', '')
          .trim();

      final dynamic parsed = _parseJson(cleanText);
      if (parsed is Map) {
        return Map<String, dynamic>.from(parsed);
      }

      return {'error': 'Unable to generate preservation guide'};
    } catch (e) {
      return {'error': 'Guide generation error: $e'};
    }
  }

  /// Troubleshoot harvest issues
  static Future<String> troubleshootHarvestIssue({
    required String issue,
    required String plantName,
    String additionalContext = '',
  }) async {
    try {
      final model = await _getModel();
      final prompt =
          '''
You are a harvest troubleshooting expert. Help diagnose and solve this issue:

Plant: $plantName
Issue: $issue
Additional context: $additionalContext

Provide comprehensive troubleshooting guide:

🔍 **DIAGNOSIS**
• Likely causes of the problem
• How to confirm the diagnosis
• Severity assessment

⚠️ **IMMEDIATE ACTIONS**
• What to do RIGHT NOW
• Emergency interventions
• Damage control steps

🛠️ **SHORT-TERM SOLUTIONS**
• Fixes for this harvest cycle
• Quick adjustments
• Temporary remedies

🌱 **LONG-TERM PREVENTION**
• Root cause solutions
• Cultural practice changes
• Soil/nutrient improvements

💊 **TREATMENT OPTIONS**
• Organic solutions (preferred)
• Chemical options (if necessary) with INR pricing
• DIY remedies using kitchen ingredients

📊 **MONITORING**
• What to watch for improvement
• Red flags indicating worsening
• Success indicators

💡 **EXPERT TIPS**
• Pro techniques
• Common mistakes to avoid
• Indian gardening wisdom

Include Indian context, affordable solutions with INR pricing, and organic-first approach. Use emojis.
''';

      final response = await model.generateContent([Content.text(prompt)]);
      return response.text ?? 'Unable to troubleshoot issue';
    } catch (e) {
      return 'Error: Unable to troubleshoot. Please check your connection.';
    }
  }

  /// Ask general harvest-related question
  static Future<String> askQuestion({
    required String question,
    String? relatedPlant,
    String context = '',
  }) async {
    try {
      final model = await _getModel();
      final contextInfo = relatedPlant != null
          ? 'Related plant: $relatedPlant\nContext: $context'
          : 'Context: $context';

      final prompt =
          '''
You are an expert harvest management advisor for Indian gardeners. Answer this question comprehensively:

Question: $question
$contextInfo

Provide detailed, practical answer with:
• Clear explanation
• Step-by-step guidance when applicable
• Indian context and INR pricing
• Organic and sustainable approaches
• Common mistakes to avoid
• Pro tips and tricks
• Regional variations for Indian climates

Use emojis for visual appeal and structure the answer with headings. Keep it practical and actionable.
''';

      final response = await model.generateContent([Content.text(prompt)]);
      return response.text ?? 'Unable to answer question';
    } catch (e) {
      return 'Error: Unable to get answer. Please check your connection.';
    }
  }

  /// Get yield comparison and benchmark data
  static Future<Map<String, dynamic>> getYieldBenchmark({
    required String plantName,
    required double currentYield,
    required String unit,
    required String gardenType,
  }) async {
    try {
      final model = await _getModel();
      final prompt =
          '''
Compare yield performance for $plantName:
Current: $currentYield $unit
Garden type: $gardenType

Provide benchmark comparison in JSON format:
{
  "averageYield": "typical yield for this setup",
  "excellentYield": "top-tier performance",
  "performance": "below/average/above/excellent",
  "percentile": "your ranking percentage",
  "improvementPotential": "how much more possible",
  "recordYields": "world/India records",
  "tips": ["how to increase yield tip1", "tip2", "tip3"],
  "varietyRecommendations": "better varieties for higher yield",
  "seasonalOptimization": "best time for maximum yield",
  "spaceEfficiency": "yield per square foot analysis"
}

Consider Indian growing conditions. Return only valid JSON, no markdown.
''';

      final response = await model.generateContent([Content.text(prompt)]);
      final text = response.text ?? '';

      final cleanText = text
          .replaceAll('```json', '')
          .replaceAll('```', '')
          .trim();

      final dynamic parsed = _parseJson(cleanText);
      if (parsed is Map) {
        return Map<String, dynamic>.from(parsed);
      }

      return {'error': 'Unable to generate benchmark'};
    } catch (e) {
      return {'error': 'Benchmark error: $e'};
    }
  }

  /// Simple JSON parser that handles various formats
  static dynamic _parseJson(String text) {
    try {
      return jsonDecode(text);
    } catch (e) {
      // If that fails, try to extract JSON from text
      final jsonMatch = RegExp(r'\{[\s\S]*\}|\[[\s\S]*\]').firstMatch(text);
      if (jsonMatch != null) {
        try {
          return jsonDecode(jsonMatch.group(0)!);
        } catch (_) {
          return null;
        }
      }
      return null;
    }
  }
}
