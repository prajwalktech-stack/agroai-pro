import 'dart:convert';
import 'package:google_generative_ai/google_generative_ai.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Service for fetching detailed analysis from Gemini AI
class DetailedAnalysisService {
  final String geminiApiKey;
  late final GenerativeModel _model;

  DetailedAnalysisService({required this.geminiApiKey}) {
    _model = GenerativeModel(
      model: 'gemini-2.0-flash-exp',
      apiKey: geminiApiKey,
    );
  }

  /// Get detailed analysis for a diseased plant
  Future<DetailedDiseaseAnalysis> getDiseasedPlantAnalysis({
    required String plantName,
    required String diseaseName,
    required int confidence,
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
          ? '\n\nIMPORTANT: Provide all text content in $userLanguageName language. All descriptions, recommendations, and labels must be in $userLanguageName. Keep only the JSON structure keys in English.\n'
          : '';

      final prompt =
          '''
You are an expert agricultural pathologist. Provide a comprehensive analysis of the following plant disease in JSON format.$languageInstruction

Plant: $plantName
Disease: $diseaseName
Detection Confidence: $confidence%

Return ONLY a valid JSON object with this exact structure (no markdown, no code blocks):
{
  "diseaseInfo": {
    "severity": "High/Medium/Low Severity",
    "category": "Fungal/Bacterial/Viral Disease",
    "type": "Early/Late Season Disease",
    "spreadRate": "Fast/Medium/Slow (timeframe)"
  },
  "riskLevel": "High/Medium/Low - Act within X hours/days",
  "symptoms": {
    "primary": ["symptom1", "symptom2", "symptom3"],
    "secondary": ["symptom1", "symptom2"]
  },
  "causes": {
    "primaryCauses": ["cause1", "cause2", "cause3"],
    "environmentalFactors": ["factor1", "factor2"]
  },
  "treatment": {
    "immediate": ["action1", "action2", "action3"],
    "chemical": ["treatment1 (brand name, dosage)", "treatment2"],
    "organic": ["organic option1", "organic option2"],
    "applicationSchedule": "Apply every X days for Y weeks"
  },
  "prevention": {
    "cultural": ["practice1", "practice2", "practice3"],
    "chemicalPrevention": ["preventive spray1", "preventive spray2"]
  },
  "environmentalConditions": {
    "optimalTemperature": "20-25°C",
    "optimalHumidity": "50-70%",
    "sunlightNeeds": "6-8 hours/day",
    "airCirculation": "Good/Moderate/High"
  },
  "recoveryTimeline": "Expected recovery in 2-4 weeks with proper treatment",
  "warningSignsWorsening": ["sign1", "sign2", "sign3"]
}
''';

      final response = await _model.generateContent([Content.text(prompt)]);
      final text = response.text?.trim() ?? '';

      // Clean up the response
      String jsonText = text;
      if (jsonText.startsWith('```json')) {
        jsonText = jsonText.substring(7);
      }
      if (jsonText.startsWith('```')) {
        jsonText = jsonText.substring(3);
      }
      if (jsonText.endsWith('```')) {
        jsonText = jsonText.substring(0, jsonText.length - 3);
      }
      jsonText = jsonText.trim();

      final json = jsonDecode(jsonText) as Map<String, dynamic>;
      return DetailedDiseaseAnalysis.fromJson(json);
    } catch (e) {
      // Error fetching disease analysis, using fallback
      return _getFallbackDiseaseAnalysis(plantName, diseaseName);
    }
  }

