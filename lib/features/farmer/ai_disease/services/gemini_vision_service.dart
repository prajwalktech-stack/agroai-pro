import 'dart:io';
import 'dart:typed_data';
import 'package:google_generative_ai/google_generative_ai.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'dart:developer' as developer;
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

/// Gemini Vision Service for plant disease image analysis
/// Used when TFLite detection fails or is unavailable
class GeminiVisionService {
  final String apiKey;
  late final GenerativeModel _model;

  GeminiVisionService({required this.apiKey}) {
    _model = _createVisionModel();
  }

  /// Creates Gemini model with priority for newer versions
  GenerativeModel _createVisionModel() {
    // Priority list: Use latest Gemini 2.0 models first
    final modelPriority = [
      'gemini-2.0-flash-exp', // Latest experimental
      'gemini-2.0-flash', // Stable 2.0
      'gemini-1.5-pro', // High accuracy fallback
      'gemini-1.5-flash-latest', // Latest 1.5
      'gemini-1.5-flash', // Standard 1.5
      'gemini-pro', // Legacy fallback
    ];

    // Try to use the highest priority model available
    // In production, you might want to try each and catch errors
    final modelName = modelPriority.first; // Use the best available

    return GenerativeModel(model: modelName, apiKey: apiKey);
  }

  /// Analyze plant image and provide disease detection + treatment
  Future<GeminiAnalysisResult> analyzeImage({
    required String imagePath,
    String? hint, // Optional hint from previous detection attempt
  }) async {
    try {
      // Load image bytes
      Uint8List imageBytes;
      if (kIsWeb) {
        // On web, imagePath is usually a blob URL from image_picker
        // We need to fetch it using http
        try {
          if (imagePath.startsWith('blob:') || imagePath.startsWith('http')) {
            // Fetch blob URL
            final response = await http.get(Uri.parse(imagePath));
            if (response.statusCode == 200) {
              imageBytes = response.bodyBytes;
            } else {
              throw Exception('Failed to load image: ${response.statusCode}');
            }
          } else {
            // Try to read as file (fallback)
            final file = File(imagePath);
            imageBytes = await file.readAsBytes();
          }
        } catch (e) {
          developer.log('Web image loading error: $e');
          throw Exception('Unable to load image on web: $e');
        }
      } else {
        imageBytes = await File(imagePath).readAsBytes();
      }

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
          ? '\n\nIMPORTANT: Respond in $userLanguageName language. All descriptions, symptoms, treatments, and recommendations must be in $userLanguageName. Keep the format simple and conversational.\n'
          : '';

      // Create detailed prompt for plant disease analysis with strict validation
      String prompt;
      if (hint != null && hint.isNotEmpty) {
        prompt =
            '''
IMPORTANT: First, verify if this image shows a REAL PLANT or CROP.

If this is NOT a plant image (e.g., person, object, building, food, animal, etc.):
Respond EXACTLY: "NOT_A_PLANT: This image does not show a plant or crop. Please upload a clear photo of a plant leaf, stem, or fruit."

If this IS a plant image, analyze it:$languageInstruction
Previous hint: "$hint"

Give a SHORT, SIMPLE answer in plain English (max 8 sentences):

Plant: [name in simple English]
Problem: [simple name, not technical]
What you see: [2-3 visible signs]
Quick fix: [2-3 easy steps farmers can do today]
Prevention: [2 simple tips]

Keep it SHORT. NO technical words. Talk like a friend helping a friend.
''';
      } else {
        prompt =
            '''
CRITICAL VALIDATION STEP:
Before analyzing, verify this is actually a PLANT or CROP image.

❌ If this image shows:
- A person, face, or body parts
- Objects (phone, book, furniture, etc.)
- Buildings or structures
- Cooked food or processed products
- Animals or insects alone (without plant context)
- Abstract patterns or art
- Screenshots or text documents
- Any NON-PLANT content

Respond EXACTLY with: "NOT_A_PLANT: This image does not show a plant or crop. Please upload a clear photo of a plant's leaves, stem, flowers, or fruits."

✅ ONLY if this image shows REAL PLANTS (vegetables, fruits, flowers, trees, crops, leaves, stems, etc.):$languageInstruction
Analyze the plant and provide:

Plant: [Simple English name - tomato, rose, wheat, etc.]
Problem: [Simple disease name OR "Healthy plant"]
What you see: [2-3 key visible signs]
Quick treatment: [2-3 simple steps]
Prevention: [2 easy tips]

Use SIMPLE words. NO technical jargon. Keep it brief.
''';
      }

      // Create content with image and prompt
      final content = [
        Content.multi([TextPart(prompt), DataPart('image/jpeg', imageBytes)]),
      ];

      // Generate response
      developer.log('📤 Sending request to Gemini API...');
      final response = await _model.generateContent(content);
      final analysisText = response.text?.trim() ?? '';

      developer.log(
        '📥 Received response from Gemini (length: ${analysisText.length})',
      );

      if (analysisText.isEmpty) {
        throw Exception('Empty response from Gemini');
      }

      // Check if image is not a plant
      if (analysisText.toUpperCase().startsWith('NOT_A_PLANT')) {
        final message = analysisText.split(':').length > 1
            ? analysisText.split(':')[1].trim()
            : 'This image does not show a plant or crop. Please upload a clear photo of a plant.';

        return GeminiAnalysisResult(
          plantName: 'Not a Plant',
          diseaseName: 'Invalid Image',
          confidence: 0,
          isHealthy: false,
          fullAnalysis: message,
          symptoms: '',
          treatment:
              'Please upload an image of a real plant (leaves, stems, flowers, or fruits).',
          prevention:
              'Ensure the photo shows plant parts clearly in good lighting.',
          recoveryDays: 0,
          timestamp: DateTime.now(),
          isNotPlant: true,
        );
      }

      // Parse the response
      final result = GeminiAnalysisResult(
        plantName: _extractPlantName(analysisText),
        diseaseName: _extractDiseaseName(analysisText),
        confidence: _extractConfidence(analysisText),
        isHealthy: _checkIfHealthy(analysisText),
        fullAnalysis: analysisText,
        symptoms: _extractSymptoms(analysisText),
        treatment: _extractTreatment(analysisText),
        prevention: _extractPrevention(analysisText),
        recoveryDays: _extractRecoveryDays(analysisText),
        timestamp: DateTime.now(),
      );

      developer.log('✅ Gemini analysis parsed successfully');
      return result;
    } catch (e, stackTrace) {
      // Log detailed error information
      developer.log('❌ Gemini Vision Exception: $e');
      developer.log('Stack trace: $stackTrace');

      // Return error result without throwing
      return GeminiAnalysisResult(
        plantName: 'Unknown',
        diseaseName: 'Analysis Failed',
        confidence: 0,
        isHealthy: false,
        fullAnalysis: 'Unable to analyze: ${e.toString()}',
        symptoms: '',
        treatment: '',
        prevention: '',
        recoveryDays: 0,
        timestamp: DateTime.now(),
        failed: true,
      );
    }
  }

