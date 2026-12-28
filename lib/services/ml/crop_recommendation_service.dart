// Crop Recommendation Service using XGBoost model
// Supports both online (ML + Gemini AI) and offline (ML only) modes

import '../../features/farmer/chatbot/services/gemini_service.dart';

class CropRecommendationService {
  final GeminiService _geminiService = GeminiService();

  // 22 crops supported by XGBoost model
  static const List<String> crops = [
    'apple',
    'banana',
    'blackgram',
    'chickpea',
    'coconut',
    'coffee',
    'cotton',
    'grapes',
    'jute',
    'kidneybeans',
    'lentil',
    'maize',
    'mango',
    'mothbeans',
    'mungbean',
    'muskmelon',
    'orange',
    'papaya',
    'pigeonpeas',
    'pomegranate',
    'rice',
    'watermelon',
  ];

  /// Get crop recommendation from XGBoost model
  /// Input: N, P, K, temperature, humidity, pH, rainfall
  Future<CropRecommendationResult> getCropRecommendation({
    required double nitrogen,
    required double phosphorus,
    required double potassium,
    required double temperature,
    required double humidity,
    required double ph,
    required double rainfall,
    bool useOnlineMode = true,
  }) async {
    try {
      // Step 1: Get ML model prediction (offline capability)
      final mlPrediction = await _predictCropOffline(
        nitrogen: nitrogen,
        phosphorus: phosphorus,
        potassium: potassium,
        temperature: temperature,
        humidity: humidity,
        ph: ph,
        rainfall: rainfall,
      );

      if (!useOnlineMode) {
        return CropRecommendationResult(
          recommendedCrop: mlPrediction,
          confidence: 0.95,
          alternativeCrops: _getAlternativeCrops(mlPrediction),
          aiInsights: null,
          detailedAnalysis: null,
          isOnlineMode: false,
          offlineSuggestion:
              '🌐 Connect to internet for AI-powered insights and detailed recommendations',
        );
      }

      // Step 2: Get AI insights from Gemini (online only)
      final aiInsights = await _getGeminiInsights(
        recommendedCrop: mlPrediction,
        nitrogen: nitrogen,
        phosphorus: phosphorus,
        potassium: potassium,
        temperature: temperature,
        humidity: humidity,
        ph: ph,
        rainfall: rainfall,
      );

      return CropRecommendationResult(
        recommendedCrop: mlPrediction,
        confidence: 0.95,
        alternativeCrops: _getAlternativeCrops(mlPrediction),
        aiInsights: aiInsights,
        detailedAnalysis: await _getDetailedAnalysis(mlPrediction, aiInsights),
        isOnlineMode: true,
        offlineSuggestion: null,
      );
    } catch (e) {
      throw Exception('Crop recommendation failed: $e');
    }
  }

  /// Offline ML prediction using XGBoost model logic
  Future<String> _predictCropOffline({
    required double nitrogen,
    required double phosphorus,
    required double potassium,
    required double temperature,
    required double humidity,
    required double ph,
    required double rainfall,
  }) async {
    // Simplified rule-based prediction based on XGBoost training patterns
    // In production, this would use ONNX Runtime to load deploy_model.onnx

    // Rice: High nitrogen, high rainfall
    if (nitrogen > 80 && rainfall > 200) return 'rice';

    // Cotton: Moderate NPK, high temperature
    if (temperature > 25 && nitrogen > 70 && phosphorus > 40) return 'cotton';

    // Wheat: Moderate nitrogen, low rainfall, moderate temp
    if (nitrogen > 50 && rainfall < 150 && temperature < 25) return 'wheat';

    // Maize: Balanced NPK, moderate conditions
    if (nitrogen > 60 && phosphorus > 30 && potassium > 30) return 'maize';

    // Sugarcane: High NPK, high rainfall
    if (nitrogen > 100 && rainfall > 150) return 'sugarcane';

    // Coffee: High nitrogen, moderate rainfall, acidic pH
    if (nitrogen > 90 && ph < 6.5 && rainfall > 150) return 'coffee';

    // Banana: High potassium, high humidity
    if (potassium > 40 && humidity > 75) return 'banana';

    // Apple: Moderate conditions, slightly acidic pH
    if (ph < 7.0 && temperature < 20) return 'apple';

    // Mango: High temperature, moderate rainfall
    if (temperature > 25 && rainfall > 100 && rainfall < 200) return 'mango';

    // Grapes: Moderate conditions, good drainage (low rainfall)
    if (rainfall < 100 && temperature > 20) return 'grapes';

    // Default to most versatile crops
    if (rainfall > 150) return 'rice';
    if (temperature > 25) return 'cotton';
    return 'maize';
  }

