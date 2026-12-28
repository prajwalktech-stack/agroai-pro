import 'dart:convert';
import 'package:http/http.dart' as http;
import 'config.dart';
import 'cost/cost_controls.dart';
import 'cost/persistent_cache.dart';
import 'cost/usage_limiter.dart';

/// Model class for video information
class VideoInfo {
  final String id;
  final String title;
  final String thumbnailUrl;
  final String channelTitle;
  final String duration;
  final String category;
  final int viewCount;
  final int likeCount;

  VideoInfo({
    required this.id,
    required this.title,
    required this.thumbnailUrl,
    required this.channelTitle,
    this.duration = '',
    this.category = 'General',
    this.viewCount = 0,
    this.likeCount = 0,
  });

  factory VideoInfo.fromJson(Map<String, dynamic> json) {
    return VideoInfo(
      id: json['id'] ?? '',
      title: json['title'] ?? 'No Title',
      thumbnailUrl: json['thumbnailUrl'] ?? '',
      channelTitle: json['channelTitle'] ?? 'Unknown Channel',
      duration: json['duration'] ?? '',
      category: json['category'] ?? 'General',
      viewCount: json['viewCount'] ?? 0,
      likeCount: json['likeCount'] ?? 0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'thumbnailUrl': thumbnailUrl,
      'channelTitle': channelTitle,
      'duration': duration,
      'category': category,
      'viewCount': viewCount,
      'likeCount': likeCount,
    };
  }
}

/// YouTube Data API v3 Service
/// Provides methods to search for videos and get video details
class YouTubeService {
  // YouTube Data API v3 key from centralized config
  // Set via --dart-define=YOUTUBE_API_KEY=your_key
  static String get _apiKey => AppConfig.youtubeApiKey;

  static const String _baseUrl = 'https://www.googleapis.com/youtube/v3';

  /// Search for educational agricultural videos (for students)
  ///
  /// [query] - Search query (educational keywords)
  /// [languageCode] - Language code (en, hi, te, ta, kn)
  /// [maxResults] - Maximum number of results (default: 20)
  /// [pageToken] - Token for pagination
  /// [order] - Order of results: relevance, date, viewCount, rating
  Future<Map<String, dynamic>> searchEducationalVideos({
    required String query,
    String languageCode = 'en',
    int maxResults = 20,
    String? pageToken,
    String order = 'relevance',
  }) async {
    try {
      final cacheKey =
          'edu:$query:$languageCode:$maxResults:${pageToken ?? ''}:$order';
      final persisted = await PersistentCache.get('youtube', cacheKey);
      if (persisted != null) {
        return json.decode(persisted) as Map<String, dynamic>;
      }

      final allowed = await UsageLimiter.canUse(
        'youtube',
        CostControls.dailyYouTubeRequests,
      );
      if (!allowed) {
        return {
          'success': false,
          'error': 'Daily YouTube quota reached. Try again tomorrow.',
          'videos': <Map<String, dynamic>>[],
        };
      }

      // Build educational query with student-friendly keywords
      final educationalQuery = _buildEducationalQuery(query, languageCode);

      final params = {
        'part': 'snippet',
        'q': educationalQuery,
        'type': 'video',
        'maxResults': maxResults.toString(),
        'order': order,
        'relevanceLanguage': languageCode,
        'safeSearch': 'strict',
        'videoDuration': 'any',
        'videoDefinition': 'any',
        'videoCategoryId': '27', // Education category
        'key': _apiKey,
        if (pageToken != null) 'pageToken': pageToken,
      };

      final uri = Uri.parse(
        '$_baseUrl/search',
      ).replace(queryParameters: params);
      final response = await http.get(uri);

      if (response.statusCode == 200) {
        final data = json.decode(response.body) as Map<String, dynamic>;
        final result = {
          'success': true,
          'videos': _parseSearchResults(data),
          'nextPageToken': data['nextPageToken'],
          'totalResults': data['pageInfo']?['totalResults'] ?? 0,
        };
        await UsageLimiter.increment('youtube');
        await PersistentCache.set(
          'youtube',
          cacheKey,
          json.encode(result),
          ttl: Duration(minutes: CostControls.youtubeCacheMinutes),
        );
        return result;
      } else {
        return {
          'success': false,
          'error': 'Failed to load videos: ${response.statusCode}',
          'videos': <Map<String, dynamic>>[],
        };
      }
    } catch (e) {
      return {
        'success': false,
        'error': 'Error: $e',
        'videos': <Map<String, dynamic>>[],
      };
    }
  }

