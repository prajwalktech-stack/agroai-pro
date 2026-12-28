import 'dart:io';
import 'dart:convert';
import 'package:logger/logger.dart';
import 'dart:developer' as developer;
import '../../../../../features/farmer/chatbot/services/gemini_service.dart';
import '../../../../../features/farmer/ai_disease/data/detection_service.dart';

/// Comprehensive Plant Analysis Result
class PlantAnalysisResult {
  // Plant Identification
  final String plantName;
  final String scientificName;
  final String commonNames;

  // Disease Detection
  final String diseaseStatus; // Healthy, Diseased, or Unknown
  final String? diseaseName;
  final String? diseaseDescription;
  final List<String> diseaseSymptoms;
  final List<String> diseaseCauses;
  final List<String> treatmentRecommendations;
  final String severityLevel; // Low, Medium, High

  // Medicinal Information
  final List<String> medicinalUses;
  final List<String> medicineParts; // Which parts are used in medicine
  final List<String> activeCompounds;
  final List<String> therapeuticProperties;
  final String dosageInformation;
  final List<String> precautions;

  // Market Information
  final String currentMarketPrice;
  final String marketDemand; // Low, Medium, High
  final String bestSellingRegions;
  final String seasonalPricing;
  final List<String> marketTrends;

  // Academic & Research Information
  final List<String> researchApplications;
  final List<String> studyTopics;
  final List<String> academicReferences;
  final String agriculturalImportance;
  final String environmentalImpact;

  // Cultivation Information
  final String idealClimate;
  final String soilRequirements;
  final String wateringNeeds;
  final String growthCycle;
  final List<String> cultivationTips;

  // Scientific & Biological Information
  final String taxonomyKingdom;
  final String taxonomyDivision;
  final String taxonomyClass;
  final String taxonomyOrder;
  final String taxonomyFamily;
  final String taxonomyGenus;
  final String taxonomySpecies;
  final List<String> subspeciesVarieties;
  final String plantMorphology;
  final String leafCharacteristics;
  final String flowerCharacteristics;
  final String fruitSeedCharacteristics;
  final String rootSystemType;
  final String lifespan; // Annual, Biennial, Perennial
  final String habitatEcology;
  final String nativeRange;
  final String invasiveStatus;
  final String conservationStatus;
  final String pollinationMethod;
  final String propagationMethods;
  final List<String> ecologicalRelationships;
  final List<String> phytochemistry;
  final String geneticInformation;
  final List<String> biotechnologyApplications;

  // Additional Info
  final String confidenceScore;
  final String analysisTimestamp;
  final String? imageQualityNote;

  PlantAnalysisResult({
    required this.plantName,
    required this.scientificName,
    required this.commonNames,
    required this.diseaseStatus,
    this.diseaseName,
    this.diseaseDescription,
    required this.diseaseSymptoms,
    required this.diseaseCauses,
    required this.treatmentRecommendations,
    required this.severityLevel,
    required this.medicinalUses,
    required this.medicineParts,
    required this.activeCompounds,
    required this.therapeuticProperties,
    required this.dosageInformation,
    required this.precautions,
    required this.currentMarketPrice,
    required this.marketDemand,
    required this.bestSellingRegions,
    required this.seasonalPricing,
    required this.marketTrends,
    required this.researchApplications,
    required this.studyTopics,
    required this.academicReferences,
    required this.agriculturalImportance,
    required this.environmentalImpact,
    required this.idealClimate,
    required this.soilRequirements,
    required this.wateringNeeds,
    required this.growthCycle,
    required this.cultivationTips,
    required this.taxonomyKingdom,
    required this.taxonomyDivision,
    required this.taxonomyClass,
    required this.taxonomyOrder,
    required this.taxonomyFamily,
    required this.taxonomyGenus,
    required this.taxonomySpecies,
    required this.subspeciesVarieties,
    required this.plantMorphology,
    required this.leafCharacteristics,
    required this.flowerCharacteristics,
    required this.fruitSeedCharacteristics,
    required this.rootSystemType,
    required this.lifespan,
    required this.habitatEcology,
    required this.nativeRange,
    required this.invasiveStatus,
    required this.conservationStatus,
    required this.pollinationMethod,
    required this.propagationMethods,
    required this.ecologicalRelationships,
    required this.phytochemistry,
    required this.geneticInformation,
    required this.biotechnologyApplications,
    required this.confidenceScore,
    required this.analysisTimestamp,
    this.imageQualityNote,
  });

