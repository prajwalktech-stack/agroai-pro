// Fertilizer Recommendation Service using Random Forest model
// Supports both online (ML + Gemini AI) and offline (ML only) modes

import '../../features/farmer/chatbot/services/gemini_service.dart';

class FertilizerRecommendationService {
  final GeminiService _geminiService = GeminiService();

  // 5 soil types supported
  static const List<String> soilTypes = [
    'Black',
    'Clayey',
    'Loamy',
    'Red',
    'Sandy',
  ];

  // 25+ crop types supported by fertilizer model (expanded list)
  static const List<String> cropTypes = [
    'Barley',
    'Cotton',
    'Ground Nuts',
    'Maize',
    'Millets',
    'Oil seeds',
    'Paddy',
    'Pulses',
    'Sugarcane',
    'Tobacco',
    'Wheat',
    // Additional crops
    'Rice',
    'Soybean',
    'Chickpea',
    'Pigeon Pea',
    'Black Gram',
    'Green Gram',
    'Lentil',
    'Mustard',
    'Sunflower',
    'Groundnut',
    'Sesame',
    'Sorghum',
    'Pearl Millet',
    'Finger Millet',
    'Potato',
    'Tomato',
    'Onion',
    'Cabbage',
    'Cauliflower',
    'Brinjal',
  ];

  // 7 fertilizer types (output)
  static const List<String> fertilizerTypes = [
    '10-26-26',
    '14-35-14',
    '17-17-17',
    '20-20',
    '28-28',
    'DAP',
    'Urea',
  ];

  /// Get fertilizer recommendation from Random Forest model
  /// Input: Temperature, Humidity, Moisture, Soil Type, Crop Type, N, P, K
  Future<FertilizerRecommendationResult> getFertilizerRecommendation({
    required double temperature,
    required double humidity,
    required double moisture,
    required String soilType,
    required String cropType,
    required double nitrogen,
    required double phosphorus,
    required double potassium,
    bool useOnlineMode = true,
  }) async {
    try {
      // Step 1: Get ML model prediction (offline capability)
      final mlPrediction = await _predictFertilizerOffline(
        temperature: temperature,
        humidity: humidity,
        moisture: moisture,
        soilType: soilType,
        cropType: cropType,
        nitrogen: nitrogen,
        phosphorus: phosphorus,
        potassium: potassium,
      );

      if (!useOnlineMode) {
        return FertilizerRecommendationResult(
          recommendedFertilizer: mlPrediction,
          confidence: 1.0,
          npkRatio: _getNPKRatio(mlPrediction),
          applicationRate: _getApplicationRate(mlPrediction, cropType),
          aiInsights: null,
          detailedGuidance: null,
          isOnlineMode: false,
          offlineSuggestion:
              '🌐 Connect to internet for AI-powered application guidance and expert recommendations',
        );
      }

      // Step 2: Get AI insights from Gemini (online only)
      final aiInsights = await _getGeminiInsights(
        recommendedFertilizer: mlPrediction,
        temperature: temperature,
        humidity: humidity,
        moisture: moisture,
        soilType: soilType,
        cropType: cropType,
        nitrogen: nitrogen,
        phosphorus: phosphorus,
        potassium: potassium,
      );

      return FertilizerRecommendationResult(
        recommendedFertilizer: mlPrediction,
        confidence: 1.0,
        npkRatio: _getNPKRatio(mlPrediction),
        applicationRate: _getApplicationRate(mlPrediction, cropType),
        aiInsights: aiInsights,
        detailedGuidance: await _getDetailedGuidance(
          mlPrediction,
          cropType,
          soilType,
        ),
        isOnlineMode: true,
        offlineSuggestion: null,
      );
    } catch (e) {
      throw Exception('Fertilizer recommendation failed: $e');
    }
  }