  /// Get detailed analysis for a healthy plant
  Future<DetailedHealthAnalysis> getHealthyPlantAnalysis({
    required String plantName,
    required int confidence,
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
          ? '\n\nIMPORTANT: Provide all text content in $userLanguageName language. All descriptions, recommendations, and labels must be in $userLanguageName. Keep only the JSON structure keys in English.\n'
          : '';

      final prompt =
          '''
You are an expert horticulturist. Provide comprehensive care recommendations for a healthy $plantName plant in JSON format.$languageInstruction

Plant: $plantName
Health Status: Healthy
Detection Confidence: $confidence%

Return ONLY a valid JSON object with this exact structure (no markdown, no code blocks):
{
  "healthIndicators": {
    "leafColor": {"status": "Vibrant Green", "score": 1.0},
    "leafStructure": {"status": "Normal & Firm", "score": 1.0},
    "growthPattern": {"status": "Healthy", "score": 1.0},
    "diseasePresence": {"status": "None Detected", "score": 1.0}
  },
  "careRecommendations": {
    "watering": {
      "frequency": "2-3 times per week",
      "amount": "Water deeply until soil is moist 2-3 inches down",
      "tips": ["Allow topsoil to dry between waterings", "Avoid waterlogging", "Water in early morning"]
    },
    "fertilization": {
      "frequency": "Every 2-3 weeks",
      "amount": "Balanced NPK 19:19:19 fertilizer",
      "tips": ["During growing season only", "Reduce in winter", "Follow package instructions"]
    },
    "pestPrevention": {
      "frequency": "Weekly inspection",
      "amount": "Neem oil solution spray",
      "tips": ["Spray early morning or evening", "Cover both sides of leaves", "Use as preventive measure"]
    },
    "pruning": {
      "frequency": "As needed",
      "amount": "Remove dead or yellowing leaves",
      "tips": ["Use clean, sharp tools", "Prune for air circulation", "Remove diseased parts immediately"]
    },
    "sunlight": {
      "frequency": "6-8 hours daily",
      "amount": "Full to partial sun",
      "tips": ["Protect from harsh afternoon sun", "Ensure consistent light", "Rotate plant weekly"]
    }
  },
  "bestPractices": [
    {"title": "Regular Monitoring", "description": "Inspect plant daily for changes in color, texture, or growth"},
    {"title": "Proper Spacing", "description": "Maintain 18-24 inches between plants for air circulation"},
    {"title": "Soil Health", "description": "Use well-draining soil rich in organic matter"},
    {"title": "Preventive Care", "description": "Apply treatments before disease season"},
    {"title": "Documentation", "description": "Keep records of care activities and growth progress"}
  ],
  "growthTips": [
    {"emoji": "🌱", "title": "Seed Selection", "description": "Use disease-resistant varieties"},
    {"emoji": "🏡", "title": "Companion Planting", "description": "Plant basil, marigold nearby to repel pests"},
    {"emoji": "💪", "title": "Strengthening", "description": "Apply seaweed extract for stronger plants"},
    {"emoji": "🌡️", "title": "Temperature", "description": "Ideal 20-25°C day, 15-20°C night"}
  ],
  "environmentalConditions": {
    "optimalTemperature": "20-25°C",
    "optimalHumidity": "60-70%",
    "sunlightNeeds": "6-8 hours/day",
    "airCirculation": "Good ventilation"
  },
  "seasonalCare": {
    "spring": "Increase watering, start fertilizing, prune for shape",
    "summer": "Water more frequently, protect from extreme heat, monitor pests",
    "autumn": "Reduce watering, stop fertilizing, prepare for dormancy",
    "winter": "Minimal watering, no fertilizer, protect from frost"
  }
}
''';

      final response = await _model.generateContent([Content.text(prompt)]);
      final text = response.text?.trim() ?? '';

      // Clean up the response
      String jsonText = text;
      if (jsonText.startsWith('```json')) {
        jsonText = jsonText.substring(7);
      }
      if (jsonText.startsWith('```')) {
        jsonText = jsonText.substring(3);
      }
      if (jsonText.endsWith('```')) {
        jsonText = jsonText.substring(0, jsonText.length - 3);
      }
      jsonText = jsonText.trim();

      final json = jsonDecode(jsonText) as Map<String, dynamic>;
      return DetailedHealthAnalysis.fromJson(json);
    } catch (e) {
      // Error fetching health analysis, using fallback
      return _getFallbackHealthAnalysis(plantName);
    }
  }

