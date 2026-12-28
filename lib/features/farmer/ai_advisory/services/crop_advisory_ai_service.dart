import 'dart:developer' as developer;
import 'package:google_generative_ai/google_generative_ai.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/crop_data.dart';
import '/config/api_keys.dart';

class CropAdvisoryAIService {
  // Use centralized API key config
  static String get _apiKey => ApiKeys.gemini;
  late final GenerativeModel _model;
  String _userLanguage = 'en';
  String _userLanguageName = 'English';

  CropAdvisoryAIService() {
    _model = _createModel();
    _loadUserLanguage();
  }

  /// Load user's selected language
  Future<void> _loadUserLanguage() async {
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
      developer.log('🌐 CropAdvisoryService language: $_userLanguageName');
    } catch (e) {
      developer.log('Error loading language: $e');
      _userLanguage = 'en';
      _userLanguageName = 'English';
    }
  }

  /// Create model with fallback chain
  /// Priority: gemini-2.0-flash > gemini-1.5-pro > gemini-1.5-flash > gemini-pro
  GenerativeModel _createModel() {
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
        developer.log(
          '🌾 Attempting to initialize crop advisory model: $modelName',
        );
        return GenerativeModel(
          model: modelName,
          apiKey: _apiKey,
          generationConfig: GenerationConfig(
            temperature: 0.7,
            topK: 40,
            topP: 0.95,
            maxOutputTokens: 8192, // Increased for comprehensive responses
          ),
        );
      } catch (e) {
        developer.log('❌ Failed to initialize $modelName: $e');
        continue;
      }
    }

    // Ultimate fallback
    developer.log('⚠️ Using fallback model: gemini-pro');
    return GenerativeModel(
      model: 'gemini-pro',
      apiKey: _apiKey,
      generationConfig: GenerationConfig(
        temperature: 0.7,
        topK: 40,
        topP: 0.95,
        maxOutputTokens: 8192, // Increased for comprehensive responses
      ),
    );
  }

  /// Generate comprehensive crop information using AI
  Future<CropData> generateCropInfo(String cropName) async {
    try {
      final prompt = _buildCropInfoPrompt(cropName);
      developer.log('Generating AI info for $cropName');

      final response = await _model.generateContent([Content.text(prompt)]);
      final text = response.text?.trim() ?? '';

      if (text.isEmpty) {
        throw Exception('Empty response from Gemini');
      }

      return _parseCropResponse(cropName, text);
    } catch (e) {
      developer.log('Error generating crop info: $e');
      rethrow;
    }
  }

  String _buildCropInfoPrompt(String cropName) {
    final languageInstruction = _userLanguage != 'en'
        ? '\n\nCRITICAL: You MUST respond ONLY in $_userLanguageName language. All crop information, farming tips, descriptions, and guidance must be written in $_userLanguageName. Do not mix languages.\n'
        : '';
    return '''You are a friendly and experienced agricultural advisor helping Indian farmers grow $cropName successfully. Your goal is to provide clear, practical, and easy-to-understand farming guidance that any farmer can follow.$languageInstruction

TONE AND LANGUAGE REQUIREMENTS:
- Write in SIMPLE, CONVERSATIONAL language as if explaining to a friend
- Use SHORT sentences that are easy to read and understand
- Be ENCOURAGING and supportive - farming is challenging work!
- Focus on PRACTICAL tips that farmers can immediately use
- Avoid technical jargon - explain things simply
- Use ONLY plain text - NO markdown, NO asterisks (*), NO special symbols

CONTENT GUIDELINES:
- Keep descriptions CONCISE - maximum 2-3 short sentences per field
- Provide SPECIFIC numbers and measurements farmers can use
- Include both TRADITIONAL and MODERN farming methods
- Mention what farmers should LOOK FOR and what to AVOID
- Share MONEY-SAVING tips and cost-effective practices

Return information in this EXACT format (use these exact field names):

Category: [One word: Fruits/Vegetables/Cereals/Pulses/Cash Crops/Spices/Oil Seeds/Plantation Crops/Flowers]
Season: [1-2 sentences. Example: "Best in Kharif season (June-September). Can also grow in February-March"]
Duration: [1 sentence. Example: "Takes 90-110 days from sowing to harvest"]
WaterRequirement: [Choose: Very High/High/Medium/Low. Add 1 short sentence about watering]
Difficulty: [Easy/Medium/Hard. Add 1 sentence why]
ExpectedYield: [1 sentence with numbers. Example: "200-250 quintals per hectare, about 80-100 quintals per acre"]
SoilType: [1-2 sentences. Include soil type and pH range. Example: "Grows well in loamy soil with pH 6-7. Good drainage is important"]
Temperature: [1 sentence. Example: "Best temperature 20-30 degrees Celsius. Avoid extreme heat or cold"]
Spacing: [1 sentence. Example: "Plant 45cm between rows and 30cm between plants"]
---
NPK_Nitrogen: [1 sentence. Example: "Apply 120 kg nitrogen per hectare, or 50 kg per acre"]
NPK_Phosphorus: [1 sentence. Example: "Use 60 kg phosphorus per hectare, important for root growth"]
NPK_Potassium: [1 sentence. Example: "Apply 40 kg potassium per hectare, helps with disease resistance"]
NPK_Timing: [2 sentences maximum. Example: "Give 50% fertilizer at planting time. Apply remaining 50% after 30 days"]
NPK_Organic: [2 sentences maximum. Example: "Mix 20 tons cow dung manure per hectare before planting. Vermicompost 5 tons per hectare also works well"]
---
GrowthStage1: [Stage name - 2 sentences max. Example: "Germination (5-7 days) - Keep soil moist. Seeds sprout in warm weather"]
GrowthStage2: [Stage name - 2 sentences max. Focus on what farmer should do]
GrowthStage3: [Stage name - 2 sentences max. Focus on care needed]
GrowthStage4: [Stage name - 2 sentences max. Key activities]
GrowthStage5: [Stage name - 2 sentences max. Harvesting tips]
---
Disease1: [Disease name - 2 sentences. Example: "Leaf spot causes brown spots on leaves. Spray neem oil every 10 days to prevent"]
Disease2: [Disease name - 2 sentences. Symptoms and simple prevention]
Disease3: [Disease name - 2 sentences. What to look for and how to stop it]
---
Tip1: [2 sentences. Practical advice farmers can use today]
Tip2: [2 sentences. Money-saving or yield-improving tip]
Tip3: [2 sentences. Common mistake to avoid]
Tip4: [2 sentences. Water or soil management tip]
Tip5: [2 sentences. Pest control or disease prevention]
Tip6: [2 sentences. Harvesting or post-harvest tip]
Tip7: [2 sentences. Marketing or storage advice]
Tip8: [2 sentences. Crop rotation or sustainability tip]

REMEMBER:
- Keep EVERY field to 1-2 sentences maximum
- Use SIMPLE words that any farmer understands
- Give SPECIFIC numbers farmers can use
- Be FRIENDLY and ENCOURAGING in tone
- Focus on PRACTICAL actions farmers can take
- NO technical jargon or complicated terms
- Make it sound like helpful advice from an experienced farmer friend''';
  }

  CropData _parseCropResponse(String cropName, String text) {
    final lines = text
        .split('\n')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
    final data = <String, String>{};
    final growthStages = <String>[];
    final diseases = <String>[];
    final tips = <String>[];

    for (final line in lines) {
      if (line.contains(':')) {
        final parts = line.split(':');
        if (parts.length >= 2) {
          final key = parts[0].trim();
          final value = parts.sublist(1).join(':').trim();

          if (key.startsWith('GrowthStage')) {
            growthStages.add(_cleanText(value));
          } else if (key.startsWith('Disease')) {
            diseases.add(_cleanText(value));
          } else if (key.startsWith('Tip')) {
            tips.add(_cleanText(value));
          } else {
            data[key] = _cleanText(value);
          }
        }
      }
    }

    // Determine emoji based on category
    String emoji = _getCropEmoji(cropName, data['Category'] ?? '');

    return CropData(
      name: cropName,
      emoji: emoji,
      category: data['Category'] ?? 'General Crop',
      season: data['Season'] ?? 'Season varies by region',
      duration: data['Duration'] ?? 'Varies by variety',
      waterRequirement: data['WaterRequirement'] ?? 'Medium',
      difficulty: data['Difficulty'] ?? 'Medium',
      expectedYield: data['ExpectedYield'] ?? 'Varies based on practices',
      soilType: data['SoilType'] ?? 'Well-drained fertile soil',
      temperature: data['Temperature'] ?? '20-30°C optimal',
      spacing: data['Spacing'] ?? 'Follow recommended spacing',
      npk: NPKRequirement(
        nitrogen: data['NPK_Nitrogen'] ?? '100-150 kg/ha (recommended)',
        phosphorus: data['NPK_Phosphorus'] ?? '50-75 kg/ha (recommended)',
        potassium: data['NPK_Potassium'] ?? '60-100 kg/ha (recommended)',
        timing:
            data['NPK_Timing'] ??
            'Apply in split doses: basal dose at sowing, top dressing during vegetative and flowering stages',
        organic:
            data['NPK_Organic'] ??
            'Use 10-15 tonnes FYM per hectare, 5 tonnes vermicompost, green manure crops, and biofertilizers like Azotobacter and PSB',
      ),
      growthStages: growthStages.isEmpty
          ? [
              'Germination (7-10 days): Keep soil moist, protect from extreme weather',
              'Seedling/Vegetative (2-4 weeks): Thin seedlings, start light fertilization',
              'Growth/Development (3-6 weeks): Increase nutrients, regular irrigation',
              'Flowering/Fruiting (2-4 weeks): Support plants, monitor pests',
              'Maturity/Harvest: Check for ripening signs, timely harvest',
            ]
          : growthStages,
      commonDiseases: diseases.isEmpty
          ? [
              'Fungal infections: Use proper drainage and air circulation',
              'Pest attacks: Monitor regularly, use IPM strategies',
              'Nutrient deficiencies: Maintain balanced fertilization',
              'Environmental stress: Provide adequate water and mulching',
            ]
          : diseases,
      tips: tips.isEmpty
          ? [
              'Use certified seeds and treat before sowing',
              'Prepare land thoroughly with organic matter',
              'Maintain proper spacing for good growth',
              'Follow regular irrigation and fertilization schedule',
              'Monitor for pests and diseases weekly',
              'Practice crop rotation for soil health',
              'Harvest at right maturity for best quality',
              'Store produce properly to reduce losses',
            ]
          : tips,
    );
  }

  String _cleanText(String text) {
    // Remove markdown formatting
    var cleaned = text.replaceAll(RegExp(r'\*\*([^*]+)\*\*'), r'$1');
    cleaned = cleaned.replaceAll(RegExp(r'__([^_]+)__'), r'$1');
    cleaned = cleaned.replaceAll(RegExp(r'\*([^*]+)\*'), r'$1');
    cleaned = cleaned.replaceAll(RegExp(r'_([^_]+)_'), r'$1');
    cleaned = cleaned.replaceAll(RegExp(r'\*+'), '');
    cleaned = cleaned.replaceAll(RegExp(r'_+'), '');
    cleaned = cleaned.replaceAll(RegExp(r'^#+\s*'), '');

    // Remove brackets and parentheses that might contain field labels
    cleaned = cleaned.replaceAll(RegExp(r'\[.*?\]'), '');

    // Clean up extra whitespace
    cleaned = cleaned.replaceAll(RegExp(r'\s+'), ' ').trim();

    // Limit length to prevent overflow (max ~200 characters for better readability)
    if (cleaned.length > 250) {
      cleaned = '${cleaned.substring(0, 247)}...';
    }

    return cleaned;
  }

  String _getCropEmoji(String cropName, String category) {
    final name = cropName.toLowerCase();

    // Specific crop emojis
    if (name.contains('apple')) return '🍎';
    if (name.contains('banana')) return '🍌';
    if (name.contains('mango')) return '🥭';
    if (name.contains('tomato')) return '🍅';
    if (name.contains('potato')) return '🥔';
    if (name.contains('onion')) return '🧅';
    if (name.contains('rice') || name.contains('paddy')) return '🌾';
    if (name.contains('wheat')) return '🌾';
    if (name.contains('maize') || name.contains('corn')) return '🌽';
    if (name.contains('cotton')) return '🧶';
    if (name.contains('sugarcane')) return '🎋';
    if (name.contains('carrot')) return '🥕';
    if (name.contains('cucumber')) return '🥒';
    if (name.contains('grape')) return '🍇';
    if (name.contains('orange')) return '🍊';
    if (name.contains('lemon')) return '🍋';
    if (name.contains('watermelon')) return '🍉';
    if (name.contains('strawberry')) return '🍓';
    if (name.contains('cherry')) return '🍒';
    if (name.contains('peach')) return '🍑';
    if (name.contains('pear')) return '🍐';
    if (name.contains('pineapple')) return '🍍';
    if (name.contains('coconut')) return '🥥';
    if (name.contains('chilli') || name.contains('pepper')) return '🌶️';
    if (name.contains('brinjal') || name.contains('eggplant')) return '🍆';
    if (name.contains('cabbage')) return '🥬';
    if (name.contains('cauliflower')) return '🥦';
    if (name.contains('pumpkin')) return '🎃';
    if (name.contains('garlic')) return '🧄';
    if (name.contains('ginger')) return '🫚';

    // Category-based emojis
    switch (category.toLowerCase()) {
      case 'fruits':
        return '🍎';
      case 'vegetables':
        return '🥬';
      case 'cereals':
        return '🌾';
      case 'pulses':
        return '🫘';
      case 'cash crops':
        return '🌱';
      case 'spices':
        return '🌿';
      case 'oil seeds':
        return '🌻';
      case 'plantation crops':
        return '🌴';
      case 'flowers':
        return '🌸';
      default:
        return '🌱';
    }
  }
}