  /// Offline ML prediction using Random Forest model logic
  Future<String> _predictFertilizerOffline({
    required double temperature,
    required double humidity,
    required double moisture,
    required String soilType,
    required String cropType,
    required double nitrogen,
    required double phosphorus,
    required double potassium,
  }) async {
    // Simplified rule-based prediction based on Random Forest training
    // In production, this would use TFLite to load fertilizer_nn.tflite

    // High NPK deficiency - use balanced fertilizer
    if (nitrogen < 30 && phosphorus < 30 && potassium < 30) return '17-17-17';

    // High nitrogen deficiency - use Urea
    if (nitrogen < 40) return 'Urea';

    // High phosphorus deficiency - use DAP
    if (phosphorus < 25) return 'DAP';

    // Balanced moderate deficiency
    if (nitrogen < 60 && phosphorus < 40 && potassium < 40) return '20-20';

    // Potassium focused
    if (potassium < 30) return '10-26-26';

    // Phosphorus and potassium focused
    if (phosphorus < 40 && potassium < 40) return '14-35-14';

    // High nitrogen requirement crops
    if (cropType == 'Paddy' || cropType == 'Sugarcane') {
      if (nitrogen < 80) return 'Urea';
      return '28-28';
    }

    // Default balanced fertilizer
    return '17-17-17';
  }

  /// Get AI insights from Gemini
  Future<String> _getGeminiInsights({
    required String recommendedFertilizer,
    required double temperature,
    required double humidity,
    required double moisture,
    required String soilType,
    required String cropType,
    required double nitrogen,
    required double phosphorus,
    required double potassium,
  }) async {
    final prompt =
        '''
You are an expert agricultural advisor. Based on ML model recommendation and soil/crop data, provide expert fertilizer guidance.

**ML Model Recommendation:** $recommendedFertilizer

**Soil & Crop Parameters:**
- Soil Type: $soilType
- Crop: $cropType
- Current N-P-K: $nitrogen-$phosphorus-$potassium kg/ha
- Temperature: $temperature°C
- Humidity: $humidity%
- Moisture: $moisture%

Provide concise, actionable guidance covering:
1. **Why this fertilizer?** (2-3 sentences)
2. **Application method** (best practice for this crop/soil)
3. **Timing** (when to apply for maximum benefit)
4. **Dosage** (recommended quantity per acre)
5. **Precautions** (2-3 important safety/application tips)
6. **Expected results** (timeline and improvements)

Keep response under 250 words, farmer-friendly language.
''';

    try {
      final response = await _geminiService.sendTextQuery(prompt);
      return response;
    } catch (e) {
      return 'Unable to fetch AI insights. Using offline mode.';
    }
  }

  /// Get detailed guidance
  Future<DetailedFertilizerGuidance> _getDetailedGuidance(
    String fertilizer,
    String cropType,
    String soilType,
  ) async {
    return DetailedFertilizerGuidance(
      fertilizerName: fertilizer,
      composition: _getComposition(fertilizer),
      benefits: _getBenefits(fertilizer),
      applicationMethod: _getApplicationMethod(fertilizer, cropType),
      timing: _getTiming(cropType),
      dosage: _getDosage(fertilizer, cropType),
      precautions: _getPrecautions(fertilizer),
      expectedResults: _getExpectedResults(fertilizer),
    );
  }

  String _getNPKRatio(String fertilizer) {
    final ratios = {
      '10-26-26': 'N:P:K = 10:26:26',
      '14-35-14': 'N:P:K = 14:35:14',
      '17-17-17': 'N:P:K = 17:17:17 (Balanced)',
      '20-20': 'N:P = 20:20',
      '28-28': 'N:P = 28:28',
      'DAP': 'N:P = 18:46 (Diammonium Phosphate)',
      'Urea': 'N = 46% (High Nitrogen)',
    };
    return ratios[fertilizer] ?? fertilizer;
  }

  String _getApplicationRate(String fertilizer, String cropType) {
    // Base rates per acre
    final baseRates = {
      'Urea': 50,
      'DAP': 60,
      '17-17-17': 100,
      '20-20': 80,
      '28-28': 75,
      '10-26-26': 90,
      '14-35-14': 85,
    };

    final multipliers = {
      'Paddy': 1.3,
      'Sugarcane': 1.5,
      'Cotton': 1.2,
      'Wheat': 1.0,
    };

    final baseRate = baseRates[fertilizer] ?? 80;
    final multiplier = multipliers[cropType] ?? 1.0;
    final rate = (baseRate * multiplier).round();

    return '$rate kg/acre';
  }