  DetailedDiseaseAnalysis _getFallbackDiseaseAnalysis(
    String plantName,
    String diseaseName,
  ) {
    return DetailedDiseaseAnalysis(
      diseaseInfo: DiseaseInfo(
        severity: 'Medium Severity',
        category: 'Fungal Disease',
        type: 'Seasonal Disease',
        spreadRate: 'Medium (1-2 weeks)',
      ),
      riskLevel: 'Medium - Act within 48 hours',
      symptoms: DiseaseSymptoms(
        primary: [
          'Yellowing or browning of leaves',
          'Spots or lesions on plant surfaces',
          'Wilting or drooping leaves',
        ],
        secondary: ['Stunted growth', 'Leaf curl or distortion'],
      ),
      causes: DiseaseCauses(
        primaryCauses: [
          'Fungal or bacterial infection',
          'Poor air circulation',
          'Excessive moisture',
        ],
        environmentalFactors: ['High humidity', 'Temperature fluctuations'],
      ),
      treatment: TreatmentProtocol(
        immediate: [
          'Isolate affected plant immediately',
          'Remove infected leaves and dispose properly',
          'Improve air circulation around plant',
        ],
        chemical: [
          'Apply copper-based fungicide (follow label instructions)',
          'Use systemic fungicide for severe cases',
        ],
        organic: [
          'Neem oil spray (2-3 times per week)',
          'Baking soda solution (1 tsp per liter)',
        ],
        applicationSchedule: 'Apply treatment every 7-10 days',
      ),
      prevention: DiseasePrevention(
        cultural: [
          'Ensure proper spacing between plants',
          'Water at base, avoid wetting leaves',
          'Remove plant debris regularly',
        ],
        chemicalPrevention: [
          'Preventive fungicide spray monthly',
          'Copper spray before rainy season',
        ],
      ),
      environmentalConditions: EnvironmentalConditions(
        optimalTemperature: '20-25°C',
        optimalHumidity: '50-70%',
        sunlightNeeds: '6-8 hours/day',
        airCirculation: 'Good ventilation',
      ),
      recoveryTimeline: '2-4 weeks with proper treatment',
      warningSignsWorsening: [
        'Disease spreading despite treatment',
        'Plant wilting severely',
        'Multiple plants affected',
      ],
    );
  }

  DetailedHealthAnalysis _getFallbackHealthAnalysis(String plantName) {
    return DetailedHealthAnalysis(
      healthIndicators: {
        'leafColor': HealthIndicator(status: 'Vibrant Green', score: 1.0),
        'leafStructure': HealthIndicator(status: 'Normal & Firm', score: 1.0),
        'growthPattern': HealthIndicator(status: 'Healthy', score: 1.0),
        'diseasePresence': HealthIndicator(status: 'None Detected', score: 1.0),
      },
      careRecommendations: CareRecommendations(
        watering: CareDetail(
          frequency: '2-3 times per week',
          amount: 'Water deeply until soil is moist',
          tips: ['Allow topsoil to dry', 'Avoid waterlogging'],
        ),
        fertilization: CareDetail(
          frequency: 'Every 2-3 weeks',
          amount: 'Balanced NPK fertilizer',
          tips: ['During growing season', 'Follow package instructions'],
        ),
        pestPrevention: CareDetail(
          frequency: 'Weekly',
          amount: 'Neem oil solution',
          tips: ['Spray early morning', 'Cover both leaf sides'],
        ),
        pruning: CareDetail(
          frequency: 'As needed',
          amount: 'Remove dead leaves',
          tips: ['Use clean tools', 'Improve air circulation'],
        ),
        sunlight: CareDetail(
          frequency: '6-8 hours daily',
          amount: 'Full to partial sun',
          tips: ['Protect from harsh sun', 'Rotate weekly'],
        ),
      ),
      bestPractices: [
        BestPractice(
          title: 'Regular Monitoring',
          description: 'Inspect plant daily for changes',
        ),
        BestPractice(
          title: 'Proper Spacing',
          description: 'Maintain adequate spacing for air flow',
        ),
      ],
      growthTips: [
        GrowthTip(
          emoji: '🌱',
          title: 'Seed Selection',
          description: 'Use disease-resistant varieties',
        ),
      ],
      environmentalConditions: EnvironmentalConditions(
        optimalTemperature: '20-25°C',
        optimalHumidity: '60-70%',
        sunlightNeeds: '6-8 hours/day',
        airCirculation: 'Good ventilation',
      ),
      seasonalCare: {},
    );
  }
}

// Data Models
class DetailedDiseaseAnalysis {
  final DiseaseInfo diseaseInfo;
  final String riskLevel;
  final DiseaseSymptoms symptoms;
  final DiseaseCauses causes;
  final TreatmentProtocol treatment;
  final DiseasePrevention prevention;
  final EnvironmentalConditions environmentalConditions;
  final String recoveryTimeline;
  final List<String> warningSignsWorsening;

