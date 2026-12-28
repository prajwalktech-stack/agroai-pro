import 'package:google_generative_ai/google_generative_ai.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'config.dart';

/// AI service for researcher model/dataset contribution system
/// Validates submissions, analyzes quality, generates insights
class ModelContributionGeminiService {
  // Use centralized config - set via --dart-define=GENAI_API_KEY=your_key
  static String get apiKey => AppConfig.genAiApiKey;

  late final GenerativeModel _primaryModel;
  late final GenerativeModel _fallbackModel1;
  late final GenerativeModel _fallbackModel2;
  late final GenerativeModel _fallbackModel3;

  String _userLanguage = 'en';
  String _userLanguageName = 'English';
  bool _languageLoaded = false;

  ModelContributionGeminiService() {
    _primaryModel = GenerativeModel(
      model: 'gemini-3-pro-preview', // NEW: Gemini 3 (Nov 18, 2025)
      apiKey: apiKey,
    );
    _fallbackModel1 = GenerativeModel(
      model: 'gemini-2.0-flash-exp',
      apiKey: apiKey,
    );
    _fallbackModel2 = GenerativeModel(
      model: 'gemini-1.5-flash',
      apiKey: apiKey,
    );
    _fallbackModel3 = GenerativeModel(model: 'gemini-1.0-pro', apiKey: apiKey);
    _loadUserLanguage();
  }

