import 'package:google_generative_ai/google_generative_ai.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '/services/config.dart';
import '../models/plant_technique_data.dart';

/// AI Service for Advanced Gardening Techniques
/// Provides context-aware suggestions, troubleshooting, and explanations
class AdvancedTechniqueAIService {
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
      debugPrint('🌐 AdvancedTechniqueAIService language: $_userLanguageName');
    } catch (e) {
      _userLanguage = 'en';
      _userLanguageName = 'English';
    }
  }

  /// Get language instruction for AI prompts
  static String _getLanguageInstruction() {
    if (_userLanguage == 'en') return '';
    return '\n\nIMPORTANT: Please respond in $_userLanguageName language only. Provide the entire response including all technical advice, tips, and content in $_userLanguageName. Keep scientific terms in English with translations.\n';
  }

  /// Initialize the AI model with fallback priority
  static GenerativeModel _getModel() {
    if (_model != null) return _model!;

    final modelPriority = [
      'gemini-2.0-flash-exp',
      'gemini-2.0-flash',
      'gemini-1.5-pro-latest',
      'gemini-1.5-pro',
      'gemini-1.5-flash-latest',
      'gemini-1.5-flash',
      'gemini-pro',
    ];

    for (final modelName in modelPriority) {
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
        debugPrint('🤖 AI Model initialized: $modelName');
        return _model!;
      } catch (e) {
        debugPrint('⚠️ Model $modelName not available: $e');
      }
    }

    // Fallback
    _model = GenerativeModel(
      model: 'gemini-pro',
      apiKey: AppConfig.genAiApiKey,
      generationConfig: GenerationConfig(
        temperature: 0.7,
        topK: 40,
        topP: 0.95,
        maxOutputTokens: 2048,
      ),
    );
    return _model!;
  }

  /// Get plant-specific pH advice
  static Future<String> getPlantPHAdvice({
    required PlantTechniqueData plant,
    required double currentTemp,
    required double currentHumidity,
    double? userCurrentPH,
  }) async {
    try {
      await _loadUserLanguage();
      final model = _getModel();
      final languageInstruction = _getLanguageInstruction();

      final prompt =
          '''
You are an expert gardener providing pH management advice.$languageInstruction
You are an expert gardener providing pH management advice.

Plant: ${plant.emoji} ${plant.name}
Ideal pH Range: ${plant.phRange}
Current Temperature: ${currentTemp.toStringAsFixed(0)}°F
Current Humidity: ${currentHumidity.toStringAsFixed(0)}%
${userCurrentPH != null ? 'User\'s Current Soil pH: $userCurrentPH' : ''}

Context: ${plant.aiPromptContext}
Common Issues: ${plant.commonIssues.join(', ')}

Provide:
1. Why this pH range is critical for ${plant.name}
2. ${userCurrentPH != null ? 'Specific steps to adjust from $userCurrentPH to ideal range' : 'How to maintain this pH range'}
3. How temperature/humidity affects pH for this plant
4. One quick actionable tip

Keep response under 150 words, practical and specific.
''';

      final response = await model.generateContent([Content.text(prompt)]);
      return response.text ??
          'Unable to generate advice. Check your pH regularly.';
    } catch (e) {
      debugPrint('❌ AI pH Advice Error: $e');
      return 'AI temporarily unavailable. ${plant.name} prefers pH ${plant.phRange}. ${_getBasicPHAdvice(plant)}';
    }
  }

  /// Get plant-specific hydroponic guidance
  static Future<String> getHydroponicGuide({
    required PlantTechniqueData plant,
    required double currentTemp,
    required double currentHumidity,
    String? systemType,
  }) async {
    if (!plant.hydroponicCompatible) {
      return '${plant.emoji} ${plant.name} is not recommended for hydroponic systems. ${plant.aiPromptContext}';
    }

    try {
      final model = _getModel();

      final prompt =
          '''
You are an expert in hydroponic gardening.

Plant: ${plant.emoji} ${plant.name}
Recommended Systems: ${plant.hydroponicSystem}
${systemType != null ? 'User\'s System: $systemType' : ''}
pH Range: ${plant.phRange}
Current Temp: ${currentTemp.toStringAsFixed(0)}°F
Humidity: ${currentHumidity.toStringAsFixed(0)}%
Days to Harvest: ${plant.daysToHarvest}
Difficulty: ${plant.difficulty}

Context: ${plant.aiPromptContext}
Common Issues: ${plant.commonIssues.join(', ')}

Provide:
1. Best hydroponic system and why for ${plant.name}
2. Specific nutrient requirements (NPK ratios, EC/PPM levels)
3. Water temperature and oxygen requirements
4. Expected growth timeline and harvest tips
5. Troubleshooting for common issues

Keep response under 200 words, actionable and specific.
''';

      final response = await model.generateContent([Content.text(prompt)]);
      return response.text ??
          'Hydroponic setup: ${plant.hydroponicSystem}. pH: ${plant.phRange}';
    } catch (e) {
      debugPrint('❌ AI Hydroponic Guide Error: $e');
      return '${plant.name} works well in ${plant.hydroponicSystem}. Maintain pH ${plant.phRange}, monitor EC levels, and ensure proper oxygenation.';
    }
  }

  /// Get vertical gardening recommendations
  static Future<String> getVerticalGardeningAdvice({
    required PlantTechniqueData plant,
    required String lightCondition,
    String? spaceAvailable,
  }) async {
    if (!plant.verticalCompatible) {
      return '${plant.emoji} ${plant.name} is not suitable for vertical gardening. Plant requires ground-level growing.';
    }

    try {
      final model = _getModel();

      final prompt =
          '''
You are an expert in vertical gardening and space optimization.

Plant: ${plant.emoji} ${plant.name}
Vertical Methods: ${plant.verticalMethod}
Light Needs: ${plant.lightRequirement}
Current Light: $lightCondition
${spaceAvailable != null ? 'Available Space: $spaceAvailable' : ''}
Watering Needs: ${plant.wateringNeeds}

Context: ${plant.aiPromptContext}

Provide:
1. Best vertical structure for ${plant.name} and why
2. Spacing requirements and plants per structure
3. Support needs (ties, clips, pruning)
4. Watering strategy for vertical setup
5. Expected yield vs traditional planting

Keep response under 180 words, practical and specific.
''';

      final response = await model.generateContent([Content.text(prompt)]);
      return response.text ??
          'Grow ${plant.name} using ${plant.verticalMethod}. ${plant.lightRequirement}.';
    } catch (e) {
      debugPrint('❌ AI Vertical Advice Error: $e');
      return '${plant.name} grows well with ${plant.verticalMethod}. Requires ${plant.lightRequirement}. Space plants based on mature size.';
    }
  }

  /// Interactive troubleshooting
  static Future<String> troubleshootIssue({
    required PlantTechniqueData plant,
    required String issue,
    required String technique, // pH, Hydroponics, Vertical
    double? temp,
    double? humidity,
  }) async {
    try {
      final model = _getModel();

      final prompt =
          '''
You are troubleshooting a gardening issue.

Plant: ${plant.emoji} ${plant.name}
Technique: $technique
Issue: $issue
${temp != null ? 'Temperature: ${temp.toStringAsFixed(0)}°F' : ''}
${humidity != null ? 'Humidity: ${humidity.toStringAsFixed(0)}%' : ''}

Plant Info:
- pH Range: ${plant.phRange}
- Difficulty: ${plant.difficulty}
- Common Issues: ${plant.commonIssues.join(', ')}
- Context: ${plant.aiPromptContext}

Provide:
1. Most likely cause of this issue
2. Step-by-step solution (3-5 steps)
3. How to prevent this in the future
4. Timeline for seeing improvement

Be specific and actionable. Keep under 180 words.
''';

      final response = await model.generateContent([Content.text(prompt)]);
      return response.text ??
          'Check pH levels, watering consistency, and environmental conditions.';
    } catch (e) {
      debugPrint('❌ AI Troubleshooting Error: $e');
      return 'Common issues for ${plant.name}: ${plant.commonIssues.join(', ')}. Check pH (${plant.phRange}), watering, and light requirements.';
    }
  }

  /// Calculate success probability
  static Future<Map<String, dynamic>> calculateSuccessProbability({
    required PlantTechniqueData plant,
    required String technique,
    required double temp,
    required double humidity,
    required String userExperience, // Beginner, Intermediate, Expert
  }) async {
    try {
      final model = _getModel();

      final prompt =
          '''
Calculate success probability for growing ${plant.name} using $technique.

Plant: ${plant.emoji} ${plant.name}
Difficulty: ${plant.difficulty}
Current Temperature: ${temp.toStringAsFixed(0)}°F
Humidity: ${humidity.toStringAsFixed(0)}%
User Experience: $userExperience
Days to Harvest: ${plant.daysToHarvest}

Provide in this exact format:
SUCCESS_RATE: [0-100]
CONFIDENCE: [Low/Medium/High]
KEY_FACTORS: [3 main factors affecting success]
RECOMMENDATION: [One sentence recommendation]

Be realistic and helpful.
''';

      final response = await model.generateContent([Content.text(prompt)]);
      final text = response.text ?? '';

      // Parse response
      final successMatch = RegExp(r'SUCCESS_RATE:\s*(\d+)').firstMatch(text);
      final confidenceMatch = RegExp(r'CONFIDENCE:\s*(\w+)').firstMatch(text);
      final factorsMatch = RegExp(
        r'KEY_FACTORS:\s*(.+?)(?=\n|RECOMMENDATION)',
        dotAll: true,
      ).firstMatch(text);
      final recommendationMatch = RegExp(
        r'RECOMMENDATION:\s*(.+)',
        dotAll: true,
      ).firstMatch(text);

      return {
        'successRate': successMatch != null
            ? int.parse(successMatch.group(1)!)
            : 70,
        'confidence': confidenceMatch?.group(1) ?? 'Medium',
        'keyFactors':
            factorsMatch?.group(1)?.trim() ??
            'Temperature, humidity, and pH levels',
        'recommendation':
            recommendationMatch?.group(1)?.trim() ??
            'Start with proper setup and monitor conditions regularly.',
      };
    } catch (e) {
      debugPrint('❌ AI Success Calculation Error: $e');
      return {
        'successRate': plant.difficulty == 'Easy'
            ? 80
            : (plant.difficulty == 'Medium' ? 65 : 50),
        'confidence': 'Medium',
        'keyFactors':
            'Experience level, environmental conditions, technique mastery',
        'recommendation':
            '${plant.difficulty} difficulty plant. ${plant.aiPromptContext}',
      };
    }
  }

  /// Generate step-by-step growing plan
  static Future<String> generateGrowingPlan({
    required PlantTechniqueData plant,
    required String technique,
    required int planDurationDays,
  }) async {
    try {
      final model = _getModel();

      final prompt =
          '''
Create a $planDurationDays-day growing plan for ${plant.name} using $technique.

Plant: ${plant.emoji} ${plant.name}
Days to Harvest: ${plant.daysToHarvest}
Technique: $technique
pH Range: ${plant.phRange}
Difficulty: ${plant.difficulty}

Provide a week-by-week plan including:
- Setup tasks
- Monitoring checklist
- Maintenance activities
- Troubleshooting checkpoints
- Harvest preparation

Format as a clear timeline. Keep under 250 words.
''';

      final response = await model.generateContent([Content.text(prompt)]);
      return response.text ??
          'Week 1: Setup. Week 2-4: Monitor growth. Week ${(plant.daysToHarvest / 7).ceil()}: Harvest.';
    } catch (e) {
      debugPrint('❌ AI Growing Plan Error: $e');
      return 'Basic plan: Setup → Weekly monitoring → Harvest in ~${plant.daysToHarvest} days. Maintain pH ${plant.phRange}.';
    }
  }

  /// Basic fallback advice
  static String _getBasicPHAdvice(PlantTechniqueData plant) {
    if (plant.minPH < 6.0) {
      return 'To lower pH, add sulfur or peat moss. Test weekly.';
    } else if (plant.minPH > 6.5) {
      return 'To raise pH, add lime or wood ash. Test after 2 weeks.';
    }
    return 'Maintain neutral pH with balanced amendments.';
  }

  /// Ask general question about techniques
  static Future<String> askQuestion({
    required String question,
    String? technique,
    PlantTechniqueData? plant,
    double? temp,
    double? humidity,
  }) async {
    try {
      final model = _getModel();

      final context =
          '''
${plant != null ? 'Plant: ${plant.emoji} ${plant.name} (${plant.aiPromptContext})' : ''}
${technique != null ? 'Technique: $technique' : ''}
${temp != null ? 'Temperature: ${temp.toStringAsFixed(0)}°F' : ''}
${humidity != null ? 'Humidity: ${humidity.toStringAsFixed(0)}%' : ''}
''';

      final prompt =
          '''
You are an expert gardening assistant specializing in advanced techniques (pH management, hydroponics, vertical gardening).

Context:
$context

User Question: $question

Provide a clear, actionable answer in under 150 words. Be specific and practical.
''';

      final response = await model.generateContent([Content.text(prompt)]);
      return response.text ??
          'Please rephrase your question or check technique-specific guides.';
    } catch (e) {
      debugPrint('❌ AI Question Error: $e');
      return 'AI temporarily unavailable. Please check the technique guides in each tab for detailed information.';
    }
  }
}
