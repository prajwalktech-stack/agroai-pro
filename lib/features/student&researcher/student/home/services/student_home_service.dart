import 'dart:developer' as developer;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_generative_ai/google_generative_ai.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../../../../config/api_keys.dart';

/// Student Home Dashboard Service
/// Provides real-time data aggregation for home dashboard
class StudentHomeService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  late final GenerativeModel _geminiModel;
  String _userLanguage = 'en';
  String _userLanguageName = 'English';
  bool _languageLoaded = false;

  static String get _apiKey {
    return ApiKeys.gemini;
  }

  StudentHomeService() {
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
          developer.log('Home Dashboard Gemini model initialized: $modelName');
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
    return '\n\nIMPORTANT: Respond in $_userLanguageName language only. Keep the response motivating and appropriate for students.\n';
  }

  String? get _userId => _auth.currentUser?.uid;
  String? get _userName => _auth.currentUser?.displayName ?? 'Student';

  /// Stream real-time dashboard data
  Stream<Map<String, dynamic>> getDashboardStream() {
    if (_userId == null) {
      return Stream.value(_getDefaultDashboard());
    }

    return Stream.periodic(const Duration(seconds: 3), (_) async {
      return await fetchDashboardData();
    }).asyncMap((event) => event);
  }

  /// Fetch comprehensive dashboard data
  Future<Map<String, dynamic>> fetchDashboardData() async {
    if (_userId == null) {
      return _getDefaultDashboard();
    }

    try {
      // Fetch data in parallel for better performance
      final results = await Future.wait([
        _fetchQuickStats(),
        _fetchRecentActivity(),
        _fetchLearningStreak(),
        _fetchTodayProgress(),
      ]);

      return {
        'quick_stats': results[0],
        'recent_activity': results[1],
        'learning_streak': results[2],
        'today_progress': results[3],
        'last_updated': DateTime.now().toIso8601String(),
      };
    } catch (e) {
      developer.log('Error fetching dashboard data: $e');
      return _getDefaultDashboard();
    }
  }

  /// Fetch quick statistics
  Future<Map<String, dynamic>> _fetchQuickStats() async {
    try {
      // Get quiz stats
      final quizSnapshot = await _firestore
          .collection('students')
          .doc(_userId)
          .collection('quiz_results')
          .orderBy('timestamp', descending: true)
          .limit(10)
          .get();

      final totalQuizzes = quizSnapshot.docs.length;
      final averageScore = totalQuizzes > 0
          ? quizSnapshot.docs
                    .map((doc) => (doc.data()['score'] ?? 0) as int)
                    .reduce((a, b) => a + b) /
                totalQuizzes
          : 0;

      // Get study hours (last 7 days)
      final weekAgo = DateTime.now().subtract(const Duration(days: 7));
      final studySnapshot = await _firestore
          .collection('students')
          .doc(_userId)
          .collection('study_sessions')
          .where('start_time', isGreaterThan: Timestamp.fromDate(weekAgo))
          .get();

      final totalStudyMinutes = studySnapshot.docs.fold<int>(
        0,
        (total, doc) => total + ((doc.data()['duration'] ?? 0) as int),
      );
      final studyHours = (totalStudyMinutes / 60).toStringAsFixed(1);

      // Get videos watched (last 7 days)
      final videoSnapshot = await _firestore
          .collection('students')
          .doc(_userId)
          .collection('video_history')
          .where('timestamp', isGreaterThan: Timestamp.fromDate(weekAgo))
          .get();

      return {
        'total_quizzes': totalQuizzes,
        'average_score': averageScore.round(),
        'study_hours': studyHours,
        'videos_watched': videoSnapshot.docs.length,
      };
    } catch (e) {
      developer.log('Error fetching quick stats: $e');
      return {
        'total_quizzes': 0,
        'average_score': 0,
        'study_hours': '0.0',
        'videos_watched': 0,
      };
    }
  }

  /// Fetch recent activity
  Future<List<Map<String, dynamic>>> _fetchRecentActivity() async {
    try {
      final activities = <Map<String, dynamic>>[];

      // Get recent quizzes
      final quizSnapshot = await _firestore
          .collection('students')
          .doc(_userId)
          .collection('quiz_results')
          .orderBy('timestamp', descending: true)
          .limit(3)
          .get();

      for (var doc in quizSnapshot.docs) {
        final data = doc.data();
        activities.add({
          'type': 'quiz',
          'title': data['subject'] ?? 'Quiz',
          'subtitle': 'Score: ${data['score']}%',
          'icon': 'quiz',
          'timestamp': data['timestamp'],
          'score': data['score'],
        });
      }

      // Get recent videos
      final videoSnapshot = await _firestore
          .collection('students')
          .doc(_userId)
          .collection('video_history')
          .orderBy('timestamp', descending: true)
          .limit(3)
          .get();

      for (var doc in videoSnapshot.docs) {
        final data = doc.data();
        activities.add({
          'type': 'video',
          'title': data['title'] ?? 'Video',
          'subtitle': data['channel_title'] ?? 'Educational Video',
          'icon': 'video',
          'timestamp': data['timestamp'],
        });
      }

      // Sort by timestamp
      activities.sort((a, b) {
        final aTime =
            (a['timestamp'] as Timestamp?)?.toDate() ?? DateTime(2000);
        final bTime =
            (b['timestamp'] as Timestamp?)?.toDate() ?? DateTime(2000);
        return bTime.compareTo(aTime);
      });

      return activities.take(5).toList();
    } catch (e) {
      developer.log('Error fetching recent activity: $e');
      return [];
    }
  }

  /// Calculate learning streak
  Future<Map<String, dynamic>> _fetchLearningStreak() async {
    try {
      // Get all quiz results ordered by date
      final quizSnapshot = await _firestore
          .collection('students')
          .doc(_userId)
          .collection('quiz_results')
          .orderBy('timestamp', descending: true)
          .limit(30)
          .get();

      // Get all study sessions ordered by date
      final studySnapshot = await _firestore
          .collection('students')
          .doc(_userId)
          .collection('study_sessions')
          .orderBy('start_time', descending: true)
          .limit(30)
          .get();

      // Combine dates
      final activeDates = <DateTime>{};

      for (var doc in quizSnapshot.docs) {
        final timestamp = doc.data()['timestamp'] as Timestamp?;
        if (timestamp != null) {
          final date = timestamp.toDate();
          activeDates.add(DateTime(date.year, date.month, date.day));
        }
      }

      for (var doc in studySnapshot.docs) {
        final timestamp = doc.data()['start_time'] as Timestamp?;
        if (timestamp != null) {
          final date = timestamp.toDate();
          activeDates.add(DateTime(date.year, date.month, date.day));
        }
      }

      // Calculate streak
      final today = DateTime.now();
      final currentDate = DateTime(today.year, today.month, today.day);

      int streak = 0;
      DateTime checkDate = currentDate;

      while (activeDates.contains(checkDate)) {
        streak++;
        checkDate = checkDate.subtract(const Duration(days: 1));
      }

      // Get total active days
      final totalActiveDays = activeDates.length;

      return {
        'current_streak': streak,
        'total_active_days': totalActiveDays,
        'best_streak':
            streak, // Simplified - can be enhanced to track historical best
      };
    } catch (e) {
      developer.log('Error calculating learning streak: $e');
      return {'current_streak': 0, 'total_active_days': 0, 'best_streak': 0};
    }
  }

  /// Fetch today's progress
  Future<Map<String, dynamic>> _fetchTodayProgress() async {
    try {
      final today = DateTime.now();
      final startOfDay = DateTime(today.year, today.month, today.day);
      final startTimestamp = Timestamp.fromDate(startOfDay);

      // Today's quizzes
      final quizSnapshot = await _firestore
          .collection('students')
          .doc(_userId)
          .collection('quiz_results')
          .where('timestamp', isGreaterThan: startTimestamp)
          .get();

      // Today's study time
      final studySnapshot = await _firestore
          .collection('students')
          .doc(_userId)
          .collection('study_sessions')
          .where('start_time', isGreaterThan: startTimestamp)
          .get();

      final todayStudyMinutes = studySnapshot.docs.fold<int>(
        0,
        (total, doc) => total + ((doc.data()['duration'] ?? 0) as int),
      );

      // Today's videos
      final videoSnapshot = await _firestore
          .collection('students')
          .doc(_userId)
          .collection('video_history')
          .where('timestamp', isGreaterThan: startTimestamp)
          .get();

      return {
        'quizzes_completed': quizSnapshot.docs.length,
        'study_minutes': todayStudyMinutes,
        'videos_watched': videoSnapshot.docs.length,
        'goal_quizzes': 3,
        'goal_study_minutes': 120,
        'goal_videos': 2,
      };
    } catch (e) {
      developer.log('Error fetching today progress: $e');
      return {
        'quizzes_completed': 0,
        'study_minutes': 0,
        'videos_watched': 0,
        'goal_quizzes': 3,
        'goal_study_minutes': 120,
        'goal_videos': 2,
      };
    }
  }

  /// Generate AI-powered daily recommendation
  Future<String> generateDailyRecommendation() async {
    try {
      await _loadUserLanguage();
      final languageInstruction = _getLanguageInstruction();
      final dashboardData = await fetchDashboardData();
      final quickStats = dashboardData['quick_stats'] as Map<String, dynamic>;
      final todayProgress =
          dashboardData['today_progress'] as Map<String, dynamic>;
      final streak = dashboardData['learning_streak'] as Map<String, dynamic>;

      final prompt =
          '''
As an agricultural education AI assistant, provide a brief, motivating daily learning recommendation for $_userName.$languageInstruction

Student Statistics:
- Total Quizzes Completed: ${quickStats['total_quizzes']}
- Average Quiz Score: ${quickStats['average_score']}%
- Study Hours (Last 7 Days): ${quickStats['study_hours']} hours
- Videos Watched: ${quickStats['videos_watched']}
- Learning Streak: ${streak['current_streak']} days
- Today's Progress: ${todayProgress['quizzes_completed']} quizzes, ${todayProgress['study_minutes']} minutes

Provide ONE short, personalized recommendation (2-3 sentences) focusing on:
1. Acknowledge their current progress
2. Suggest ONE specific action for today
3. Keep it motivating and agriculture-focused

Keep response under 150 characters for dashboard display.
''';

      final response = await _geminiModel.generateContent([
        Content.text(prompt),
      ]);
      final recommendation =
          response.text?.trim() ??
          '🌱 Great progress! Try completing a quiz on crop management today.';

      // Truncate if too long
      if (recommendation.length > 150) {
        return '${recommendation.substring(0, 147)}...';
      }

      return recommendation;
    } catch (e) {
      developer.log('Error generating recommendation: $e');
      return '🌱 Keep up the great work! Complete a quiz to strengthen your knowledge today.';
    }
  }

  /// Get default dashboard for new users
  Map<String, dynamic> _getDefaultDashboard() {
    return {
      'quick_stats': {
        'total_quizzes': 0,
        'average_score': 0,
        'study_hours': '0.0',
        'videos_watched': 0,
      },
      'recent_activity': [],
      'learning_streak': {
        'current_streak': 0,
        'total_active_days': 0,
        'best_streak': 0,
      },
      'today_progress': {
        'quizzes_completed': 0,
        'study_minutes': 0,
        'videos_watched': 0,
        'goal_quizzes': 3,
        'goal_study_minutes': 120,
        'goal_videos': 2,
      },
      'last_updated': DateTime.now().toIso8601String(),
    };
  }
}