  factory PlantAnalysisResult.fromJson(Map<String, dynamic> json) {
    return PlantAnalysisResult(
      plantName: json['plant_name'] ?? 'Unknown Plant',
      scientificName: json['scientific_name'] ?? 'N/A',
      commonNames: json['common_names'] ?? 'N/A',
      diseaseStatus: json['disease_status'] ?? 'Unknown',
      diseaseName: json['disease_name'],
      diseaseDescription: json['disease_description'],
      diseaseSymptoms: List<String>.from(json['disease_symptoms'] ?? []),
      diseaseCauses: List<String>.from(json['disease_causes'] ?? []),
      treatmentRecommendations: List<String>.from(
        json['treatment_recommendations'] ?? [],
      ),
      severityLevel: json['severity_level'] ?? 'Unknown',
      medicinalUses: List<String>.from(json['medicinal_uses'] ?? []),
      medicineParts: List<String>.from(json['medicine_parts'] ?? []),
      activeCompounds: List<String>.from(json['active_compounds'] ?? []),
      therapeuticProperties: List<String>.from(
        json['therapeutic_properties'] ?? [],
      ),
      dosageInformation:
          json['dosage_information'] ?? 'Consult healthcare professional',
      precautions: List<String>.from(json['precautions'] ?? []),
      currentMarketPrice: json['current_market_price'] ?? 'N/A',
      marketDemand: json['market_demand'] ?? 'N/A',
      bestSellingRegions: json['best_selling_regions'] ?? 'N/A',
      seasonalPricing: json['seasonal_pricing'] ?? 'N/A',
      marketTrends: List<String>.from(json['market_trends'] ?? []),
      researchApplications: List<String>.from(
        json['research_applications'] ?? [],
      ),
      studyTopics: List<String>.from(json['study_topics'] ?? []),
      academicReferences: List<String>.from(json['academic_references'] ?? []),
      agriculturalImportance: json['agricultural_importance'] ?? 'N/A',
      environmentalImpact: json['environmental_impact'] ?? 'N/A',
      idealClimate: json['ideal_climate'] ?? 'N/A',
      soilRequirements: json['soil_requirements'] ?? 'N/A',
      wateringNeeds: json['watering_needs'] ?? 'N/A',
      growthCycle: json['growth_cycle'] ?? 'N/A',
      cultivationTips: List<String>.from(json['cultivation_tips'] ?? []),
      taxonomyKingdom: json['taxonomy_kingdom'] ?? 'N/A',
      taxonomyDivision: json['taxonomy_division'] ?? 'N/A',
      taxonomyClass: json['taxonomy_class'] ?? 'N/A',
      taxonomyOrder: json['taxonomy_order'] ?? 'N/A',
      taxonomyFamily: json['taxonomy_family'] ?? 'N/A',
      taxonomyGenus: json['taxonomy_genus'] ?? 'N/A',
      taxonomySpecies: json['taxonomy_species'] ?? 'N/A',
      subspeciesVarieties: List<String>.from(
        json['subspecies_varieties'] ?? [],
      ),
      plantMorphology: json['plant_morphology'] ?? 'N/A',
      leafCharacteristics: json['leaf_characteristics'] ?? 'N/A',
      flowerCharacteristics: json['flower_characteristics'] ?? 'N/A',
      fruitSeedCharacteristics: json['fruit_seed_characteristics'] ?? 'N/A',
      rootSystemType: json['root_system_type'] ?? 'N/A',
      lifespan: json['lifespan'] ?? 'N/A',
      habitatEcology: json['habitat_ecology'] ?? 'N/A',
      nativeRange: json['native_range'] ?? 'N/A',
      invasiveStatus: json['invasive_status'] ?? 'N/A',
      conservationStatus: json['conservation_status'] ?? 'N/A',
      pollinationMethod: json['pollination_method'] ?? 'N/A',
      propagationMethods: json['propagation_methods'] ?? 'N/A',
      ecologicalRelationships: List<String>.from(
        json['ecological_relationships'] ?? [],
      ),
      phytochemistry: List<String>.from(json['phytochemistry'] ?? []),
      geneticInformation: json['genetic_information'] ?? 'N/A',
      biotechnologyApplications: List<String>.from(
        json['biotechnology_applications'] ?? [],
      ),
      confidenceScore: json['confidence_score'] ?? 'N/A',
      analysisTimestamp:
          json['analysis_timestamp'] ?? DateTime.now().toIso8601String(),
      imageQualityNote: json['image_quality_note'],
    );
  }
}