  DetailedDiseaseAnalysis({
    required this.diseaseInfo,
    required this.riskLevel,
    required this.symptoms,
    required this.causes,
    required this.treatment,
    required this.prevention,
    required this.environmentalConditions,
    required this.recoveryTimeline,
    required this.warningSignsWorsening,
  });

  factory DetailedDiseaseAnalysis.fromJson(Map<String, dynamic> json) {
    return DetailedDiseaseAnalysis(
      diseaseInfo: DiseaseInfo.fromJson(json['diseaseInfo']),
      riskLevel: json['riskLevel'] ?? 'Medium',
      symptoms: DiseaseSymptoms.fromJson(json['symptoms']),
      causes: DiseaseCauses.fromJson(json['causes']),
      treatment: TreatmentProtocol.fromJson(json['treatment']),
      prevention: DiseasePrevention.fromJson(json['prevention']),
      environmentalConditions: EnvironmentalConditions.fromJson(
        json['environmentalConditions'],
      ),
      recoveryTimeline: json['recoveryTimeline'] ?? '2-4 weeks',
      warningSignsWorsening: List<String>.from(
        json['warningSignsWorsening'] ?? [],
      ),
    );
  }
}

class DiseaseInfo {
  final String severity;
  final String category;
  final String type;
  final String spreadRate;

  DiseaseInfo({
    required this.severity,
    required this.category,
    required this.type,
    required this.spreadRate,
  });

  factory DiseaseInfo.fromJson(Map<String, dynamic> json) {
    return DiseaseInfo(
      severity: json['severity'] ?? 'Medium',
      category: json['category'] ?? 'Fungal Disease',
      type: json['type'] ?? 'Seasonal',
      spreadRate: json['spreadRate'] ?? 'Medium',
    );
  }
}

class DiseaseSymptoms {
  final List<String> primary;
  final List<String> secondary;

  DiseaseSymptoms({required this.primary, required this.secondary});

  factory DiseaseSymptoms.fromJson(Map<String, dynamic> json) {
    return DiseaseSymptoms(
      primary: List<String>.from(json['primary'] ?? []),
      secondary: List<String>.from(json['secondary'] ?? []),
    );
  }
}

class DiseaseCauses {
  final List<String> primaryCauses;
  final List<String> environmentalFactors;

  DiseaseCauses({
    required this.primaryCauses,
    required this.environmentalFactors,
  });

  factory DiseaseCauses.fromJson(Map<String, dynamic> json) {
    return DiseaseCauses(
      primaryCauses: List<String>.from(json['primaryCauses'] ?? []),
      environmentalFactors: List<String>.from(
        json['environmentalFactors'] ?? [],
      ),
    );
  }
}

class TreatmentProtocol {
  final List<String> immediate;
  final List<String> chemical;
  final List<String> organic;
  final String applicationSchedule;

  TreatmentProtocol({
    required this.immediate,
    required this.chemical,
    required this.organic,
    required this.applicationSchedule,
  });

  factory TreatmentProtocol.fromJson(Map<String, dynamic> json) {
    return TreatmentProtocol(
      immediate: List<String>.from(json['immediate'] ?? []),
      chemical: List<String>.from(json['chemical'] ?? []),
      organic: List<String>.from(json['organic'] ?? []),
      applicationSchedule: json['applicationSchedule'] ?? 'Every 7-10 days',
    );
  }
}

class DiseasePrevention {
  final List<String> cultural;
  final List<String> chemicalPrevention;

  DiseasePrevention({required this.cultural, required this.chemicalPrevention});

  factory DiseasePrevention.fromJson(Map<String, dynamic> json) {
    return DiseasePrevention(
      cultural: List<String>.from(json['cultural'] ?? []),
      chemicalPrevention: List<String>.from(json['chemicalPrevention'] ?? []),
    );
  }
}

class DetailedHealthAnalysis {
  final Map<String, HealthIndicator> healthIndicators;
  final CareRecommendations careRecommendations;
  final List<BestPractice> bestPractices;
  final List<GrowthTip> growthTips;
  final EnvironmentalConditions environmentalConditions;
  final Map<String, String> seasonalCare;

