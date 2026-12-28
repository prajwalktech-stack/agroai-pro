import 'dart:convert';
import 'dart:developer' as developer;
import '../../../../../../features/farmer/chatbot/services/gemini_service.dart';

class PlantInfo {
  final String plantName;
  final String scientificName;
  final String family;
  final String description;
  final List<String> commonNames;
  final List<String> varieties;

  // Growth Information
  final String climate;
  final String soilType;
  final String waterRequirement;
  final String sunlightRequirement;
  final String growthDuration;
  final List<String> seasonalInfo;

  // Diseases & Pests
  final List<Disease> commonDiseases;
  final List<Pest> commonPests;
  final List<String> preventiveMeasures;

  // Agricultural Aspects
  final List<CriticalPhase> criticalPhases;
  final List<String> fertilizationSchedule;
  final List<String> irrigationSchedule;
  final String harvestingMethod;
  final String yieldPerAcre;

  // Market Information
  final MarketValue currentMarketValue;
  final List<String> marketTrends;
  final List<String> exportPotential;

  // Medicinal & Uses
  final List<MedicinalUse> medicinalUses;
  final List<String> ayurvedicUses;
  final List<String> modernMedicineUses;
  final List<String> nutritionalValue;
  final List<String> culinaryUses;

  // Additional Information
  final List<String> industrialUses;
  final List<String> culturalSignificance;
  final List<String> conservationStatus;
  final List<String> researchAreas;

  PlantInfo({
    required this.plantName,
    required this.scientificName,
    required this.family,
    required this.description,
    required this.commonNames,
    required this.varieties,
    required this.climate,
    required this.soilType,
    required this.waterRequirement,
    required this.sunlightRequirement,
    required this.growthDuration,
    required this.seasonalInfo,
    required this.commonDiseases,
    required this.commonPests,
    required this.preventiveMeasures,
    required this.criticalPhases,
    required this.fertilizationSchedule,
    required this.irrigationSchedule,
    required this.harvestingMethod,
    required this.yieldPerAcre,
    required this.currentMarketValue,
    required this.marketTrends,
    required this.exportPotential,
    required this.medicinalUses,
    required this.ayurvedicUses,
    required this.modernMedicineUses,
    required this.nutritionalValue,
    required this.culinaryUses,
    required this.industrialUses,
    required this.culturalSignificance,
    required this.conservationStatus,
    required this.researchAreas,
  });