/// Plant Doctor Service - AI-powered plant analysis using Gemini
class PlantDoctorService {
  final Logger _logger = Logger();

  /// Analyze plant image with comprehensive AI analysis
  /// Now includes OFFLINE TFLite disease detection before Gemini AI
  Future<PlantAnalysisResult> analyzePlantImage(File imageFile) async {
    try {
      developer.log('🔬 Starting comprehensive plant analysis...');
      developer.log('📱 Phase 1: OFFLINE TFLite Disease Detection');

      // PHASE 1: Offline TFLite Disease Detection (FAST, WORKS OFFLINE)
      String? tfliteDiseaseName;
      String? tflitePlantName;
      double tfliteConfidence = 0.0;
      bool diseaseDetected = false;

      try {
        final detectionService = DetectionService();
        final detectionResult = await detectionService.analyze(imageFile.path);

        tfliteConfidence = detectionResult.confidence.toDouble();
        final titleParts = detectionResult.title.split(' - ');
        tflitePlantName = titleParts.isNotEmpty ? titleParts[0] : 'Unknown';
        tfliteDiseaseName = titleParts.length > 1 ? titleParts[1] : null;
        diseaseDetected =
            tfliteDiseaseName != null &&
            !tfliteDiseaseName.toLowerCase().contains('healthy');

        developer.log(
          '✅ OFFLINE Detection Complete: $tflitePlantName - ${tfliteDiseaseName ?? 'Healthy'} (${tfliteConfidence.toStringAsFixed(1)}%)',
        );
      } catch (e) {
        developer.log('⚠️ Offline TFLite detection failed: $e');
        developer.log('📡 Proceeding with online Gemini-only analysis');
      }

      // PHASE 2: Gemini AI Comprehensive Analysis (ONLINE, DETAILED)
      developer.log('🤖 Phase 2: Gemini AI Comprehensive Analysis');

      final geminiService = GeminiService();
      developer.log('✅ GeminiService initialized with priority model chain');

      // Create enhanced prompt that includes TFLite detection results
      final prompt = _buildComprehensivePrompt(
        tflitePlantName: tflitePlantName,
        tfliteDiseaseName: tfliteDiseaseName,
        tfliteConfidence: tfliteConfidence,
      );

      developer.log('📤 Sending image and prompt to Gemini Vision AI...');

      // Use GeminiService's analyzeImageWithQuery for vision analysis
      final responseText = await geminiService.analyzeImageWithQuery(
        imageFile,
        prompt,
      );

      developer.log(
        '✅ Received AI response: ${responseText.length} characters',
      );

      if (responseText.isEmpty) {
        throw Exception('Gemini returned empty response');
      }

      // Parse the response into structured data
      final result = _parseGeminiResponse(responseText);

      // MERGE TFLite and Gemini results (prioritize TFLite for disease detection)
      if (tfliteDiseaseName != null && diseaseDetected) {
        developer.log(
          '🔄 Merging: Using TFLite disease detection ($tfliteDiseaseName) + Gemini details',
        );
        // TFLite detected a disease, use it as primary diagnosis
        // but keep Gemini's comprehensive information
        final mergedResult = PlantAnalysisResult(
          plantName: tflitePlantName ?? result.plantName,
          scientificName: result.scientificName,
          commonNames: result.commonNames,
          diseaseStatus: 'Diseased',
          diseaseName: tfliteDiseaseName,
          diseaseDescription: result.diseaseDescription,
          diseaseSymptoms: result.diseaseSymptoms,
          diseaseCauses: result.diseaseCauses,
          treatmentRecommendations: result.treatmentRecommendations,
          severityLevel: result.severityLevel,
          medicinalUses: result.medicinalUses,
          medicineParts: result.medicineParts,
          activeCompounds: result.activeCompounds,
          therapeuticProperties: result.therapeuticProperties,
          dosageInformation: result.dosageInformation,
          precautions: result.precautions,
          currentMarketPrice: result.currentMarketPrice,
          marketDemand: result.marketDemand,
          bestSellingRegions: result.bestSellingRegions,
          seasonalPricing: result.seasonalPricing,
          marketTrends: result.marketTrends,
          researchApplications: result.researchApplications,
          studyTopics: result.studyTopics,
          academicReferences: result.academicReferences,
          agriculturalImportance: result.agriculturalImportance,
          environmentalImpact: result.environmentalImpact,
          idealClimate: result.idealClimate,
          soilRequirements: result.soilRequirements,
          wateringNeeds: result.wateringNeeds,
          growthCycle: result.growthCycle,
          cultivationTips: result.cultivationTips,
          taxonomyKingdom: result.taxonomyKingdom,
          taxonomyDivision: result.taxonomyDivision,
          taxonomyClass: result.taxonomyClass,
          taxonomyOrder: result.taxonomyOrder,
          taxonomyFamily: result.taxonomyFamily,
          taxonomyGenus: result.taxonomyGenus,
          taxonomySpecies: result.taxonomySpecies,
          subspeciesVarieties: result.subspeciesVarieties,
          plantMorphology: result.plantMorphology,
          leafCharacteristics: result.leafCharacteristics,
          flowerCharacteristics: result.flowerCharacteristics,
          fruitSeedCharacteristics: result.fruitSeedCharacteristics,
          rootSystemType: result.rootSystemType,
          lifespan: result.lifespan,
          habitatEcology: result.habitatEcology,
          nativeRange: result.nativeRange,
          invasiveStatus: result.invasiveStatus,
          conservationStatus: result.conservationStatus,
          pollinationMethod: result.pollinationMethod,
          propagationMethods: result.propagationMethods,
          ecologicalRelationships: result.ecologicalRelationships,
          phytochemistry: result.phytochemistry,
          geneticInformation: result.geneticInformation,
          biotechnologyApplications: result.biotechnologyApplications,
          confidenceScore:
              'High (TFLite: ${tfliteConfidence.toStringAsFixed(1)}%)',
          analysisTimestamp: DateTime.now().toIso8601String(),
          imageQualityNote: result.imageQualityNote,
        );
        developer.log(
          '✅ Plant analysis completed: OFFLINE+ONLINE (Best of Both)',
        );
        return mergedResult;
      }

      developer.log('✅ Plant analysis completed: Gemini AI only');
      return result;
    } catch (e, stackTrace) {
      developer.log('❌ Error analyzing plant image: $e');
      developer.log('Stack trace: $stackTrace');
      _logger.e(
        'Error analyzing plant image',
        error: e,
        stackTrace: stackTrace,
      );
      return _createErrorResult(e.toString());
    }
  }

