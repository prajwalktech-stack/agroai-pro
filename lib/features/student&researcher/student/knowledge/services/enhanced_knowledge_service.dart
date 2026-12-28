import 'package:google_generative_ai/google_generative_ai.dart';
import 'package:logger/logger.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import '../../../../../config/api_keys.dart';
import '../../../../../services/config.dart';

class EnhancedKnowledgeService {
  final Logger _logger = Logger();
  late final GenerativeModel _model;
  String _userLanguage = 'en';
  String _userLanguageName = 'English';
  bool _languageLoaded = false;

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
    return '\n\nIMPORTANT: Respond in $_userLanguageName language only. Provide all content in $_userLanguageName. Keep JSON keys in English.\n';
  }

  // YouTube API Key from config
  static String get _youtubeApiKey {
    return AppConfig.youtubeApiKey;
  }

  static const String _youtubeBaseUrl = 'https://www.googleapis.com/youtube/v3';

  EnhancedKnowledgeService() {
    final apiKey = ApiKeys.gemini;

    // Try models in priority order
    final modelPriority = [
      'gemini-2.0-flash-exp',
      'gemini-2.0-flash',
      'gemini-1.5-flash',
      'gemini-1.5-flash-latest',
      'gemini-pro',
    ];

    _model = GenerativeModel(
      model: modelPriority.first,
      apiKey: apiKey,
      generationConfig: GenerationConfig(
        temperature: 0.7,
        topK: 40,
        topP: 0.95,
        maxOutputTokens: 8192,
      ),
    );
  }

  /// Search YouTube for agricultural videos using actual YouTube API
  Future<List<YouTubeVideoResult>> searchYouTubeVideos({
    required String query,
    String? languageCode = 'en',
    int maxResults = 15,
  }) async {
    try {
      _logger.i('Searching YouTube for: $query');

      // Build search query with agricultural context
      final searchQuery = _buildAgriculturalQuery(query);

      final params = {
        'part': 'snippet',
        'q': searchQuery,
        'type': 'video',
        'maxResults': maxResults.toString(),
        'order': 'relevance',
        'relevanceLanguage': languageCode ?? 'en',
        'safeSearch': 'strict',
        'videoDuration': 'medium', // 4-20 minutes
        'videoDefinition': 'any',
        'key': _youtubeApiKey,
      };

      final uri = Uri.parse(
        '$_youtubeBaseUrl/search',
      ).replace(queryParameters: params);

      final response = await http.get(uri);

      if (response.statusCode == 200) {
        final data = json.decode(response.body) as Map<String, dynamic>;
        final items = data['items'] as List<dynamic>? ?? [];

        if (items.isEmpty) {
          _logger.w('No videos found for query: $query');
          return [];
        }

        // Extract video IDs
        final videoIds = items
            .map((item) => item['id']?['videoId'] as String?)
            .where((id) => id != null)
            .cast<String>()
            .toList();

        // Get detailed video information
        return await _getVideoDetails(videoIds);
      } else {
        _logger.e('YouTube API error: ${response.statusCode}');
        return [];
      }
    } catch (e) {
      _logger.e('Error searching YouTube: $e');
      return [];
    }
  }

  /// Get detailed video information
  Future<List<YouTubeVideoResult>> _getVideoDetails(
    List<String> videoIds,
  ) async {
    try {
      if (videoIds.isEmpty) return [];

      final params = {
        'part': 'snippet,contentDetails,statistics',
        'id': videoIds.join(','),
        'key': _youtubeApiKey,
      };

      final uri = Uri.parse(
        '$_youtubeBaseUrl/videos',
      ).replace(queryParameters: params);

      final response = await http.get(uri);

      if (response.statusCode == 200) {
        final data = json.decode(response.body) as Map<String, dynamic>;
        final items = data['items'] as List<dynamic>? ?? [];

        return items.map((item) {
          final snippet = item['snippet'] as Map<String, dynamic>? ?? {};
          final contentDetails =
              item['contentDetails'] as Map<String, dynamic>? ?? {};
          final statistics = item['statistics'] as Map<String, dynamic>? ?? {};

          return YouTubeVideoResult(
            videoId: item['id'] as String? ?? '',
            title: snippet['title'] as String? ?? 'Untitled',
            channelTitle: snippet['channelTitle'] as String? ?? 'Unknown',
            thumbnailUrl:
                snippet['thumbnails']?['medium']?['url'] as String? ?? '',
            description: snippet['description'] as String? ?? '',
            duration: _formatDuration(
              contentDetails['duration'] as String? ?? '',
            ),
            viewCount:
                int.tryParse(statistics['viewCount']?.toString() ?? '0') ?? 0,
            publishedAt: snippet['publishedAt'] as String? ?? '',
          );
        }).toList();
      }
      return [];
    } catch (e) {
      _logger.e('Error getting video details: $e');
      return [];
    }
  }

  /// Build agricultural-focused search query
  String _buildAgriculturalQuery(String userQuery) {
    // Add agricultural context to improve search results
    return '$userQuery agriculture farming';
  }

  /// Format ISO 8601 duration to readable format
  String _formatDuration(String duration) {
    if (duration.isEmpty) return '0:00';

    final regex = RegExp(r'PT(?:(\d+)H)?(?:(\d+)M)?(?:(\d+)S)?');
    final match = regex.firstMatch(duration);

    if (match == null) return '0:00';

    final hours = int.tryParse(match.group(1) ?? '0') ?? 0;
    final minutes = int.tryParse(match.group(2) ?? '0') ?? 0;
    final seconds = int.tryParse(match.group(3) ?? '0') ?? 0;

    if (hours > 0) {
      return '$hours:${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
    }
    return '$minutes:${seconds.toString().padLeft(2, '0')}';
  }

  /// Format view count to readable format
  String formatViewCount(int views) {
    if (views >= 1000000) {
      return '${(views / 1000000).toStringAsFixed(1)}M views';
    } else if (views >= 1000) {
      return '${(views / 1000).toStringAsFixed(1)}K views';
    }
    return '$views views';
  }

  /// Generate AI-enhanced video recommendations using Gemini
  Future<List<AIVideoRecommendation>> generateAIVideoRecommendations({
    required String topic,
    required String fieldOfStudy,
    int count = 12,
  }) async {
    try {
      await _loadUserLanguage();
      final languageInstruction = _getLanguageInstruction();
      final prompt =
          '''
You are an expert agricultural education curator. Generate $count specific, real YouTube video recommendations for "$topic" relevant to "$fieldOfStudy" students.$languageInstruction

IMPORTANT GUIDELINES:
1. Suggest REAL channels that actually exist:
   - Academic: Khan Academy, CrashCourse, MIT OpenCourseWare
   - Agricultural Universities: UC Davis, Cornell CALS, ICAR
   - Expert Channels: Learn Organic Gardening, The Permaculture Gardener
   - Organizations: FAO, USDA NRCS, National Geographic
2. Provide actual searchable video titles
3. Mix difficulty levels (Beginner: 40%, Intermediate: 40%, Advanced: 20%)
4. Include realistic durations (5-30 minutes)
5. Make each recommendation unique and valuable

Return ONLY a valid JSON array with this EXACT structure:
[
  {
    "title": "Exact searchable video title",
    "channel": "Real YouTube channel name",
    "searchQuery": "Optimized search query to find this video",
    "description": "Detailed 2-3 sentence description",
    "level": "Beginner/Intermediate/Advanced",
    "estimatedDuration": "Duration (e.g., 15 min)",
    "keyPoints": ["Key learning point 1", "Key learning point 2", "Key learning point 3"],
    "topics": ["Specific topic 1", "Specific topic 2"],
    "whyWatch": "Compelling reason to watch this video"
  }
]

Generate exactly $count diverse, high-quality recommendations. Ensure JSON is valid.
''';

      final content = [Content.text(prompt)];
      final response = await _model.generateContent(content);
      final text = response.text ?? '';

      // Extract JSON
      String jsonString = text.trim();
      if (jsonString.startsWith('```json')) {
        jsonString = jsonString.substring(7);
      } else if (jsonString.startsWith('```')) {
        jsonString = jsonString.substring(3);
      }
      if (jsonString.endsWith('```')) {
        jsonString = jsonString.substring(0, jsonString.length - 3);
      }
      jsonString = jsonString.trim();

      final List<dynamic> jsonList = json.decode(jsonString);
      return jsonList
          .map((item) => AIVideoRecommendation.fromJson(item))
          .toList();
    } catch (e) {
      _logger.e('Error generating AI recommendations: $e');
      return [];
    }
  }

  /// Generate comprehensive topic overview using Gemini
  Future<TopicOverview?> generateTopicOverview({
    required String topic,
    required String fieldOfStudy,
  }) async {
    try {
      await _loadUserLanguage();
      final languageInstruction = _getLanguageInstruction();
      final prompt =
          '''
You are an expert agricultural educator. Create a comprehensive educational overview for "$topic" tailored for "$fieldOfStudy" students.$languageInstruction

Return ONLY a valid JSON object with this structure:
{
  "title": "$topic",
  "overview": "Comprehensive 3-4 paragraph overview explaining the topic's importance and relevance",
  "keyPoints": ["Key concept 1", "Key concept 2", "Key concept 3", "Key concept 4", "Key concept 5"],
  "practicalApplications": ["Real-world application 1", "Application 2", "Application 3"],
  "learningObjectives": ["What students will learn 1", "Objective 2", "Objective 3"],
  "careerRelevance": "How this topic relates to agricultural careers (2-3 sentences)",
  "difficulty": "Beginner/Intermediate/Advanced",
  "estimatedStudyTime": "Realistic time estimate (e.g., 2-4 weeks)",
  "relatedTopics": ["Related topic 1", "Related topic 2", "Related topic 3"]
}

Ensure JSON is valid and comprehensive.
''';

      final content = [Content.text(prompt)];
      final response = await _model.generateContent(content);
      final text = response.text ?? '';

      String jsonString = text.trim();
      if (jsonString.startsWith('```json')) {
        jsonString = jsonString.substring(7);
      } else if (jsonString.startsWith('```')) {
        jsonString = jsonString.substring(3);
      }
      if (jsonString.endsWith('```')) {
        jsonString = jsonString.substring(0, jsonString.length - 3);
      }
      jsonString = jsonString.trim();

      final Map<String, dynamic> jsonMap = json.decode(jsonString);
      return TopicOverview.fromJson(jsonMap);
    } catch (e) {
      _logger.e('Error generating topic overview: $e');
      return null;
    }
  }
}

