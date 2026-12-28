import 'dart:developer' as developer;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import '../../../../../services/config.dart';

/// Video Library Service
/// Manages educational videos with YouTube API integration and Firebase storage
class VideoLibraryService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  static String get _youtubeApiKey => AppConfig.youtubeApiKey;

  String? get _userId => _auth.currentUser?.uid;

  /// Search YouTube videos for agricultural education
  Future<List<Map<String, dynamic>>> searchYouTubeVideos({
    required String query,
    int maxResults = 20,
  }) async {
    if (_youtubeApiKey.isEmpty) {
      developer.log('YouTube API key not found');
      return _getFallbackVideos();
    }

    try {
      final url = Uri.parse(
        'https://www.googleapis.com/youtube/v3/search?'
        'part=snippet&q=$query&type=video&maxResults=$maxResults'
        '&key=$_youtubeApiKey&videoCategoryId=27', // Education category
      );

      final response = await http.get(url);

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final items = data['items'] as List;

        final videos = <Map<String, dynamic>>[];
        for (var item in items) {
          final videoId = item['id']['videoId'];
          final snippet = item['snippet'];

          // Get video details (duration, views, etc.)
          final details = await _getVideoDetails(videoId);

          videos.add({
            'video_id': videoId,
            'title': snippet['title'],
            'description': snippet['description'],
            'thumbnail': snippet['thumbnails']['high']['url'],
            'channel_title': snippet['channelTitle'],
            'published_at': snippet['publishedAt'],
            'duration': details['duration'] ?? 'N/A',
            'view_count': details['viewCount'] ?? '0',
            'like_count': details['likeCount'] ?? '0',
          });
        }

        return videos;
      } else {
        developer.log('YouTube API error: ${response.statusCode}');
        return _getFallbackVideos();
      }
    } catch (e) {
      developer.log('Error searching YouTube: $e');
      return _getFallbackVideos();
    }
  }

  /// Get detailed video information
  Future<Map<String, dynamic>> _getVideoDetails(String videoId) async {
    try {
      final url = Uri.parse(
        'https://www.googleapis.com/youtube/v3/videos?'
        'part=contentDetails,statistics&id=$videoId&key=$_youtubeApiKey',
      );

      final response = await http.get(url);

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final items = data['items'] as List;

        if (items.isNotEmpty) {
          final item = items[0];
          final contentDetails = item['contentDetails'];
          final statistics = item['statistics'];

          return {
            'duration': _parseDuration(contentDetails['duration']),
            'viewCount': _formatCount(statistics['viewCount']),
            'likeCount': statistics['likeCount'] ?? '0',
          };
        }
      }
    } catch (e) {
      developer.log('Error getting video details: $e');
    }

    return {};
  }

  /// Parse ISO 8601 duration to readable format
  String _parseDuration(String isoDuration) {
    final regex = RegExp(r'PT(?:(\d+)H)?(?:(\d+)M)?(?:(\d+)S)?');
    final match = regex.firstMatch(isoDuration);

    if (match == null) return 'N/A';

    final hours = int.tryParse(match.group(1) ?? '0') ?? 0;
    final minutes = int.tryParse(match.group(2) ?? '0') ?? 0;
    final seconds = int.tryParse(match.group(3) ?? '0') ?? 0;

    if (hours > 0) {
      return '${hours}h ${minutes}m';
    } else if (minutes > 0) {
      return '${minutes}m ${seconds}s';
    } else {
      return '${seconds}s';
    }
  }

  /// Format view count
  String _formatCount(String count) {
    final num = int.tryParse(count) ?? 0;
    if (num >= 1000000) {
      return '${(num / 1000000).toStringAsFixed(1)}M';
    } else if (num >= 1000) {
      return '${(num / 1000).toStringAsFixed(1)}K';
    }
    return num.toString();
  }

  /// Get curated educational videos by category
  Future<List<Map<String, dynamic>>> getVideosByCategory(
    String category,
  ) async {
    final queries = {
      'Crop Science': 'crop science agriculture lecture',
      'Soil Health': 'soil health agriculture tutorial',
      'Pest Management': 'pest management farming techniques',
      'Plant Breeding': 'plant breeding genetics agriculture',
      'Farm Techniques': 'modern farming techniques agriculture',
      'Expert Interviews': 'farmer interview agriculture success',
      'All': 'agriculture education lecture tutorial',
    };

    final query = queries[category] ?? queries['All']!;
    return await searchYouTubeVideos(query: query, maxResults: 20);
  }

  /// Save video to watch history
  Future<void> saveToWatchHistory({
    required String videoId,
    required String title,
    required String channelTitle,
    required String thumbnail,
    String category = 'General',
  }) async {
    if (_userId == null) return;

    try {
      await _firestore
          .collection('students')
          .doc(_userId)
          .collection('video_history')
          .doc(videoId)
          .set({
            'video_id': videoId,
            'title': title,
            'channel_title': channelTitle,
            'thumbnail': thumbnail,
            'category': category,
            'watched_at': Timestamp.now(),
            'last_position': 0,
            'completed': false,
            'duration': 0,
          }, SetOptions(merge: true));

      developer.log('Saved to watch history: $videoId');
    } catch (e) {
      developer.log('Error saving watch history: $e');
    }
  }

  /// Update video progress
  Future<void> updateVideoProgress({
    required String videoId,
    required int currentPosition,
    required int totalDuration,
    required bool completed,
  }) async {
    if (_userId == null) return;

    try {
      await _firestore
          .collection('students')
          .doc(_userId)
          .collection('video_history')
          .doc(videoId)
          .update({
            'last_position': currentPosition,
            'duration': totalDuration,
            'completed': completed,
            'watched_at': Timestamp.now(),
          });
    } catch (e) {
      developer.log('Error updating video progress: $e');
    }
  }

  /// Save video note with timestamp
  Future<void> saveVideoNote({
    required String videoId,
    required String timestamp,
    required String note,
  }) async {
    if (_userId == null) return;

    try {
      await _firestore
          .collection('students')
          .doc(_userId)
          .collection('video_notes')
          .add({
            'video_id': videoId,
            'timestamp': timestamp,
            'note': note,
            'created_at': Timestamp.now(),
          });

      developer.log('Video note saved');
    } catch (e) {
      developer.log('Error saving video note: $e');
    }
  }

  /// Get notes for a video
  Future<List<Map<String, dynamic>>> getVideoNotes(String videoId) async {
    if (_userId == null) return [];

    try {
      final snapshot = await _firestore
          .collection('students')
          .doc(_userId)
          .collection('video_notes')
          .where('video_id', isEqualTo: videoId)
          .orderBy('created_at', descending: false)
          .get();

      return snapshot.docs.map((doc) {
        final data = doc.data();
        return {
          'id': doc.id,
          'timestamp': data['timestamp'] ?? '',
          'note': data['note'] ?? '',
          'created_at': data['created_at'],
        };
      }).toList();
    } catch (e) {
      developer.log('Error getting video notes: $e');
      return [];
    }
  }

  /// Delete video note
  Future<void> deleteVideoNote(String noteId) async {
    if (_userId == null) return;

    try {
      await _firestore
          .collection('students')
          .doc(_userId)
          .collection('video_notes')
          .doc(noteId)
          .delete();
    } catch (e) {
      developer.log('Error deleting video note: $e');
    }
  }

  /// Add video to bookmarks
  Future<void> addToBookmarks({
    required String videoId,
    required String title,
    required String channelTitle,
    required String thumbnail,
    String category = 'General',
  }) async {
    if (_userId == null) return;

    try {
      await _firestore
          .collection('students')
          .doc(_userId)
          .collection('bookmarked_videos')
          .doc(videoId)
          .set({
            'video_id': videoId,
            'title': title,
            'channel_title': channelTitle,
            'thumbnail': thumbnail,
            'category': category,
            'bookmarked_at': Timestamp.now(),
          });

      developer.log('Video bookmarked');
    } catch (e) {
      developer.log('Error bookmarking video: $e');
    }
  }

  /// Remove from bookmarks
  Future<void> removeFromBookmarks(String videoId) async {
    if (_userId == null) return;

    try {
      await _firestore
          .collection('students')
          .doc(_userId)
          .collection('bookmarked_videos')
          .doc(videoId)
          .delete();
    } catch (e) {
      developer.log('Error removing bookmark: $e');
    }
  }

  /// Check if video is bookmarked
  Future<bool> isBookmarked(String videoId) async {
    if (_userId == null) return false;

    try {
      final doc = await _firestore
          .collection('students')
          .doc(_userId)
          .collection('bookmarked_videos')
          .doc(videoId)
          .get();

      return doc.exists;
    } catch (e) {
      return false;
    }
  }

  /// Get bookmarked videos
  Future<List<Map<String, dynamic>>> getBookmarkedVideos() async {
    if (_userId == null) return [];

    try {
      final snapshot = await _firestore
          .collection('students')
          .doc(_userId)
          .collection('bookmarked_videos')
          .orderBy('bookmarked_at', descending: true)
          .get();

      return snapshot.docs.map((doc) => doc.data()).toList();
    } catch (e) {
      developer.log('Error getting bookmarks: $e');
      return [];
    }
  }

  /// Get watch history
  Future<List<Map<String, dynamic>>> getWatchHistory() async {
    if (_userId == null) return [];

    try {
      final snapshot = await _firestore
          .collection('students')
          .doc(_userId)
          .collection('video_history')
          .orderBy('watched_at', descending: true)
          .limit(50)
          .get();

      return snapshot.docs.map((doc) => doc.data()).toList();
    } catch (e) {
      developer.log('Error getting watch history: $e');
      return [];
    }
  }

  /// Fallback videos when API is not available
  List<Map<String, dynamic>> _getFallbackVideos() {
    return [
      {
        'video_id': 'dQw4w9WgXcQ',
        'title': 'Modern Rice Cultivation Techniques',
        'description': 'Learn advanced rice farming methods',
        'thumbnail': 'https://picsum.photos/seed/rice/400/300',
        'channel_title': 'Dr. Rajesh Kumar',
        'duration': '45 min',
        'view_count': '12.5K',
      },
      {
        'video_id': 'sample2',
        'title': 'Organic Pest Control Methods',
        'description': 'Natural pest management strategies',
        'thumbnail': 'https://picsum.photos/seed/pest/400/300',
        'channel_title': 'Prof. Meena Sharma',
        'duration': '28 min',
        'view_count': '8.2K',
      },
      {
        'video_id': 'sample3',
        'title': 'Soil Testing & Analysis',
        'description': 'Essential soil health assessment',
        'thumbnail': 'https://picsum.photos/seed/soil/400/300',
        'channel_title': 'Dr. Sunil Patel',
        'duration': '35 min',
        'view_count': '6.5K',
      },
    ];
  }
}