  factory PlantInfo.fromJson(Map<String, dynamic> json) {
    return PlantInfo(
      plantName: json['plantName'] ?? '',
      scientificName: json['scientificName'] ?? '',
      family: json['family'] ?? '',
      description: json['description'] ?? '',
      commonNames: List<String>.from(json['commonNames'] ?? []),
      varieties: List<String>.from(json['varieties'] ?? []),
      climate: json['climate'] ?? '',
      soilType: json['soilType'] ?? '',
      waterRequirement: json['waterRequirement'] ?? '',
      sunlightRequirement: json['sunlightRequirement'] ?? '',
      growthDuration: json['growthDuration'] ?? '',
      seasonalInfo: List<String>.from(json['seasonalInfo'] ?? []),
      commonDiseases:
          (json['commonDiseases'] as List?)
              ?.map((d) => Disease.fromJson(d))
              .toList() ??
          [],
      commonPests:
          (json['commonPests'] as List?)
              ?.map((p) => Pest.fromJson(p))
              .toList() ??
          [],
      preventiveMeasures: List<String>.from(json['preventiveMeasures'] ?? []),
      criticalPhases:
          (json['criticalPhases'] as List?)
              ?.map((c) => CriticalPhase.fromJson(c))
              .toList() ??
          [],
      fertilizationSchedule: List<String>.from(
        json['fertilizationSchedule'] ?? [],
      ),
      irrigationSchedule: List<String>.from(json['irrigationSchedule'] ?? []),
      harvestingMethod: json['harvestingMethod'] ?? '',
      yieldPerAcre: json['yieldPerAcre'] ?? '',
      currentMarketValue: MarketValue.fromJson(
        json['currentMarketValue'] ?? {},
      ),
      marketTrends: List<String>.from(json['marketTrends'] ?? []),
      exportPotential: List<String>.from(json['exportPotential'] ?? []),
      medicinalUses:
          (json['medicinalUses'] as List?)
              ?.map((m) => MedicinalUse.fromJson(m))
              .toList() ??
          [],
      ayurvedicUses: List<String>.from(json['ayurvedicUses'] ?? []),
      modernMedicineUses: List<String>.from(json['modernMedicineUses'] ?? []),
      nutritionalValue: List<String>.from(json['nutritionalValue'] ?? []),
      culinaryUses: List<String>.from(json['culinaryUses'] ?? []),
      industrialUses: List<String>.from(json['industrialUses'] ?? []),
      culturalSignificance: List<String>.from(
        json['culturalSignificance'] ?? [],
      ),
      conservationStatus: List<String>.from(json['conservationStatus'] ?? []),
      researchAreas: List<String>.from(json['researchAreas'] ?? []),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'plantName': plantName,
      'scientificName': scientificName,
      'family': family,
      'description': description,
      'commonNames': commonNames,
      'varieties': varieties,
      'climate': climate,
      'soilType': soilType,
      'waterRequirement': waterRequirement,
      'sunlightRequirement': sunlightRequirement,
      'growthDuration': growthDuration,
      'seasonalInfo': seasonalInfo,
      'commonDiseases': commonDiseases.map((d) => d.toJson()).toList(),
      'commonPests': commonPests.map((p) => p.toJson()).toList(),
      'preventiveMeasures': preventiveMeasures,
      'criticalPhases': criticalPhases.map((c) => c.toJson()).toList(),
      'fertilizationSchedule': fertilizationSchedule,
      'irrigationSchedule': irrigationSchedule,
      'harvestingMethod': harvestingMethod,
      'yieldPerAcre': yieldPerAcre,
      'currentMarketValue': currentMarketValue.toJson(),
      'marketTrends': marketTrends,
      'exportPotential': exportPotential,
      'medicinalUses': medicinalUses.map((m) => m.toJson()).toList(),
      'ayurvedicUses': ayurvedicUses,
      'modernMedicineUses': modernMedicineUses,
      'nutritionalValue': nutritionalValue,
      'culinaryUses': culinaryUses,
      'industrialUses': industrialUses,
      'culturalSignificance': culturalSignificance,
      'conservationStatus': conservationStatus,
      'researchAreas': researchAreas,
    };
  }
}

class Disease {
  final String name;
  final String symptoms;
  final String causes;
  final List<String> treatment;
  final String severity;

  Disease({
    required this.name,
    required this.symptoms,
    required this.causes,
    required this.treatment,
    required this.severity,
  });

  factory Disease.fromJson(Map<String, dynamic> json) {
    return Disease(
      name: json['name'] ?? '',
      symptoms: json['symptoms'] ?? '',
      causes: json['causes'] ?? '',
      treatment: List<String>.from(json['treatment'] ?? []),
      severity: json['severity'] ?? 'Medium',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'symptoms': symptoms,
      'causes': causes,
      'treatment': treatment,
      'severity': severity,
    };
  }
}

class Pest {
  final String name;
  final String type;
  final String damage;
  final List<String> control;

  Pest({
    required this.name,
    required this.type,
    required this.damage,
    required this.control,
  });

  factory Pest.fromJson(Map<String, dynamic> json) {
    return Pest(
      name: json['name'] ?? '',
      type: json['type'] ?? '',
      damage: json['damage'] ?? '',
      control: List<String>.from(json['control'] ?? []),
    );
  }

  Map<String, dynamic> toJson() {
    return {'name': name, 'type': type, 'damage': damage, 'control': control};
  }
}

class CriticalPhase {
  final String phase;
  final String duration;
  final String importance;
  final List<String> careRequired;

  CriticalPhase({
    required this.phase,
    required this.duration,
    required this.importance,
    required this.careRequired,
  });

  factory CriticalPhase.fromJson(Map<String, dynamic> json) {
    return CriticalPhase(
      phase: json['phase'] ?? '',
      duration: json['duration'] ?? '',
      importance: json['importance'] ?? '',
      careRequired: List<String>.from(json['careRequired'] ?? []),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'phase': phase,
      'duration': duration,
      'importance': importance,
      'careRequired': careRequired,
    };
  }
}