  String _extractPlantName(String content) {
    final regex = RegExp(
      r'\*\*Plant.*?\*\*:?\s*([^\n]+)',
      caseSensitive: false,
    );
    final match = regex.firstMatch(content);
    if (match != null) {
      return match.group(1)?.trim() ?? 'Unknown Plant';
    }
    // Fallback pattern
    final fallback = RegExp(r'Plant.*?:\s*([^\n]+)', caseSensitive: false);
    final fallbackMatch = fallback.firstMatch(content);
    return fallbackMatch?.group(1)?.trim() ?? 'Unknown Plant';
  }

  String _extractDiseaseName(String content) {
    // Try "Problem:" first (our new simple format)
    var regex = RegExp(r'Problem:?\s*([^\n]+)', caseSensitive: false);
    var match = regex.firstMatch(content);

    // Fallback to "Health Status:"
    if (match == null) {
      regex = RegExp(
        r'\*\*Health Status\*\*:?\s*([^\n]+)',
        caseSensitive: false,
      );
      match = regex.firstMatch(content);
    }

    if (match != null) {
      final status = match.group(1)?.trim() ?? '';
      if (status.toLowerCase().contains('healthy')) {
        return 'Healthy Plant';
      }
      // Simplify disease name - remove scientific names in parentheses
      return status.replaceAll(RegExp(r'\([^)]*\)'), '').trim();
    }
    return 'Unknown Condition';
  }

  int _extractConfidence(String content) {
    final regex = RegExp(r'\*\*Confidence\*\*:?\s*(\d+)', caseSensitive: false);
    final match = regex.firstMatch(content);
    if (match != null) {
      return int.tryParse(match.group(1) ?? '0') ?? 75;
    }
    return 75; // Default confidence
  }