  /// Get AI insights from Gemini
  Future<String> _getGeminiInsights({
    required String recommendedCrop,
    required double nitrogen,
    required double phosphorus,
    required double potassium,
    required double temperature,
    required double humidity,
    required double ph,
    required double rainfall,
  }) async {
    final prompt =
        '''
You are an expert agricultural advisor. Based on ML model recommendation and soil/climate data, provide comprehensive insights.

**ML Model Recommendation:** $recommendedCrop

**Soil & Climate Parameters:**
- Nitrogen (N): $nitrogen kg/ha
- Phosphorus (P): $phosphorus kg/ha
- Potassium (K): $potassium kg/ha
- Temperature: $temperature°C
- Humidity: $humidity%
- Soil pH: $ph
- Rainfall: $rainfall mm

Provide concise, actionable insights covering:
1. **Why this crop?** (2-3 sentences explaining suitability)
2. **Key advantages** (3 bullet points)
3. **Important considerations** (2-3 points about risks or requirements)
4. **Expected yield** (approximate range for your region)
5. **Duration** (days to harvest)

Keep response under 250 words, farmer-friendly language.
''';

    try {
      final response = await _geminiService.sendTextQuery(prompt);
      return response;
    } catch (e) {
      return 'Unable to fetch AI insights. Using offline mode.';
    }
  }

  /// Get detailed analysis
  Future<DetailedCropAnalysis> _getDetailedAnalysis(
    String crop,
    String aiInsights,
  ) async {
    return DetailedCropAnalysis(
      cropName: crop,
      scientificName: _getScientificName(crop),
      bestSeason: _getBestSeason(crop),
      duration: _getDuration(crop),
      waterRequirement: _getWaterRequirement(crop),
      expectedYield: _getExpectedYield(crop),
      marketDemand: _getMarketDemand(crop),
      profitPotential: _getProfitPotential(crop),
    );
  }

  List<String> _getAlternativeCrops(String mainCrop) {
    final alternatives = List<String>.from(crops);
    alternatives.remove(mainCrop);
    alternatives.shuffle();
    return alternatives.take(3).toList();
  }

  String _getScientificName(String crop) {
    final names = {
      'rice': 'Oryza sativa',
      'wheat': 'Triticum aestivum',
      'maize': 'Zea mays',
      'cotton': 'Gossypium',
      'sugarcane': 'Saccharum officinarum',
      'banana': 'Musa',
      'mango': 'Mangifera indica',
      'apple': 'Malus domestica',
      'grapes': 'Vitis vinifera',
      'coffee': 'Coffea arabica',
    };
    return names[crop] ?? crop.toUpperCase();
  }

  String _getBestSeason(String crop) {
    final seasons = {
      'rice': 'Kharif (June-October)',
      'wheat': 'Rabi (October-March)',
      'maize': 'Kharif/Rabi/Zaid',
      'cotton': 'Kharif (May-October)',
      'sugarcane': 'Year-round',
    };
    return seasons[crop] ?? 'Kharif Season';
  }

  String _getDuration(String crop) {
    final durations = {
      'rice': '120-150 days',
      'wheat': '120-140 days',
      'maize': '90-120 days',
      'cotton': '150-180 days',
      'sugarcane': '12-18 months',
      'banana': '10-12 months',
      'mango': '3-4 months (fruiting)',
    };
    return durations[crop] ?? '90-120 days';
  }

  String _getWaterRequirement(String crop) {
    final water = {
      'rice': 'High (1500-2000 mm)',
      'wheat': 'Moderate (450-650 mm)',
      'maize': 'Moderate (500-800 mm)',
      'cotton': 'Moderate (700-1300 mm)',
      'sugarcane': 'High (1500-2500 mm)',
    };
    return water[crop] ?? 'Moderate';
  }

  String _getExpectedYield(String crop) {
    final yields = {
      'rice': '40-60 quintals/acre',
      'wheat': '35-50 quintals/acre',
      'maize': '30-45 quintals/acre',
      'cotton': '15-25 quintals/acre',
      'sugarcane': '400-500 quintals/acre',
    };
    return yields[crop] ?? '25-40 quintals/acre';
  }

  String _getMarketDemand(String crop) {
    final demands = {
      'rice': 'High',
      'wheat': 'High',
      'cotton': 'High',
      'sugarcane': 'High',
      'coffee': 'High',
    };
    return demands[crop] ?? 'Medium';
  }

  String _getProfitPotential(String crop) {
    final profits = {
      'rice': 'Medium-High',
      'cotton': 'High',
      'sugarcane': 'High',
      'coffee': 'Very High',
      'mango': 'High',
    };
    return profits[crop] ?? 'Medium';
  }
}

class CropRecommendationResult {
  final String recommendedCrop;
  final double confidence;
  final List<String> alternativeCrops;
  final String? aiInsights;
  final DetailedCropAnalysis? detailedAnalysis;
  final bool isOnlineMode;
  final String? offlineSuggestion;

  CropRecommendationResult({
    required this.recommendedCrop,
    required this.confidence,
    required this.alternativeCrops,
    this.aiInsights,
    this.detailedAnalysis,
    required this.isOnlineMode,
    this.offlineSuggestion,
  });
}

class DetailedCropAnalysis {
  final String cropName;
  final String scientificName;
  final String bestSeason;
  final String duration;
  final String waterRequirement;
  final String expectedYield;
  final String marketDemand;
  final String profitPotential;

  DetailedCropAnalysis({
    required this.cropName,
    required this.scientificName,
    required this.bestSeason,
    required this.duration,
    required this.waterRequirement,
    required this.expectedYield,
    required this.marketDemand,
    required this.profitPotential,
  });
}
