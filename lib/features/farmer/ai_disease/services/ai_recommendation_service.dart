import 'package:google_generative_ai/google_generative_ai.dart';
import 'dart:developer' as developer;
import 'package:shared_preferences/shared_preferences.dart';
import '/config/api_keys.dart';

/// AI Recommendation Service using Gemini AI
/// Provides intelligent, context-aware recommendations for:
/// - Detected plant diseases (treatment solutions)
/// - Healthy crops (maintenance and growth tips)
class AiRecommendationService {
  // Use centralized API key config
  static String get _apiKey => ApiKeys.gemini;
  late final GenerativeModel _model;

  AiRecommendationService() {
    _initializeModel();
  }

  void _initializeModel() {
    try {
      _model = GenerativeModel(
        model: 'gemini-2.0-flash-exp',
        apiKey: _apiKey,
        generationConfig: GenerationConfig(
          temperature: 0.7,
          topK: 40,
          topP: 0.95,
          maxOutputTokens: 4096, // Increased for detailed responses
        ),
      );
      developer.log('AI Recommendation Service initialized');
    } catch (e) {
      developer.log('Error initializing AI model: $e');
      // Fallback to basic model
      _model = GenerativeModel(model: 'gemini-pro', apiKey: _apiKey);
    }
  }

  /// Get treatment recommendations for detected disease
  Future<DiseaseRecommendation> getDiseaseRecommendation({
    required String diseaseName,
    required String plantName,
    required double confidence,
  }) async {
    try {
      // Get user's selected language
      final prefs = await SharedPreferences.getInstance();
      final userLanguage = prefs.getString('selected_language') ?? 'en';
      final languageNames = {
        'en': 'English',
        'hi': 'Hindi (हिंदी)',
        'kn': 'Kannada (ಕನ್ನಡ)',
        'te': 'Telugu (తెలుగు)',
        'ta': 'Tamil (தமிழ்)',
      };
      final userLanguageName = languageNames[userLanguage] ?? 'English';
      final languageInstruction = userLanguage != 'en'
          ? '\n\nIMPORTANT: Provide all content in $userLanguageName language. All descriptions, recommendations, symptoms, and instructions must be in $userLanguageName. Keep emojis and formatting.\n'
          : '';

      final prompt =
          '''You are an expert agricultural consultant helping a farmer with their $plantName plant disease.$languageInstruction

DETECTED: $diseaseName
Confidence: ${confidence.toStringAsFixed(1)}%

Provide a COMPREHENSIVE treatment plan in the following structured format. Use emojis for each section:

👀 SYMPTOMS TO WATCH:
- List 3-4 specific visible symptoms
- Include color changes, texture, pattern
- Mention affected plant parts

💊 TREATMENT OPTIONS:
Immediate Chemical Treatment:
- Specific fungicide/pesticide names (e.g., Copper Oxychloride, Mancozeb)
- Exact dosage (e.g., 2g/liter of water)
- Application method and frequency
- Brand examples if known

Organic/Natural Alternatives:
- Neem oil treatment (dosage and frequency)
- Baking soda solution (ratio)
- Other biological controls
- Application timing

⚗️ RECOMMENDED PRODUCTS:
- Product 1: [Name] - ₹[Price estimate] - [Brief description]
- Product 2: [Name] - ₹[Price estimate] - [Brief description]  
- Product 3: [Name] - ₹[Price estimate] - [Brief description]

� COST ESTIMATE:
- Treatment cost per acre: ₹[Amount]
- Product cost: ₹[Amount]
- Labor cost: ₹[Amount]
- Total estimated: ₹[Amount]
- Timeline: [Duration]

📅 APPLICATION SCHEDULE:
- Day 1: [Action]
- Day 3-5: [Action]
- Day 7: [Action]
- Day 14: [Follow-up]

🛡️ PREVENTION MEASURES:
- Specific cultural practices
- Crop rotation suggestions
- Resistant varieties recommendation
- Environmental controls (spacing, drainage, etc.)
- Monitoring schedule

⚠️ SEVERITY ASSESSMENT:
- Current severity: [Mild/Moderate/Severe]
- Spread risk: [Low/Medium/High]
- Expected recovery: [Days]
- Yield impact: [Percentage]

💡 EXPERT TIPS:
- Best time to apply treatment
- Weather considerations
- Do's and Don'ts
- When to seek expert help

Be SPECIFIC, DETAILED, and PRACTICAL. Include actual product names, costs, and timelines. This should be a complete action plan the farmer can follow immediately.''';

      final response = await _model.generateContent([Content.text(prompt)]);
      final text = response.text ?? 'Unable to generate recommendations';

      return DiseaseRecommendation(
        diseaseName: diseaseName,
        plantName: plantName,
        confidence: confidence,
        recommendation: _cleanResponse(text),
        severity: _determineSeverity(diseaseName),
        estimatedRecoveryDays: _estimateRecoveryTime(diseaseName),
        timestamp: DateTime.now(),
      );
    } catch (e) {
      developer.log('Error getting disease recommendation: $e');
      return DiseaseRecommendation(
        diseaseName: diseaseName,
        plantName: plantName,
        confidence: confidence,
        recommendation: _getFallbackDiseaseRecommendation(diseaseName),
        severity: DiseaseSeverity.moderate,
        estimatedRecoveryDays: 14,
        timestamp: DateTime.now(),
      );
    }
  }

