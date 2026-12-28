import 'dart:convert';
import 'package:http/http.dart' as http;
import '/services/config.dart';

/// YouTube Data API Service
/// Fetches real YouTube videos related to gardening guides
class YouTubeService {
  // You need to add this to your config file
  static String get apiKey => AppConfig.youtubeApiKey;
  static const String baseUrl = 'https://www.googleapis.com/youtube/v3';

  /// Search for videos related to a gardening topic
  static Future<List<Map<String, dynamic>>> searchVideos({
    required String query,
    int maxResults = 5,
  }) async {
    try {
      final searchQuery = Uri.encodeComponent('$query gardening tutorial');
      final url =
          '$baseUrl/search?part=snippet&type=video&q=$searchQuery&maxResults=$maxResults&key=$apiKey&relevanceLanguage=en&videoDefinition=high';

      final response = await http.get(Uri.parse(url));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final items = data['items'] as List? ?? [];

        final videos = <Map<String, dynamic>>[];
        for (final item in items) {
          final snippet = item['snippet'] as Map<String, dynamic>;
          final videoId = item['id']['videoId'] as String;

          // Get video details (duration, view count)
          final details = await getVideoDetails(videoId);

          videos.add({
            'id': videoId,
            'title': snippet['title'] ?? '',
            'description': snippet['description'] ?? '',
            'thumbnail':
                snippet['thumbnails']?['high']?['url'] ??
                snippet['thumbnails']?['medium']?['url'] ??
                '',
            'channelTitle': snippet['channelTitle'] ?? '',
            'publishedAt': snippet['publishedAt'] ?? '',
            'url': 'https://www.youtube.com/watch?v=$videoId',
            'duration': details['duration'] ?? 'N/A',
            'viewCount': details['viewCount'] ?? '0',
            'likeCount': details['likeCount'] ?? '0',
          });
        }

        return videos;
      } else if (response.statusCode == 403) {
        throw Exception('YouTube API quota exceeded or invalid API key');
      } else {
        throw Exception('Failed to fetch videos: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('Error searching videos: $e');
    }
  }

  /// Get detailed video information
  static Future<Map<String, dynamic>> getVideoDetails(String videoId) async {
    try {
      final url =
          '$baseUrl/videos?part=contentDetails,statistics&id=$videoId&key=$apiKey';

      final response = await http.get(Uri.parse(url));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final items = data['items'] as List? ?? [];

        if (items.isEmpty) return {};

        final item = items[0];
        final contentDetails = item['contentDetails'] as Map<String, dynamic>;
        final statistics = item['statistics'] as Map<String, dynamic>;

        return {
          'duration': _formatDuration(contentDetails['duration'] as String),
          'viewCount': _formatNumber(statistics['viewCount'] as String),
          'likeCount': _formatNumber(statistics['likeCount'] as String? ?? '0'),
        };
      }

      return {};
    } catch (e) {
      return {};
    }
  }

  /// Format ISO 8601 duration (PT15M30S) to readable format (15:30)
  static String _formatDuration(String isoDuration) {
    final regex = RegExp(r'PT(?:(\d+)H)?(?:(\d+)M)?(?:(\d+)S)?');
    final match = regex.firstMatch(isoDuration);

    if (match == null) return 'N/A';

    final hours = int.tryParse(match.group(1) ?? '0') ?? 0;
    final minutes = int.tryParse(match.group(2) ?? '0') ?? 0;
    final seconds = int.tryParse(match.group(3) ?? '0') ?? 0;

    if (hours > 0) {
      return '$hours:${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
    } else {
      return '$minutes:${seconds.toString().padLeft(2, '0')}';
    }
  }

  /// Format large numbers (1234567 -> 1.2M)
  static String _formatNumber(String numberStr) {
    final number = int.tryParse(numberStr) ?? 0;

    if (number >= 1000000) {
      return '${(number / 1000000).toStringAsFixed(1)}M';
    } else if (number >= 1000) {
      return '${(number / 1000).toStringAsFixed(1)}K';
    }

    return number.toString();
  }

  /// Get curated video playlists for common gardening topics
  static List<String> getPopularSearchTerms() {
    return [
      'tomato planting',
      'composting at home',
      'organic pest control',
      'starting seeds indoors',
      'garden bed preparation',
      'harvesting vegetables',
      'companion planting',
      'vertical gardening',
      'container gardening',
      'pruning techniques',
    ];
  }
}