  DetailedHealthAnalysis({
    required this.healthIndicators,
    required this.careRecommendations,
    required this.bestPractices,
    required this.growthTips,
    required this.environmentalConditions,
    required this.seasonalCare,
  });

  factory DetailedHealthAnalysis.fromJson(Map<String, dynamic> json) {
    final indicators = <String, HealthIndicator>{};
    (json['healthIndicators'] as Map<String, dynamic>).forEach((key, value) {
      indicators[key] = HealthIndicator.fromJson(value);
    });

    return DetailedHealthAnalysis(
      healthIndicators: indicators,
      careRecommendations: CareRecommendations.fromJson(
        json['careRecommendations'],
      ),
      bestPractices: (json['bestPractices'] as List)
          .map((e) => BestPractice.fromJson(e))
          .toList(),
      growthTips: (json['growthTips'] as List)
          .map((e) => GrowthTip.fromJson(e))
          .toList(),
      environmentalConditions: EnvironmentalConditions.fromJson(
        json['environmentalConditions'],
      ),
      seasonalCare: Map<String, String>.from(json['seasonalCare'] ?? {}),
    );
  }
}

class HealthIndicator {
  final String status;
  final double score;

  HealthIndicator({required this.status, required this.score});

  factory HealthIndicator.fromJson(Map<String, dynamic> json) {
    return HealthIndicator(
      status: json['status'] ?? 'Good',
      score: (json['score'] ?? 1.0).toDouble(),
    );
  }
}

class CareRecommendations {
  final CareDetail watering;
  final CareDetail fertilization;
  final CareDetail pestPrevention;
  final CareDetail pruning;
  final CareDetail sunlight;

  CareRecommendations({
    required this.watering,
    required this.fertilization,
    required this.pestPrevention,
    required this.pruning,
    required this.sunlight,
  });

  factory CareRecommendations.fromJson(Map<String, dynamic> json) {
    return CareRecommendations(
      watering: CareDetail.fromJson(json['watering']),
      fertilization: CareDetail.fromJson(json['fertilization']),
      pestPrevention: CareDetail.fromJson(json['pestPrevention']),
      pruning: CareDetail.fromJson(json['pruning']),
      sunlight: CareDetail.fromJson(json['sunlight']),
    );
  }
}

class CareDetail {
  final String frequency;
  final String amount;
  final List<String> tips;

  CareDetail({
    required this.frequency,
    required this.amount,
    required this.tips,
  });

  factory CareDetail.fromJson(Map<String, dynamic> json) {
    return CareDetail(
      frequency: json['frequency'] ?? '',
      amount: json['amount'] ?? '',
      tips: List<String>.from(json['tips'] ?? []),
    );
  }
}

class BestPractice {
  final String title;
  final String description;

  BestPractice({required this.title, required this.description});

  factory BestPractice.fromJson(Map<String, dynamic> json) {
    return BestPractice(
      title: json['title'] ?? '',
      description: json['description'] ?? '',
    );
  }
}

class GrowthTip {
  final String emoji;
  final String title;
  final String description;

  GrowthTip({
    required this.emoji,
    required this.title,
    required this.description,
  });

  factory GrowthTip.fromJson(Map<String, dynamic> json) {
    return GrowthTip(
      emoji: json['emoji'] ?? '🌱',
      title: json['title'] ?? '',
      description: json['description'] ?? '',
    );
  }
}

class EnvironmentalConditions {
  final String optimalTemperature;
  final String optimalHumidity;
  final String sunlightNeeds;
  final String airCirculation;

  EnvironmentalConditions({
    required this.optimalTemperature,
    required this.optimalHumidity,
    required this.sunlightNeeds,
    required this.airCirculation,
  });

  factory EnvironmentalConditions.fromJson(Map<String, dynamic> json) {
    return EnvironmentalConditions(
      optimalTemperature: json['optimalTemperature'] ?? '20-25°C',
      optimalHumidity: json['optimalHumidity'] ?? '50-70%',
      sunlightNeeds: json['sunlightNeeds'] ?? '6-8 hours/day',
      airCirculation: json['airCirculation'] ?? 'Good',
    );
  }
}
