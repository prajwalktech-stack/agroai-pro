import 'dart:developer' as developer;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_generative_ai/google_generative_ai.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import '../../../../../config/api_keys.dart';
import '../../../../../services/config.dart';

/// Knowledge Hub Service
/// Manages educational resources, articles, videos, and pest database
class KnowledgeHubService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  late final GenerativeModel _geminiModel;
  String _userLanguage = 'en';
  String _userLanguageName = 'English';
  bool _languageLoaded = false;

  static String get _apiKey {
    return ApiKeys.gemini;
  }

  static String get _youtubeApiKey {
    return AppConfig.youtubeApiKey;
  }

  String? get _userId => _auth.currentUser?.uid;

  KnowledgeHubService() {
    _initializeGemini();
  }

  void _initializeGemini() {
    try {
      const modelPriority = [
        'gemini-3-pro-preview', // NEW: Gemini 3 (Nov 18, 2025)
        'gemini-3-flash-preview', // NEW: Gemini 3 Flash
        'gemini-2.0-flash-exp',
        'gemini-1.5-pro',
        'gemini-1.5-flash',
        'gemini-pro',
      ];

      for (final modelName in modelPriority) {
        try {
          _geminiModel = GenerativeModel(model: modelName, apiKey: _apiKey);
          developer.log('Knowledge Hub Gemini initialized: $modelName');
          return;
        } catch (e) {
          continue;
        }
      }
    } catch (e) {
      developer.log('Error initializing Gemini: $e');
      _geminiModel = GenerativeModel(model: 'gemini-pro', apiKey: _apiKey);
    }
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
    return '\n\nIMPORTANT: Respond in $_userLanguageName language only. Provide all content, descriptions, and recommendations in $_userLanguageName. Keep JSON keys in English.\n';
  }

  /// Stream real-time knowledge hub data
  Stream<Map<String, dynamic>> getKnowledgeStream({String category = 'All'}) {
    return Stream.periodic(const Duration(seconds: 4), (_) async {
      return await fetchKnowledgeData(category: category);
    }).asyncMap((event) => event);
  }

  /// Fetch comprehensive knowledge hub data
  Future<Map<String, dynamic>> fetchKnowledgeData({
    String category = 'All',
  }) async {
    try {
      final results = await Future.wait([
        _fetchFeaturedResources(),
        _fetchKnowledgeTopics(category),
        _fetchRecentlyAdded(),
        _fetchUserProgress(),
      ]);

      return {
        'featured_resources': results[0],
        'knowledge_topics': results[1],
        'recently_added': results[2],
        'user_progress': results[3],
        'last_updated': DateTime.now().toIso8601String(),
      };
    } catch (e) {
      developer.log('Error fetching knowledge data: $e');
      return _getDefaultKnowledgeData();
    }
  }

  /// Fetch featured resources (videos and pest database stats)
  Future<Map<String, dynamic>> _fetchFeaturedResources() async {
    try {
      // Get actual counts by querying stored metadata
      final videoCount = await _getCollectionCount('knowledge_videos');
      final pestCount = await _getCollectionCount('pests_database');

      return {
        'video_library': {
          'count': videoCount,
          'description': '$videoCount+ agricultural lectures & tutorials',
          'available': videoCount > 0,
        },
        'pest_database': {
          'count': pestCount,
          'description': '$pestCount+ pests with symptoms & treatments',
          'available': pestCount > 0,
        },
      };
    } catch (e) {
      developer.log('Error fetching featured resources: $e');
      return {
        'video_library': {
          'count': 0,
          'description': 'Video lectures coming soon',
          'available': false,
        },
        'pest_database': {
          'count': 0,
          'description': 'Pest database coming soon',
          'available': false,
        },
      };
    }
  }

  /// Get collection document count
  Future<int> _getCollectionCount(String collectionName) async {
    try {
      // Check if metadata document exists
      final metaDoc = await _firestore
          .collection('metadata')
          .doc(collectionName)
          .get();

      if (metaDoc.exists) {
        return metaDoc.data()?['count'] ?? 0;
      }

      // Fallback: count documents (expensive, use sparingly)
      final snapshot = await _firestore.collection(collectionName).get();
      final count = snapshot.docs.length;

      // Store count for future queries
      await _firestore.collection('metadata').doc(collectionName).set({
        'count': count,
        'last_updated': Timestamp.now(),
      });

      return count;
    } catch (e) {
      developer.log('Error getting collection count: $e');
      return 0;
    }
  }

  /// Fetch knowledge topics with category filter
  Future<List<Map<String, dynamic>>> _fetchKnowledgeTopics(
    String category,
  ) async {
    try {
      Query query = _firestore.collection('knowledge_topics');

      if (category != 'All') {
        query = query.where('category', isEqualTo: category);
      }

      final snapshot = await query.limit(20).get();

      if (snapshot.docs.isEmpty) {
        return _getDefaultTopics();
      }

      return snapshot.docs.map((doc) {
        final data = doc.data() as Map<String, dynamic>;
        return {
          'id': doc.id,
          'title': data['title'] ?? 'Unknown Topic',
          'category': data['category'] ?? 'General',
          'icon': data['icon'] ?? 'agriculture',
          'color': data['color'] ?? 'green',
          'count': data['article_count'] ?? 0,
          'count_label': data['count_label'] ?? 'Articles',
        };
      }).toList();
    } catch (e) {
      developer.log('Error fetching knowledge topics: $e');
      return _getDefaultTopics();
    }
  }

  /// Fetch recently added content
  Future<List<Map<String, dynamic>>> _fetchRecentlyAdded() async {
    try {
      final snapshot = await _firestore
          .collection('knowledge_articles')
          .orderBy('created_at', descending: true)
          .limit(5)
          .get();

      if (snapshot.docs.isEmpty) {
        return _getDefaultRecentItems();
      }

      return snapshot.docs.map((doc) {
        final data = doc.data();
        final createdAt = (data['created_at'] as Timestamp?)?.toDate();

        return {
          'id': doc.id,
          'title': data['title'] ?? 'Untitled',
          'type': data['type'] ?? 'Article',
          'duration': data['duration'] ?? '10 min read',
          'icon': _getIconForType(data['type'] ?? 'Article'),
          'color': _getColorForType(data['type'] ?? 'Article'),
          'timestamp': createdAt ?? DateTime.now(),
          'time_ago': _formatTimeAgo(createdAt ?? DateTime.now()),
        };
      }).toList();
    } catch (e) {
      developer.log('Error fetching recently added: $e');
      return _getDefaultRecentItems();
    }
  }

  /// Fetch user progress and bookmarks
  Future<Map<String, dynamic>> _fetchUserProgress() async {
    if (_userId == null) {
      return {
        'articles_read': 0,
        'videos_watched': 0,
        'bookmarks': 0,
        'total_time': 0,
      };
    }

    try {
      final progressDoc = await _firestore
          .collection('students')
          .doc(_userId)
          .collection('knowledge_progress')
          .doc('stats')
          .get();

      if (progressDoc.exists) {
        final data = progressDoc.data()!;
        return {
          'articles_read': data['articles_read'] ?? 0,
          'videos_watched': data['videos_watched'] ?? 0,
          'bookmarks': data['bookmarks'] ?? 0,
          'total_time': data['total_time'] ?? 0,
        };
      }

      return {
        'articles_read': 0,
        'videos_watched': 0,
        'bookmarks': 0,
        'total_time': 0,
      };
    } catch (e) {
      developer.log('Error fetching user progress: $e');
      return {
        'articles_read': 0,
        'videos_watched': 0,
        'bookmarks': 0,
        'total_time': 0,
      };
    }
  }

  /// Search YouTube videos for agricultural content
  Future<List<Map<String, dynamic>>> searchVideos({
    required String query,
    int maxResults = 10,
  }) async {
    if (_youtubeApiKey.isEmpty) {
      developer.log('YouTube API key not found');
      return [];
    }

    try {
      final url = Uri.parse(
        'https://www.googleapis.com/youtube/v3/search?'
        'part=snippet&q=$query agriculture&type=video&maxResults=$maxResults'
        '&key=$_youtubeApiKey&videoCategoryId=27', // Education
      );

      final response = await http.get(url);

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final items = data['items'] as List;

        return items.map((item) {
          final videoId = item['id']['videoId'];
          final snippet = item['snippet'];

          return {
            'video_id': videoId,
            'title': snippet['title'],
            'description': snippet['description'],
            'thumbnail': snippet['thumbnails']['high']['url'],
            'channel_title': snippet['channelTitle'],
            'published_at': snippet['publishedAt'],
          };
        }).toList();
      }

      return [];
    } catch (e) {
      developer.log('Error searching videos: $e');
      return [];
    }
  }

  /// Search articles by query and category
  Future<List<Map<String, dynamic>>> searchArticles({
    required String query,
    String? category,
  }) async {
    try {
      Query articlesQuery = _firestore.collection('knowledge_articles');

      if (category != null && category != 'All') {
        articlesQuery = articlesQuery.where('category', isEqualTo: category);
      }

      final snapshot = await articlesQuery.limit(20).get();

      // Filter by query (simple text matching - can be enhanced with Algolia)
      final results = snapshot.docs
          .where((doc) {
            final data = doc.data() as Map<String, dynamic>;
            final title = (data['title'] ?? '').toString().toLowerCase();
            final description = (data['description'] ?? '')
                .toString()
                .toLowerCase();
            final searchQuery = query.toLowerCase();

            return title.contains(searchQuery) ||
                description.contains(searchQuery);
          })
          .map((doc) {
            final data = doc.data() as Map<String, dynamic>;
            return {
              'id': doc.id,
              'title': data['title'] ?? 'Untitled',
              'description': data['description'] ?? '',
              'category': data['category'] ?? 'General',
              'reading_time': data['reading_time'] ?? '5 min read',
              'author': data['author'] ?? 'AgroAI Team',
              'created_at': data['created_at'],
            };
          })
          .toList();

      return results;
    } catch (e) {
      developer.log('Error searching articles: $e');
      return [];
    }
  }

  /// Generate AI-powered content recommendations
  Future<List<String>> generateRecommendations() async {
    try {
      await _loadUserLanguage();
      final languageInstruction = _getLanguageInstruction();
      final userProgress = await _fetchUserProgress();

      final prompt =
          '''
Based on a student's learning progress in agriculture:$languageInstruction
- Articles Read: ${userProgress['articles_read']}
- Videos Watched: ${userProgress['videos_watched']}

Suggest 3 specific agricultural topics they should learn next. Each suggestion should be ONE short phrase (3-5 words).

Format as a simple list, one per line.
''';

      final response = await _geminiModel.generateContent([
        Content.text(prompt),
      ]);
      final text = response.text?.trim() ?? '';

      final suggestions = text
          .split('\n')
          .where((line) => line.trim().isNotEmpty)
          .take(3)
          .toList();

      return suggestions.isNotEmpty
          ? suggestions
          : [
              'Crop Disease Management',
              'Sustainable Farming Practices',
              'Soil Health Improvement',
            ];
    } catch (e) {
      developer.log('Error generating recommendations: $e');
      return [
        'Crop Disease Management',
        'Sustainable Farming Practices',
        'Soil Health Improvement',
      ];
    }
  }

  /// Track article reading
  Future<void> trackArticleRead(String articleId) async {
    if (_userId == null) return;

    try {
      final progressRef = _firestore
          .collection('students')
          .doc(_userId)
          .collection('knowledge_progress')
          .doc('stats');

      await _firestore.runTransaction((transaction) async {
        final snapshot = await transaction.get(progressRef);

        if (snapshot.exists) {
          transaction.update(progressRef, {
            'articles_read': FieldValue.increment(1),
            'last_activity': Timestamp.now(),
          });
        } else {
          transaction.set(progressRef, {
            'articles_read': 1,
            'videos_watched': 0,
            'bookmarks': 0,
            'total_time': 0,
            'last_activity': Timestamp.now(),
          });
        }
      });

      developer.log('Article read tracked: $articleId');
    } catch (e) {
      developer.log('Error tracking article read: $e');
    }
  }

  /// Track video watching
  Future<void> trackVideoWatch(String videoId) async {
    if (_userId == null) return;

    try {
      final progressRef = _firestore
          .collection('students')
          .doc(_userId)
          .collection('knowledge_progress')
          .doc('stats');

      await _firestore.runTransaction((transaction) async {
        final snapshot = await transaction.get(progressRef);

        if (snapshot.exists) {
          transaction.update(progressRef, {
            'videos_watched': FieldValue.increment(1),
            'last_activity': Timestamp.now(),
          });
        } else {
          transaction.set(progressRef, {
            'articles_read': 0,
            'videos_watched': 1,
            'bookmarks': 0,
            'total_time': 0,
            'last_activity': Timestamp.now(),
          });
        }
      });

      developer.log('Video watch tracked: $videoId');
    } catch (e) {
      developer.log('Error tracking video watch: $e');
    }
  }

  /// Helper: Get icon name for content type
  String _getIconForType(String type) {
    switch (type.toLowerCase()) {
      case 'video':
        return 'play_circle_filled';
      case 'article':
        return 'article';
      case 'course':
        return 'school';
      default:
        return 'article';
    }
  }

  /// Helper: Get color for content type
  String _getColorForType(String type) {
    switch (type.toLowerCase()) {
      case 'video':
        return 'red';
      case 'article':
        return 'blue';
      case 'course':
        return 'purple';
      default:
        return 'grey';
    }
  }

  /// Helper: Format time ago
  String _formatTimeAgo(DateTime dateTime) {
    final now = DateTime.now();
    final difference = now.difference(dateTime);

    if (difference.inDays > 7) {
      final weeks = (difference.inDays / 7).floor();
      return '$weeks week${weeks > 1 ? 's' : ''} ago';
    } else if (difference.inDays > 0) {
      return '${difference.inDays} day${difference.inDays > 1 ? 's' : ''} ago';
    } else if (difference.inHours > 0) {
      return '${difference.inHours} hour${difference.inHours > 1 ? 's' : ''} ago';
    } else {
      return 'Just now';
    }
  }

  /// Default topics if Firebase is empty
  List<Map<String, dynamic>> _getDefaultTopics() {
    return [
      {
        'id': '1',
        'title': 'Crop Science\nGuides',
        'category': 'Crop Science',
        'icon': 'agriculture',
        'color': 'green',
        'count': 45,
        'count_label': 'Topics',
      },
      {
        'id': '2',
        'title': 'Soil Health\n& Fertility',
        'category': 'Soil Health',
        'icon': 'landscape',
        'color': 'brown',
        'count': 32,
        'count_label': 'Articles',
      },
      {
        'id': '3',
        'title': 'Plant Breeding\nBasics',
        'category': 'Crop Science',
        'icon': 'yard',
        'color': 'teal',
        'count': 28,
        'count_label': 'Lessons',
      },
      {
        'id': '4',
        'title': 'Agricultural\nEconomics',
        'category': 'Study Materials',
        'icon': 'attach_money',
        'color': 'orange',
        'count': 20,
        'count_label': 'Topics',
      },
      {
        'id': '5',
        'title': 'Sustainable\nAgriculture',
        'category': 'Study Materials',
        'icon': 'eco',
        'color': 'lightGreen',
        'count': 35,
        'count_label': 'Guides',
      },
      {
        'id': '6',
        'title': 'Irrigation\nMethods',
        'category': 'Crop Science',
        'icon': 'water_drop',
        'color': 'blue',
        'count': 18,
        'count_label': 'Videos',
      },
    ];
  }

  /// Default recent items
  List<Map<String, dynamic>> _getDefaultRecentItems() {
    final now = DateTime.now();
    return [
      {
        'id': '1',
        'title': 'Modern Farming Techniques',
        'type': 'Video',
        'duration': '45 min',
        'icon': 'play_circle_filled',
        'color': 'red',
        'timestamp': now.subtract(const Duration(days: 2)),
        'time_ago': '2 days ago',
      },
      {
        'id': '2',
        'title': 'IPM Strategies for Cotton',
        'type': 'Article',
        'duration': '12 min read',
        'icon': 'article',
        'color': 'blue',
        'timestamp': now.subtract(const Duration(days: 4)),
        'time_ago': '4 days ago',
      },
      {
        'id': '3',
        'title': 'Climate-Smart Agriculture',
        'type': 'Course',
        'duration': '8 modules',
        'icon': 'school',
        'color': 'purple',
        'timestamp': now.subtract(const Duration(days: 7)),
        'time_ago': '1 week ago',
      },
    ];
  }

  /// Default knowledge data
  Map<String, dynamic> _getDefaultKnowledgeData() {
    return {
      'featured_resources': {
        'video_library': {
          'count': 250,
          'description': '250+ agricultural lectures & tutorials',
          'available': true,
        },
        'pest_database': {
          'count': 500,
          'description': '500+ pests with symptoms & treatments',
          'available': true,
        },
      },
      'knowledge_topics': _getDefaultTopics(),
      'recently_added': _getDefaultRecentItems(),
      'user_progress': {
        'articles_read': 0,
        'videos_watched': 0,
        'bookmarks': 0,
        'total_time': 0,
      },
      'last_updated': DateTime.now().toIso8601String(),
    };
  }

  /// Generate articles for specific category using Gemini AI
  Future<List<Map<String, dynamic>>> generateArticlesForCategory(
    String category,
  ) async {
    try {
      await _loadUserLanguage();
      final languageInstruction = _getLanguageInstruction();
      final categoryFilter = category == 'All'
          ? 'agricultural topics'
          : category;

      final prompt =
          '''Generate 6 educational article titles for $categoryFilter suitable for agriculture students.$languageInstruction

For each article provide:
1. Title (short, engaging, 4-6 words)
2. Brief description (one sentence)
3. Reading time estimate
4. Key topics covered (3-4 topics)

Format each article as JSON:
{
  "title": "Article Title",
  "description": "Brief description",
  "reading_time": "8 min read",
  "topics": ["topic1", "topic2", "topic3"],
  "category": "$categoryFilter"
}

Return as a JSON array. Only JSON, no other text.''';

      final response = await _geminiModel.generateContent([
        Content.text(prompt),
      ]);

      final text = response.text?.trim() ?? '';

      // Clean and parse JSON
      final jsonText = text
          .replaceAll('```json', '')
          .replaceAll('```', '')
          .trim();
      final List<dynamic> articlesJson = json.decode(jsonText);

      final articles = articlesJson.asMap().entries.map((entry) {
        final index = entry.key;
        final data = entry.value as Map<String, dynamic>;

        return {
          'id': 'article_$index',
          'title': data['title'] ?? 'Untitled Article',
          'description': data['description'] ?? '',
          'reading_time': data['reading_time'] ?? '5 min read',
          'topics': data['topics'] ?? [],
          'category': data['category'] ?? category,
          'color': _getCategoryColor(category),
          'icon': 'article',
        };
      }).toList();

      developer.log('Generated ${articles.length} articles for $category');
      return articles;
    } catch (e) {
      developer.log('Error generating articles: $e');
      return _getDefaultArticles(category);
    }
  }

  /// Generate video recommendations using Gemini AI
  Future<List<Map<String, dynamic>>> generateVideoRecommendations() async {
    try {
      await _loadUserLanguage();
      final languageInstruction = _getLanguageInstruction();
      final prompt =
          '''Suggest 6 educational YouTube video topics for agriculture students covering:$languageInstruction
- Crop science and management
- Sustainable farming
- Soil health
- Plant diseases
- Modern farming techniques
- Agricultural technology

For each video provide:
1. Video title (engaging, 6-8 words)
2. Brief description
3. Estimated duration
4. Target audience level

Format as JSON:
{
  "title": "Video Title",
  "description": "Brief description",
  "duration": "15 min",
  "level": "Beginner/Intermediate/Advanced"
}

Return as JSON array. Only JSON, no other text.''';

      final response = await _geminiModel.generateContent([
        Content.text(prompt),
      ]);

      final text = response.text?.trim() ?? '';

      final jsonText = text
          .replaceAll('```json', '')
          .replaceAll('```', '')
          .trim();
      final List<dynamic> videosJson = json.decode(jsonText);

      final videos = videosJson.asMap().entries.map((entry) {
        final index = entry.key;
        final data = entry.value as Map<String, dynamic>;

        return {
          'id': 'video_$index',
          'title': data['title'] ?? 'Untitled Video',
          'description': data['description'] ?? '',
          'duration': data['duration'] ?? '10 min',
          'level': data['level'] ?? 'Beginner',
          'thumbnail':
              'https://img.youtube.com/vi/dQw4w9WgXcQ/maxresdefault.jpg',
        };
      }).toList();

      developer.log('Generated ${videos.length} video recommendations');
      return videos;
    } catch (e) {
      developer.log('Error generating videos: $e');
      return _getDefaultVideos();
    }
  }

  /// Get default articles if AI generation fails
  List<Map<String, dynamic>> _getDefaultArticles(String category) {
    return [
      {
        'id': '1',
        'title': 'Modern Crop Rotation',
        'description': 'Learn effective crop rotation strategies',
        'reading_time': '8 min read',
        'topics': ['Rotation', 'Soil Health', 'Yield'],
        'category': category,
        'color': 'green',
      },
      {
        'id': '2',
        'title': 'Integrated Pest Management',
        'description': 'Sustainable pest control methods',
        'reading_time': '10 min read',
        'topics': ['IPM', 'Organic', 'Sustainability'],
        'category': category,
        'color': 'orange',
      },
    ];
  }

  /// Get default videos if generation fails
  List<Map<String, dynamic>> _getDefaultVideos() {
    return [
      {
        'id': '1',
        'title': 'Introduction to Sustainable Farming',
        'description': 'Learn the basics of sustainable agriculture',
        'duration': '15 min',
        'level': 'Beginner',
      },
    ];
  }

  /// Get color for category
  String _getCategoryColor(String category) {
    switch (category.toLowerCase()) {
      case 'crop science':
        return 'green';
      case 'soil health':
        return 'brown';
      case 'pest & disease':
        return 'red';
      case 'video lectures':
        return 'purple';
      case 'study materials':
        return 'blue';
      default:
        return 'teal';
    }
  }
}