  /// Build comprehensive analysis prompt
  String _buildComprehensivePrompt({
    String? tflitePlantName,
    String? tfliteDiseaseName,
    double? tfliteConfidence,
  }) {
    // Add TFLite detection context if available
    final tfliteContext = (tflitePlantName != null && tfliteDiseaseName != null)
        ? '''

OFFLINE ML DETECTION RESULTS (USE AS PRIMARY REFERENCE):
- Plant Detected: $tflitePlantName
- Disease Detected: $tfliteDiseaseName
- Confidence: ${tfliteConfidence?.toStringAsFixed(1)}%
- Detection Method: TensorFlow Lite (Offline, Local Model)

IMPORTANT: The offline ML model has already identified the plant and disease above. Use this as your PRIMARY diagnosis for "plant_name" and "disease_name" fields. Your role is to ENHANCE this diagnosis with comprehensive scientific details, medicinal uses, market information, and research applications. Do NOT contradict the ML detection - expand upon it with detailed context.

'''
        : '';

    return '''
You are an expert botanist, plant pathologist, ethnobotanist, agricultural economist, and plant taxonomist. Analyze this plant image comprehensively and provide detailed scientific information in the following JSON format:
$tfliteContext

{
  "plant_name": "Common name of the plant",
  "scientific_name": "Scientific/botanical name (complete binomial nomenclature)",
  "common_names": "Other common names (comma-separated)",
  
  "disease_status": "Healthy/Diseased/Unknown",
  "disease_name": "Name of disease if detected (null if healthy)",
  "disease_description": "Detailed description of the disease",
  "disease_symptoms": ["List", "of", "visible", "symptoms"],
  "disease_causes": ["Pathogen/pest name", "Environmental factors", "Other causes"],
  "treatment_recommendations": ["Treatment 1", "Treatment 2", "Prevention methods"],
  "severity_level": "Low/Medium/High",
  
  "medicinal_uses": ["Traditional medicine use 1", "Use 2", "Use 3"],
  "medicine_parts": ["Which plant parts are used: leaves, roots, flowers, etc"],
  "active_compounds": ["Chemical compounds with medicinal properties"],
  "therapeutic_properties": ["Antibacterial", "Anti-inflammatory", "etc"],
  "dosage_information": "Traditional dosage and preparation methods",
  "precautions": ["Side effects", "Contraindications", "Safety warnings"],
  
  "current_market_price": "Price range in INR/USD per kg/unit with year",
  "market_demand": "Low/Medium/High - explain demand factors",
  "best_selling_regions": "Geographic regions with highest demand",
  "seasonal_pricing": "Price variations by season",
  "market_trends": ["Growing demand trends", "Export potential", "Market insights"],
  
  "research_applications": ["Research area 1", "Research area 2"],
  "study_topics": ["Thesis topics", "Research questions", "Study areas"],
  "academic_references": ["Key research papers", "Important studies"],
  "agricultural_importance": "Economic and agricultural significance",
  "environmental_impact": "Ecological role and environmental benefits",
  
  "ideal_climate": "Optimal climate conditions",
  "soil_requirements": "Soil type, pH, nutrients",
  "watering_needs": "Watering frequency and amount",
  "growth_cycle": "Time from planting to harvest",
  "cultivation_tips": ["Tip 1", "Tip 2", "Best practices"],
  
  "taxonomy_kingdom": "Taxonomic Kingdom (e.g., Plantae)",
  "taxonomy_division": "Division/Phylum (e.g., Magnoliophyta/Angiosperms)",
  "taxonomy_class": "Class (e.g., Magnoliopsida/Dicots)",
  "taxonomy_order": "Order (e.g., Rosales)",
  "taxonomy_family": "Family (e.g., Rosaceae)",
  "taxonomy_genus": "Genus (e.g., Rosa)",
  "taxonomy_species": "Species epithet with full binomial (e.g., Rosa damascena)",
  "subspecies_varieties": ["Subspecies", "Varieties", "Cultivars if known"],
  
  "plant_morphology": "Overall plant structure: herb/shrub/tree/vine, growth habit, height range",
  "leaf_characteristics": "Leaf arrangement (alternate/opposite/whorled), shape, venation pattern, margins (entire/serrate/lobed), texture, color",
  "flower_characteristics": "Flower structure, symmetry (actinomorphic/zygomorphic), color, number of petals, inflorescence type (solitary/cluster/raceme/etc)",
  "fruit_seed_characteristics": "Fruit type (berry/drupe/capsule/etc), seed characteristics, dispersal mechanism",
  "root_system_type": "Taproot/fibrous/adventitious/tuberous/rhizomatous/etc with description",
  "lifespan": "Annual/biennial/perennial/ephemeral with expected lifespan",
  
  "habitat_ecology": "Natural habitat description, ecological niche, typical plant communities",
  "native_range": "Geographic origin and natural distribution (continents, countries, regions)",
  "invasive_status": "Not invasive/Potentially invasive/Invasive (with affected regions if applicable)",
  "conservation_status": "IUCN Red List status: LC (Least Concern)/NT (Near Threatened)/VU (Vulnerable)/EN (Endangered)/CR (Critically Endangered)/EW (Extinct in Wild)/EX (Extinct)/NE (Not Evaluated)",
  "pollination_method": "Wind/insect/bird/bat/self-pollinated/other with primary pollinators",
  "propagation_methods": "Sexual (seed) and/or vegetative propagation methods (cuttings/division/layering/grafting)",
  "ecological_relationships": ["Symbiotic relationships (mycorrhizae/nitrogen-fixation)", "Natural predators/pests", "Beneficial insects/animals"],
  
  "phytochemistry": ["Major phytochemical classes (alkaloids/flavonoids/terpenes/etc)", "Important secondary metabolites", "Bioactive compounds"],
  "genetic_information": "Chromosome number (2n=X), ploidy level, genome size if known, any notable genetic features",
  "biotechnology_applications": ["Genetic modification applications", "Molecular marker studies", "Gene expression research", "Agricultural/medical biotechnology uses"],
  
  "confidence_score": "High/Medium/Low (percentage if possible)",
  "analysis_timestamp": "ISO timestamp",
  "image_quality_note": "Note about image quality if affecting analysis"
}

IMPORTANT INSTRUCTIONS FOR COMPREHENSIVE SCIENTIFIC ANALYSIS:
1. TAXONOMY: Provide complete taxonomic classification from Kingdom to Species level
2. MORPHOLOGY: Describe all visible plant structures in botanical terminology (leaves, flowers, fruits, roots)
3. ECOLOGY: Include habitat, native range, conservation status, and ecological relationships
4. GENETICS: Provide chromosome numbers, ploidy levels, and any genetic/genomic information known for this species
5. PHYTOCHEMISTRY: List major chemical compounds and secondary metabolites
6. BIOTECHNOLOGY: Include any known applications in genetic engineering, molecular biology, or applied research
7. DISEASE ANALYSIS: If disease detected, provide pathogen identification and detailed treatment
8. MEDICINAL: Include both traditional and modern pharmacological uses with safety information
9. AGRICULTURAL: Provide cultivation requirements and economic importance
10. MARKET DATA: Include realistic current prices (2024-2025) from Indian and international markets
11. RESEARCH: Suggest specific topics suitable for undergraduate/graduate students
12. TERMINOLOGY: Use proper scientific and botanical terminology throughout
13. FORMAT: Return ONLY valid JSON, no additional text or markdown
14. ACCURACY: Provide best scientific knowledge even if not all details visible in image - state when information is from species knowledge vs. visible in image
15. UNCERTAINTY: If unsure about any field, provide best estimates with confidence notes

This analysis is for students and researchers - prioritize scientific accuracy, educational value, and comprehensive botanical/ecological information.
''';
  }