class MarketValue {
  final String priceRange;
  final String unit;
  final String season;
  final String demandLevel;
  final List<String> majorMarkets;

  MarketValue({
    required this.priceRange,
    required this.unit,
    required this.season,
    required this.demandLevel,
    required this.majorMarkets,
  });

  factory MarketValue.fromJson(Map<String, dynamic> json) {
    return MarketValue(
      priceRange: json['priceRange'] ?? '',
      unit: json['unit'] ?? '',
      season: json['season'] ?? '',
      demandLevel: json['demandLevel'] ?? '',
      majorMarkets: List<String>.from(json['majorMarkets'] ?? []),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'priceRange': priceRange,
      'unit': unit,
      'season': season,
      'demandLevel': demandLevel,
      'majorMarkets': majorMarkets,
    };
  }
}

class MedicinalUse {
  final String condition;
  final String usage;
  final String preparation;
  final String dosage;
  final List<String> benefits;

  MedicinalUse({
    required this.condition,
    required this.usage,
    required this.preparation,
    required this.dosage,
    required this.benefits,
  });

  factory MedicinalUse.fromJson(Map<String, dynamic> json) {
    return MedicinalUse(
      condition: json['condition'] ?? '',
      usage: json['usage'] ?? '',
      preparation: json['preparation'] ?? '',
      dosage: json['dosage'] ?? '',
      benefits: List<String>.from(json['benefits'] ?? []),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'condition': condition,
      'usage': usage,
      'preparation': preparation,
      'dosage': dosage,
      'benefits': benefits,
    };
  }
}

class PlantEncyclopediaService {
  final geminiService = GeminiService();

  PlantEncyclopediaService() {
    developer.log('🌿 PlantEncyclopediaService initialized with GeminiService');
    // Start a new chat session
    geminiService.startNewChat();
    developer.log('✅ Gemini chat session started');
  }