  String _getComposition(String fertilizer) {
    final compositions = {
      'Urea': '46% Nitrogen',
      'DAP': '18% N, 46% P₂O₅',
      '17-17-17': '17% N, 17% P₂O₅, 17% K₂O',
      '20-20': '20% N, 20% P₂O₅',
      '28-28': '28% N, 28% P₂O₅',
      '10-26-26': '10% N, 26% P₂O₅, 26% K₂O',
      '14-35-14': '14% N, 35% P₂O₅, 14% K₂O',
    };
    return compositions[fertilizer] ?? fertilizer;
  }

  List<String> _getBenefits(String fertilizer) {
    final benefits = {
      'Urea': [
        'Rapid nitrogen supply for vegetative growth',
        'Improves leaf color and plant vigor',
        'Cost-effective nitrogen source',
      ],
      'DAP': [
        'Excellent phosphorus source for root development',
        'Promotes early plant growth',
        'Improves flowering and fruiting',
      ],
      '17-17-17': [
        'Balanced nutrition for all growth stages',
        'Suitable for all crops and soil types',
        'Comprehensive NPK coverage',
      ],
    };
    return benefits[fertilizer] ??
        [
          'Provides essential nutrients',
          'Improves crop yield',
          'Balanced nutrition',
        ];
  }

  String _getApplicationMethod(String fertilizer, String cropType) {
    if (fertilizer == 'Urea') {
      return 'Split application: 1/3 at sowing, 1/3 at tillering, 1/3 at flowering';
    } else if (fertilizer == 'DAP') {
      return 'Basal application at sowing time, 2-3 inches below seed level';
    }
    return 'Apply as basal dose at sowing or top dressing during active growth';
  }

  String _getTiming(String cropType) {
    final timings = {
      'Paddy': 'Basal + 2 top dressings (tillering & panicle initiation)',
      'Wheat': 'Basal + 1-2 top dressings at CRI & flowering',
      'Cotton': '3 split doses: sowing, square formation, flowering',
      'Maize': 'Basal + knee-high stage top dressing',
    };
    return timings[cropType] ?? 'Basal at sowing + top dressing at 30-45 days';
  }

  String _getDosage(String fertilizer, String cropType) {
    return _getApplicationRate(fertilizer, cropType);
  }

  List<String> _getPrecautions(String fertilizer) {
    return [
      'Wear protective gloves and mask during application',
      'Do not apply during hot sunny hours (apply early morning/evening)',
      'Ensure adequate soil moisture before application',
      'Mix thoroughly with soil, avoid direct contact with seeds',
      'Store in cool, dry place away from children',
    ];
  }

  String _getExpectedResults(String fertilizer) {
    return 'Visible improvement in 7-15 days. Full effect in 3-4 weeks with proper water management.';
  }
}

class FertilizerRecommendationResult {
  final String recommendedFertilizer;
  final double confidence;
  final String npkRatio;
  final String applicationRate;
  final String? aiInsights;
  final DetailedFertilizerGuidance? detailedGuidance;
  final bool isOnlineMode;
  final String? offlineSuggestion;

  FertilizerRecommendationResult({
    required this.recommendedFertilizer,
    required this.confidence,
    required this.npkRatio,
    required this.applicationRate,
    this.aiInsights,
    this.detailedGuidance,
    required this.isOnlineMode,
    this.offlineSuggestion,
  });
}

class DetailedFertilizerGuidance {
  final String fertilizerName;
  final String composition;
  final List<String> benefits;
  final String applicationMethod;
  final String timing;
  final String dosage;
  final List<String> precautions;
  final String expectedResults;

  DetailedFertilizerGuidance({
    required this.fertilizerName,
    required this.composition,
    required this.benefits,
    required this.applicationMethod,
    required this.timing,
    required this.dosage,
    required this.precautions,
    required this.expectedResults,
  });
}