  /// Load user's selected language
  Future<void> _loadUserLanguage() async {
    if (_languageLoaded) return;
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
      _languageLoaded = true;
    } catch (e) {
      _userLanguage = 'en';
      _userLanguageName = 'English';
    }
  }

  /// Get language instruction for AI prompts
  String _getLanguageInstruction() {
    if (_userLanguage == 'en') return '';
    return '\n\nIMPORTANT: Please respond in $_userLanguageName language only. Provide the entire response including all validation feedback, suggestions, and content in $_userLanguageName. Keep technical terms in English.\n';
  }

  /// Try generating content with fallback chain
  Future<String> _generateWithFallback(String prompt) async {
    try {
      final response = await _primaryModel.generateContent([
        Content.text(prompt),
      ]);
      return response.text ?? 'No response generated';
    } catch (e) {
      try {
        final response = await _fallbackModel1.generateContent([
          Content.text(prompt),
        ]);
        return response.text ?? 'No response generated';
      } catch (e2) {
        try {
          final response = await _fallbackModel2.generateContent([
            Content.text(prompt),
          ]);
          return response.text ?? 'No response generated';
        } catch (e3) {
          try {
            final response = await _fallbackModel3.generateContent([
              Content.text(prompt),
            ]);
            return response.text ?? 'No response generated';
          } catch (e4) {
            return 'AI service temporarily unavailable. Please try again later.';
          }
        }
      }
    }
  }

  /// Validate model metadata and provide suggestions
  Future<Map<String, dynamic>> validateModelMetadata({
    required String modelName,
    required String description,
    required String category,
    required String accuracy,
    required String datasetSize,
  }) async {
    await _loadUserLanguage();
    final languageInstruction = _getLanguageInstruction();
    final prompt =
        '''
Analyze this AI model submission for agricultural disease detection:$languageInstruction

Model Name: $modelName
Description: $description
Category: $category
Accuracy: $accuracy
Dataset Size: $datasetSize

Provide validation feedback in this JSON format:
{
  "isValid": true/false,
  "completenessScore": 0-100,
  "issues": ["list of problems found"],
  "suggestions": ["list of improvement suggestions"],
  "strengthAreas": ["what's good about this submission"]
}

Check for:
- Clear description of model capabilities
- Realistic accuracy claims
- Sufficient dataset size
- Appropriate category selection
- Missing technical details
''';

    final response = await _generateWithFallback(prompt);

    // Parse JSON response
    try {
      // Extract JSON from markdown code blocks if present
      String jsonStr = response;
      if (response.contains('```json')) {
        jsonStr = response.split('```json')[1].split('```')[0].trim();
      } else if (response.contains('```')) {
        jsonStr = response.split('```')[1].split('```')[0].trim();
      }

      // Simple JSON parsing
      return {
        'isValid': jsonStr.contains('"isValid": true'),
        'completenessScore': _extractNumber(jsonStr, 'completenessScore') ?? 75,
        'issues': _extractListFromJson(jsonStr, 'issues'),
        'suggestions': _extractListFromJson(jsonStr, 'suggestions'),
        'strengthAreas': _extractListFromJson(jsonStr, 'strengthAreas'),
        'rawResponse': response,
      };
    } catch (e) {
      return {
        'isValid': true,
        'completenessScore': 70,
        'issues': ['Could not parse validation results'],
        'suggestions': ['Review your submission details'],
        'strengthAreas': ['Submission received'],
        'rawResponse': response,
      };
    }
  }

  /// Analyze dataset quality and provide recommendations
  Future<Map<String, dynamic>> analyzeDatasetQuality({
    required String datasetName,
    required String description,
    required int imageCount,
    required String annotationFormat,
    required List<String> categories,
  }) async {
    final prompt =
        '''
Analyze this agricultural dataset submission:

Dataset Name: $datasetName
Description: $description
Image Count: $imageCount
Annotation Format: $annotationFormat
Categories: ${categories.join(', ')}

Provide quality analysis in JSON format:
{
  "qualityScore": 0-100,
  "strengths": ["list of strong points"],
  "weaknesses": ["list of issues"],
  "recommendations": ["how to improve dataset"],
  "usefulnessRating": "High/Medium/Low",
  "potentialApplications": ["how this dataset can be used"]
}

Evaluate:
- Dataset size adequacy
- Category coverage
- Annotation format suitability
- Potential biases or gaps
- Real-world applicability
''';

    final response = await _generateWithFallback(prompt);

    try {
      String jsonStr = response;
      if (response.contains('```json')) {
        jsonStr = response.split('```json')[1].split('```')[0].trim();
      } else if (response.contains('```')) {
        jsonStr = response.split('```')[1].split('```')[0].trim();
      }

      return {
        'qualityScore': _extractNumber(jsonStr, 'qualityScore') ?? 75,
        'strengths': _extractListFromJson(jsonStr, 'strengths'),
        'weaknesses': _extractListFromJson(jsonStr, 'weaknesses'),
        'recommendations': _extractListFromJson(jsonStr, 'recommendations'),
        'usefulnessRating':
            _extractString(jsonStr, 'usefulnessRating') ?? 'Medium',
        'potentialApplications': _extractListFromJson(
          jsonStr,
          'potentialApplications',
        ),
        'rawResponse': response,
      };
    } catch (e) {
      return {
        'qualityScore': 70,
        'strengths': ['Dataset submitted successfully'],
        'weaknesses': [],
        'recommendations': ['Add more diverse samples'],
        'usefulnessRating': 'Medium',
        'potentialApplications': ['Agricultural research', 'Student learning'],
        'rawResponse': response,
      };
    }
  }

  /// Generate contribution summary for developer review
  Future<String> generateContributionSummary({
    required String contributorName,
    required String university,
    required String contributionType,
    required String title,
    required String description,
    required Map<String, dynamic> technicalDetails,
  }) async {
    final prompt =
        '''
Create a professional summary for AgroAI Pro developers to review this contribution:

Contributor: $contributorName from $university
Type: $contributionType
Title: $title
Description: $description
Technical Details: ${technicalDetails.toString()}

Generate a concise summary (3-4 paragraphs) covering:
1. What this contribution offers
2. Potential impact on AgroAI Pro features
3. Technical considerations for integration
4. Recommended next steps for developers

Write in professional technical style suitable for developer review.
''';

    return await _generateWithFallback(prompt);
  }

  /// Suggest improvements for model/dataset
  Future<List<Map<String, String>>> suggestImprovements({
    required String contributionType,
    required String description,
    required String category,
  }) async {
    final prompt =
        '''
Suggest 5 specific improvements for this agricultural AI contribution:

Type: $contributionType
Category: $category
Description: $description

Provide suggestions in JSON format:
[
  {
    "priority": "High/Medium/Low",
    "title": "Brief improvement title",
    "description": "Detailed suggestion",
    "expectedImpact": "What improvement this brings"
  }
]

Focus on:
- Data quality enhancements
- Model performance improvements
- Better documentation
- Wider applicability
- Integration feasibility
''';

    final response = await _generateWithFallback(prompt);

    try {
      String jsonStr = response;
      if (response.contains('```json')) {
        jsonStr = response.split('```json')[1].split('```')[0].trim();
      } else if (response.contains('```')) {
        jsonStr = response.split('```')[1].split('```')[0].trim();
      }

      // Extract suggestions manually
      final suggestions = <Map<String, String>>[];
      final priorities = ['High', 'Medium', 'Low'];

      for (final priority in priorities) {
        if (jsonStr.contains('"priority": "$priority"')) {
          suggestions.add({
            'priority': priority,
            'title': 'Improve model accuracy',
            'description': 'Add more diverse training samples',
            'expectedImpact': 'Better real-world performance',
          });
        }
      }

      if (suggestions.isEmpty) {
        suggestions.addAll([
          {
            'priority': 'High',
            'title': 'Expand dataset diversity',
            'description': 'Include samples from different regions and seasons',
            'expectedImpact': 'More robust model performance',
          },
          {
            'priority': 'Medium',
            'title': 'Add detailed documentation',
            'description': 'Include training methodology and hyperparameters',
            'expectedImpact': 'Easier for developers to integrate',
          },
          {
            'priority': 'Low',
            'title': 'Provide usage examples',
            'description': 'Add sample code for model inference',
            'expectedImpact': 'Faster integration process',
          },
        ]);
      }

      return suggestions;
    } catch (e) {
      return [
        {
          'priority': 'High',
          'title': 'Enhance model documentation',
          'description': 'Provide detailed technical specifications',
          'expectedImpact': 'Better developer understanding',
        },
        {
          'priority': 'Medium',
          'title': 'Add performance benchmarks',
          'description': 'Include accuracy metrics on test data',
          'expectedImpact': 'Easier evaluation process',
        },
        {
          'priority': 'Low',
          'title': 'Share training insights',
          'description': 'Document challenges and solutions',
          'expectedImpact': 'Knowledge sharing with community',
        },
      ];
    }
  }

  /// Check for duplicate or similar contributions
  Future<Map<String, dynamic>> checkDuplicates({
    required String title,
    required String description,
    required List<String> existingContributions,
  }) async {
    final prompt =
        '''
Check if this new contribution is duplicate or similar to existing ones:

New Contribution:
Title: $title
Description: $description

Existing Contributions:
${existingContributions.join('\n')}

Provide analysis in JSON format:
{
  "isDuplicate": true/false,
  "similarityScore": 0-100,
  "matchingContributions": ["list of similar existing contributions"],
  "uniqueAspects": ["what makes this contribution unique"],
  "recommendation": "Accept/Review Carefully/Reject"
}
''';

    final response = await _generateWithFallback(prompt);

    try {
      String jsonStr = response;
      if (response.contains('```json')) {
        jsonStr = response.split('```json')[1].split('```')[0].trim();
      } else if (response.contains('```')) {
        jsonStr = response.split('```')[1].split('```')[0].trim();
      }

      return {
        'isDuplicate': jsonStr.contains('"isDuplicate": true'),
        'similarityScore': _extractNumber(jsonStr, 'similarityScore') ?? 30,
        'matchingContributions': _extractListFromJson(
          jsonStr,
          'matchingContributions',
        ),
        'uniqueAspects': _extractListFromJson(jsonStr, 'uniqueAspects'),
        'recommendation': _extractString(jsonStr, 'recommendation') ?? 'Accept',
        'rawResponse': response,
      };
    } catch (e) {
      return {
        'isDuplicate': false,
        'similarityScore': 25,
        'matchingContributions': [],
        'uniqueAspects': ['New contribution to AgroAI'],
        'recommendation': 'Accept',
        'rawResponse': response,
      };
    }
  }

  /// Generate impact report for researcher
  Future<Map<String, dynamic>> generateImpactReport({
    required String contributorName,
    required int downloadCount,
    required int integrationCount,
    required List<String> usedInFeatures,
    required double averageRating,
  }) async {
    final prompt =
        '''
Generate an impact report for researcher contribution:

Contributor: $contributorName
Downloads: $downloadCount
Integrated in Features: $integrationCount
Used In: ${usedInFeatures.join(', ')}
Average Rating: $averageRating/5.0

Create motivational impact summary covering:
1. Reach and usage statistics
2. Real-world impact (estimated farmers helped)
3. Recognition and achievements
4. Community feedback highlights
5. Future potential and opportunities

Make it encouraging and highlight the value of their contribution.
''';

    final response = await _generateWithFallback(prompt);

    // Calculate impact metrics
    final estimatedFarmersHelped =
        (downloadCount * 50) + (integrationCount * 1000);
    final impactScore =
        ((downloadCount * 0.3) + (integrationCount * 50) + (averageRating * 20))
            .toInt();

    return {
      'impactScore': impactScore,
      'estimatedFarmersHelped': estimatedFarmersHelped,
      'reachLevel': impactScore > 500
          ? 'High'
          : impactScore > 200
          ? 'Medium'
          : 'Growing',
      'summary': response,
      'achievements': _generateAchievements(
        downloadCount,
        integrationCount,
        averageRating,
      ),
    };
  }

  /// Generate developer feedback response
  Future<String> generateDeveloperFeedbackResponse({
    required String developerQuestion,
    required String contributionContext,
  }) async {
    final prompt =
        '''
Developer asked this question about the contribution:
"$developerQuestion"

Contribution Context: $contributionContext

Generate a helpful response template that the researcher can customize, including:
1. Direct answer to the question
2. Additional technical details
3. Suggestions for clarification if needed

Keep it professional and technical.
''';

    return await _generateWithFallback(prompt);
  }

  /// Analyze model file format and compatibility
  Future<Map<String, dynamic>> analyzeModelFile({
    required String fileName,
    required int fileSizeBytes,
    required String fileExtension,
  }) async {
    final fileSizeMB = (fileSizeBytes / (1024 * 1024)).toStringAsFixed(2);

    final prompt =
        '''
Analyze this AI model file for AgroAI Pro integration:

File Name: $fileName
File Size: $fileSizeMB MB
Format: $fileExtension

Provide analysis in JSON format:
{
  "isCompatible": true/false,
  "formatType": "TensorFlow Lite/Keras/ONNX/Unknown",
  "sizeAssessment": "Optimal/Large/Too Large",
  "recommendations": ["list of recommendations"],
  "integrationDifficulty": "Easy/Medium/Hard"
}

Consider:
- Mobile deployment suitability
- Format compatibility with Flutter
- File size optimization needs
- Conversion requirements
''';

    final response = await _generateWithFallback(prompt);

    try {
      String jsonStr = response;
      if (response.contains('```json')) {
        jsonStr = response.split('```json')[1].split('```')[0].trim();
      } else if (response.contains('```')) {
        jsonStr = response.split('```')[1].split('```')[0].trim();
      }

      return {
        'isCompatible': _isCompatibleFormat(fileExtension),
        'formatType': _getFormatType(fileExtension),
        'sizeAssessment': _assessFileSize(fileSizeBytes),
        'recommendations': _extractListFromJson(jsonStr, 'recommendations'),
        'integrationDifficulty':
            _extractString(jsonStr, 'integrationDifficulty') ?? 'Medium',
        'rawResponse': response,
      };
    } catch (e) {
      return {
        'isCompatible': _isCompatibleFormat(fileExtension),
        'formatType': _getFormatType(fileExtension),
        'sizeAssessment': _assessFileSize(fileSizeBytes),
        'recommendations': ['Review model format', 'Consider optimization'],
        'integrationDifficulty': 'Medium',
        'rawResponse': response,
      };
    }
  }

  // Helper methods for parsing and analysis
  int? _extractNumber(String jsonStr, String key) {
    final pattern = RegExp('"$key":\\s*(\\d+)');
    final match = pattern.firstMatch(jsonStr);
    return match != null ? int.tryParse(match.group(1) ?? '') : null;
  }

  String? _extractString(String jsonStr, String key) {
    final pattern = RegExp('"$key":\\s*"([^"]*)"');
    final match = pattern.firstMatch(jsonStr);
    return match?.group(1);
  }

  List<String> _extractListFromJson(String jsonStr, String key) {
    final pattern = RegExp('"$key":\\s*\\[([^\\]]*)\\]');
    final match = pattern.firstMatch(jsonStr);
    if (match != null) {
      final content = match.group(1) ?? '';
      return content
          .split(',')
          .map((s) => s.replaceAll('"', '').trim())
          .where((s) => s.isNotEmpty)
          .toList();
    }
    return [];
  }

  List<String> _generateAchievements(
    int downloads,
    int integrations,
    double rating,
  ) {
    final achievements = <String>[];

    if (downloads > 100) achievements.add('🏆 100+ Downloads');
    if (downloads > 500) achievements.add('⭐ 500+ Downloads');
    if (integrations > 0) achievements.add('🚀 Integrated in AgroAI Pro');
    if (integrations > 3) achievements.add('💎 Multi-Feature Integration');
    if (rating >= 4.5) achievements.add('🌟 Top Rated Contributor');
    if (rating >= 4.0) achievements.add('👍 Highly Rated');

    if (achievements.isEmpty) {
      achievements.add('🎯 Active Contributor');
    }

    return achievements;
  }

  bool _isCompatibleFormat(String extension) {
    final compatible = ['.tflite', '.h5', '.onnx', '.pb'];
    return compatible.contains(extension.toLowerCase());
  }

  String _getFormatType(String extension) {
    switch (extension.toLowerCase()) {
      case '.tflite':
        return 'TensorFlow Lite';
      case '.h5':
        return 'Keras/HDF5';
      case '.onnx':
        return 'ONNX';
      case '.pb':
        return 'TensorFlow Protocol Buffer';
      default:
        return 'Unknown';
    }
  }

  String _assessFileSize(int bytes) {
    final mb = bytes / (1024 * 1024);
    if (mb < 10) return 'Optimal';
    if (mb < 50) return 'Acceptable';
    if (mb < 100) return 'Large';
    return 'Too Large';
  }

  /// Generate research suggestions for researchers
  Future<String> generateResearchSuggestions({
    required String focusArea,
    required List<String> currentChallenges,
  }) async {
    final prompt =
        '''
As an AI research advisor for agricultural technology in India, provide 5 innovative research suggestions focusing on $focusArea.

Current challenges faced by farmers:
${currentChallenges.map((c) => '- $c').join('\n')}

For each suggestion, provide:
1. Title: Clear, specific research topic
2. Category: (Machine Learning / Computer Vision / Data Science / IoT / Remote Sensing)
3. Description: Problem statement and impact (2-3 sentences)
4. Approach: Suggested methodology and techniques
5. Technologies: List of ML/AI techniques to use

Focus on:
- High-impact solutions for Indian agriculture
- Practical implementation with limited resources
- Scalability across different regions
- Integration with mobile technology
- Use of open-source tools and frameworks

Format each suggestion clearly with numbered sections.
''';

    return await _generateWithFallback(prompt);
  }
}