  /// Generate comprehensive plant information
  Future<PlantInfo> generatePlantInfo(String plantName) async {
    developer.log('🌱 Generating plant info for: $plantName');

    try {
      // Ensure chat session is active
      geminiService.startNewChat();

      final prompt =
          '''
You are an expert botanist and agricultural scientist. Generate comprehensive information about "$plantName" plant.

CRITICAL INSTRUCTIONS:
- Return ONLY pure JSON, no markdown formatting
- Do NOT use **, *, _, or any markdown symbols
- Do NOT wrap response in ```json``` or any code blocks
- Provide detailed, accurate, and up-to-date information

Return ONLY a valid JSON object with this EXACT structure:
{
  "plantName": "$plantName",
  "scientificName": "Scientific name with author",
  "family": "Plant family name",
  "description": "Detailed 3-4 sentence description of the plant",
  "commonNames": ["Common name 1", "Common name 2", "Common name 3"],
  "varieties": ["Popular variety 1", "Popular variety 2", "Popular variety 3"],
  
  "climate": "Suitable climate conditions (tropical, subtropical, temperate, etc.)",
  "soilType": "Best soil type and pH range",
  "waterRequirement": "Water needs (low/medium/high) with details",
  "sunlightRequirement": "Sunlight needs (full sun/partial shade/shade)",
  "growthDuration": "Time from planting to harvest",
  "seasonalInfo": ["Best planting season", "Growth season", "Harvest season"],
  
  "commonDiseases": [
    {
      "name": "Disease name",
      "symptoms": "Visible symptoms",
      "causes": "What causes it",
      "treatment": ["Treatment 1", "Treatment 2"],
      "severity": "Low/Medium/High"
    }
  ],
  "commonPests": [
    {
      "name": "Pest name",
      "type": "Insect/Fungal/Bacterial/Viral",
      "damage": "Type of damage caused",
      "control": ["Control method 1", "Control method 2"]
    }
  ],
  "preventiveMeasures": ["Prevention tip 1", "Prevention tip 2"],
  
  "criticalPhases": [
    {
      "phase": "Growth phase name",
      "duration": "Duration of this phase",
      "importance": "Why this phase is critical",
      "careRequired": ["Care action 1", "Care action 2"]
    }
  ],
  "fertilizationSchedule": ["Week 1-2: NPK ratio", "Week 3-4: Organic matter"],
  "irrigationSchedule": ["Frequency and amount of water at each stage"],
  "harvestingMethod": "How to harvest properly",
  "yieldPerAcre": "Expected yield with unit",
  
  "currentMarketValue": {
    "priceRange": "Current price range (e.g., Rs.50-100/kg or USD 2-5/kg)",
    "unit": "Per kg/quintal/ton",
    "season": "Peak season for best prices",
    "demandLevel": "Low/Medium/High/Very High",
    "majorMarkets": ["Market 1", "Market 2"]
  },
  "marketTrends": ["Trend 1", "Trend 2"],
  "exportPotential": ["Export market 1", "Export market 2"],
  
  "medicinalUses": [
    {
      "condition": "Health condition treated",
      "usage": "How it's used medicinally",
      "preparation": "How to prepare",
      "dosage": "Typical dosage",
      "benefits": ["Benefit 1", "Benefit 2"]
    }
  ],
  "ayurvedicUses": ["Ayurvedic use 1", "Ayurvedic use 2"],
  "modernMedicineUses": ["Modern medicine application 1", "Application 2"],
  "nutritionalValue": ["Nutrient 1: amount", "Nutrient 2: amount"],
  "culinaryUses": ["Culinary use 1", "Culinary use 2"],
  
  "industrialUses": ["Industrial application 1", "Application 2"],
  "culturalSignificance": ["Cultural importance 1", "Importance 2"],
  "conservationStatus": ["Conservation status and concerns"],
  "researchAreas": ["Active research area 1", "Research area 2"]
}

IMPORTANT:
- Provide REAL, accurate information based on actual botanical and agricultural knowledge
- Include current market prices (use realistic ranges for India/global markets)
- Use metric units (kg, hectare, etc.) and also mention imperial if relevant
- For medicinal uses, be accurate and mention "consult healthcare provider" where appropriate
- Include at least 3-5 items in each array field
- Be comprehensive but concise
- Focus on practical, actionable information for farmers and students
''';

      developer.log('🔍 Sending request to Gemini AI...');
      final text = await geminiService.sendChatMessage(prompt);
      developer.log('✅ Received response from Gemini AI');
      developer.log('📄 Response length: ${text.length} characters');

      if (text.isEmpty) {
        developer.log('⚠️ Empty response from Gemini AI');
        throw Exception('Empty response from AI service');
      }

      // Clean JSON
      developer.log('🧹 Cleaning response text...');
      String jsonStr = text
          .replaceAll('```json', '')
          .replaceAll('```', '')
          .replaceAll('**', '')
          .replaceAll('*', '')
          .trim();

      // Find JSON object
      final jsonStart = jsonStr.indexOf('{');
      final jsonEnd = jsonStr.lastIndexOf('}');

      if (jsonStart != -1 && jsonEnd != -1) {
        jsonStr = jsonStr.substring(jsonStart, jsonEnd + 1);
        developer.log(
          '✂️ Extracted JSON from positions $jsonStart to $jsonEnd',
        );
      }

      developer.log('🔄 Parsing JSON data...');
      try {
        final Map<String, dynamic> jsonData = json.decode(jsonStr);
        developer.log(
          '✅ Successfully parsed plant information for: $plantName',
        );

        final plantInfo = PlantInfo.fromJson(jsonData);
        developer.log('🎉 Plant info generation complete!');

        return plantInfo;
      } catch (parseError) {
        developer.log('❌ JSON parsing error: $parseError');
        developer.log(
          '📝 JSON string that failed to parse: ${jsonStr.substring(0, jsonStr.length > 500 ? 500 : jsonStr.length)}...',
        );
        throw Exception('Failed to parse AI response: $parseError');
      }
    } catch (e, stackTrace) {
      developer.log(
        '❌ Error generating plant info: $e',
        error: e,
        stackTrace: stackTrace,
      );
      developer.log('⚠️ Returning fallback plant info');
      return _getFallbackPlantInfo(plantName);
    }
  }

