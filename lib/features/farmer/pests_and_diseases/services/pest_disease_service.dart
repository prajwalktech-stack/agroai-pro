import 'dart:developer' as developer;
import 'package:google_generative_ai/google_generative_ai.dart';
import 'package:agroai_pro/services/translation/unified_translation_service.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '/config/api_keys.dart';

/// Service for fetching crop-specific pest and disease information using Gemini AI
class PestDiseaseService {
  static String get _apiKey => ApiKeys.gemini;
  late final GenerativeModel _model;

  // Translation cache for stage names
  static final Map<String, String> _translationCache = {};
  static final _translateService = UnifiedTranslationService();
  String _userLanguage = 'en';
  String _userLanguageName = 'English';

  PestDiseaseService() {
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
      developer.log('🌐 PestDiseaseService language: $_userLanguageName');
    } catch (e) {
      developer.log('Error loading language: $e');
      _userLanguage = 'en';
      _userLanguageName = 'English';
    }
  }

  /// Translate stage names and other user-facing strings
  static Future<String> translate(String text) async {
    if (_translationCache.containsKey(text)) {
      return _translationCache[text]!;
    }
    try {
      final translated = await _translateService.translate(text);
      _translationCache[text] = translated;
      return translated;
    } catch (e) {
      developer.log('Translation error: $e');
      return text;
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
          '🐛 Attempting to initialize pest/disease model: $modelName',
        );
        return GenerativeModel(
          model: modelName,
          apiKey: _apiKey,
          generationConfig: GenerationConfig(
            temperature: 0.7,
            topK: 40,
            topP: 0.95,
            maxOutputTokens: 4096,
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
        maxOutputTokens: 4096,
      ),
    );
  }

  /// Get diseases for a specific crop and growth stage
  Future<StageDiseasesResponse> getDiseasesForStage({
    required String cropName,
    required String stageName,
  }) async {
    try {
      final prompt = await _buildDiseasePrompt(cropName, stageName);
      developer.log('Fetching diseases for $cropName - $stageName');

      final response = await _model.generateContent([Content.text(prompt)]);
      final text = response.text?.trim() ?? '';

      if (text.isEmpty) {
        throw Exception('Empty response from Gemini');
      }

      return _parseDiseasesResponse(text, stageName);
    } catch (e) {
      developer.log('Error fetching diseases: $e');
      rethrow;
    }
  }

  /// Get all diseases for a crop across all stages
  Future<Map<String, StageDiseasesResponse>> getAllDiseasesForCrop(
    String cropName,
  ) async {
    final stages = [
      'Seedling',
      'Vegetative',
      'Flowering',
      'Fruiting',
      'Harvesting',
    ];

    final results = <String, StageDiseasesResponse>{};

    for (final stage in stages) {
      try {
        final response = await getDiseasesForStage(
          cropName: cropName,
          stageName: stage,
        );
        results[stage] = response;
        // Add small delay to avoid rate limiting
        await Future.delayed(const Duration(milliseconds: 500));
      } catch (e) {
        developer.log('Error fetching diseases for $stage: $e');
        // Continue with other stages even if one fails
        results[stage] = StageDiseasesResponse(
          stageName: stage,
          diseases: [],
          hasError: true,
        );
      }
    }

    return results;
  }

  Future<String> _buildDiseasePrompt(String cropName, String stageName) async {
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
        ? '\n\nIMPORTANT: Provide all text content in $userLanguageName language. All descriptions, symptoms, prevention, and treatment instructions must be in $userLanguageName. Keep only the format labels (Type:, Name:, Symptoms:, etc.) in English.\n'
        : '';

    return '''You are a friendly agricultural expert helping farmers. Provide clear, actionable information about common pests and diseases that affect $cropName during the $stageName stage.$languageInstruction

CRITICAL FORMATTING RULES:
- Use ONLY plain text - NO markdown formatting whatsoever
- NO asterisks, underscores, hashtags, or special symbols
- Write each point as a clear, complete sentence
- Use friendly, conversational language
- Be specific and practical

Return EXACTLY 3 diseases/pests in this EXACT format:

DISEASE_1
Type: [Fungus/Virus/Bacteria/Insect/Pest]
Name: [Full disease/pest name]
Symptoms: Look for yellowing leaves on lower branches; You might notice brown spots spreading from leaf edges; Check for wilting during hot afternoons
Prevention: Apply proper spacing between plants for good air flow; Water at the base of plants in early morning; Remove and destroy infected plant parts immediately
Treatment: Use copper-based fungicide spray every 7-10 days; Prune affected areas and dispose away from garden; Apply organic neem oil solution twice weekly
---
DISEASE_2
Type: [Fungus/Virus/Bacteria/Insect/Pest]
Name: [Full disease/pest name]
Symptoms: [Write 3 clear, actionable symptoms as complete sentences, separated by semicolons]
Prevention: [Write 3 practical prevention tips as complete sentences, separated by semicolons]
Treatment: [Write 3 specific treatment steps as complete sentences, separated by semicolons]
---
DISEASE_3
Type: [Fungus/Virus/Bacteria/Insect/Pest]
Name: [Full disease/pest name]
Symptoms: [Write 3 clear, actionable symptoms as complete sentences, separated by semicolons]
Prevention: [Write 3 practical prevention tips as complete sentences, separated by semicolons]
Treatment: [Write 3 specific treatment steps as complete sentences, separated by semicolons]

IMPORTANT GUIDELINES:
- Each point must be a complete, actionable sentence
- Start symptoms with "Look for", "Check for", "Notice", etc.
- Start prevention with action verbs like "Apply", "Maintain", "Ensure", etc.
- Start treatment with specific actions like "Use", "Apply", "Spray", etc.
- Focus ONLY on $stageName stage issues
- Keep language simple and farmer-friendly
- Absolutely NO markdown formatting''';
  }

  StageDiseasesResponse _parseDiseasesResponse(String text, String stageName) {
    final diseases = <DiseaseInfo>[];

    // Split by disease separator
    final diseaseBlocks = text.split('---');

    for (final block in diseaseBlocks) {
      if (block.trim().isEmpty) continue;

      try {
        final disease = _parseDiseaseBlock(block);
        if (disease != null) {
          diseases.add(disease);
        }
      } catch (e) {
        developer.log('Error parsing disease block: $e');
        continue;
      }
    }

    return StageDiseasesResponse(
      stageName: stageName,
      diseases: diseases,
      hasError: diseases.isEmpty,
    );
  }

  DiseaseInfo? _parseDiseaseBlock(String block) {
    final lines = block
        .split('\n')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();

    String? type;
    String? name;
    String? symptoms;
    String? prevention;
    String? treatment;

    for (final line in lines) {
      if (line.startsWith('Type:')) {
        type = _cleanText(line.substring(5).trim());
      } else if (line.startsWith('Name:')) {
        name = _cleanText(line.substring(5).trim());
      } else if (line.startsWith('Symptoms:')) {
        symptoms = _cleanText(line.substring(9).trim());
      } else if (line.startsWith('Prevention:')) {
        prevention = _cleanText(line.substring(11).trim());
      } else if (line.startsWith('Treatment:')) {
        treatment = _cleanText(line.substring(10).trim());
      }
    }

    if (name == null || type == null) {
      return null;
    }

    return DiseaseInfo(
      type: type,
      name: name,
      symptoms:
          symptoms?.split(';').map((e) => _cleanText(e.trim())).toList() ?? [],
      prevention:
          prevention?.split(';').map((e) => _cleanText(e.trim())).toList() ??
          [],
      treatment:
          treatment?.split(';').map((e) => _cleanText(e.trim())).toList() ?? [],
    );
  }

  /// Clean text by removing markdown formatting and special characters
  String _cleanText(String text) {
    // Remove markdown bold (**text** or __text__)
    var cleaned = text.replaceAll(RegExp(r'\*\*([^*]+)\*\*'), r'$1');
    cleaned = cleaned.replaceAll(RegExp(r'__([^_]+)__'), r'$1');

    // Remove markdown italic (*text* or _text_)
    cleaned = cleaned.replaceAll(RegExp(r'\*([^*]+)\*'), r'$1');
    cleaned = cleaned.replaceAll(RegExp(r'_([^_]+)_'), r'$1');

    // Remove any remaining asterisks or underscores used for emphasis
    cleaned = cleaned.replaceAll(RegExp(r'\*+'), '');
    cleaned = cleaned.replaceAll(RegExp(r'_+'), '');

    // Remove markdown headers (# ## ###)
    cleaned = cleaned.replaceAll(RegExp(r'^#+\s*'), '');

    // Clean up extra spaces
    cleaned = cleaned.replaceAll(RegExp(r'\s+'), ' ').trim();

    return cleaned;
  }
}

/// Response model for stage-specific diseases
class StageDiseasesResponse {
  final String stageName;
  final List<DiseaseInfo> diseases;
  final bool hasError;

  StageDiseasesResponse({
    required this.stageName,
    required this.diseases,
    this.hasError = false,
  });
}

/// Model for disease information
class DiseaseInfo {
  final String type;
  final String name;
  final List<String> symptoms;
  final List<String> prevention;
  final List<String> treatment;

  DiseaseInfo({
    required this.type,
    required this.name,
    required this.symptoms,
    required this.prevention,
    required this.treatment,
  });

  String get typeEmoji {
    switch (type.toLowerCase()) {
      case 'fungus':
        return '🍄';
      case 'virus':
        return '🦠';
      case 'bacteria':
        return '🔬';
      case 'insect':
      case 'pest':
        return '🐛';
      default:
        return '⚠️';
    }
  }
}