  /// Parse Gemini response into PlantAnalysisResult
  PlantAnalysisResult _parseGeminiResponse(String responseText) {
    try {
      // Clean the response - remove markdown code blocks if present
      String cleanedResponse = responseText.trim();
      if (cleanedResponse.startsWith('```json')) {
        cleanedResponse = cleanedResponse.substring(7);
      }
      if (cleanedResponse.startsWith('```')) {
        cleanedResponse = cleanedResponse.substring(3);
      }
      if (cleanedResponse.endsWith('```')) {
        cleanedResponse = cleanedResponse.substring(
          0,
          cleanedResponse.length - 3,
        );
      }
      cleanedResponse = cleanedResponse.trim();

      // Parse JSON
      final Map<String, dynamic> jsonData = {};

      // Try to parse as JSON
      try {
        final decoded = jsonDecode(cleanedResponse);
        if (decoded is Map<String, dynamic>) {
          jsonData.addAll(decoded);
        }
      } catch (e) {
        _logger.w('Failed to parse as JSON, using text extraction: $e');
        // Fallback: extract information from text
        return _extractFromText(responseText);
      }

      return PlantAnalysisResult.fromJson(jsonData);
    } catch (e, stackTrace) {
      _logger.e('Error parsing response', error: e, stackTrace: stackTrace);
      return _extractFromText(responseText);
    }
  }