  PlantInfo _getFallbackPlantInfo(String plantName) {
    return PlantInfo(
      plantName: plantName,
      scientificName: 'Information temporarily unavailable',
      family: 'Please try again',
      description:
          'Unable to fetch plant information at this moment. Please check your internet connection and try again.',
      commonNames: ['Temporarily unavailable'],
      varieties: ['Please refresh'],
      climate: 'Information loading...',
      soilType: 'Information loading...',
      waterRequirement: 'Medium',
      sunlightRequirement: 'Full sun to partial shade',
      growthDuration: 'Varies',
      seasonalInfo: ['Information will load shortly'],
      commonDiseases: [],
      commonPests: [],
      preventiveMeasures: ['Regular monitoring', 'Proper irrigation'],
      criticalPhases: [],
      fertilizationSchedule: ['Follow general guidelines'],
      irrigationSchedule: ['Water as needed'],
      harvestingMethod: 'Information loading...',
      yieldPerAcre: 'Varies',
      currentMarketValue: MarketValue(
        priceRange: 'Loading...',
        unit: 'per kg',
        season: 'Year-round',
        demandLevel: 'Medium',
        majorMarkets: ['Local markets'],
      ),
      marketTrends: ['Information loading...'],
      exportPotential: ['Information loading...'],
      medicinalUses: [],
      ayurvedicUses: ['Information loading...'],
      modernMedicineUses: ['Information loading...'],
      nutritionalValue: ['Information loading...'],
      culinaryUses: ['Information loading...'],
      industrialUses: ['Information loading...'],
      culturalSignificance: ['Information loading...'],
      conservationStatus: ['Information loading...'],
      researchAreas: ['Information loading...'],
    );
  }

  // List of common plants with emojis
  static const Map<String, String> plantList = {
    // Medicinal Plants
    'Tulsi (Holy Basil)': '🌿',
    'Aloe Vera': '🌵',
    'Neem': '🌳',
    'Ashwagandha': '🌱',
    'Turmeric': '🟧',
    'Ginger': '🫚',
    'Mint': '🌿',
    'Lavender': '💜',

    // Vegetables
    'Tomato': '🍅',
    'Potato': '🥔',
    'Onion': '🧅',
    'Cabbage': '🥬',
    'Carrot': '🥕',
    'Brinjal (Eggplant)': '🍆',
    'Chili Pepper': '🌶️',
    'Cucumber': '🥒',

    // Fruits
    'Mango': '🥭',
    'Banana': '🍌',
    'Apple': '🍎',
    'Orange': '🍊',
    'Papaya': '🟠',
    'Guava': '🍐',
    'Pomegranate': '🍎',
    'Grapes': '🍇',

    // Grains & Cereals
    'Rice': '🌾',
    'Wheat': '🌾',
    'Maize (Corn)': '🌽',
    'Millets': '🌾',
    'Barley': '🌾',
    'Sorghum': '🌾',

    // Pulses
    'Chickpea': '🫘',
    'Lentils': '🫘',
    'Green Gram': '🫛',
    'Black Gram': '🫘',
    'Pigeon Pea': '🫘',

    // Cash Crops
    'Cotton': '☁️',
    'Sugarcane': '🎋',
    'Tea': '🍵',
    'Coffee': '☕',
    'Rubber': '🌳',
    'Jute': '🌿',

    // Spices
    'Cardamom': '🟢',
    'Black Pepper': '⚫',
    'Cinnamon': '🟤',
    'Clove': '🌸',
    'Cumin': '🟤',
    'Coriander': '🌿',

    // Flowers
    'Rose': '🌹',
    'Marigold': '🌼',
    'Jasmine': '🌸',
    'Lotus': '🪷',
    'Sunflower': '🌻',
    'Chrysanthemum': '🌸',

    // Trees
    'Neem Tree': '🌳',
    'Mango Tree': '🌳',
    'Coconut Tree': '🌴',
    'Bamboo': '🎋',
    'Teak': '🌲',
    'Sandalwood': '🌲',
  };
}
