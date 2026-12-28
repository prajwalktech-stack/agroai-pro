import 'dart:convert';
import 'package:google_generative_ai/google_generative_ai.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'config.dart';

/// AI-powered garden journal intelligence service
/// Provides progress tracking, growth analysis, and smart journaling features
class GardenJournalAIService {
  static GenerativeModel? _model;
  static const List<String> _modelPriority = [
    'gemini-2.0-flash-exp',
    'gemini-2.0-flash',
    'gemini-1.5-pro-latest',
    'gemini-1.5-pro',
    'gemini-pro',
  ];

  static String _userLanguage = 'en';
  static String _userLanguageName = 'English';
  static bool _languageLoaded = false;

  /// Load user's selected language
  static Future<void> _loadUserLanguage() async {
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
  static String _getLanguageInstruction() {
    if (_userLanguage == 'en') return '';
    return '\n\nIMPORTANT: Please respond in $_userLanguageName language only. Provide the entire response including all explanations, recommendations, observations, and content in $_userLanguageName. Keep technical terms in English only when no direct translation exists.\n';
  }

  static Future<GenerativeModel> _getModel() async {
    if (_model != null) return _model!;

    for (final modelName in _modelPriority) {
      try {
        _model = GenerativeModel(
          model: modelName,
          apiKey: AppConfig.genAiApiKey,
          generationConfig: GenerationConfig(
            temperature: 0.7,
            topK: 40,
            topP: 0.95,
            maxOutputTokens: 2048,
          ),
        );
        return _model!;
      } catch (e) {
        continue;
      }
    }

    throw Exception('No available AI model');
  }

  /// Analyze journal entries and provide comprehensive growth insights
  static Future<Map<String, dynamic>> analyzeGrowthProgress({
    required List<Map<String, dynamic>> entries,
    required List<String> plantNames,
  }) async {
    try {
      await _loadUserLanguage();
      final model = await _getModel();

      final entriesText = entries
          .take(20)
          .map((e) {
            final date = e['date'] ?? DateTime.now().toString();
            final plant = e['plantName'] ?? '';
            final notes = e['notes'] ?? '';
            return '$plant on $date: $notes';
          })
          .join('\n');

      final languageInstruction = _getLanguageInstruction();
      final prompt =
          '''
Analyze these garden journal entries for Indian home gardener:$languageInstruction

$entriesText

Plants tracked: ${plantNames.join(', ')}

Provide comprehensive growth analysis in JSON format:
{
  "overallHealth": "excellent/good/fair/needs attention",
  "healthScore": 85,
  "growthTrend": "thriving/steady/slow/declining",
  "keyObservations": [
    "observation 1",
    "observation 2",
    "observation 3"
  ],
  "recommendations": [
    "actionable recommendation 1",
    "actionable recommendation 2",
    "actionable recommendation 3"
  ],
  "plantsNeedingAttention": [
    {
      "plantName": "name",
      "issue": "specific issue",
      "action": "what to do"
    }
  ],
  "nextSteps": [
    {
      "priority": "high/medium/low",
      "action": "what to do",
      "timing": "when to do it",
      "expectedOutcome": "what to expect"
    }
  ],
  "growthMilestones": [
    {
      "plant": "name",
      "milestone": "achievement",
      "date": "when it happened"
    }
  ],
  "seasonalAdvice": "advice based on current season in India",
  "wateringSchedule": "recommended watering pattern",
  "fertilizerAdvice": "when and what to fertilize"
}

Use Indian context, climate considerations, and practical advice for home gardeners.
Return only valid JSON, no markdown.
''';

      final response = await model.generateContent([Content.text(prompt)]);
      final text = response.text ?? '';

      final cleanText = text
          .replaceAll('```json', '')
          .replaceAll('```', '')
          .trim();

      return Map<String, dynamic>.from(jsonDecode(cleanText));
    } catch (e) {
      return {
        'error': 'Unable to analyze growth: $e',
        'overallHealth': 'unknown',
        'healthScore': 0,
        'growthTrend': 'unknown',
      };
    }
  }

  /// Get smart suggestions for next journal entry
  static Future<List<Map<String, dynamic>>> getJournalingSuggestions({
    required List<String> plantNames,
    required List<Map<String, dynamic>> recentEntries,
  }) async {
    try {
      final model = await _getModel();

      final recentText = recentEntries
          .take(5)
          .map((e) {
            return '${e['plantName']}: ${e['notes']}';
          })
          .join(', ');

      final prompt =
          '''
You are a garden journaling AI assistant for Indian gardeners.

Current plants: ${plantNames.join(', ')}
Recent entries: $recentText

Suggest 4-5 specific things to document in the next journal entry.
Focus on:
- Growth measurements (height, leaf count, new shoots)
- Health indicators (leaf color, pest signs, disease symptoms)
- Flowering/fruiting progress
- Environmental observations (weather impact, soil condition)
- Care activities effectiveness (watering, fertilizing results)

Return as JSON array:
[
  {
    "title": "concise title",
    "description": "what to look for and document",
    "icon": "search/camera/edit/science/height/water_drop/bug_report",
    "priority": "high/medium/low",
    "category": "growth/health/care/environment"
  }
]

Make suggestions specific, actionable, and relevant to Indian climate.
Return only valid JSON array, no markdown.
''';

      final response = await model.generateContent([Content.text(prompt)]);
      final text = response.text ?? '';

      final cleanText = text
          .replaceAll('```json', '')
          .replaceAll('```', '')
          .trim();

      return List<Map<String, dynamic>>.from(
        (jsonDecode(cleanText) as List).map(
          (item) => Map<String, dynamic>.from(item),
        ),
      );
    } catch (e) {
      return [
        {
          'title': 'Document Growth',
          'description': 'Measure plant height and count new leaves',
          'icon': 'height',
          'priority': 'high',
          'category': 'growth',
        },
      ];
    }
  }

  /// Analyze a photo and provide observations
  static Future<Map<String, dynamic>> analyzePhoto({
    required String photoDescription,
    required String plantName,
  }) async {
    try {
      final model = await _getModel();

      final prompt =
          '''
Analyze this garden photo description for plant: $plantName

Description: $photoDescription

Provide detailed analysis in JSON format:
{
  "healthAssessment": "healthy/concerning/needs attention",
  "observations": [
    "observation 1",
    "observation 2"
  ],
  "possibleIssues": [
    {
      "issue": "issue name",
      "severity": "low/medium/high",
      "remedy": "how to fix"
    }
  ],
  "growthStage": "seedling/vegetative/flowering/fruiting/mature",
  "recommendations": [
    "recommendation 1",
    "recommendation 2"
  ],
  "nextCheckDate": "when to check again"
}

Use Indian gardening context and organic solutions.
Return only valid JSON, no markdown.
''';

      final response = await model.generateContent([Content.text(prompt)]);
      final text = response.text ?? '';

      final cleanText = text
          .replaceAll('```json', '')
          .replaceAll('```', '')
          .trim();

      return Map<String, dynamic>.from(jsonDecode(cleanText));
    } catch (e) {
      return {
        'error': 'Unable to analyze photo: $e',
        'healthAssessment': 'unknown',
      };
    }
  }

  /// Generate automated journal entry based on observations
  static Future<Map<String, dynamic>> generateEntryDraft({
    required String plantName,
    required List<String> observations,
    String? photoDescription,
  }) async {
    try {
      final model = await _getModel();

      final prompt =
          '''
Create a journal entry draft for plant: $plantName

Observations: ${observations.join(', ')}
${photoDescription != null ? 'Photo shows: $photoDescription' : ''}

Generate a well-written journal entry in JSON format:
{
  "title": "catchy title for this entry",
  "notes": "detailed observations in paragraph form",
  "suggestedTags": ["tag1", "tag2", "tag3"],
  "highlights": [
    "key point 1",
    "key point 2"
  ],
  "concerns": ["any concerns noticed"],
  "nextActions": ["what to do next"]
}

Write naturally, like a gardener documenting their journey.
Use Indian English and gardening terminology.
Return only valid JSON, no markdown.
''';

      final response = await model.generateContent([Content.text(prompt)]);
      final text = response.text ?? '';

      final cleanText = text
          .replaceAll('```json', '')
          .replaceAll('```', '')
          .trim();

      return Map<String, dynamic>.from(jsonDecode(cleanText));
    } catch (e) {
      return {
        'error': 'Unable to generate draft: $e',
        'notes': observations.join('. '),
      };
    }
  }

  /// Get personalized care reminders based on journal history
  static Future<List<Map<String, dynamic>>> getCareReminders({
    required List<Map<String, dynamic>> entries,
    required List<String> plantNames,
  }) async {
    try {
      final model = await _getModel();

      final recentActivities = entries
          .take(10)
          .map((e) {
            final date = e['date'] ?? '';
            final plant = e['plantName'] ?? '';
            final notes = e['notes'] ?? '';
            return '$plant ($date): $notes';
          })
          .join('\n');

      final prompt =
          '''
Based on these recent garden activities:

$recentActivities

Plants: ${plantNames.join(', ')}

Generate care reminders for Indian climate in JSON array:
[
  {
    "task": "task description",
    "plant": "specific plant or 'All plants'",
    "urgency": "urgent/soon/routine",
    "reason": "why this needs to be done",
    "instructions": "how to do it",
    "frequency": "how often to repeat",
    "bestTime": "best time of day",
    "icon": "water_drop/eco/science/bug_report/content_cut/wb_sunny"
  }
]

Consider:
- Last watering/fertilizing dates
- Pest prevention
- Pruning needs
- Seasonal care for Indian climate
- Monsoon/summer/winter specific tasks

Return only valid JSON array, no markdown.
''';

      final response = await model.generateContent([Content.text(prompt)]);
      final text = response.text ?? '';

      final cleanText = text
          .replaceAll('```json', '')
          .replaceAll('```', '')
          .trim();

      return List<Map<String, dynamic>>.from(
        (jsonDecode(cleanText) as List).map(
          (item) => Map<String, dynamic>.from(item),
        ),
      );
    } catch (e) {
      return [
        {
          'task': 'Check plants',
          'plant': 'All plants',
          'urgency': 'routine',
          'reason': 'Regular monitoring',
          'instructions': 'Check for pests and water needs',
          'icon': 'search',
        },
      ];
    }
  }

  /// Compare growth over time periods
  static Future<Map<String, dynamic>> compareGrowthPeriods({
    required List<Map<String, dynamic>> oldEntries,
    required List<Map<String, dynamic>> recentEntries,
    required String plantName,
  }) async {
    try {
      final model = await _getModel();

      final oldText = oldEntries.map((e) => e['notes'] ?? '').join(', ');
      final recentText = recentEntries.map((e) => e['notes'] ?? '').join(', ');

      final prompt =
          '''
Compare growth progress for plant: $plantName

Earlier period: $oldText
Recent period: $recentText

Provide comparison analysis in JSON format:
{
  "growthRate": "faster/steady/slower/stagnant",
  "improvements": [
    "improvement 1",
    "improvement 2"
  ],
  "concerns": [
    "concern 1",
    "concern 2"
  ],
  "visualChanges": "description of visual changes",
  "healthTrend": "improving/stable/declining",
  "recommendations": [
    "recommendation 1",
    "recommendation 2"
  ],
  "estimatedHarvestDate": "estimated date or 'not applicable'",
  "overallAssessment": "detailed assessment paragraph"
}

Use Indian gardening context.
Return only valid JSON, no markdown.
''';

      final response = await model.generateContent([Content.text(prompt)]);
      final text = response.text ?? '';

      final cleanText = text
          .replaceAll('```json', '')
          .replaceAll('```', '')
          .trim();

      return Map<String, dynamic>.from(jsonDecode(cleanText));
    } catch (e) {
      return {
        'error': 'Unable to compare periods: $e',
        'growthRate': 'unknown',
      };
    }
  }

  /// Get plant-specific journaling tips
  static Future<String> getPlantJournalingTips({
    required String plantName,
  }) async {
    try {
      final model = await _getModel();

      final prompt =
          '''
Provide plant-specific journaling tips for: $plantName

What should Indian gardeners specifically track and document for this plant?

Cover:
- Critical growth stages to document
- Health indicators to watch
- Common problems and their early signs
- Best times to photograph
- Measurements to track
- Seasonal considerations for India

Write as friendly advice, 3-4 paragraphs.
Be specific to this plant variety.
''';

      final response = await model.generateContent([Content.text(prompt)]);
      return response.text ?? 'Track regular growth and health indicators.';
    } catch (e) {
      return 'Document growth, health, and care activities regularly.';
    }
  }

  /// Get milestone suggestions (what achievements to celebrate)
  static Future<List<Map<String, dynamic>>> getMilestoneSuggestions({
    required String plantName,
    required List<Map<String, dynamic>> entries,
  }) async {
    try {
      final model = await _getModel();

      final entryText = entries.take(5).map((e) => e['notes'] ?? '').join(', ');

      final prompt =
          '''
Based on recent entries for $plantName: $entryText

Suggest garden milestones to watch for and celebrate in JSON array:
[
  {
    "milestone": "milestone name",
    "description": "what to look for",
    "significance": "why this matters",
    "tipToDocument": "how to best document this milestone",
    "icon": "celebration/local_florist/agriculture/star/emoji_events",
    "achieved": false
  }
]

Examples: first flower, first fruit, reached certain height, survived season, etc.

Return only valid JSON array, no markdown.
''';

      final response = await model.generateContent([Content.text(prompt)]);
      final text = response.text ?? '';

      final cleanText = text
          .replaceAll('```json', '')
          .replaceAll('```', '')
          .trim();

      return List<Map<String, dynamic>>.from(
        (jsonDecode(cleanText) as List).map(
          (item) => Map<String, dynamic>.from(item),
        ),
      );
    } catch (e) {
      return [
        {
          'milestone': 'First Growth',
          'description': 'Document initial growth',
          'significance': 'Beginning of journey',
          'icon': 'celebration',
          'achieved': false,
        },
      ];
    }
  }

  /// Ask specific question about journal entries
  static Future<String> askQuestion({
    required String question,
    required List<Map<String, dynamic>> entries,
    required List<String> plantNames,
  }) async {
    try {
      final model = await _getModel();

      final context = entries
          .take(10)
          .map((e) {
            return '${e['plantName']}: ${e['notes']} (${e['date']})';
          })
          .join('\n');

      final prompt =
          '''
You are a garden journaling expert for Indian gardeners.

Question: $question

Context from journal:
$context

Plants: ${plantNames.join(', ')}

Provide a helpful, detailed answer based on the journal entries.
Use Indian gardening context and practical advice.
Be conversational and encouraging.
''';

      final response = await model.generateContent([Content.text(prompt)]);
      return response.text ?? 'I need more information to answer that.';
    } catch (e) {
      return 'Sorry, I encountered an error. Please try again.';
    }
  }
}