  /// Get maintenance tips for healthy crops
  Future<CropMaintenanceGuide> getMaintenanceGuide({
    required String plantName,
    String? growthStage,
  }) async {
    try {
      final stageInfo = growthStage != null
          ? '\nCurrent Growth Stage: $growthStage'
          : '';

      // Get user's selected language
      final prefs = await SharedPreferences.getInstance();
      final userLanguage = prefs.getString('selected_language') ?? 'en';
      final languageNames = {
        'en': 'English',
        'hi': 'Hindi (हिंदी)',
        'kn': 'Kannada (ಕನ್ನಡ)',
        'te': 'Telugu (తెలుగు)',
        'ta': 'Tamil (தமிழ்)',
      };
      final userLanguageName = languageNames[userLanguage] ?? 'English';
      final languageInstruction = userLanguage != 'en'
          ? '\n\nIMPORTANT: Provide all content in $userLanguageName language. All descriptions, recommendations, schedules, and instructions must be in $userLanguageName. Keep emojis and formatting.\n'
          : '';

      final prompt =
          '''You are an expert agricultural consultant helping a farmer maintain their healthy $plantName plant.$languageInstruction

PLANT STATUS: Healthy ✅$stageInfo

Provide a DETAILED maintenance and optimization plan:

🌟 CURRENT HEALTH STATUS:
- Overall plant condition assessment
- Growth indicators observed
- Positive signs to note
- Areas that need attention

💧 WATERING SCHEDULE:
- Frequency (per week)
- Best time of day
- Amount per plant (liters)
- Soil moisture indicators
- Seasonal adjustments

🌱 FERTILIZATION PLAN:
Recommended NPK ratio: [Ratio]
- Primary fertilizer: [Name] ₹[Price]
- Application rate: [Amount] per plant
- Frequency: Every [X] days
- Secondary nutrients needed
- Organic alternatives

⚗️ RECOMMENDED PRODUCTS:
- Fertilizer: [Name] - ₹[Price] - [Size]
- Soil amendment: [Name] - ₹[Price]
- Growth promoter: [Name] - ₹[Price]
- Micronutrients: [Name] - ₹[Price]

💰 MONTHLY MAINTENANCE COST:
- Fertilizer: ₹[Amount]
- Pesticides (preventive): ₹[Amount]
- Water: ₹[Amount]
- Labor: ₹[Amount]
- Total estimated: ₹[Amount] per month

📅 MAINTENANCE CALENDAR:
Week 1: [Tasks]
Week 2: [Tasks]
Week 3: [Tasks]
Week 4: [Tasks]

🐛 PEST PREVENTION:
- Common pests for this crop
- Early warning signs
- Preventive sprays (₹cost)
- Monitoring schedule
- Natural predators to encourage

✂️ PRUNING & TRAINING:
- When to prune
- What to remove
- Training methods
- Tools needed

🌾 EXPECTED YIELDS:
- Estimated harvest date: [Date]
- Expected yield per plant: [Amount]
- Market price range: ₹[Min-Max] per kg
- Potential income: ₹[Amount]
- Quality improvement tips

⚠️ WARNING SIGNS TO WATCH:
- Symptoms of common diseases
- Nutrient deficiency indicators
- Stress signals
- When to take action

💡 OPTIMIZATION TIPS:
- How to increase yield by 20-30%
- Quality improvement techniques
- Best harvest timing for maximum profit
- Post-harvest handling

Be SPECIFIC with product names, costs, schedules and actionable advice. Make it a complete care plan.''';

      final response = await _model.generateContent([Content.text(prompt)]);
      final text = response.text ?? 'Unable to generate guide';

      return CropMaintenanceGuide(
        plantName: plantName,
        growthStage: growthStage,
        guide: _cleanResponse(text),
        estimatedHarvestDays: _estimateHarvestTime(plantName),
        timestamp: DateTime.now(),
      );
    } catch (e) {
      developer.log('Error getting maintenance guide: $e');
      return CropMaintenanceGuide(
        plantName: plantName,
        growthStage: growthStage,
        guide: _getFallbackMaintenanceGuide(plantName),
        estimatedHarvestDays: 90,
        timestamp: DateTime.now(),
      );
    }
  }