/// YouTube video result from API
class YouTubeVideoResult {
  final String videoId;
  final String title;
  final String channelTitle;
  final String thumbnailUrl;
  final String description;
  final String duration;
  final int viewCount;
  final String publishedAt;

  YouTubeVideoResult({
    required this.videoId,
    required this.title,
    required this.channelTitle,
    required this.thumbnailUrl,
    required this.description,
    required this.duration,
    required this.viewCount,
    required this.publishedAt,
  });

  String get youtubeUrl => 'https://www.youtube.com/watch?v=$videoId';
}

/// AI-generated video recommendation
class AIVideoRecommendation {
  final String title;
  final String channel;
  final String searchQuery;
  final String description;
  final String level;
  final String estimatedDuration;
  final List<String> keyPoints;
  final List<String> topics;
  final String whyWatch;

  AIVideoRecommendation({
    required this.title,
    required this.channel,
    required this.searchQuery,
    required this.description,
    required this.level,
    required this.estimatedDuration,
    required this.keyPoints,
    required this.topics,
    required this.whyWatch,
  });

  factory AIVideoRecommendation.fromJson(Map<String, dynamic> json) {
    return AIVideoRecommendation(
      title: json['title'] as String? ?? '',
      channel: json['channel'] as String? ?? '',
      searchQuery: json['searchQuery'] as String? ?? '',
      description: json['description'] as String? ?? '',
      level: json['level'] as String? ?? 'Intermediate',
      estimatedDuration: json['estimatedDuration'] as String? ?? '15 min',
      keyPoints:
          (json['keyPoints'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          [],
      topics:
          (json['topics'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          [],
      whyWatch: json['whyWatch'] as String? ?? '',
    );
  }
}

/// Topic overview generated by AI
class TopicOverview {
  final String title;
  final String overview;
  final List<String> keyPoints;
  final List<String> practicalApplications;
  final List<String> learningObjectives;
  final String careerRelevance;
  final String difficulty;
  final String estimatedStudyTime;
  final List<String> relatedTopics;

  TopicOverview({
    required this.title,
    required this.overview,
    required this.keyPoints,
    required this.practicalApplications,
    required this.learningObjectives,
    required this.careerRelevance,
    required this.difficulty,
    required this.estimatedStudyTime,
    required this.relatedTopics,
  });

  factory TopicOverview.fromJson(Map<String, dynamic> json) {
    return TopicOverview(
      title: json['title'] as String? ?? '',
      overview: json['overview'] as String? ?? '',
      keyPoints:
          (json['keyPoints'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          [],
      practicalApplications:
          (json['practicalApplications'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          [],
      learningObjectives:
          (json['learningObjectives'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          [],
      careerRelevance: json['careerRelevance'] as String? ?? '',
      difficulty: json['difficulty'] as String? ?? 'Intermediate',
      estimatedStudyTime: json['estimatedStudyTime'] as String? ?? '2-4 weeks',
      relatedTopics:
          (json['relatedTopics'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          [],
    );
  }
}