  /// Fallback: Extract information from text response
  PlantAnalysisResult _extractFromText(String text) {
    return PlantAnalysisResult(
      plantName: _extractField(text, 'plant_name') ?? 'Analysis Result',
      scientificName:
          _extractField(text, 'scientific_name') ?? 'See details below',
      commonNames: _extractField(text, 'common_names') ?? '',
      diseaseStatus: _extractField(text, 'disease_status') ?? 'Unknown',
      diseaseName: _extractField(text, 'disease_name'),
      diseaseDescription: _extractField(text, 'disease_description'),
      diseaseSymptoms: _extractList(text, 'disease_symptoms'),
      diseaseCauses: _extractList(text, 'disease_causes'),
      treatmentRecommendations: _extractList(text, 'treatment_recommendations'),
      severityLevel: _extractField(text, 'severity_level') ?? 'Unknown',
      medicinalUses: _extractList(text, 'medicinal_uses'),
      medicineParts: _extractList(text, 'medicine_parts'),
      activeCompounds: _extractList(text, 'active_compounds'),
      therapeuticProperties: _extractList(text, 'therapeutic_properties'),
      dosageInformation:
          _extractField(text, 'dosage_information') ??
          'Consult healthcare professional',
      precautions: _extractList(text, 'precautions'),
      currentMarketPrice: _extractField(text, 'current_market_price') ?? 'N/A',
      marketDemand: _extractField(text, 'market_demand') ?? 'N/A',
      bestSellingRegions: _extractField(text, 'best_selling_regions') ?? 'N/A',
      seasonalPricing: _extractField(text, 'seasonal_pricing') ?? 'N/A',
      marketTrends: _extractList(text, 'market_trends'),
      researchApplications: _extractList(text, 'research_applications'),
      studyTopics: _extractList(text, 'study_topics'),
      academicReferences: _extractList(text, 'academic_references'),
      agriculturalImportance:
          _extractField(text, 'agricultural_importance') ?? 'N/A',
      environmentalImpact: _extractField(text, 'environmental_impact') ?? 'N/A',
      idealClimate: _extractField(text, 'ideal_climate') ?? 'N/A',
      soilRequirements: _extractField(text, 'soil_requirements') ?? 'N/A',
      wateringNeeds: _extractField(text, 'watering_needs') ?? 'N/A',
      growthCycle: _extractField(text, 'growth_cycle') ?? 'N/A',
      cultivationTips: _extractList(text, 'cultivation_tips'),
      taxonomyKingdom: _extractField(text, 'taxonomy_kingdom') ?? 'N/A',
      taxonomyDivision: _extractField(text, 'taxonomy_division') ?? 'N/A',
      taxonomyClass: _extractField(text, 'taxonomy_class') ?? 'N/A',
      taxonomyOrder: _extractField(text, 'taxonomy_order') ?? 'N/A',
      taxonomyFamily: _extractField(text, 'taxonomy_family') ?? 'N/A',
      taxonomyGenus: _extractField(text, 'taxonomy_genus') ?? 'N/A',
      taxonomySpecies: _extractField(text, 'taxonomy_species') ?? 'N/A',
      subspeciesVarieties: _extractList(text, 'subspecies_varieties'),
      plantMorphology: _extractField(text, 'plant_morphology') ?? 'N/A',
      leafCharacteristics: _extractField(text, 'leaf_characteristics') ?? 'N/A',
      flowerCharacteristics:
          _extractField(text, 'flower_characteristics') ?? 'N/A',
      fruitSeedCharacteristics:
          _extractField(text, 'fruit_seed_characteristics') ?? 'N/A',
      rootSystemType: _extractField(text, 'root_system_type') ?? 'N/A',
      lifespan: _extractField(text, 'lifespan') ?? 'N/A',
      habitatEcology: _extractField(text, 'habitat_ecology') ?? 'N/A',
      nativeRange: _extractField(text, 'native_range') ?? 'N/A',
      invasiveStatus: _extractField(text, 'invasive_status') ?? 'Not invasive',
      conservationStatus:
          _extractField(text, 'conservation_status') ?? 'Not evaluated',
      pollinationMethod: _extractField(text, 'pollination_method') ?? 'N/A',
      propagationMethods: _extractField(text, 'propagation_methods') ?? 'N/A',
      ecologicalRelationships: _extractList(text, 'ecological_relationships'),
      phytochemistry: _extractList(text, 'phytochemistry'),
      geneticInformation: _extractField(text, 'genetic_information') ?? 'N/A',
      biotechnologyApplications: _extractList(
        text,
        'biotechnology_applications',
      ),
      confidenceScore: _extractField(text, 'confidence_score') ?? 'Medium',
      analysisTimestamp: DateTime.now().toIso8601String(),
      imageQualityNote: _extractField(text, 'image_quality_note'),
    );
  }