  /// Clean AI response (remove markdown but keep emojis)
  String _cleanResponse(String response) {
    // Remove ALL markdown formatting
    String cleaned = response;
    cleaned = cleaned.replaceAll('**', ''); // Bold
    cleaned = cleaned.replaceAll('*', ''); // Italic/bullets
    cleaned = cleaned.replaceAll('__', ''); // Underline
    cleaned = cleaned.replaceAll('_', ''); // Italic
    cleaned = cleaned.replaceAll('#', ''); // Headers
    cleaned = cleaned.replaceAll('\r\n', '\n');
    cleaned = cleaned.replaceAll('\r', '\n');
    cleaned = cleaned.replaceAll(RegExp(r'\n{3,}'), '\n\n');
    cleaned = cleaned.trim();
    return cleaned;
  }

  /// Determine disease severity based on name
  DiseaseSeverity _determineSeverity(String diseaseName) {
    final lower = diseaseName.toLowerCase();
    if (lower.contains('blight') ||
        lower.contains('wilt') ||
        lower.contains('rot')) {
      return DiseaseSeverity.severe;
    } else if (lower.contains('spot') ||
        lower.contains('rust') ||
        lower.contains('mildew')) {
      return DiseaseSeverity.moderate;
    }
    return DiseaseSeverity.mild;
  }

  /// Estimate recovery time based on disease
  int _estimateRecoveryTime(String diseaseName) {
    final lower = diseaseName.toLowerCase();
    if (lower.contains('blight') || lower.contains('wilt')) {
      return 21; // 3 weeks
    } else if (lower.contains('spot') || lower.contains('rust')) {
      return 14; // 2 weeks
    }
    return 7; // 1 week
  }

  /// Estimate harvest time based on plant
  int _estimateHarvestTime(String plantName) {
    final lower = plantName.toLowerCase();
    if (lower.contains('tomato')) return 75;
    if (lower.contains('pepper') || lower.contains('chili')) return 80;
    if (lower.contains('potato')) return 90;
    if (lower.contains('corn') || lower.contains('maize')) return 100;
    if (lower.contains('rice') || lower.contains('paddy')) return 120;
    if (lower.contains('wheat')) return 130;
    return 90; // Default
  }

  /// Fallback recommendation when AI fails
  String _getFallbackDiseaseRecommendation(String diseaseName) {
    return '''� SYMPTOMS TO WATCH:
• Discoloration of leaves (yellowing, browning, or dark spots)
• Wilting or drooping stems and foliage
• Unusual growth patterns or stunted development
• Presence of mold, fungus, or pest damage

💊 TREATMENT OPTIONS:

Immediate Chemical Treatment:
• Copper Oxychloride 50% WP - 2-3g per liter of water
• Apply as foliar spray every 7-10 days
• Brand examples: Blitox, Fytolan, Kocide
• Continue for 3-4 applications

Organic/Natural Alternatives:
• Neem oil 1500 PPM - 5ml per liter
• Baking soda solution - 1 tablespoon per liter
• Apply early morning or evening
• Repeat every 5-7 days

⚗️ RECOMMENDED PRODUCTS:
• Copper Fungicide - ₹300-500 per kg - Broad spectrum disease control
• Neem Oil - ₹150-250 per liter - Organic pest and disease management
• Mancozeb 75% WP - ₹200-350 per kg - Preventive fungicide

💰 COST ESTIMATE:
• Treatment cost per acre: ₹800-1,200
• Product cost: ₹500-700
• Labor cost: ₹200-300
• Total estimated: ₹1,500-2,200 per treatment cycle
• Timeline: 2-3 weeks for full treatment

📅 APPLICATION SCHEDULE:
• Day 1: Remove severely infected parts, apply first treatment
• Day 3-5: Monitor progress, ensure good air circulation
• Day 7: Second application if symptoms persist
• Day 14: Final application and assessment
• Day 21: Follow-up inspection

�️ PREVENTION MEASURES:
• Maintain 2-3 feet spacing between plants
• Water at base, avoid wetting foliage
• Practice 2-3 year crop rotation
• Remove plant debris weekly
• Use disease-resistant varieties when available
• Monitor plants every 2-3 days

⚠️ SEVERITY ASSESSMENT:
• Current severity: Moderate
• Spread risk: Medium to High
• Expected recovery: 14-21 days
• Yield impact: 20-40% if untreated

💡 EXPERT TIPS:
• Apply treatments early morning (6-9 AM) for best results
• Avoid spraying during rain or high humidity
• Don't mix multiple chemicals without expert advice
• Seek agricultural extension help if no improvement in 2 weeks
• Document with photos for comparison

For severe cases or rapid spread, contact local agricultural extension officer immediately. 🌾''';
  }