  /// Search for agricultural/farming videos
  ///
  /// [query] - Search query (will be combined with farming keywords)
  /// [languageCode] - Language code (en, hi, te, ta, kn)
  /// [maxResults] - Maximum number of results (default: 20)
  /// [pageToken] - Token for pagination
  /// [order] - Order of results: relevance, date, viewCount, rating
  Future<Map<String, dynamic>> searchVideos({
    required String query,
    String languageCode = 'en',
    int maxResults = 20,
    String? pageToken,
    String order = 'relevance',
  }) async {
    try {
      final cacheKey =
          'farm:$query:$languageCode:$maxResults:${pageToken ?? ''}:$order';
      final persisted = await PersistentCache.get('youtube', cacheKey);
      if (persisted != null) {
        return json.decode(persisted) as Map<String, dynamic>;
      }

      final allowed = await UsageLimiter.canUse(
        'youtube',
        CostControls.dailyYouTubeRequests,
      );
      if (!allowed) {
        return {
          'success': false,
          'error': 'Daily YouTube quota reached. Try again tomorrow.',
          'videos': <Map<String, dynamic>>[],
        };
      }

      // Combine user query with farming-related keywords
      final farmingQuery = _buildFarmingQuery(query, languageCode);

      final params = {
        'part': 'snippet',
        'q': farmingQuery,
        'type': 'video',
        'maxResults': maxResults.toString(),
        'order': order,
        'relevanceLanguage': languageCode,
        'safeSearch': 'strict',
        'videoDuration': 'any',
        'key': _apiKey,
        if (pageToken != null) 'pageToken': pageToken,
      };

      final uri = Uri.parse(
        '$_baseUrl/search',
      ).replace(queryParameters: params);
      final response = await http.get(uri);

      if (response.statusCode == 200) {
        final data = json.decode(response.body) as Map<String, dynamic>;
        final result = {
          'success': true,
          'videos': _parseSearchResults(data),
          'nextPageToken': data['nextPageToken'],
          'totalResults': data['pageInfo']?['totalResults'] ?? 0,
        };
        await UsageLimiter.increment('youtube');
        await PersistentCache.set(
          'youtube',
          cacheKey,
          json.encode(result),
          ttl: Duration(minutes: CostControls.youtubeCacheMinutes),
        );
        return result;
      } else {
        return {
          'success': false,
          'error': 'Failed to load videos: ${response.statusCode}',
          'videos': <Map<String, dynamic>>[],
        };
      }
    } catch (e) {
      return {
        'success': false,
        'error': 'Error: $e',
        'videos': <Map<String, dynamic>>[],
      };
    }
  }

  /// Get video details by video IDs
  Future<List<VideoInfo>> getVideoDetails(List<String> videoIds) async {
    try {
      if (videoIds.isEmpty) return [];

      final cacheKey = videoIds.join(',');
      final persisted = await PersistentCache.get('youtube_details', cacheKey);
      if (persisted != null) {
        final list = (json.decode(persisted) as List)
            .cast<Map<String, dynamic>>()
            .map(VideoInfo.fromJson)
            .toList();
        return list;
      }

      final params = {
        'part': 'snippet,contentDetails,statistics',
        'id': videoIds.join(','),
        'key': _apiKey,
      };

      final uri = Uri.parse(
        '$_baseUrl/videos',
      ).replace(queryParameters: params);
      final response = await http.get(uri);

      if (response.statusCode == 200) {
        final data = json.decode(response.body) as Map<String, dynamic>;
        final parsed = _parseVideoDetails(data);
        await UsageLimiter.increment('youtube');
        await PersistentCache.set(
          'youtube_details',
          cacheKey,
          json.encode(parsed.map((e) => e.toJson()).toList()),
          ttl: Duration(minutes: CostControls.youtubeCacheMinutes),
        );
        return parsed;
      }
      return [];
    } catch (e) {
      // Error getting video details
      return [];
    }
  }

  /// Build educational query for students
  String _buildEducationalQuery(String userQuery, String languageCode) {
    final keywords = _getEducationalKeywords(languageCode);

    if (userQuery.isEmpty) {
      return keywords.first;
    }

    // Combine user query with educational keywords
    return '$userQuery ${keywords.join(" OR ")}';
  }