  /// Extract field from text
  String? _extractField(String text, String fieldName) {
    final pattern = RegExp('"$fieldName"\\s*:\\s*"([^"]*)"');
    final match = pattern.firstMatch(text);
    return match?.group(1);
  }

  /// Extract list from text
  List<String> _extractList(String text, String fieldName) {
    final pattern = RegExp('"$fieldName"\\s*:\\s*\\[([^\\]]*)\\]');
    final match = pattern.firstMatch(text);
    if (match != null) {
      final listContent = match.group(1) ?? '';
      return listContent
          .split(',')
          .map((e) => e.trim().replaceAll('"', ''))
          .where((e) => e.isNotEmpty)
          .toList();
    }
    return [];
  }

  /// Create error result
  PlantAnalysisResult _createErrorResult(String error) {
    return PlantAnalysisResult(
      plantName: 'Analysis Failed',
      scientificName: 'Error occurred',
      commonNames: '',
      diseaseStatus: 'Unknown',
      diseaseSymptoms: [],
      diseaseCauses: [],
      treatmentRecommendations: [
        'Please try again with a clearer image',
        'Ensure the plant is well-lit and in focus',
      ],
      severityLevel: 'Unknown',
      medicinalUses: [],
      medicineParts: [],
      activeCompounds: [],
      therapeuticProperties: [],
      dosageInformation: 'N/A',
      precautions: [],
      currentMarketPrice: 'N/A',
      marketDemand: 'N/A',
      bestSellingRegions: 'N/A',
      seasonalPricing: 'N/A',
      marketTrends: [],
      researchApplications: [],
      studyTopics: [],
      academicReferences: [],
      agriculturalImportance: 'N/A',
      environmentalImpact: 'N/A',
      idealClimate: 'N/A',
      soilRequirements: 'N/A',
      wateringNeeds: 'N/A',
      growthCycle: 'N/A',
      cultivationTips: [],
      taxonomyKingdom: 'N/A',
      taxonomyDivision: 'N/A',
      taxonomyClass: 'N/A',
      taxonomyOrder: 'N/A',
      taxonomyFamily: 'N/A',
      taxonomyGenus: 'N/A',
      taxonomySpecies: 'N/A',
      subspeciesVarieties: [],
      plantMorphology: 'N/A',
      leafCharacteristics: 'N/A',
      flowerCharacteristics: 'N/A',
      fruitSeedCharacteristics: 'N/A',
      rootSystemType: 'N/A',
      lifespan: 'N/A',
      habitatEcology: 'N/A',
      nativeRange: 'N/A',
      invasiveStatus: 'N/A',
      conservationStatus: 'N/A',
      pollinationMethod: 'N/A',
      propagationMethods: 'N/A',
      ecologicalRelationships: [],
      phytochemistry: [],
      geneticInformation: 'N/A',
      biotechnologyApplications: [],
      confidenceScore: 'Low',
      analysisTimestamp: DateTime.now().toIso8601String(),
      imageQualityNote: 'Error: $error',
    );
  }
}
