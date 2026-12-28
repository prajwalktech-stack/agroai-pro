import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:http/http.dart' as http;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'dart:developer' as developer;

/// ChatGPT Service for plant disease analysis and recommendations
/// Fallback when Gemini AI fails
class ChatGPTService {
  final String apiKey;
  static const String _apiUrl = 'https://api.openai.com/v1/chat/completions';

  // Updated to use GPT-4o which is more reliable and cost-effective
  // Alternative options:
  // - 'gpt-4o' (recommended - best balance)
  // - 'gpt-4o-mini' (cheaper, faster)
  // - 'gpt-4-turbo' (older but stable)
  static const String _model = 'gpt-4o';

  ChatGPTService({required this.apiKey});

  /// Analyze plant image and provide disease detection + treatment
  Future<ChatGPTAnalysisResult> analyzeImage({
    required String imagePath,
    String? detectedDisease,
    String? plantName,
  }) async {
    try {
      // Convert image to base64
      String base64Image;
      if (kIsWeb) {
        // On web, imagePath is usually a blob URL from image_picker
        // We need to fetch it using http
        try {
          Uint8List imageBytes;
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
            imageBytes = await File(imagePath).readAsBytes();
          }
          base64Image = base64Encode(imageBytes);
        } catch (e) {
          developer.log('Web image loading error: $e');
          throw Exception('Unable to load image on web: $e');
        }
      } else {
        final imageBytes = await File(imagePath).readAsBytes();
        base64Image = base64Encode(imageBytes);
      }

      // Create prompt based on context
      String prompt;
      if (detectedDisease != null && plantName != null) {
        prompt =
            '''
Analyze this plant image. A local ML model detected: "$plantName - $detectedDisease".

Please confirm or correct the diagnosis and provide:
1. Plant identification
2. Disease/health status
3. Symptoms observed
4. Treatment recommendations
5. Prevention tips
6. Expected recovery time

Format your response clearly with sections.
''';
      } else {
        prompt = '''
Analyze this plant image and provide:
1. Plant identification (common and scientific name)
2. Health status or disease diagnosis
3. Confidence level (0-100%)
4. Visible symptoms
5. Detailed treatment plan
6. Prevention measures
7. Expected recovery timeline

Be specific and practical for farmers.
''';
      }

      // Prepare API request
      developer.log('📤 Sending request to ChatGPT API...');
      final response = await http.post(
        Uri.parse(_apiUrl),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $apiKey',
        },
        body: jsonEncode({
          'model': _model,
          'messages': [
            {
              'role': 'system',
              'content':
                  'You are an expert agricultural pathologist and plant doctor. Provide accurate, practical advice for farmers.',
            },
            {
              'role': 'user',
              'content': [
                {'type': 'text', 'text': prompt},
                {
                  'type': 'image_url',
                  'image_url': {'url': 'data:image/jpeg;base64,$base64Image'},
                },
              ],
            },
          ],
          'max_tokens': 1000,
          'temperature': 0.7,
        }),
      );

      developer.log('📥 ChatGPT Response Status: ${response.statusCode}');

      if (response.statusCode != 200) {
        developer.log(
          '❌ ChatGPT API error: ${response.statusCode} - ${response.body}',
        );
        throw Exception(
          'ChatGPT API error: ${response.statusCode} ${response.body}',
        );
      }

      final data = jsonDecode(response.body) as Map<String, dynamic>;
      final content = data['choices'][0]['message']['content'] as String;

      developer.log('📥 ChatGPT response received (length: ${content.length})');

      // Parse the response
      final result = ChatGPTAnalysisResult(
        plantName: _extractPlantName(content),
        diseaseName: _extractDiseaseName(content),
        confidence: _extractConfidence(content),
        isHealthy: _checkIfHealthy(content),
        fullAnalysis: content,
        symptoms: _extractSymptoms(content),
        treatment: _extractTreatment(content),
        prevention: _extractPrevention(content),
        recoveryDays: _extractRecoveryDays(content),
        timestamp: DateTime.now(),
      );

      developer.log('✅ ChatGPT analysis parsed successfully');
      return result;
    } catch (e, stackTrace) {
      developer.log('❌ ChatGPT Exception: $e');
      developer.log('Stack trace: $stackTrace');
      // Return error result without throwing
      return ChatGPTAnalysisResult(
        plantName: 'Unknown',
        diseaseName: 'Analysis Failed',
        confidence: 0,
        isHealthy: false,
        fullAnalysis: 'Unable to analyze image: ${e.toString()}',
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
    // Simple extraction - can be improved with better parsing
    final regex = RegExp(r'Plant.*?:\s*([^\n]+)', caseSensitive: false);
    final match = regex.firstMatch(content);
    return match?.group(1)?.trim() ?? 'Unknown Plant';
  }

  String _extractDiseaseName(String content) {
    final regex = RegExp(r'Disease.*?:\s*([^\n]+)', caseSensitive: false);
    final match = regex.firstMatch(content);
    return match?.group(1)?.trim() ?? 'Unknown Condition';
  }

  int _extractConfidence(String content) {
    final regex = RegExp(r'Confidence.*?:\s*(\d+)', caseSensitive: false);
    final match = regex.firstMatch(content);
    if (match != null) {
      return int.tryParse(match.group(1) ?? '0') ?? 70;
    }
    return 70; // Default confidence
  }

  bool _checkIfHealthy(String content) {
    final lowerContent = content.toLowerCase();
    return lowerContent.contains('healthy') &&
        !lowerContent.contains('not healthy') &&
        !lowerContent.contains('disease');
  }

  String _extractSymptoms(String content) {
    final regex = RegExp(
      r'Symptoms?.*?:\s*([^\n]+(?:\n(?![\d.])[^\n]+)*)',
      caseSensitive: false,
      multiLine: true,
    );
    final match = regex.firstMatch(content);
    return match?.group(1)?.trim() ?? '';
  }

  String _extractTreatment(String content) {
    final regex = RegExp(
      r'Treatment.*?:\s*([^\n]+(?:\n(?![\d.])[^\n]+)*)',
      caseSensitive: false,
      multiLine: true,
    );
    final match = regex.firstMatch(content);
    return match?.group(1)?.trim() ?? content;
  }

  String _extractPrevention(String content) {
    final regex = RegExp(
      r'Prevention.*?:\s*([^\n]+(?:\n(?![\d.])[^\n]+)*)',
      caseSensitive: false,
      multiLine: true,
    );
    final match = regex.firstMatch(content);
    return match?.group(1)?.trim() ?? '';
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

/// Result from ChatGPT analysis
class ChatGPTAnalysisResult {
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

  ChatGPTAnalysisResult({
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
  });
}