  /// Fallback maintenance guide
  String _getFallbackMaintenanceGuide(String plantName) {
    return '''🌟 CURRENT HEALTH STATUS:
• Plant is showing vigorous growth and healthy foliage
• Good stem structure and leaf color
• No visible pest or disease symptoms
• Proper plant spacing and air circulation maintained

💧 WATERING SCHEDULE:
• Frequency: 2-3 times per week (adjust for weather)
• Best time: Early morning (6-8 AM) or evening (5-7 PM)
• Amount: 2-3 liters per plant for established plants
• Soil moisture: Check 2-3 inches deep before watering
• Seasonal adjustments: Increase in summer, reduce in monsoon

🌱 FERTILIZATION PLAN:
Recommended NPK ratio: 19:19:19 for vegetative stage
• Primary fertilizer: DAP or Complex Fertilizer - ₹500-700/bag (50kg)
• Application rate: 50-100g per plant every 15-20 days
• Frequency: Every 2-3 weeks during growing season
• Secondary nutrients: Apply micronutrient spray monthly
• Organic alternatives: Well-decomposed compost 2-3 kg per plant

⚗️ RECOMMENDED PRODUCTS:
• NPK 19:19:19 Complex - ₹600 per 50kg - All-purpose nutrition
• Micronutrient Mix - ₹250 per kg - Prevents deficiencies
• Humic Acid - ₹350 per liter - Improves nutrient uptake
• Seaweed Extract - ₹400 per liter - Growth promoter

� MONTHLY MAINTENANCE COST:
• Fertilizer: ₹300-500
• Pesticides (preventive): ₹200-300
• Water: ₹100-200
• Labor: ₹400-600
• Total estimated: ₹1,000-1,600 per month per acre

📅 MAINTENANCE CALENDAR:
Week 1: Apply balanced fertilizer, inspect for pests
Week 2: Monitor growth, adjust watering, remove weeds
Week 3: Apply micronutrient spray, check soil pH
Week 4: Pruning if needed, prepare for next fertilizer dose

🐛 PEST PREVENTION:
• Common pests: Aphids, whiteflies, fruit borers
• Early warning: Sticky leaves, curled leaves, holes in leaves
• Preventive sprays: Neem oil spray (₹200-300) weekly
• Monitoring schedule: Check undersides of leaves twice weekly
• Natural predators: Encourage ladybugs, lacewings

✂️ PRUNING & TRAINING:
• When to prune: Remove side shoots weekly for better fruiting
• What to remove: Dead leaves, diseased parts, suckers
• Training methods: Stake main stem, support heavy branches
• Tools needed: Clean pruning shears, stakes, twine

🌾 EXPECTED YIELDS:
• Estimated harvest date: 75-90 days from transplanting
• Expected yield: 3-5 kg per plant (varies by variety)
• Market price range: ₹20-40 per kg (seasonal variation)
• Potential income: ₹15,000-25,000 per 100 plants
• Quality improvement: Consistent watering, balanced nutrition

⚠️ WARNING SIGNS TO WATCH:
• Yellow leaves may indicate nitrogen deficiency or overwatering
• Curled leaves suggest pest infestation or viral disease
• Slow growth indicates nutrient deficiency or root issues
• Wilting during day means water stress or root rot

💡 OPTIMIZATION TIPS:
• Increase yield 20-30% with drip irrigation and mulching
• Apply growth promoters during flower initiation stage
• Harvest at proper maturity for maximum market price
• Post-harvest: Handle carefully, store in cool dry place
• Use good quality seeds and maintain plant health records

Keep up the excellent work! Your healthy plants show good management. 🎉''';
  }
}

/// Disease recommendation data model
class DiseaseRecommendation {
  final String diseaseName;
  final String plantName;
  final double confidence;
  final String recommendation;
  final DiseaseSeverity severity;
  final int estimatedRecoveryDays;
  final DateTime timestamp;

  DiseaseRecommendation({
    required this.diseaseName,
    required this.plantName,
    required this.confidence,
    required this.recommendation,
    required this.severity,
    required this.estimatedRecoveryDays,
    required this.timestamp,
  });
}

/// Crop maintenance guide data model
class CropMaintenanceGuide {
  final String plantName;
  final String? growthStage;
  final String guide;
  final int estimatedHarvestDays;
  final DateTime timestamp;

  CropMaintenanceGuide({
    required this.plantName,
    this.growthStage,
    required this.guide,
    required this.estimatedHarvestDays,
    required this.timestamp,
  });
}

/// Disease severity levels
enum DiseaseSeverity { mild, moderate, severe }