  /// Build farming-related search query based on language
  String _buildFarmingQuery(String userQuery, String languageCode) {
    final keywords = _getFarmingKeywords(languageCode);

    if (userQuery.isEmpty) {
      return keywords.first;
    }

    // Combine user query with farming keywords
    return '$userQuery ${keywords.join(" OR ")}';
  }

  /// Get educational keywords for students
  List<String> _getEducationalKeywords(String languageCode) {
    switch (languageCode) {
      case 'hi':
        return [
          'कृषि शिक्षा',
          'कृषि पाठ्यक्रम',
          'कृषि प्रशिक्षण',
          'कृषि ट्यूटोरियल',
          'कृषि सीखें',
        ];
      case 'te':
        return [
          'వ్యవసాయ విద్య',
          'వ్యవసాయ శిక్షణ',
          'వ్యవసాయ కోర్సు',
          'వ్యవసాయ ట్యుటోరియల్',
        ];
      case 'ta':
        return [
          'விவசாய கல்வி',
          'விவசாய பயிற்சி',
          'விவசாய பாடநெறி',
          'விவசாய டுடோரியல்',
        ];
      case 'kn':
        return [
          'ಕೃಷಿ ಶಿಕ್ಷಣ',
          'ಕೃಷಿ ತರಬೇತಿ',
          'ಕೃಷಿ ಕೋರ್ಸ್',
          'ಕೃಷಿ ಟ್ಯುಟೋರಿಯಲ್',
        ];
      default:
        return [
          'agriculture education',
          'agriculture tutorial',
          'agriculture course',
          'agriculture learning',
          'agricultural science',
          'agronomy tutorial',
        ];
    }
  }

  /// Get farming keywords for different languages
  List<String> _getFarmingKeywords(String languageCode) {
    switch (languageCode) {
      case 'hi':
        return ['कृषि', 'खेती', 'किसान', 'फसल', 'व्यवसाय'];
      case 'te':
        return ['వ్యవసాయం', 'రైతు', 'పంట', 'వ్యవసాయ'];
      case 'ta':
        return ['விவசாயம்', 'விவசாயி', 'பயிர்', 'வேளாண்மை'];
      case 'kn':
        return ['ಕೃಷಿ', 'ರೈತ', 'ಬೆಳೆ', 'ವ್ಯವಸಾಯ'];
      default:
        return ['agriculture', 'farming', 'farmer', 'crop', 'agricultural'];
    }
  }

  /// Parse search results from YouTube API response
  List<VideoInfo> _parseSearchResults(Map<String, dynamic> data) {
    final items = data['items'] as List<dynamic>? ?? [];
    return items.map((item) {
      final snippet = item['snippet'] as Map<String, dynamic>? ?? {};
      final videoId = item['id']?['videoId'] as String? ?? '';

      return VideoInfo(
        id: videoId,
        title: snippet['title'] ?? 'Untitled',
        thumbnailUrl: snippet['thumbnails']?['medium']?['url'] ?? '',
        channelTitle: snippet['channelTitle'] ?? '',
        category: _detectCategory(snippet['title'] as String? ?? ''),
      );
    }).toList();
  }

  /// Parse video details from YouTube API response
  List<VideoInfo> _parseVideoDetails(Map<String, dynamic> data) {
    final items = data['items'] as List<dynamic>? ?? [];
    return items.map((item) {
      final snippet = item['snippet'] as Map<String, dynamic>? ?? {};
      final contentDetails =
          item['contentDetails'] as Map<String, dynamic>? ?? {};
      final statistics = item['statistics'] as Map<String, dynamic>? ?? {};

      return VideoInfo(
        id: item['id'] ?? '',
        title: snippet['title'] ?? 'Untitled',
        thumbnailUrl: snippet['thumbnails']?['medium']?['url'] ?? '',
        channelTitle: snippet['channelTitle'] ?? '',
        duration: _formatDuration(contentDetails['duration'] as String? ?? ''),
        viewCount:
            int.tryParse(statistics['viewCount']?.toString() ?? '0') ?? 0,
        likeCount:
            int.tryParse(statistics['likeCount']?.toString() ?? '0') ?? 0,
        category: _detectCategory(snippet['title'] as String? ?? ''),
      );
    }).toList();
  }