  bool _checkIfHealthy(String content) {
    final lowerContent = content.toLowerCase();
    return (lowerContent.contains('healthy') ||
            lowerContent.contains('good condition')) &&
        !lowerContent.contains('not healthy') &&
        !lowerContent.contains('disease') &&
        !lowerContent.contains('infected');
  }

  String _extractSymptoms(String content) {
    // Try "What you see:" first (our new simple format)
    var regex = RegExp(
      r'What you see:?\s*([^\n]+(?:\n(?!(?:Plant|Problem|Quick|Prevention))[^\n]+)*)',
      caseSensitive: false,
      multiLine: true,
    );
    var match = regex.firstMatch(content);

    // Fallback to "Symptoms:"
    if (match == null) {
      regex = RegExp(
        r'\*\*Symptoms\*\*:?\s*([^\n]+(?:\n(?!\*\*)[^\n]+)*)',
        caseSensitive: false,
        multiLine: true,
      );
      match = regex.firstMatch(content);
    }

    final symptoms = match?.group(1)?.trim() ?? '';
    // Remove markdown formatting
    return symptoms.replaceAll('**', '').replaceAll('*', '');
  }

  String _extractTreatment(String content) {
    // Try "Quick treatment:" or "Quick fix:" first (our new simple format)
    var regex = RegExp(
      r'Quick (?:treatment|fix):?\s*([^\n]+(?:\n(?!(?:Plant|Problem|What|Prevention))[^\n]+)*)',
      caseSensitive: false,
      multiLine: true,
    );
    var match = regex.firstMatch(content);

    // Fallback to "Treatment:"
    if (match == null) {
      regex = RegExp(
        r'\*\*Treatment.*?\*\*:?\s*([^\n]+(?:\n(?!\*\*)[^\n]+)*)',
        caseSensitive: false,
        multiLine: true,
      );
      match = regex.firstMatch(content);
    }

    if (match != null) {
      final treatment = match.group(1)?.trim() ?? '';
      // Remove markdown formatting
      return treatment.replaceAll('**', '').replaceAll('*', '');
    }

    // Return simplified content if specific treatment not found
    return content.replaceAll('**', '').replaceAll('*', '');
  }

  String _extractPrevention(String content) {
    // Try "Prevention:" in our simple format
    var regex = RegExp(
      r'Prevention:?\s*([^\n]+(?:\n(?!(?:Plant|Problem|What|Quick))[^\n]+)*)',
      caseSensitive: false,
      multiLine: true,
    );
    var match = regex.firstMatch(content);

    // Fallback to "**Prevention**:"
    if (match == null) {
      regex = RegExp(
        r'\*\*Prevention\*\*:?\s*([^\n]+(?:\n(?!\*\*)[^\n]+)*)',
        caseSensitive: false,
        multiLine: true,
      );
      match = regex.firstMatch(content);
    }

    final prevention = match?.group(1)?.trim() ?? '';
    // Remove markdown formatting
    return prevention.replaceAll('**', '').replaceAll('*', '');
  }

  int _extractRecoveryDays(String content) {
    final regex = RegExp(r'(\d+)\s*(?:days?|weeks?)', caseSensitive: false);
    final match = regex.firstMatch(content);
    if (match != null) {
      final number = int.tryParse(match.group(1) ?? '0') ?? 0;
      if (content.toLowerCase().contains('week')) {
        return number * 7;
      }
      return number;
    }
    return 14; // Default 2 weeks
  }
}

/// Result from Gemini Vision analysis
class GeminiAnalysisResult {
  final String plantName;
  final String diseaseName;
  final int confidence;
  final bool isHealthy;
  final String fullAnalysis;
  final String symptoms;
  final String treatment;
  final String prevention;
  final int recoveryDays;
  final DateTime timestamp;
  final bool failed;
  final bool isNotPlant; // Flag for non-plant images

  GeminiAnalysisResult({
    required this.plantName,
    required this.diseaseName,
    required this.confidence,
    required this.isHealthy,
    required this.fullAnalysis,
    required this.symptoms,
    required this.treatment,
    required this.prevention,
    required this.recoveryDays,
    required this.timestamp,
    this.failed = false,
    this.isNotPlant = false, // Default: assume it's a plant
  });
}