  /// Detect video category based on title
  String _detectCategory(String title) {
    final lowerTitle = title.toLowerCase();

    if (lowerTitle.contains('technique') ||
        lowerTitle.contains('method') ||
        lowerTitle.contains('तकनीक') ||
        lowerTitle.contains('పద్ధతి') ||
        lowerTitle.contains('நுட்பம்') ||
        lowerTitle.contains('ತಂತ್ರ')) {
      return 'Techniques';
    } else if (lowerTitle.contains('equipment') ||
        lowerTitle.contains('tractor') ||
        lowerTitle.contains('उपकरण') ||
        lowerTitle.contains('పరికరం') ||
        lowerTitle.contains('கருவி') ||
        lowerTitle.contains('ಉಪಕರಣ')) {
      return 'Equipment';
    } else if (lowerTitle.contains('pest') ||
        lowerTitle.contains('disease') ||
        lowerTitle.contains('कीट') ||
        lowerTitle.contains('చీడ') ||
        lowerTitle.contains('பூச்சி') ||
        lowerTitle.contains('ಕೀಟ')) {
      return 'Pest Control';
    } else if (lowerTitle.contains('organic') ||
        lowerTitle.contains('sustainable') ||
        lowerTitle.contains('जैविक') ||
        lowerTitle.contains('సేంద్రీయ') ||
        lowerTitle.contains('இயற்கை') ||
        lowerTitle.contains('ಸಾವಯವ')) {
      return 'Sustainability';
    } else if (lowerTitle.contains('irrigation') ||
        lowerTitle.contains('water') ||
        lowerTitle.contains('सिंचाई') ||
        lowerTitle.contains('నీటిపారుదల') ||
        lowerTitle.contains('நீர்ப்பாசனம்') ||
        lowerTitle.contains('ನೀರಾವರಿ')) {
      return 'Irrigation';
    }

    return 'General';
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

  /// Get popular agricultural videos by category
  Future<Map<String, dynamic>> getPopularVideos({
    required String languageCode,
    String category = 'agriculture',
    int maxResults = 10,
  }) async {
    final categoryQuery = _buildCategoryQuery(category, languageCode);
    return searchVideos(
      query: categoryQuery,
      languageCode: languageCode,
      maxResults: maxResults,
    );
  }

  /// Build category-specific query
  String _buildCategoryQuery(String category, String languageCode) {
    switch (category.toLowerCase()) {
      case 'techniques':
        return languageCode == 'hi'
            ? 'आधुनिक कृषि तकनीक'
            : languageCode == 'te'
            ? 'ఆధునిక వ్యవసాయ పద్ధతులు'
            : languageCode == 'ta'
            ? 'நவீன விவசாய நுட்பங்கள்'
            : languageCode == 'kn'
            ? 'ಆಧುನಿಕ ಕೃಷಿ ತಂತ್ರಗಳು'
            : 'modern farming techniques';
      case 'equipment':
        return languageCode == 'hi'
            ? 'कृषि उपकरण'
            : languageCode == 'te'
            ? 'వ్యవసాయ పరికరాలు'
            : languageCode == 'ta'
            ? 'விவசாய கருவிகள்'
            : languageCode == 'kn'
            ? 'ಕೃಷಿ ಉಪಕರಣಗಳು'
            : 'farm equipment';
      case 'pest control':
        return languageCode == 'hi'
            ? 'कीट नियंत्रण'
            : languageCode == 'te'
            ? 'చీడ నియంత్రణ'
            : languageCode == 'ta'
            ? 'பூச்சி கட்டுப்பாடு'
            : languageCode == 'kn'
            ? 'ಕೀಟ ನಿಯಂತ್ರಣ'
            : 'pest control farming';
      case 'sustainability':
        return languageCode == 'hi'
            ? 'जैविक खेती'
            : languageCode == 'te'
            ? 'సేంద్రీయ వ్యవసాయం'
            : languageCode == 'ta'
            ? 'இயற்கை விவசாயம்'
            : languageCode == 'kn'
            ? 'ಸಾವಯವ ಕೃಷಿ'
            : 'organic sustainable farming';
      default:
        return languageCode == 'hi'
            ? 'कृषि'
            : languageCode == 'te'
            ? 'వ్యవసాయం'
            : languageCode == 'ta'
            ? 'விவசாயம்'
            : languageCode == 'kn'
            ? 'ಕೃಷಿ'
            : 'agriculture farming';
    }
  }
}
