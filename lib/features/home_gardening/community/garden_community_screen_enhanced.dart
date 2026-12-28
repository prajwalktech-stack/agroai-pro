import 'dart:io';
import 'dart:async';
import 'dart:developer' as developer;
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '/services/translation/translation_mixin.dart';
import '../chatbot/services/gardening_gemini_service.dart';
import 'services/garden_community_service.dart';

class GardenCommunityScreenEnhanced extends StatefulWidget {
  const GardenCommunityScreenEnhanced({super.key});

  @override
  State<GardenCommunityScreenEnhanced> createState() =>
      _GardenCommunityScreenEnhancedState();
}

class _GardenCommunityScreenEnhancedState
    extends State<GardenCommunityScreenEnhanced>
    with SingleTickerProviderStateMixin, TranslationMixin {
  late TabController _tabController;
  final TextEditingController _postController = TextEditingController();
  final TextEditingController _questionController = TextEditingController();
  final GardenCommunityService _communityService = GardenCommunityService();

  bool _loading = true;
  bool _aiResponseEnabled = true; // AI auto-responses enabled by default
  String _userId = 'guest';
  String _userName = 'User';

  // Reply preference: 'ai' or 'user'
  String _replyPreference = 'user'; // Default to user replies first

  // Demo mode - shows static sample data when true
  bool _isDemoMode = true; // Start in demo mode

  // Firestore instance
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Shared Gemini service with model priority fallback
  // Priority: gemini-2.0-flash-exp → gemini-2.0-flash → gemini-1.5-pro-latest
  //          → gemini-1.5-pro → gemini-1.5-flash-latest → gemini-1.5-flash → gemini-pro
  late final GardeningGeminiService _geminiService;

  // Fixed: Direct collection paths (odd number of segments)
  static const String _postsCollection = 'garden_community_posts';
  static const String _questionsCollection = 'garden_community_questions';
  static const String _tipsCollection = 'garden_community_tips';
  static const String _challengesCollection = 'garden_community_challenges';

  List<Map<String, dynamic>> _posts = [];
  List<Map<String, dynamic>> _questions = [];
  List<Map<String, dynamic>> _tips = [];
  List<Map<String, dynamic>> _challenges = [];

  // Demo data - static sample data for demonstration
  final List<Map<String, dynamic>> _demoPosts = [
    {
      'id': 'demo_post_1',
      'author': 'GreenThumb_Sarah',
      'content':
          '🌱 Just harvested my first batch of homegrown tomatoes! The taste is absolutely incredible compared to store-bought. Started from seeds 3 months ago - patience really pays off!',
      'likes': 42,
      'comments': 8,
      'timestamp': DateTime.now().subtract(const Duration(hours: 2)),
      'userId': 'demo_user_1',
      'imageUrl': null,
      'replyPreference': 'user',
    },
    {
      'id': 'demo_post_2',
      'author': 'UrbanGardener_Mike',
      'content':
          'Has anyone tried growing mint in their balcony? Mine is spreading like crazy and I\'m not sure if I should trim it back or let it grow. Any advice would be appreciated! 🌿',
      'likes': 28,
      'comments': 12,
      'timestamp': DateTime.now().subtract(const Duration(hours: 5)),
      'userId': 'demo_user_2',
      'imageUrl': null,
      'replyPreference': 'ai',
    },
    {
      'id': 'demo_post_3',
      'author': 'PlantLover_Emma',
      'content':
          'My basil plant is thriving! Started using organic fertilizer last week and the leaves are getting so much bigger. Excited to make fresh pesto this weekend! 🌿✨',
      'likes': 35,
      'comments': 5,
      'timestamp': DateTime.now().subtract(const Duration(hours: 8)),
      'userId': 'demo_user_3',
      'imageUrl': null,
      'replyPreference': 'user',
    },
  ];

  final List<Map<String, dynamic>> _demoQuestions = [
    {
      'id': 'demo_q_1',
      'author': 'NewGardener_John',
      'question': 'Why are my tomato leaves turning yellow at the bottom?',
      'content':
          'I\'ve been watering them regularly and they get plenty of sunlight. The top leaves look fine but the bottom ones are yellowing. Is this normal?',
      'category': 'Plant Health',
      'likes': 15,
      'comments': 1,
      'timestamp': DateTime.now().subtract(const Duration(hours: 3)),
      'userId': 'demo_user_4',
    },
    {
      'id': 'demo_q_2',
      'author': 'Balcony_Grower',
      'question': 'Best vegetables for small container gardening?',
      'content':
          'I only have a small balcony with limited space. What vegetables would you recommend for container gardening that don\'t need too much space?',
      'category': 'Container Gardening',
      'likes': 22,
      'comments': 1,
      'timestamp': DateTime.now().subtract(const Duration(hours: 6)),
      'userId': 'demo_user_5',
    },
    {
      'id': 'demo_q_3',
      'author': 'HerbEnthusiast',
      'question': 'How often should I fertilize my herb garden?',
      'content':
          'Growing basil, mint, and coriander in pots. Not sure about the fertilizing schedule - once a week? Once a month? Using organic liquid fertilizer.',
      'category': 'Herbs',
      'likes': 18,
      'comments': 1,
      'timestamp': DateTime.now().subtract(const Duration(hours: 10)),
      'userId': 'demo_user_6',
    },
  ];

  // Demo comments/answers for questions
  final Map<String, List<Map<String, dynamic>>> _demoQuestionAnswers = {
    'demo_q_1': [
      {
        'userName': 'AgroAI Expert',
        'message':
            '''🌱 Hello! Yellow bottom leaves on tomatoes are usually normal! Here's what's happening:

• 💚 Lower leaves naturally yellow as plant grows - this is normal aging
• 🌱 Plant redirects nutrients to new growth and fruits
• ⚠️ If yellowing spreads rapidly upward, it might be nitrogen deficiency
• 💧 Ensure consistent watering - not too much or too little
• ✅ Remove yellow leaves to improve air circulation
• 🌿 Add compost or balanced fertilizer if deficiency suspected

Your tomatoes are likely just focusing energy on producing fruit! 🍅''',
        'isAI': true,
        'timestamp': DateTime.now().subtract(
          const Duration(hours: 3, minutes: 5),
        ),
      },
    ],
    'demo_q_2': [
      {
        'userName': 'AgroAI Expert',
        'message':
            '''👋 Perfect for small spaces! Here are the best container vegetables:

• 🥬 Lettuce & Spinach - shallow roots, grow fast
• 🍅 Cherry Tomatoes - use 5-gallon pots with stakes
• 🌶️ Peppers - compact plants, productive in pots
• 🥕 Radishes & Carrots (short varieties) - quick harvest
• 🌿 Herbs - basil, parsley, cilantro thrive in small pots
• 🥒 Bush Cucumbers - compact varieties perfect for containers

Start with 2-3 plants and expand as you gain confidence! 🌱''',
        'isAI': true,
        'timestamp': DateTime.now().subtract(
          const Duration(hours: 6, minutes: 10),
        ),
      },
    ],
    'demo_q_3': [
      {
        'userName': 'AgroAI Expert',
        'message':
            '''🌿 Great question about herb fertilizing! Here's the schedule:

• ✅ Fertilize every 2-3 weeks during active growth (spring/summer)
• 💧 Use half-strength liquid fertilizer - herbs prefer less
• 🌱 Balanced organic fertilizer (5-5-5 or 10-10-10) works best
• ☀️ Reduce to once monthly in fall/winter
• 💚 Skip fertilizing 2 weeks after transplanting
• 🌿 Compost tea is excellent natural alternative

Your herbs will be flavorful and abundant with this schedule! 🌟''',
        'isAI': true,
        'timestamp': DateTime.now().subtract(
          const Duration(hours: 10, minutes: 15),
        ),
      },
    ],
  };

  final List<Map<String, dynamic>> _demoTips = [
    {
      'id': 'demo_tip_1',
      'category': 'Watering',
      'title': 'Morning Watering is Best',
      'content':
          'Water your plants early in the morning before 9 AM. This allows water to reach the roots before the day heats up, reducing evaporation and preventing fungal diseases. 💧',
      'author': 'Garden_Expert_AI',
      'likes': 67,
      'timestamp': DateTime.now().subtract(const Duration(days: 1)),
    },
    {
      'id': 'demo_tip_2',
      'category': 'Soil',
      'title': 'Check Soil Moisture Before Watering',
      'content':
          'Stick your finger 2 inches deep into the soil. If it feels dry, it\'s time to water. If it\'s still moist, wait another day. This prevents overwatering! 🌱',
      'author': 'Garden_Expert_AI',
      'likes': 54,
      'timestamp': DateTime.now().subtract(const Duration(days: 2)),
    },
    {
      'id': 'demo_tip_3',
      'category': 'Sunlight',
      'title': 'Know Your Plant\'s Light Needs',
      'content':
          'Tomatoes and peppers need 6-8 hours of direct sunlight. Lettuce and herbs can thrive with 4-6 hours. Place plants accordingly on your balcony! ☀️',
      'author': 'Garden_Expert_AI',
      'likes': 72,
      'timestamp': DateTime.now().subtract(const Duration(days: 3)),
    },
    {
      'id': 'demo_tip_4',
      'category': 'Pest Control',
      'title': 'Natural Pest Deterrent',
      'content':
          'Mix 1 tablespoon of neem oil with 1 liter of water and spray on plants weekly. This keeps aphids and other pests away naturally! 🛡️',
      'author': 'Garden_Expert_AI',
      'likes': 89,
      'timestamp': DateTime.now().subtract(const Duration(days: 4)),
    },
  ];

  final List<Map<String, dynamic>> _demoChallenges = [
    {
      'id': 'demo_challenge_1',
      'title': '30-Day Herb Growing Challenge',
      'description':
          'Grow 3 different herbs from seeds: basil, coriander, and mint. Track their progress daily and share photos weekly!',
      'difficulty': 'Beginner',
      'participants': 124,
      'daysLeft': 15,
      'timestamp': DateTime.now().subtract(const Duration(days: 15)),
    },
    {
      'id': 'demo_challenge_2',
      'title': 'Zero-Waste Composting',
      'description':
          'Create a small composting system using kitchen scraps. Learn to make your own organic fertilizer in 21 days!',
      'difficulty': 'Intermediate',
      'participants': 87,
      'daysLeft': 8,
      'timestamp': DateTime.now().subtract(const Duration(days: 13)),
    },
    {
      'id': 'demo_challenge_3',
      'title': 'Balcony Garden Transformation',
      'description':
          'Transform your balcony into a green paradise! Grow at least 5 different plants and create a relaxing outdoor space.',
      'difficulty': 'Intermediate',
      'participants': 156,
      'daysLeft': 22,
      'timestamp': DateTime.now().subtract(const Duration(days: 8)),
    },
  ];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);

    // Initialize shared Gemini service with model priority
    debugPrint('🤖 Initializing Community AI with model priority...');
    _geminiService = GardeningGeminiService();

    _loadUserInfo();

    // Load demo data initially
    _loadDemoData();

    // Setup realtime listeners (will override demo data when real data is available)
    _setupRealtimeListeners();
    _initializeDefaultData().catchError((error) {
      debugPrint('Error initializing default data: $error');
    });

    // Schedule automatic cleanup of old data
    _scheduleAutomaticCleanup();

    // Fallback: Set loading to false after 5 seconds
    Future.delayed(const Duration(seconds: 5), () {
      if (mounted && _loading) {
        setState(() => _loading = false);
      }
    });
  }

  void _loadDemoData() {
    setState(() {
      _posts = _demoPosts;
      _questions = _demoQuestions;
      _tips = _demoTips;
      _challenges = _demoChallenges;
      _loading = false;
      _isDemoMode = true;
    });
  }

  void _switchToLiveMode() {
    // Check if user is authenticated
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      // Show authentication required dialog
      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          title: Row(
            children: [
              const Icon(Icons.lock_outline, color: Colors.orange),
              const SizedBox(width: 12),
              Text(tr('Authentication Required')),
            ],
          ),
          content: Text(
            tr(
              'To use Live Mode and save real posts to Firebase, you need to sign in.\n\n'
              'Live Mode features:\n'
              '• Real-time community posts\n'
              '• Your posts saved permanently\n'
              '• Interact with other gardeners\n\n'
              'For now, you can continue exploring in Demo Mode!',
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(tr('Stay in Demo')),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(context);
                //  Navigate to login screen
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(tr('Sign-in feature coming soon!')),
                    backgroundColor: Colors.blue,
                  ),
                );
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF2E7D32),
                foregroundColor: Colors.white,
              ),
              child: Text(tr('Sign In')),
            ),
          ],
        ),
      );
      return;
    }

    // User is authenticated, switch to live mode
    setState(() {
      _isDemoMode = false;
      _loading = true;
    });

    // Setup real-time listeners for live data
    _setupRealtimeListeners();

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.check_circle, color: Colors.white),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  tr('✅ Switched to Live Mode - showing real-time data'),
                ),
              ),
            ],
          ),
          backgroundColor: Colors.green,
          duration: const Duration(seconds: 3),
        ),
      );
    }
  }

  void _loadUserInfo() {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      _userId = user.uid;
      _userName = user.displayName ?? user.email?.split('@')[0] ?? 'Gardener';
      debugPrint('✅ User authenticated: $_userName ($_userId)');
    } else {
      _userId = 'guest_${DateTime.now().millisecondsSinceEpoch}';
      _userName = 'Guest Gardener';
      debugPrint('⚠️ Guest mode: $_userName ($_userId)');
    }
  }

  /// Schedule automatic cleanup of old data (14+ days old)
  void _scheduleAutomaticCleanup() {
    // Skip cleanup in demo mode
    if (_isDemoMode) {
      debugPrint('📴 Skipping automatic cleanup - Demo Mode active');
      return;
    }

    debugPrint('🗑️ Starting automatic cleanup of old community data...');

    // Clean up old posts
    _communityService.deleteOldPosts().catchError((error) {
      debugPrint('Error cleaning old posts: $error');
    });

    // Clean up old questions
    _communityService.deleteOldQuestions().catchError((error) {
      debugPrint('Error cleaning old questions: $error');
    });

    debugPrint('✅ Automatic cleanup scheduled');
  }

  /// Analyze user posts and generate Q&A, tips, and challenges
  Future<void> _analyzePostsForInsights() async {
    if (!_aiResponseEnabled || _posts.isEmpty) return;

    try {
      // Collect recent posts content for analysis
      final recentPosts = _posts
          .take(10)
          .map((post) => post['content'] as String? ?? '')
          .where((content) => content.isNotEmpty)
          .toList();

      if (recentPosts.isEmpty) return;

      debugPrint(
        '🧠 Analyzing ${recentPosts.length} posts for community insights...',
      );

      // Generate questions based on common themes
      await _generateQuestionsFromPosts(recentPosts);

      // Generate tips based on user experiences
      await _generateTipsFromPosts(recentPosts);

      // Generate challenges based on user activity
      await _generateChallengesFromActivity();
    } catch (e) {
      debugPrint('Error analyzing posts: $e');
    }
  }

  /// Generate relevant questions from user posts
  Future<void> _generateQuestionsFromPosts(List<String> posts) async {
    try {
      // Check if we need more questions (less than 5)
      final existingQuestions = await _firestore
          .collection(_questionsCollection)
          .limit(5)
          .get();

      if (existingQuestions.docs.length >= 5) {
        return; // We have enough questions
      }

      final postsContext = posts.join('\n- ');

      final prompt =
          '''Based on these recent gardening community posts:
- $postsContext

Generate 2 relevant gardening Q&A pairs that the community might be interested in.
For each Q&A, provide:
1. Question (clear, specific, related to the posts above)
2. Category (one of: Pests, Diseases, Watering, Fertilizing, Planting, General)
3. Answer (4-6 bullet points with emojis, practical advice)

Format each as:
QUESTION: [question text]
CATEGORY: [category]
ANSWER: [answer with bullet points and emojis]
---

Example format for ANSWER:
🌱 Here's what you need to know:

• First key point with emoji
• Second practical tip with emoji
• Third actionable advice with emoji
• Encouraging final note

Make them practical questions based on the discussion themes above with helpful answers.''';

      _geminiService.startNewChat();
      final response = await _geminiService.sendChatMessage(prompt);

      final questions = _parseAISampleQuestions(response);

      for (var question in questions) {
        // Create the question
        final questionRef = await _firestore
            .collection(_questionsCollection)
            .add({
              'author': 'Community Insight 🤖',
              'question': question['question'],
              'category': question['category'],
              'comments': 0,
              'timestamp': FieldValue.serverTimestamp(),
              'userId': 'ai_insight_${DateTime.now().millisecondsSinceEpoch}',
              'generatedFromPosts': true,
            });

        // Add AI answer as a comment if answer exists
        if (question.containsKey('answer') && question['answer']!.isNotEmpty) {
          await _communityService.sendAIComment(
            collectionName: _questionsCollection,
            itemId: questionRef.id,
            message: question['answer']!,
          );

          // Update comment count
          await questionRef.update({'comments': 1});
        }
      }

      debugPrint('✅ Generated ${questions.length} Q&A pairs from posts');
    } catch (e) {
      debugPrint('Error generating questions from posts: $e');
    }
  }

  /// Generate practical tips from user experiences
  Future<void> _generateTipsFromPosts(List<String> posts) async {
    try {
      // Check if we need more tips (less than 8)
      final existingTips = await _firestore
          .collection(_tipsCollection)
          .limit(8)
          .get();

      if (existingTips.docs.length >= 8) return; // We have enough tips

      final postsContext = posts.join('\n- ');

      final prompt =
          '''Based on these gardening experiences shared by users:
- $postsContext

Extract 2 practical gardening tips that would help other community members.
For each tip, provide:
1. Title (short, actionable, 3-5 words)
2. Tip content (one clear sentence of practical advice)
3. Category (Watering, Planting, Pest Control, Fertilizing, or Soil Care)

Format each as:
TITLE: [title]
TIP: [tip content]
CATEGORY: [category]
---

Base tips on actual experiences mentioned in the posts above.''';

      _geminiService.startNewChat();
      final response = await _geminiService.sendChatMessage(prompt);

      final tips = _parseAISampleTips(response);

      for (var tip in tips) {
        await _firestore.collection(_tipsCollection).add({
          'title': tip['title'],
          'tip': tip['tip'],
          'category': tip['category'],
          'author': 'Community Wisdom 🌟',
          'likes': 0,
          'comments': 0,
          'timestamp': FieldValue.serverTimestamp(),
          'generatedFromPosts': true,
        });
      }

      debugPrint('✅ Generated ${tips.length} tips from posts');
    } catch (e) {
      debugPrint('Error generating tips from posts: $e');
    }
  }

  /// Generate challenges based on user activity patterns
  Future<void> _generateChallengesFromActivity() async {
    try {
      // Check if we need more challenges (less than 4)
      final existingChallenges = await _firestore
          .collection(_challengesCollection)
          .limit(4)
          .get();

      if (existingChallenges.docs.length >= 4) return; // We have enough

      // Analyze what plants/topics users are discussing
      final plantKeywords = [
        'tomato',
        'basil',
        'mint',
        'herb',
        'vegetable',
        'flower',
        'indoor',
        'balcony',
        'container',
      ];
      final userTopics = <String>[];

      for (var post in _posts.take(20)) {
        final content = (post['content'] as String? ?? '').toLowerCase();
        for (var keyword in plantKeywords) {
          if (content.contains(keyword) && !userTopics.contains(keyword)) {
            userTopics.add(keyword);
          }
        }
      }

      final topicsContext = userTopics.isEmpty
          ? 'general gardening'
          : userTopics.join(', ');

      final prompt =
          '''Based on community activity around: $topicsContext

Generate 1 fun gardening challenge that would engage the community.
Provide:
1. Title (emoji + catchy name, related to $topicsContext)
2. Description (clear goal, achievable in 21-30 days)
3. Difficulty (Easy, Medium, or Hard)
4. Reward name (creative badge name with emoji)

Format as:
TITLE: [title with emoji]
DESCRIPTION: [description]
DIFFICULTY: [difficulty]
REWARD: [reward]

Make it relevant to what the community is currently discussing.''';

      _geminiService.startNewChat();
      final response = await _geminiService.sendChatMessage(prompt);

      final challenges = _parseAISampleChallenges(response);

      for (var challenge in challenges) {
        await _firestore.collection(_challengesCollection).add({
          'title': challenge['title'],
          'description': challenge['description'],
          'difficulty': challenge['difficulty'],
          'reward': challenge['reward'],
          'participants': 0,
          'daysLeft': 25, // 25 days to complete
          'comments': 0,
          'timestamp': FieldValue.serverTimestamp(),
          'generatedFromActivity': true,
          'progressTracking': {}, // Track user progress
        });
      }

      debugPrint('✅ Generated ${challenges.length} challenge from activity');
    } catch (e) {
      debugPrint('Error generating challenges: $e');
    }
  }

  /// Test Firebase connectivity and permissions
  Future<void> _testFirebaseConnection() async {
    debugPrint('🔍 Testing Firebase connection...');

    try {
      // Test 1: Check authentication
      final user = FirebaseAuth.instance.currentUser;
      debugPrint(
        'Auth Status: ${user != null ? "✅ Authenticated as ${user.email}" : "⚠️ Not authenticated"}',
      );

      if (user == null) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                '⚠️ Not authenticated. Please sign in to use Live Mode.',
              ),
              backgroundColor: Colors.orange,
            ),
          );
        }
        return;
      }

      // Test 2: Try to read from Firestore
      debugPrint('🔍 Testing Firestore read...');
      final postsSnapshot = await _firestore
          .collection(_postsCollection)
          .limit(1)
          .get()
          .timeout(const Duration(seconds: 10));
      debugPrint(
        '✅ Firestore read successful (${postsSnapshot.docs.length} documents)',
      );

      // Test 3: Try to write to Firestore
      debugPrint('🔍 Testing Firestore write...');
      final testPostId = await _communityService.sendPost(
        author: _userName,
        content:
            '🧪 Firebase connection test - ${DateTime.now().toIso8601String()}',
        userId: _userId,
        replyPreference: 'user',
      );
      debugPrint('✅ Firestore write successful (ID: $testPostId)');

      // Test 4: Delete the test post
      await _firestore.collection(_postsCollection).doc(testPostId).delete();
      debugPrint('✅ Test post deleted');

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.check_circle, color: Colors.white),
                const SizedBox(width: 12),
                const Expanded(
                  child: Text(
                    '✅ Firebase connection successful! All tests passed.',
                  ),
                ),
              ],
            ),
            backgroundColor: Colors.green,
            duration: const Duration(seconds: 4),
          ),
        );
      }
    } catch (e) {
      debugPrint('❌ Firebase test failed: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(Icons.error_outline, color: Colors.white),
                    SizedBox(width: 12),
                    Expanded(child: Text('❌ Firebase connection failed')),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  'Error: ${e.toString()}',
                  style: const TextStyle(fontSize: 12),
                ),
              ],
            ),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 5),
          ),
        );
      }
    }
  }

  void _setupRealtimeListeners() {
    // Only setup listeners if NOT in demo mode
    if (_isDemoMode) {
      debugPrint('📴 Skipping Firebase listeners - Demo Mode active');
      return;
    }

    // Real-time listener for posts with AI analysis
    _firestore
        .collection(_postsCollection)
        .orderBy('timestamp', descending: true)
        .limit(50)
        .snapshots()
        .listen(
          (snapshot) {
            // Only update if still in live mode
            if (!_isDemoMode && mounted) {
              setState(() {
                _posts = snapshot.docs.map((doc) {
                  final data = doc.data();
                  data['id'] = doc.id;
                  return data;
                }).toList();
                _loading = false;
              });

              // Analyze posts for generating Q&A and tips
              _analyzePostsForInsights();
            }
          },
          onError: (error) {
            debugPrint('Error loading posts: $error');
            if (mounted) {
              setState(() => _loading = false);
            }
          },
        );

    // Real-time listener for questions
    _firestore
        .collection(_questionsCollection)
        .orderBy('timestamp', descending: true)
        .limit(50)
        .snapshots()
        .listen(
          (snapshot) {
            if (!_isDemoMode && mounted) {
              setState(() {
                _questions = snapshot.docs.map((doc) {
                  final data = doc.data();
                  data['id'] = doc.id;
                  return data;
                }).toList();
                _loading = false;
              });
            }
          },
          onError: (error) {
            debugPrint('Error loading questions: $error');
            if (mounted) {
              setState(() => _loading = false);
            }
          },
        );

    // Real-time listener for tips
    _firestore
        .collection(_tipsCollection)
        .orderBy('likes', descending: true)
        .limit(50)
        .snapshots()
        .listen(
          (snapshot) {
            if (!_isDemoMode && mounted) {
              setState(() {
                _tips = snapshot.docs.map((doc) {
                  final data = doc.data();
                  data['id'] = doc.id;
                  return data;
                }).toList();
                _loading = false;
              });
            }
          },
          onError: (error) {
            debugPrint('Error loading tips: $error');
            if (mounted) {
              setState(() => _loading = false);
            }
          },
        );

    // Real-time listener for challenges
    _firestore
        .collection(_challengesCollection)
        .orderBy('daysLeft', descending: false)
        .limit(50)
        .snapshots()
        .listen(
          (snapshot) {
            if (!_isDemoMode && mounted) {
              setState(() {
                _challenges = snapshot.docs.map((doc) {
                  final data = doc.data();
                  data['id'] = doc.id;
                  return data;
                }).toList();
                _loading = false;
              });
            }
          },
          onError: (error) {
            debugPrint('Error loading challenges: $error');
            if (mounted) {
              setState(() => _loading = false);
            }
          },
        );
  }

  Future<void> _initializeDefaultData() async {
    try {
      // Initialize AI-generated sample posts
      final postsSnapshot = await _firestore.collection(_postsCollection).get();
      if (postsSnapshot.docs.isEmpty) {
        await _generateAISamplePosts();
      }

      // Initialize AI-generated sample questions
      final questionsSnapshot = await _firestore
          .collection(_questionsCollection)
          .get();
      if (questionsSnapshot.docs.isEmpty) {
        await _generateAISampleQuestions();
      }

      // Initialize AI-generated tips
      final tipsSnapshot = await _firestore.collection(_tipsCollection).get();
      if (tipsSnapshot.docs.isEmpty) {
        await _generateAISampleTips();
      }

      // Initialize AI-generated challenges
      final challengesSnapshot = await _firestore
          .collection(_challengesCollection)
          .get();
      if (challengesSnapshot.docs.isEmpty) {
        await _generateAISampleChallenges();
      }
    } catch (e) {
      debugPrint('Error in _initializeDefaultData: $e');
    }
  }

  // Generate AI Sample Posts
  Future<void> _generateAISamplePosts() async {
    try {
      debugPrint('🌱 Generating AI sample posts with model priority...');

      final prompt =
          '''Generate 3 realistic gardening social media posts from home gardeners.
For each post, provide:
1. Author name (creative gardening username)
2. Post content (1-3 sentences, enthusiastic, personal experience)

Format each as: 
AUTHOR: [name]
CONTENT: [post content]
---

Make them diverse: one about success, one asking for advice casually, one sharing excitement.
Keep it natural and conversational. Use emojis sparingly.''';

      _geminiService.startNewChat();
      final response = await _geminiService.sendChatMessage(prompt);

      final posts = _parseAISamplePosts(response);

      for (var post in posts) {
        await _firestore.collection(_postsCollection).add({
          'author': post['author'],
          'content': post['content'],
          'likes': (post['author'].hashCode % 50) + 10,
          'comments': 0,
          'timestamp': FieldValue.serverTimestamp(),
          'userId': 'ai_sample_${DateTime.now().millisecondsSinceEpoch}',
        });
      }

      debugPrint('✅ Generated ${posts.length} AI sample posts');
    } catch (e) {
      debugPrint('Error generating AI posts: $e');
      // Fallback to static posts
      await _addFallbackPosts();
    }
  }

  // Generate AI Sample Questions WITH ANSWERS
  Future<void> _generateAISampleQuestions() async {
    try {
      debugPrint('❓ Generating AI sample Q&A pairs with model priority...');

      final prompt =
          '''Generate 4 realistic gardening Q&A pairs for home gardeners.
For each Q&A, provide:
1. Author name (creative gardening username)
2. Question (clear, specific problem)
3. Category (one of: Pests, Diseases, Watering, Fertilizing, Planting, General)
4. Answer (4-6 bullet points with emojis, practical advice)

Format each as:
AUTHOR: [name]
QUESTION: [question text]
CATEGORY: [category]
ANSWER: [answer with bullet points and emojis]
---

Example format for ANSWER:
🌱 Here's how to help:

• First key point with emoji
• Second practical tip with emoji
• Third actionable advice with emoji
• Encouraging final note

Make them practical problems real gardeners face with helpful solutions.''';

      _geminiService.startNewChat();
      final response = await _geminiService.sendChatMessage(prompt);

      final questions = _parseAISampleQuestions(response);

      for (var question in questions) {
        // Create the question
        final questionRef = await _firestore
            .collection(_questionsCollection)
            .add({
              'author': question['author'],
              'question': question['question'],
              'category': question['category'],
              'comments': 0,
              'timestamp': FieldValue.serverTimestamp(),
              'userId': 'ai_sample_${DateTime.now().millisecondsSinceEpoch}',
            });

        // Add AI answer as a comment if answer exists
        if (question.containsKey('answer') && question['answer']!.isNotEmpty) {
          await _communityService.sendAIComment(
            collectionName: _questionsCollection,
            itemId: questionRef.id,
            message: question['answer']!,
          );

          // Update comment count
          await questionRef.update({'comments': 1});
        }
      }

      debugPrint('✅ Generated ${questions.length} AI sample Q&A pairs');
    } catch (e) {
      debugPrint('Error generating AI questions: $e');
      await _addFallbackQuestions();
    }
  }

  // Generate AI Sample Tips
  Future<void> _generateAISampleTips() async {
    try {
      debugPrint('💡 Generating AI sample tips with model priority...');

      final prompt = '''Generate 5 practical gardening tips for home gardeners.
For each tip, provide:
1. Title (short, catchy, 3-5 words)
2. Tip content (one clear sentence of advice)
3. Category (Watering, Planting, Pest Control, Fertilizing, or Soil Care)

Format each as:
TITLE: [title]
TIP: [tip content]
CATEGORY: [category]
---

Make them actionable and specific. Use simple language.''';

      _geminiService.startNewChat();
      final response = await _geminiService.sendChatMessage(prompt);

      final tips = _parseAISampleTips(response);

      for (int i = 0; i < tips.length; i++) {
        await _firestore.collection(_tipsCollection).add({
          'title': tips[i]['title'],
          'tip': tips[i]['tip'],
          'category': tips[i]['category'],
          'author': 'AgroAI Expert',
          'likes': (tips[i]['title'].hashCode % 40) + 20,
          'comments': 0,
          'timestamp': FieldValue.serverTimestamp(),
        });
      }

      debugPrint('✅ Generated ${tips.length} AI sample tips');
    } catch (e) {
      debugPrint('Error generating AI tips: $e');
      await _addFallbackTips();
    }
  }

  // Generate AI Sample Challenges
  Future<void> _generateAISampleChallenges() async {
    try {
      debugPrint('🏆 Generating AI sample challenges with model priority...');

      final prompt = '''Generate 3 fun gardening challenges for home gardeners.
For each challenge, provide:
1. Title (emoji + catchy name)
2. Description (clear goal, one sentence)
3. Difficulty (Easy, Medium, or Hard)
4. Reward name (creative badge name with emoji)

Format each as:
TITLE: [title with emoji]
DESCRIPTION: [description]
DIFFICULTY: [difficulty]
REWARD: [reward]
---

Make them achievable and motivating for beginners to intermediate gardeners.''';

      _geminiService.startNewChat();
      final response = await _geminiService.sendChatMessage(prompt);

      final challenges = _parseAISampleChallenges(response);

      for (int i = 0; i < challenges.length; i++) {
        await _firestore.collection(_challengesCollection).add({
          'title': challenges[i]['title'],
          'description': challenges[i]['description'],
          'difficulty': challenges[i]['difficulty'],
          'reward': challenges[i]['reward'],
          'participants': (challenges[i]['title'].hashCode % 200) + 50,
          'daysLeft': ((i + 1) * 15) + 10,
          'comments': 0,
          'timestamp': FieldValue.serverTimestamp(),
        });
      }

      debugPrint('✅ Generated ${challenges.length} AI sample challenges');
    } catch (e) {
      debugPrint('Error generating AI challenges: $e');
      await _addFallbackChallenges();
    }
  }

  // Parse AI responses
  List<Map<String, String>> _parseAISamplePosts(String response) {
    final posts = <Map<String, String>>[];
    final sections = response.split('---');

    for (var section in sections) {
      if (section.trim().isEmpty) continue;

      final authorMatch = RegExp(
        r'AUTHOR:\s*(.+)',
        caseSensitive: false,
      ).firstMatch(section);
      final contentMatch = RegExp(
        r'CONTENT:\s*(.+)',
        caseSensitive: false,
      ).firstMatch(section);

      if (authorMatch != null && contentMatch != null) {
        posts.add({
          'author': authorMatch.group(1)!.trim(),
          'content': contentMatch.group(1)!.trim(),
        });
      }
    }

    return posts.isEmpty ? _getFallbackPostsData() : posts;
  }

  List<Map<String, String>> _parseAISampleQuestions(String response) {
    final questions = <Map<String, String>>[];
    final sections = response.split('---');

    for (var section in sections) {
      if (section.trim().isEmpty) continue;

      final authorMatch = RegExp(
        r'AUTHOR:\s*(.+)',
        caseSensitive: false,
      ).firstMatch(section);
      final questionMatch = RegExp(
        r'QUESTION:\s*(.+)',
        caseSensitive: false,
      ).firstMatch(section);
      final categoryMatch = RegExp(
        r'CATEGORY:\s*(.+)',
        caseSensitive: false,
      ).firstMatch(section);

      // NEW: Extract answer with multiline support
      final answerMatch = RegExp(
        r'ANSWER:\s*(.+?)(?=\n\n|$)',
        caseSensitive: false,
        dotAll: true,
      ).firstMatch(section);

      if (authorMatch != null &&
          questionMatch != null &&
          categoryMatch != null) {
        final questionData = {
          'author': authorMatch.group(1)!.trim(),
          'question': questionMatch.group(1)!.trim(),
          'category': categoryMatch.group(1)!.trim(),
        };

        // Add answer if available
        if (answerMatch != null) {
          questionData['answer'] = answerMatch.group(1)!.trim();
        }

        questions.add(questionData);
      }
    }

    return questions.isEmpty ? _getFallbackQuestionsData() : questions;
  }

  List<Map<String, String>> _parseAISampleTips(String response) {
    final tips = <Map<String, String>>[];
    final sections = response.split('---');

    for (var section in sections) {
      if (section.trim().isEmpty) continue;

      final titleMatch = RegExp(
        r'TITLE:\s*(.+)',
        caseSensitive: false,
      ).firstMatch(section);
      final tipMatch = RegExp(
        r'TIP:\s*(.+)',
        caseSensitive: false,
      ).firstMatch(section);
      final categoryMatch = RegExp(
        r'CATEGORY:\s*(.+)',
        caseSensitive: false,
      ).firstMatch(section);

      if (titleMatch != null && tipMatch != null && categoryMatch != null) {
        tips.add({
          'title': titleMatch.group(1)!.trim(),
          'tip': tipMatch.group(1)!.trim(),
          'category': categoryMatch.group(1)!.trim(),
        });
      }
    }

    return tips.isEmpty ? _getFallbackTipsData() : tips;
  }

  List<Map<String, String>> _parseAISampleChallenges(String response) {
    final challenges = <Map<String, String>>[];
    final sections = response.split('---');

    for (var section in sections) {
      if (section.trim().isEmpty) continue;

      final titleMatch = RegExp(
        r'TITLE:\s*(.+)',
        caseSensitive: false,
      ).firstMatch(section);
      final descMatch = RegExp(
        r'DESCRIPTION:\s*(.+)',
        caseSensitive: false,
      ).firstMatch(section);
      final diffMatch = RegExp(
        r'DIFFICULTY:\s*(.+)',
        caseSensitive: false,
      ).firstMatch(section);
      final rewardMatch = RegExp(
        r'REWARD:\s*(.+)',
        caseSensitive: false,
      ).firstMatch(section);

      if (titleMatch != null &&
          descMatch != null &&
          diffMatch != null &&
          rewardMatch != null) {
        challenges.add({
          'title': titleMatch.group(1)!.trim(),
          'description': descMatch.group(1)!.trim(),
          'difficulty': diffMatch.group(1)!.trim(),
          'reward': rewardMatch.group(1)!.trim(),
        });
      }
    }

    return challenges.isEmpty ? _getFallbackChallengesData() : challenges;
  }

  // Fallback static data
  List<Map<String, String>> _getFallbackPostsData() {
    return [
      {
        'author': 'GreenThumbSarah',
        'content':
            'Just harvested my first tomatoes of the season! 🍅 So proud of these beauties!',
      },
      {
        'author': 'UrbanGardener Mike',
        'content':
            'My basil is growing like crazy but the leaves are turning yellow. Any tips?',
      },
      {
        'author': 'PlantMom Jenny',
        'content':
            'Starting a new herb garden on my balcony today! Excited to grow fresh herbs 🌿',
      },
    ];
  }

  List<Map<String, String>> _getFallbackQuestionsData() {
    return [
      {
        'author': 'NewGardener Tom',
        'question': 'How often should I water my tomato plants?',
        'category': 'Watering',
        'answer': '''Hi! Great question about tomato watering! 💧

• 💧 Water deeply 2-3 times per week (not daily)
• 🌱 Check soil moisture - water when top 2 inches are dry
• ☀️ Increase frequency in hot weather
• 💚 Water at soil level, not leaves
• ⏰ Best time: Early morning before 9 AM

Your tomatoes will thrive with consistent watering! 🍅''',
      },
      {
        'author': 'VeggieGrower Lisa',
        'question': 'My cucumber leaves have white spots. Is this a disease?',
        'category': 'Diseases',
        'answer': '''Hello! Those white spots sound like powdery mildew. 🦠

• ⚠️ Yes, it's a fungal disease but treatable
• 🌿 Remove affected leaves immediately
• 💧 Spray with neem oil or baking soda solution
• ☀️ Improve air circulation around plants
• 💚 Water at soil level, avoid wetting leaves
• ✅ Apply fungicide weekly until resolved

Act quickly and your cucumbers will recover! 🥒''',
      },
      {
        'author': 'HerbLover Alex',
        'question': 'What\'s the best fertilizer for herbs?',
        'category': 'Fertilizing',
        'answer': '''Great question! Herbs have specific needs. 🌿

• ✅ Use balanced organic liquid fertilizer (5-5-5)
• 📅 Fertilize every 2-3 weeks during growing season
• 💚 Dilute to half strength - herbs prefer less
• 🌱 Compost tea is excellent for herbs
• ☀️ Reduce feeding in winter months
• 💧 Always water before fertilizing

Your herbs will be flavorful and abundant! 🌿''',
      },
      {
        'author': 'BackyardGardener Sam',
        'question': 'How do I keep aphids away naturally?',
        'category': 'Pests',
        'answer': '''Hello! Natural aphid control is very effective! 🐛

• 💧 Spray with water to dislodge them
• 🌿 Use neem oil solution weekly
• 🐞 Attract ladybugs - they eat aphids
• 🌱 Plant marigolds and garlic as companions
• ✅ Soap spray: 1 tbsp dish soap per liter water
• 🌸 Remove heavily infested leaves

Consistency is key - keep monitoring! 🛡️''',
      },
    ];
  }

  List<Map<String, String>> _getFallbackTipsData() {
    return [
      {
        'title': 'Water Early Morning',
        'tip':
            'Water plants early in the morning to reduce evaporation and prevent fungal diseases',
        'category': 'Watering',
      },
      {
        'title': 'Companion Planting',
        'tip': 'Plant basil with tomatoes to repel pests and improve flavor',
        'category': 'Planting',
      },
      {
        'title': 'Natural Pest Control',
        'tip':
            'Mix dish soap with water (1:10 ratio) for an effective pest spray',
        'category': 'Pest Control',
      },
      {
        'title': 'Mulch Your Soil',
        'tip': 'Add 2-3 inches of mulch to retain moisture and suppress weeds',
        'category': 'Soil Care',
      },
      {
        'title': 'Prune Regularly',
        'tip': 'Remove dead leaves and stems to encourage healthy new growth',
        'category': 'Planting',
      },
    ];
  }

  List<Map<String, String>> _getFallbackChallengesData() {
    return [
      {
        'title': '🌱 Grow 5 Herbs Challenge',
        'description': 'Successfully grow 5 different herbs from seed',
        'difficulty': 'Easy',
        'reward': '🏆 Herb Master Badge',
      },
      {
        'title': '🍅 Tomato Tower Challenge',
        'description': 'Harvest 50 tomatoes in one season',
        'difficulty': 'Medium',
        'reward': '🏆 Tomato Champion Badge',
      },
      {
        'title': '🌸 Flower Power Challenge',
        'description': 'Grow and maintain 10 flowering plants for 3 months',
        'difficulty': 'Hard',
        'reward': '🏆 Bloom Master Badge',
      },
    ];
  }

  Future<void> _addFallbackPosts() async {
    for (var post in _getFallbackPostsData()) {
      await _firestore.collection(_postsCollection).add({
        'author': post['author'],
        'content': post['content'],
        'likes': (post['author'].hashCode % 50) + 10,
        'comments': 0,
        'timestamp': FieldValue.serverTimestamp(),
        'userId': 'fallback_sample',
      });
    }
  }

  Future<void> _addFallbackQuestions() async {
    for (var question in _getFallbackQuestionsData()) {
      // Create the question
      final questionRef = await _firestore
          .collection(_questionsCollection)
          .add({
            'author': question['author'],
            'question': question['question'],
            'category': question['category'],
            'comments': 0,
            'timestamp': FieldValue.serverTimestamp(),
            'userId': 'fallback_sample',
          });

      // Add AI answer if available
      if (question.containsKey('answer') && question['answer']!.isNotEmpty) {
        await _communityService.sendAIComment(
          collectionName: _questionsCollection,
          itemId: questionRef.id,
          message: question['answer']!,
        );

        // Update comment count
        await questionRef.update({'comments': 1});
      }
    }
  }

  Future<void> _addFallbackTips() async {
    for (var tip in _getFallbackTipsData()) {
      await _firestore.collection(_tipsCollection).add({
        'title': tip['title'],
        'tip': tip['tip'],
        'category': tip['category'],
        'author': 'AgroAI Expert',
        'likes': (tip['title'].hashCode % 40) + 20,
        'comments': 0,
        'timestamp': FieldValue.serverTimestamp(),
      });
    }
  }

  Future<void> _addFallbackChallenges() async {
    for (int i = 0; i < _getFallbackChallengesData().length; i++) {
      var challenge = _getFallbackChallengesData()[i];
      await _firestore.collection(_challengesCollection).add({
        'title': challenge['title'],
        'description': challenge['description'],
        'difficulty': challenge['difficulty'],
        'reward': challenge['reward'],
        'participants': ((i + 1) * 100) + 50,
        'daysLeft': ((i + 1) * 15) + 10,
        'comments': 0,
        'timestamp': FieldValue.serverTimestamp(),
      });
    }
  }

  // Humanize AI response
  String _humanizeResponse(String response) {
    String humanized = response;
    humanized = humanized.replaceAll('**', '');
    humanized = humanized.replaceAll(
      RegExp(r'^#{1,6}\s+', multiLine: true),
      '',
    );
    humanized = humanized.replaceAll('`', '');
    humanized = humanized.replaceAll(RegExp(r'```[\s\S]*?```'), '');
    humanized = humanized.replaceAll(RegExp(r'\n{3,}'), '\n\n');
    return humanized.trim();
  }

  // Show notification when AI responds
  void _showAIResponseNotification(String title, String body) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF7A3FFF), Color(0xFF00C2FF)],
                ),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.auto_awesome,
                size: 16,
                color: Colors.white,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  Text(body, style: const TextStyle(fontSize: 12)),
                ],
              ),
            ),
          ],
        ),
        backgroundColor: const Color(0xFF2E7D32),
        duration: const Duration(seconds: 5),
        behavior: SnackBarBehavior.floating,
        action: SnackBarAction(
          label: tr('VIEW'),
          textColor: Colors.white,
          onPressed: () {
            // Notification tapped - user can see comments
          },
        ),
      ),
    );
  }

  @override
  void dispose() {
    _tabController.dispose();
    _postController.dispose();
    _questionController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F9F5),
      appBar: AppBar(
        title: Row(
          children: [
            Text(tr('Garden Community')),
            if (_isDemoMode) ...[
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.orange.shade700,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.preview, size: 14, color: Colors.white),
                    const SizedBox(width: 4),
                    Text(
                      tr('DEMO'),
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
        backgroundColor: const Color(0xFF2E7D32),
        foregroundColor: Colors.white,
        actions: [
          // Demo Mode Toggle
          if (_isDemoMode)
            Tooltip(
              message: tr('Switch to Live Mode'),
              child: IconButton(
                icon: const Icon(Icons.wifi, color: Colors.white),
                onPressed: _showSwitchToLiveModeDialog,
              ),
            ),
          // AI Toggle Button
          Tooltip(
            message: _aiResponseEnabled
                ? tr('AI Auto-Response: ON')
                : tr('AI Auto-Response: OFF'),
            child: IconButton(
              icon: Icon(
                _aiResponseEnabled ? Icons.smart_toy : Icons.smart_toy_outlined,
                color: _aiResponseEnabled ? Colors.lightGreen : Colors.white70,
              ),
              onPressed: () {
                setState(() {
                  _aiResponseEnabled = !_aiResponseEnabled;
                });
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Row(
                      children: [
                        Icon(
                          _aiResponseEnabled
                              ? Icons.check_circle
                              : Icons.cancel,
                          color: Colors.white,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            _aiResponseEnabled
                                ? tr(
                                    '🤖 AI will respond to unanswered questions',
                                  )
                                : tr('❌ AI auto-responses disabled'),
                          ),
                        ),
                      ],
                    ),
                    backgroundColor: _aiResponseEnabled
                        ? Colors.green
                        : Colors.orange,
                    duration: const Duration(seconds: 3),
                  ),
                );
              },
            ),
          ),
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert),
            onSelected: (value) {
              if (value == 'how_it_works') {
                _showHowItWorksDialog();
              } else if (value == 'test_firebase') {
                _testFirebaseConnection();
              } else if (value == 'switch_mode') {
                if (_isDemoMode) {
                  _showSwitchToLiveModeDialog();
                }
              } else if (value == 'clear_history') {
                _showClearHistoryDialog();
              }
            },
            itemBuilder: (context) => [
              PopupMenuItem(
                value: 'how_it_works',
                child: Row(
                  children: [
                    const Icon(Icons.info_outline, size: 20),
                    const SizedBox(width: 12),
                    Text(tr('How it Works')),
                  ],
                ),
              ),
              if (!_isDemoMode) ...[
                PopupMenuItem(
                  value: 'test_firebase',
                  child: Row(
                    children: [
                      const Icon(Icons.bug_report, size: 20),
                      const SizedBox(width: 12),
                      Text(tr('Test Firebase Connection')),
                    ],
                  ),
                ),
                PopupMenuItem(
                  value: 'clear_history',
                  child: Row(
                    children: [
                      const Icon(
                        Icons.delete_sweep,
                        size: 20,
                        color: Colors.red,
                      ),
                      const SizedBox(width: 12),
                      Text(
                        tr('Clear All Data'),
                        style: const TextStyle(color: Colors.red),
                      ),
                    ],
                  ),
                ),
              ],
              if (_isDemoMode)
                PopupMenuItem(
                  value: 'switch_mode',
                  child: Row(
                    children: [
                      const Icon(Icons.wifi, size: 20),
                      const SizedBox(width: 12),
                      Text(tr('Switch to Live Mode')),
                    ],
                  ),
                ),
            ],
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white70,
          indicatorColor: Colors.white,
          tabs: [
            Tab(icon: const Icon(Icons.article), text: tr('Posts')),
            Tab(icon: const Icon(Icons.help_outline), text: tr('Q&A')),
            Tab(icon: const Icon(Icons.lightbulb_outline), text: tr('Tips')),
            Tab(icon: const Icon(Icons.emoji_events), text: tr('Challenges')),
          ],
        ),
      ),
      body: Column(
        children: [
          // Demo Mode Banner
          if (_isDemoMode)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [Colors.orange.shade700, Colors.orange.shade500],
                ),
              ),
              child: Row(
                children: [
                  const Icon(Icons.preview, color: Colors.white, size: 20),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Demo Mode - Sample Data',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                          ),
                        ),
                        Text(
                          'Tap WiFi icon to switch to Live Mode',
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.9),
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ),
                  TextButton(
                    onPressed: _showSwitchToLiveModeDialog,
                    style: TextButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: Colors.orange.shade700,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                    ),
                    child: const Text(
                      'Go Live',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          // Tab Content
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _buildPostsTab(),
                _buildQuestionsTab(),
                _buildTipsTab(),
                _buildChallengesTab(),
              ],
            ),
          ),
        ],
      ),
      floatingActionButton: _tabController.index == 0
          ? FloatingActionButton.extended(
              onPressed: () => _showCreatePostDialog(),
              backgroundColor: const Color(0xFF2E7D32),
              icon: const Icon(Icons.add),
              label: const Text('Share'),
            )
          : _tabController.index == 1
          ? FloatingActionButton.extended(
              onPressed: () => _showAskQuestionDialog(),
              backgroundColor: const Color(0xFF2E7D32),
              icon: const Icon(Icons.help_outline),
              label: const Text('Ask'),
            )
          : null,
    );
  }

  void _showHowItWorksDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            Icon(
              _isDemoMode ? Icons.preview : Icons.info_outline,
              color: _isDemoMode ? Colors.orange : Colors.green,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                _isDemoMode
                    ? 'Demo Mode - How it Works'
                    : 'How Garden Community Works',
              ),
            ),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (_isDemoMode) ...[
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.orange.shade50,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.orange.shade200),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.preview, color: Colors.orange.shade700),
                          const SizedBox(width: 8),
                          Text(
                            'You\'re in Demo Mode',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: Colors.orange.shade900,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Viewing sample data to understand how the community works. Tap the WiFi icon (📶) in the top bar to switch to Live Mode and start interacting with real gardeners!',
                        style: TextStyle(
                          fontSize: 13,
                          color: Colors.orange.shade900,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
              ],
              _buildInfoSection(
                '💬 Share & Connect',
                'Share your gardening journey, ask questions, and learn from fellow gardeners in real-time.',
              ),
              const SizedBox(height: 16),
              _buildInfoSection(
                '🤖 AI Garden Assistant',
                'AgroAI automatically responds if no one replies within 30 seconds. Get instant expert gardening advice!',
              ),
              const SizedBox(height: 16),
              _buildInfoSection(
                '💡 Gardening Tips',
                'Discover proven tips and tricks from experienced gardeners. Like and save your favorites!',
              ),
              const SizedBox(height: 16),
              _buildInfoSection(
                '🏆 Community Challenges',
                'Join fun gardening challenges, track your progress, and earn badges!',
              ),
              const SizedBox(height: 16),
              _buildInfoSection(
                '📷 Share Photos',
                'Upload photos of your plants, gardens, or problems. Visual context helps get better answers!',
              ),
              const SizedBox(height: 16),
              _buildInfoSection(
                '🔔 Toggle AI',
                'Use the robot icon (🤖) in the top bar to enable/disable automatic AI responses.',
              ),
              const SizedBox(height: 16),
              _buildInfoSection(
                '🗑️ Automatic Cleanup',
                'Posts and questions older than 14 days are automatically deleted to keep the community fresh and relevant. You can also manually clear all data from the menu.',
              ),
            ],
          ),
        ),
        actions: [
          if (_isDemoMode)
            TextButton.icon(
              onPressed: () {
                Navigator.pop(context);
                _showSwitchToLiveModeDialog();
              },
              icon: const Icon(Icons.wifi),
              label: const Text('Go Live'),
            ),
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Got it!'),
          ),
        ],
      ),
    );
  }

  void _showClearHistoryDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.warning_amber, color: Colors.orange),
            SizedBox(width: 12),
            Text('Clear All Community Data?'),
          ],
        ),
        content: const SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'This will permanently delete:',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              SizedBox(height: 12),
              Text('• All community posts'),
              Text('• All questions and answers'),
              Text('• All gardening tips'),
              Text('• All challenges'),
              SizedBox(height: 16),
              Text(
                'This action cannot be undone!',
                style: TextStyle(
                  color: Colors.red,
                  fontWeight: FontWeight.bold,
                ),
              ),
              SizedBox(height: 8),
              Text(
                'Note: Messages older than 14 days are automatically deleted to keep the community fresh.',
                style: TextStyle(fontSize: 12, color: Colors.grey),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              Navigator.pop(context);
              await _clearAllCommunityData();
            },
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Clear All Data'),
          ),
        ],
      ),
    );
  }

  Future<void> _clearAllCommunityData() async {
    try {
      // Show loading indicator
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Row(
              children: [
                SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                ),
                SizedBox(width: 12),
                Text('Clearing all community data...'),
              ],
            ),
            duration: Duration(seconds: 60),
          ),
        );
      }

      int totalDeleted = 0;

      // Clear all posts
      final postsCount = await _communityService.clearAllPosts();
      totalDeleted += postsCount;
      debugPrint('🗑️ Cleared $postsCount posts');

      // Clear all questions
      final questionsCount = await _communityService.clearAllQuestions();
      totalDeleted += questionsCount;
      debugPrint('🗑️ Cleared $questionsCount questions');

      // Clear all tips
      final tipsCount = await _communityService.clearAllTips();
      totalDeleted += tipsCount;
      debugPrint('🗑️ Cleared $tipsCount tips');

      // Clear all challenges
      final challengesCount = await _communityService.clearAllChallenges();
      totalDeleted += challengesCount;
      debugPrint('🗑️ Cleared $challengesCount challenges');

      if (mounted) {
        ScaffoldMessenger.of(context).clearSnackBars();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.check_circle, color: Colors.white),
                const SizedBox(width: 12),
                Expanded(
                  child: Text('✓ Cleared $totalDeleted items successfully'),
                ),
              ],
            ),
            backgroundColor: Colors.green,
            duration: const Duration(seconds: 5),
            action: SnackBarAction(
              label: 'Reload',
              textColor: Colors.white,
              onPressed: () {
                // Regenerate sample data
                _initializeDefaultData();
              },
            ),
          ),
        );
      }

      debugPrint(
        '✅ Successfully cleared all community data ($totalDeleted total items)',
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).clearSnackBars();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.error_outline, color: Colors.white),
                const SizedBox(width: 12),
                Expanded(child: Text('Error clearing data: $e')),
              ],
            ),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 5),
          ),
        );
      }
      debugPrint('❌ Error clearing community data: $e');
    }
  }

  void _showSwitchToLiveModeDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.wifi, color: Colors.green),
            SizedBox(width: 12),
            Text('Switch to Live Mode'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Ready to join the real community?',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            Text(
              'In Live Mode you can:',
              style: TextStyle(color: Colors.grey.shade700),
            ),
            const SizedBox(height: 8),
            _buildFeatureItem('✅ Post your own gardening questions'),
            _buildFeatureItem('✅ Share photos and get real feedback'),
            _buildFeatureItem('✅ Chat with other gardeners'),
            _buildFeatureItem('✅ Get AI responses to your posts'),
            _buildFeatureItem('✅ Save and like community content'),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.blue.shade50,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.info_outline,
                    size: 18,
                    color: Colors.blue.shade700,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'You need to sign in to post and interact',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.blue.shade900,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Stay in Demo'),
          ),
          FilledButton.icon(
            onPressed: () {
              Navigator.pop(context);
              _switchToLiveMode();
            },
            icon: const Icon(Icons.rocket_launch),
            label: const Text('Go Live!'),
            style: FilledButton.styleFrom(backgroundColor: Colors.green),
          ),
        ],
      ),
    );
  }

  Widget _buildFeatureItem(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Text(text, style: const TextStyle(fontSize: 14)),
    );
  }

  Widget _buildInfoSection(String title, String description) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
        ),
        const SizedBox(height: 4),
        Text(
          description,
          style: TextStyle(fontSize: 14, color: Colors.grey.shade700),
        ),
      ],
    );
  }

  // POSTS TAB
  Widget _buildPostsTab() {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_posts.isEmpty) {
      return _buildEmptyState(
        tr('No Posts Yet'),
        tr('Be the first to share your gardening story!'),
        Icons.article,
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _posts.length,
      itemBuilder: (context, index) => _buildPostCard(_posts[index]),
    );
  }

  Widget _buildPostCard(Map<String, dynamic> post) {
    final hasImage =
        post['imageUrl'] != null && post['imageUrl'].toString().isNotEmpty;

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      elevation: 2,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Post Header
          ListTile(
            leading: CircleAvatar(
              backgroundColor: Colors.green.shade100,
              child: Icon(Icons.person, color: Colors.green.shade700),
            ),
            title: Text(
              post['author'] ?? 'Anonymous',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            subtitle: Text(_formatTimestamp(post['timestamp'])),
            trailing: IconButton(
              icon: const Icon(Icons.more_vert),
              onPressed: () => _showPostOptions(post),
            ),
          ),
          // Post Content
          if (post['content'] != null && post['content'].toString().isNotEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Text(
                post['content'],
                style: const TextStyle(fontSize: 15),
              ),
            ),
          // Post Image with AI Analysis Badge
          if (hasImage)
            Padding(
              padding: const EdgeInsets.all(16),
              child: Stack(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: Image.network(
                      post['imageUrl'],
                      width: double.infinity,
                      fit: BoxFit.cover,
                      loadingBuilder: (context, child, loadingProgress) {
                        if (loadingProgress == null) return child;
                        return Container(
                          height: 200,
                          color: Colors.grey.shade200,
                          child: const Center(
                            child: CircularProgressIndicator(),
                          ),
                        );
                      },
                      errorBuilder: (context, error, stackTrace) {
                        return Container(
                          height: 200,
                          color: Colors.grey.shade300,
                          child: const Icon(Icons.broken_image, size: 60),
                        );
                      },
                    ),
                  ),
                  // AI Analysis Badge
                  Positioned(
                    top: 8,
                    right: 8,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFF7A3FFF), Color(0xFF00C2FF)],
                        ),
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.2),
                            blurRadius: 4,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.auto_awesome,
                            size: 14,
                            color: Colors.white,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            tr('AI Can Analyze'),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          // Post Actions
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Row(
              children: [
                IconButton(
                  icon: const Icon(Icons.favorite_border),
                  onPressed: () => _likePost(post['id']),
                ),
                Text('${post['likes'] ?? 0}'),
                const SizedBox(width: 16),
                IconButton(
                  icon: const Icon(Icons.comment_outlined),
                  onPressed: () => _showCommentsDialog(
                    _postsCollection,
                    post['id'],
                    post['content'] ?? 'Post',
                    itemContent: post['content'],
                    itemImageUrl: post['imageUrl'],
                  ),
                ),
                Text('${post['comments'] ?? 0}'),
                if (hasImage) ...[
                  const Spacer(),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.purple.shade50,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.remove_red_eye,
                          size: 14,
                          color: Colors.purple.shade700,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          tr('Tap to see AI analysis'),
                          style: TextStyle(
                            fontSize: 11,
                            color: Colors.purple.shade700,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _showPostOptions(Map<String, dynamic> post) {
    showModalBottomSheet(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.delete, color: Colors.red),
              title: const Text('Clear Comments'),
              onTap: () {
                Navigator.pop(context);
                _clearItemComments(_postsCollection, post['id']);
              },
            ),
          ],
        ),
      ),
    );
  }

  // QUESTIONS TAB
  Widget _buildQuestionsTab() {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_questions.isEmpty) {
      return _buildEmptyState(
        tr('No Questions Yet'),
        tr('Ask the community for gardening help!'),
        Icons.help_outline,
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _questions.length,
      itemBuilder: (context, index) => _buildQuestionCard(_questions[index]),
    );
  }

  Widget _buildQuestionCard(Map<String, dynamic> question) {
    final isAIGenerated = question['generatedFromPosts'] as bool? ?? false;

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      elevation: 2,
      child: InkWell(
        onTap: () => _showCommentsDialog(
          _questionsCollection,
          question['id'],
          question['question'] ?? 'Question',
          itemContent: question['question'],
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: _getCategoryColor(question['category']),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      question['category'] ?? 'General',
                      style: const TextStyle(fontSize: 12, color: Colors.white),
                    ),
                  ),
                  if (isAIGenerated) ...[
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            Colors.purple.shade400,
                            Colors.blue.shade400,
                          ],
                        ),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.auto_awesome,
                            size: 11,
                            color: Colors.white,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            tr('AI Insight'),
                            style: const TextStyle(
                              fontSize: 10,
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  const Spacer(),
                  Text(
                    _formatTimestamp(question['timestamp']),
                    style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                question['question'] ?? '',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                tr(
                  'Asked by {author}',
                ).replaceAll('{author}', question['author'] ?? tr('Anonymous')),
                style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Icon(Icons.comment, size: 16, color: Colors.grey.shade600),
                  const SizedBox(width: 4),
                  Text(
                    tr(
                      '{count} answers',
                    ).replaceAll('{count}', '${question['comments'] ?? 0}'),
                    style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Color _getCategoryColor(String? category) {
    switch (category) {
      case 'Pests':
        return Colors.red.shade400;
      case 'Diseases':
        return Colors.orange.shade400;
      case 'Watering':
        return Colors.blue.shade400;
      case 'Fertilizing':
        return Colors.purple.shade400;
      case 'Planting':
        return Colors.green.shade400;
      default:
        return Colors.grey.shade400;
    }
  }

  // TIPS TAB
  Widget _buildTipsTab() {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_tips.isEmpty) {
      return _buildEmptyState(
        tr('No Tips Yet'),
        tr('Share your gardening wisdom!'),
        Icons.lightbulb_outline,
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _tips.length,
      itemBuilder: (context, index) => _buildTipCard(_tips[index]),
    );
  }

  Widget _buildTipCard(Map<String, dynamic> tip) {
    final isAIGenerated = tip['generatedFromPosts'] as bool? ?? false;

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    gradient: isAIGenerated
                        ? LinearGradient(
                            colors: [
                              Colors.amber.shade200,
                              Colors.orange.shade200,
                            ],
                          )
                        : null,
                    color: isAIGenerated ? null : Colors.amber.shade100,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    isAIGenerated ? Icons.auto_awesome : Icons.lightbulb,
                    color: Colors.amber.shade700,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        tip['title'] ?? 'Tip',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      if (isAIGenerated)
                        Text(
                          tr('✨ Generated from community wisdom'),
                          style: TextStyle(
                            fontSize: 10,
                            color: Colors.orange.shade700,
                            fontStyle: FontStyle.italic,
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              tip['tip'] ?? '',
              style: const TextStyle(fontSize: 14, height: 1.5),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Text(
                  'by ${tip['author'] ?? 'Anonymous'}',
                  style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                ),
                const Spacer(),
                IconButton(
                  icon: const Icon(Icons.thumb_up_outlined, size: 20),
                  onPressed: () => _likeTip(tip['id']),
                ),
                Text('${tip['likes'] ?? 0}'),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // CHALLENGES TAB
  Widget _buildChallengesTab() {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_challenges.isEmpty) {
      return _buildEmptyState(
        tr('No Challenges Yet'),
        tr('Check back soon for fun gardening challenges!'),
        Icons.emoji_events,
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _challenges.length,
      itemBuilder: (context, index) => _buildChallengeCard(_challenges[index]),
    );
  }

  Widget _buildChallengeCard(Map<String, dynamic> challenge) {
    final progressTracking =
        challenge['progressTracking'] as Map<String, dynamic>?;
    final userProgress = progressTracking?[_userId] as Map<String, dynamic>?;
    final progress = userProgress?['progress'] as int? ?? 0;
    final hasJoined = userProgress != null;
    final isCompleted = userProgress?['completed'] as bool? ?? false;

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.emoji_events,
                  color: isCompleted ? Colors.green : Colors.amber,
                  size: 28,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    challenge['title'] ?? 'Challenge',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                if (isCompleted)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.green,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.check_circle, size: 12, color: Colors.white),
                        SizedBox(width: 4),
                        Text(
                          'Done',
                          style: TextStyle(
                            fontSize: 11,
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              challenge['description'] ?? '',
              style: const TextStyle(fontSize: 14),
            ),

            // Progress Bar (if joined)
            if (hasJoined) ...[
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              'Your Progress',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Text(
                              '$progress%',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: progress >= 100
                                    ? Colors.green
                                    : Colors.orange,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: LinearProgressIndicator(
                            value: progress / 100,
                            backgroundColor: Colors.grey.shade200,
                            valueColor: AlwaysStoppedAnimation<Color>(
                              progress >= 100 ? Colors.green : Colors.orange,
                            ),
                            minHeight: 8,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              if (!isCompleted)
                Text(
                  '💡 Post about your progress to track completion',
                  style: TextStyle(
                    fontSize: 11,
                    fontStyle: FontStyle.italic,
                    color: Colors.grey.shade600,
                  ),
                ),
            ],

            const SizedBox(height: 16),
            Row(
              children: [
                _buildChallengeInfo(
                  Icons.people,
                  '${challenge['participants'] ?? 0} joined',
                ),
                const SizedBox(width: 20),
                _buildChallengeInfo(
                  Icons.timer,
                  '${challenge['daysLeft'] ?? 0} days left',
                ),
              ],
            ),

            // Reward display
            if (challenge['reward'] != null) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: isCompleted
                      ? Colors.green.shade50
                      : Colors.amber.shade50,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: isCompleted ? Colors.green : Colors.amber,
                    width: 1,
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.card_giftcard,
                      size: 16,
                      color: isCompleted ? Colors.green : Colors.amber.shade700,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Reward: ${challenge['reward']}',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: isCompleted
                              ? Colors.green.shade700
                              : Colors.amber.shade900,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],

            // Join/View button
            if (!_isDemoMode) ...[
              const SizedBox(height: 12),
              ElevatedButton(
                onPressed: hasJoined
                    ? null
                    : () => _joinChallenge(challenge['id']),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF2E7D32),
                  minimumSize: const Size(double.infinity, 40),
                  disabledBackgroundColor: Colors.grey.shade300,
                ),
                child: Text(hasJoined ? '✅ Joined' : 'Join Challenge'),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildChallengeInfo(IconData icon, String text) {
    return Row(
      children: [
        Icon(icon, size: 16, color: Colors.grey.shade600),
        const SizedBox(width: 4),
        Text(text, style: TextStyle(fontSize: 12, color: Colors.grey.shade600)),
      ],
    );
  }

  Widget _buildEmptyState(String title, String subtitle, IconData icon) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 80, color: Colors.grey.shade300),
          const SizedBox(height: 16),
          Text(
            title,
            style: TextStyle(fontSize: 20, color: Colors.grey.shade600),
          ),
          const SizedBox(height: 8),
          Text(
            subtitle,
            style: TextStyle(fontSize: 14, color: Colors.grey.shade500),
          ),
        ],
      ),
    );
  }

  // COMMENTS DIALOG with AI Integration
  void _showCommentsDialog(
    String collection,
    String itemId,
    String itemTitle, {
    String? itemContent,
    String? itemImageUrl,
  }) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.7,
        minChildSize: 0.5,
        maxChildSize: 0.95,
        builder: (context, scrollController) => _CommentsSheet(
          collection: collection,
          itemId: itemId,
          itemTitle: itemTitle,
          itemContent: itemContent,
          itemImageUrl: itemImageUrl,
          scrollController: scrollController,
          userId: _userId,
          userName: _userName,
          aiEnabled: _aiResponseEnabled,
          communityService: _communityService,
          geminiService: _geminiService,
          humanizeResponse: _humanizeResponse,
          isDemoMode: _isDemoMode,
          demoComments: _demoQuestionAnswers[itemId],
        ),
      ),
    );
  }

  // Dialog Actions - Enhanced New Post Dialog
  void _showCreatePostDialog() async {
    // Check demo mode first
    if (_isDemoMode) {
      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          title: const Row(
            children: [
              Icon(Icons.info_outline, color: Color(0xFF2E7D32)),
              SizedBox(width: 12),
              Text('Demo Mode Active'),
            ],
          ),
          content: const Text(
            'You\'re currently in Demo Mode with sample data.\n\n'
            'To create real posts that are saved to Firebase:\n\n'
            '1. Tap the WiFi icon in the top-right\n'
            '2. Switch to Live Mode\n'
            '3. Sign in with your account\n'
            '4. Start posting!\n\n'
            'Demo Mode is perfect for exploring features without affecting real data.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Got It'),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(context);
                _showSwitchToLiveModeDialog();
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF2E7D32),
                foregroundColor: Colors.white,
              ),
              child: const Text('Switch to Live Mode'),
            ),
          ],
        ),
      );
      return;
    }

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _CreatePostSheet(
        userId: _userId,
        userName: _userName,
        replyPreference: _replyPreference,
        isDemoMode: _isDemoMode,
        onReplyPreferenceChanged: (value) {
          setState(() {
            _replyPreference = value;
          });
        },
        onPostCreated: (postId, content, hasMedia, createdTime, imageUrl) {
          // Schedule AI response based on preference
          if (_aiResponseEnabled) {
            final waitTime = _replyPreference == 'user'
                ? const Duration(minutes: 2) // Wait 2 minutes for user reply
                : const Duration(seconds: 5); // AI responds quickly (5 seconds)

            Timer(waitTime, () {
              _schedulePostAIResponse(
                postId,
                content,
                createdTime,
                imageUrl: imageUrl,
              );
            });
          }
        },
      ),
    );
  }

  void _showAskQuestionDialog() {
    String selectedCategory = 'General';
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Ask a Question'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            DropdownButtonFormField<String>(
              initialValue: selectedCategory,
              decoration: const InputDecoration(
                labelText: 'Category',
                border: OutlineInputBorder(),
              ),
              items:
                  [
                        'General',
                        'Pests',
                        'Diseases',
                        'Watering',
                        'Fertilizing',
                        'Planting',
                      ]
                      .map(
                        (cat) => DropdownMenuItem(value: cat, child: Text(cat)),
                      )
                      .toList(),
              onChanged: (value) => selectedCategory = value!,
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _questionController,
              maxLines: 4,
              decoration: const InputDecoration(
                hintText: 'What do you need help with?',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              _askQuestion(selectedCategory);
            },
            child: const Text('Ask'),
          ),
        ],
      ),
    );
  }

  // Actions (old method removed - now using _CreatePostSheet)

  Future<void> _askQuestion(String category) async {
    final question = _questionController.text.trim();
    if (question.isEmpty) return;

    // Check if user is authenticated
    final currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser == null) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.warning_amber, color: Colors.white),
                const SizedBox(width: 12),
                Expanded(child: Text(tr('Please sign in to ask questions'))),
              ],
            ),
            backgroundColor: Colors.orange.shade700,
            duration: const Duration(seconds: 3),
          ),
        );
      }
      return;
    }

    try {
      debugPrint('🌱 Creating question...');

      // Create question using service with retry logic
      final now = DateTime.now();
      final questionId = await _communityService.sendQuestion(
        question: question,
        category: category,
        author: _userName,
        userId: _userId,
      );

      debugPrint('✅ Question created successfully: $questionId');

      // Schedule AI auto-response for the question (5 seconds for faster response)
      Timer(const Duration(seconds: 5), () {
        _scheduleQuestionAIResponse(questionId, question, category, now);
      });

      _questionController.clear();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.check_circle, color: Colors.white),
                const SizedBox(width: 12),
                Expanded(child: Text(tr('✅ Question posted!'))),
              ],
            ),
            backgroundColor: Colors.green,
            duration: const Duration(seconds: 3),
          ),
        );
      }
    } catch (e) {
      debugPrint('❌ Error creating question: $e');
      if (mounted) {
        String errorMessage;
        if (e.toString().contains('permission') ||
            e.toString().contains('denied') ||
            e.toString().contains('Access denied')) {
          errorMessage = tr(
            'Permission denied. Please sign in to ask questions.',
          );
        } else if (e.toString().contains('internet') ||
            e.toString().contains('connection') ||
            e.toString().contains('unavailable')) {
          errorMessage = tr(
            'No internet connection. Please check your connection and try again.',
          );
        } else {
          errorMessage = tr('Error posting question. Please try again.');
        }

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.error_outline, color: Colors.white),
                const SizedBox(width: 12),
                Expanded(child: Text(errorMessage)),
              ],
            ),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 5),
          ),
        );
      }
    }
  }

  Future<void> _likePost(String postId) async {
    try {
      await _firestore.collection(_postsCollection).doc(postId).update({
        'likes': FieldValue.increment(1),
      });
    } catch (e) {
      debugPrint('Error liking post: $e');
    }
  }

  Future<void> _likeTip(String tipId) async {
    try {
      await _firestore.collection(_tipsCollection).doc(tipId).update({
        'likes': FieldValue.increment(1),
      });
    } catch (e) {
      debugPrint('Error liking tip: $e');
    }
  }

  Future<void> _joinChallenge(String challengeId) async {
    try {
      final challengeDoc = await _firestore
          .collection(_challengesCollection)
          .doc(challengeId)
          .get();

      if (!challengeDoc.exists) return;

      final challengeData = challengeDoc.data()!;
      final progressTracking = Map<String, dynamic>.from(
        challengeData['progressTracking'] ?? {},
      );

      // Add user to participants
      if (!progressTracking.containsKey(_userId)) {
        progressTracking[_userId] = {
          'userName': _userName,
          'joinedAt': FieldValue.serverTimestamp(),
          'progress': 0,
          'milestones': [],
          'completed': false,
        };

        await _firestore
            .collection(_challengesCollection)
            .doc(challengeId)
            .update({
              'participants': FieldValue.increment(1),
              'progressTracking': progressTracking,
            });

        // Start monitoring user's posts for progress
        _monitorChallengeProgress(challengeId, challengeData);

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Row(
                children: [
                  const Icon(Icons.emoji_events, color: Colors.white),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Text(
                      '✅ Challenge joined! Your progress will be tracked automatically.',
                    ),
                  ),
                ],
              ),
              backgroundColor: Colors.green,
              duration: const Duration(seconds: 4),
            ),
          );
        }
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('You\'ve already joined this challenge!'),
            ),
          );
        }
      }
    } catch (e) {
      debugPrint('Error joining challenge: $e');
    }
  }

  /// Monitor user progress in challenges based on their posts
  Future<void> _monitorChallengeProgress(
    String challengeId,
    Map<String, dynamic> challengeData,
  ) async {
    try {
      final challengeTitle = (challengeData['title'] as String? ?? '')
          .toLowerCase();
      final challengeDesc = (challengeData['description'] as String? ?? '')
          .toLowerCase();

      // Extract keywords from challenge (herbs, tomatoes, plants, etc.)
      final keywords = <String>[];
      final commonWords = [
        'herb',
        'tomato',
        'basil',
        'mint',
        'vegetable',
        'flower',
        'plant',
        'grow',
        'harvest',
        'water',
      ];

      for (var word in commonWords) {
        if (challengeTitle.contains(word) || challengeDesc.contains(word)) {
          keywords.add(word);
        }
      }

      debugPrint(
        '🎯 Monitoring challenge "$challengeTitle" for keywords: $keywords',
      );

      // Listen to user's posts for relevant content
      _firestore
          .collection(_postsCollection)
          .where('userId', isEqualTo: _userId)
          .orderBy('timestamp', descending: true)
          .limit(20)
          .snapshots()
          .listen((snapshot) async {
            int relevantPosts = 0;
            final milestones = <String>[];

            for (var doc in snapshot.docs) {
              final postContent = (doc.data()['content'] as String? ?? '')
                  .toLowerCase();

              // Check if post is relevant to challenge
              for (var keyword in keywords) {
                if (postContent.contains(keyword)) {
                  relevantPosts++;
                  milestones.add(doc.id);
                  break;
                }
              }
            }

            // Calculate progress percentage
            final progress = (relevantPosts / 5 * 100)
                .clamp(0, 100)
                .toInt(); // 5 posts = 100%

            // Update progress in Firestore
            final challengeDoc = await _firestore
                .collection(_challengesCollection)
                .doc(challengeId)
                .get();

            if (challengeDoc.exists) {
              final progressTracking = Map<String, dynamic>.from(
                challengeDoc.data()!['progressTracking'] ?? {},
              );

              if (progressTracking.containsKey(_userId)) {
                progressTracking[_userId]['progress'] = progress;
                progressTracking[_userId]['milestones'] = milestones;
                progressTracking[_userId]['completed'] = progress >= 100;
                progressTracking[_userId]['lastUpdated'] =
                    FieldValue.serverTimestamp();

                await _firestore
                    .collection(_challengesCollection)
                    .doc(challengeId)
                    .update({'progressTracking': progressTracking});

                // Award completion badge if 100%
                if (progress >= 100 && mounted) {
                  _awardChallengeCompletion(challengeId, challengeData);
                }

                debugPrint(
                  '📊 Updated challenge progress: $progress% ($relevantPosts relevant posts)',
                );
              }
            }
          });
    } catch (e) {
      debugPrint('Error monitoring challenge progress: $e');
    }
  }

  /// Award badge when user completes a challenge
  Future<void> _awardChallengeCompletion(
    String challengeId,
    Map<String, dynamic> challengeData,
  ) async {
    try {
      final reward = challengeData['reward'] as String? ?? '🏆 Champion Badge';

      // Log achievement
      await _firestore.collection('home_gardening_activity').add({
        'userId': _userId,
        'type': 'challenge_completed',
        'challengeId': challengeId,
        'challengeTitle': challengeData['title'],
        'reward': reward,
        'timestamp': FieldValue.serverTimestamp(),
      });

      if (mounted) {
        showDialog(
          context: context,
          builder: (context) => AlertDialog(
            title: Row(
              children: [
                const Icon(Icons.emoji_events, color: Colors.amber, size: 32),
                const SizedBox(width: 12),
                const Expanded(child: Text('🎉 Challenge Completed!')),
              ],
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Congratulations! You\'ve completed:',
                  style: TextStyle(color: Colors.grey.shade700),
                ),
                const SizedBox(height: 12),
                Text(
                  challengeData['title'] as String? ?? 'Challenge',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [Colors.amber.shade100, Colors.orange.shade100],
                    ),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.emoji_events, color: Colors.orange),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'Reward: $reward',
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Close'),
              ),
              FilledButton(
                onPressed: () {
                  Navigator.pop(context);
                  // Share achievement
                  _shareAchievement(challengeData, reward);
                },
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFF2E7D32),
                ),
                child: const Text('Share Achievement'),
              ),
            ],
          ),
        );
      }
    } catch (e) {
      debugPrint('Error awarding challenge completion: $e');
    }
  }

  /// Share achievement as a community post
  Future<void> _shareAchievement(
    Map<String, dynamic> challengeData,
    String reward,
  ) async {
    try {
      await _communityService.sendPost(
        author: _userName,
        content:
            '🎉 Just completed the "${challengeData['title']}" challenge and earned the $reward! Anyone else participating?',
        userId: _userId,
        replyPreference: 'user',
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(tr('✅ Achievement shared with the community!')),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      debugPrint('Error sharing achievement: $e');
    }
  }

  Future<void> _clearItemComments(String collection, String itemId) async {
    try {
      final count = await _communityService.clearComments(collection, itemId);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              tr('✅ Cleared {count} comments').replaceAll('{count}', '$count'),
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    }
  }

  // AI Auto-Response for Posts - ENHANCED with photo analysis
  Future<void> _schedulePostAIResponse(
    String postId,
    String postContent,
    DateTime createdTime, {
    String? imageUrl,
  }) async {
    if (!_aiResponseEnabled) return;

    try {
      // Show "AI is analyzing..." comment immediately
      final analyzingCommentId = await _communityService.sendAIComment(
        collectionName: _postsCollection,
        itemId: postId,
        message: tr(
          '🤖 AgroAI is analyzing your post... Please wait a moment!',
        ),
      );

      debugPrint('🔍 AI analyzing post (ID: $postId)...');

      // Check if anyone commented
      final hasComments = await _communityService.hasRepliesAfterTime(
        collectionName: _postsCollection,
        itemId: postId,
        afterTime: createdTime,
        excludeUserId: _userId,
      );

      String systemPrompt;
      String userPrompt;

      if (imageUrl != null && imageUrl.isNotEmpty) {
        // Photo post - analyze image content with DETAILED health assessment
        systemPrompt =
            '''You are AgroAI, an expert plant pathologist and gardening assistant with image analysis capabilities.

CRITICAL INSTRUCTIONS FOR PLANT HEALTH ANALYSIS:
1. ALWAYS start your response by clearly stating the plant health status:
   - Say "The plant appears HEALTHY" if no issues detected
   - Say "DISEASE DETECTED" if you see disease symptoms
   - Say "PEST INFESTATION" if pests are visible
   - Say "NUTRIENT DEFICIENCY" if showing deficiency signs
   - Say "STRESS SYMPTOMS" if showing environmental stress

2. Identify specific conditions:
   - Early blight, late blight, powdery mildew, fungal diseases
   - Aphids, whiteflies, spider mites, caterpillars
   - Nitrogen, potassium, iron, magnesium deficiencies
   - Water stress, heat stress, light problems

3. Provide actionable treatment:
   - Specific fungicides/pesticides (organic options preferred)
   - Cultural practices (pruning, spacing, watering)
   - Preventive measures

4. Be specific and confident in your diagnosis
5. Use emojis: ✅ (healthy), ⚠️ (warning), 🦠 (disease), 🐛 (pest), 💧 (water), ☀️ (light)
6. NEVER use ** or markdown formatting
7. Keep response focused (5-7 sentences)''';

        userPrompt =
            '$systemPrompt\n\nA gardener shared this photo with message: "$postContent".\n\nAnalyze the image and provide specific insights about what you see. Mention plant health, growing conditions, or give relevant advice based on the photo!';
      } else {
        // Text-only post - respond conversationally
        systemPrompt =
            '''You are AgroAI, a friendly gardening community member responding to a post.
- Be warm, encouraging, and supportive
- NEVER use ** or markdown formatting
- Use emojis naturally (🌱, 💚, 🌸, 👏)
- Keep responses SHORT (2-4 sentences)
- Show genuine interest and enthusiasm
- Ask engaging follow-up questions
- Be conversational, not formal''';

        userPrompt =
            '$systemPrompt\n\nA gardener shared: "$postContent". Respond with enthusiasm and maybe ask a friendly question!';
      }

      if (!hasComments) {
        debugPrint('💬 Generating AI response with model priority...');
        _geminiService.startNewChat();
        final response = await _geminiService.sendChatMessage(userPrompt);

        final aiResponse = imageUrl != null
            ? '� **AgroAI Analysis:**\n\n${_humanizeResponse(response)}'
            : '�💚 ${_humanizeResponse(response)}';

        // Delete the "analyzing..." comment
        try {
          await _firestore
              .collection(_postsCollection)
              .doc(postId)
              .collection('comments')
              .doc(analyzingCommentId)
              .delete();
        } catch (e) {
          debugPrint('Could not delete analyzing comment: $e');
        }

        // Post the actual AI response
        await _communityService.sendAIComment(
          collectionName: _postsCollection,
          itemId: postId,
          message: aiResponse,
        );

        // Show notification to user about AI response
        String notificationMsg = tr('AgroAI responded to your post');
        if (imageUrl != null) {
          final lower = aiResponse.toLowerCase();
          if (lower.contains('disease')) {
            notificationMsg = tr(
              'Disease detected in your plant! Check details',
            );
          } else if (lower.contains('pest')) {
            notificationMsg = tr('Pest found! View treatment advice');
          } else if (lower.contains('healthy')) {
            notificationMsg = tr('Good news! Your plant is healthy');
          } else {
            notificationMsg = tr('Plant analysis complete. Tap to view');
          }
        }
        _showAIResponseNotification(tr('AgroAI Analysis'), notificationMsg);

        debugPrint('✅ AI responded to post: $postId');
      } else {
        // Someone already commented, delete analyzing message
        try {
          await _firestore
              .collection(_postsCollection)
              .doc(postId)
              .collection('comments')
              .doc(analyzingCommentId)
              .delete();
        } catch (e) {
          debugPrint('Could not delete analyzing comment: $e');
        }
      }
    } catch (e) {
      developer.log('Error in AI post response: $e');
      // Send fallback error message
      await _communityService.sendAIComment(
        collectionName: _postsCollection,
        itemId: postId,
        message:
            '😅 Sorry, I had trouble analyzing this. Feel free to ask me anything specific!',
      );
    }
  }

  // AI Auto-Response for Questions - ENHANCED with notifications
  Future<void> _scheduleQuestionAIResponse(
    String questionId,
    String questionText,
    String category,
    DateTime createdTime,
  ) async {
    if (!_aiResponseEnabled) return;

    try {
      // Check if anyone answered
      final hasAnswers = await _communityService.hasRepliesAfterTime(
        collectionName: _questionsCollection,
        itemId: questionId,
        afterTime: createdTime,
        excludeUserId: _userId,
      );

      if (!hasAnswers) {
        debugPrint(
          '💡 Generating AI answer to question with model priority...',
        );
        // Generate AI answer using shared service with model priority

        final systemPrompt =
            '''You are AgroAI, an expert gardening assistant helping home gardeners.

CRITICAL INSTRUCTIONS FOR Q&A RESPONSES:
1. Start with a friendly greeting
2. Use bullet points with emojis for each key point:
   🌱 for growing tips
   💧 for watering advice
   ☀️ for sunlight/temperature
   🌿 for plant care
   🦠 for disease/pest control
   ✅ for best practices
   ⚠️ for warnings

3. Format like this:
   [Friendly greeting]
   
   [Main advice in 4-6 bullet points]
   • Point 1 with emoji
   • Point 2 with emoji
   • Point 3 with emoji
   • Point 4 with emoji
   
   [Encouraging closing line]

4. Keep answers CONCISE and actionable
5. Use simple language
6. NEVER use ** or markdown formatting
7. Focus on practical solutions

Category: $category''';

        _geminiService.startNewChat();
        final response = await _geminiService.sendChatMessage(
          '$systemPrompt\n\nQuestion: "$questionText"\n\nProvide a helpful answer with bullet points and emojis following the format above.',
        );

        final aiResponse = _humanizeResponse(response);

        await _communityService.sendAIComment(
          collectionName: _questionsCollection,
          itemId: questionId,
          message: aiResponse,
        );

        // Show notification to user
        _showAIResponseNotification(
          'AgroAI Answered Your Question',
          'Tap to view the answer with helpful tips',
        );

        debugPrint('✅ AI answered question: $questionId');
      }
    } catch (e) {
      developer.log('Error in AI question response: $e');
    }
  }

  String _formatTimestamp(dynamic timestamp) {
    if (timestamp == null) return 'Just now';
    try {
      DateTime dateTime;
      if (timestamp is Timestamp) {
        dateTime = timestamp.toDate();
      } else if (timestamp is String) {
        dateTime = DateTime.parse(timestamp);
      } else {
        return 'Just now';
      }

      final now = DateTime.now();
      final difference = now.difference(dateTime);

      if (difference.inMinutes < 60) {
        return '${difference.inMinutes}m ago';
      } else if (difference.inHours < 24) {
        return '${difference.inHours}h ago';
      } else if (difference.inDays == 1) {
        return 'Yesterday';
      } else if (difference.inDays < 7) {
        return '${difference.inDays}d ago';
      } else {
        return DateFormat.yMMMd().format(dateTime);
      }
    } catch (e) {
      return 'Recently';
    }
  }
}

// Comments Sheet Widget with AI Integration
class _CommentsSheet extends StatefulWidget {
  final String collection;
  final String itemId;
  final String itemTitle;
  final String? itemContent;
  final String? itemImageUrl;
  final ScrollController scrollController;
  final String userId;
  final String userName;
  final bool aiEnabled;
  final GardenCommunityService communityService;
  final GardeningGeminiService geminiService;
  final String Function(String) humanizeResponse;
  final bool isDemoMode;
  final List<Map<String, dynamic>>? demoComments;

  const _CommentsSheet({
    required this.collection,
    required this.itemId,
    required this.itemTitle,
    this.itemContent,
    this.itemImageUrl,
    required this.scrollController,
    required this.userId,
    required this.userName,
    required this.aiEnabled,
    required this.communityService,
    required this.geminiService,
    required this.humanizeResponse,
    required this.isDemoMode,
    this.demoComments,
  });

  @override
  State<_CommentsSheet> createState() => _CommentsSheetState();
}

class _CommentsSheetState extends State<_CommentsSheet> with TranslationMixin {
  final TextEditingController _commentController = TextEditingController();
  Timer? _aiResponseTimer;
  bool _isPosting = false;

  @override
  void dispose() {
    _commentController.dispose();
    _aiResponseTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          // Header
          Row(
            children: [
              Expanded(
                child: Text(
                  widget.itemTitle,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              IconButton(
                icon: const Icon(Icons.close),
                onPressed: () => Navigator.pop(context),
              ),
            ],
          ),
          const Divider(),
          // Comments List
          Expanded(
            child: widget.isDemoMode
                ? _buildDemoCommentsList()
                : StreamBuilder<QuerySnapshot>(
                    stream: widget.communityService.getCommentsStream(
                      widget.collection,
                      widget.itemId,
                    ),
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return const Center(child: CircularProgressIndicator());
                      }

                      if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                        return const Center(
                          child: Text(
                            'No comments yet. Be the first to respond!',
                          ),
                        );
                      }

                      final comments = snapshot.data!.docs;

                      return ListView.builder(
                        controller: widget.scrollController,
                        itemCount: comments.length,
                        itemBuilder: (context, index) {
                          final comment =
                              comments[index].data() as Map<String, dynamic>;
                          final isAI = comment['isAI'] ?? false;

                          return _CommentBubble(
                            userName: comment['userName'] ?? 'Anonymous',
                            message: comment['message'] ?? '',
                            isAI: isAI,
                            timestamp: comment['timestamp'],
                          );
                        },
                      );
                    },
                  ),
          ),
          // Input Area
          const Divider(),
          Row(
            children: [
              // Manual AI Request Button
              IconButton(
                icon: const Icon(Icons.psychology, color: Colors.green),
                onPressed: _isPosting
                    ? null
                    : () {
                        final text = _commentController.text.trim();
                        if (text.isEmpty) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Type a question first!'),
                            ),
                          );
                          return;
                        }
                        _sendComment();
                        Future.delayed(const Duration(seconds: 2), () {
                          _sendAIResponse(text, isManualRequest: true);
                        });
                      },
              ),
              Expanded(
                child: TextField(
                  controller: _commentController,
                  decoration: const InputDecoration(
                    hintText: 'Add a comment...',
                    border: OutlineInputBorder(),
                  ),
                  enabled: !_isPosting,
                ),
              ),
              const SizedBox(width: 8),
              IconButton(
                icon: _isPosting
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.send, color: Colors.green),
                onPressed: _isPosting ? null : _sendComment,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildDemoCommentsList() {
    if (widget.demoComments == null || widget.demoComments!.isEmpty) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.info_outline, size: 48, color: Colors.grey),
            SizedBox(height: 16),
            Text(
              'Demo Mode Active',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            SizedBox(height: 8),
            Text(
              'Switch to Live Mode to add comments',
              style: TextStyle(color: Colors.grey),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      controller: widget.scrollController,
      itemCount: widget.demoComments!.length,
      itemBuilder: (context, index) {
        final comment = widget.demoComments![index];
        return _CommentBubble(
          userName: comment['userName'] ?? 'Anonymous',
          message: comment['message'] ?? '',
          isAI: comment['isAI'] ?? false,
          timestamp: comment['timestamp'],
        );
      },
    );
  }

  Future<void> _sendComment() async {
    final message = _commentController.text.trim();
    if (message.isEmpty) return;

    // Check if in demo mode
    if (widget.isDemoMode) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Switch to Live Mode to add comments'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    setState(() => _isPosting = true);

    try {
      await widget.communityService.sendComment(
        collectionName: widget.collection,
        itemId: widget.itemId,
        userId: widget.userId,
        userName: widget.userName,
        message: message,
      );

      _commentController.clear();

      // Schedule AI response faster (5 seconds instead of 30)
      final messageTime = DateTime.now();
      _aiResponseTimer?.cancel();
      _aiResponseTimer = Timer(const Duration(seconds: 5), () {
        _checkAndTriggerAI(message, messageTime);
      });

      setState(() => _isPosting = false);
    } catch (e) {
      setState(() => _isPosting = false);
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    }
  }

  Future<void> _checkAndTriggerAI(
    String userMessage,
    DateTime messageTime,
  ) async {
    if (!widget.aiEnabled) return;

    try {
      final hasReplies = await widget.communityService.hasRepliesAfterTime(
        collectionName: widget.collection,
        itemId: widget.itemId,
        afterTime: messageTime,
        excludeUserId: widget.userId,
      );

      if (!hasReplies) {
        await _sendAIResponse(userMessage, isManualRequest: false);
      }
    } catch (e) {
      developer.log('Error checking/triggering AI: $e');
    }
  }

  Future<void> _sendAIResponse(
    String userMessage, {
    required bool isManualRequest,
  }) async {
    try {
      debugPrint('🤖 Generating comment AI response with FULL CONTEXT...');

      String contextPrefix = isManualRequest
          ? '👋 Hey there! I\'m here to help you right away!\n\n'
          : '😊 Hi! I noticed you had a question. Let me help you with that!\n\n';

      // Build context-aware prompt
      String systemPrompt;
      String userPrompt;

      final hasPostContent =
          widget.itemContent != null && widget.itemContent!.isNotEmpty;
      final hasPostImage =
          widget.itemImageUrl != null && widget.itemImageUrl!.isNotEmpty;

      // For Q&A sections, try to fetch the first AI answer as additional context
      String? existingAIAnswer;
      if (widget.collection == 'garden_questions') {
        try {
          final commentsSnapshot = await FirebaseFirestore.instance
              .collection(widget.collection)
              .doc(widget.itemId)
              .collection('comments')
              .where('isAI', isEqualTo: true)
              .orderBy('timestamp', descending: false)
              .limit(1)
              .get();

          if (commentsSnapshot.docs.isNotEmpty) {
            existingAIAnswer =
                commentsSnapshot.docs.first.data()['message'] as String?;
            debugPrint('📚 Found existing AI answer for context');
          }
        } catch (e) {
          debugPrint('Could not fetch existing AI answer: $e');
        }
      }

      if (hasPostImage) {
        // Post has image - AI should analyze both image context and comment
        systemPrompt =
            '''You are AgroAI, an expert plant pathologist and gardening assistant with image analysis capabilities.
- Provide specific advice based on BOTH the original post content AND the user's question
- Reference what you see in the image if relevant to the question
- Be warm and conversational
- NEVER use ** or markdown formatting
- Use bullet points with emojis (🌱, 💧, ☀️, 🦠, 🐛, ⚠️)
- Keep responses SHORT (3-5 key points max)
- Use simple, easy-to-understand language
- End with an encouraging note''';

        userPrompt =
            '''ORIGINAL POST CONTEXT:
Post: "${widget.itemContent ?? ''}"
${hasPostImage ? 'The post includes a photo of a plant.' : ''}

USER'S QUESTION/COMMENT:
"$userMessage"

Provide specific advice that addresses the user's question while considering the original post context. If they're asking about the plant in the photo, reference it specifically.''';
      } else if (hasPostContent) {
        // Text-only post/question - provide context-aware response
        systemPrompt =
            '''You are a friendly gardening expert helping home gardeners.
- Provide advice based on the original post/question topic AND the user's question
- Be warm and conversational
- NEVER use ** or markdown formatting
- Use bullet points with emojis (🌱, 💧, ☀️)
- Keep responses SHORT (3-5 key points max)
- Use simple, easy-to-understand language
- End with an encouraging note''';

        // Build context string
        String contextStr = '''ORIGINAL POST/QUESTION:
"${widget.itemContent}"''';

        if (existingAIAnswer != null && existingAIAnswer.isNotEmpty) {
          contextStr += '''

PREVIOUS AI ANSWER (for reference):
"$existingAIAnswer"''';
        }

        contextStr += '''

USER'S FOLLOW-UP COMMENT/QUESTION:
"$userMessage"''';

        userPrompt = '''$contextStr

Provide helpful advice that addresses the user's follow-up question. ${existingAIAnswer != null ? 'Build upon or clarify the previous answer if relevant, but focus on answering their specific question.' : 'Keep the original post context in mind.'}''';
      } else {
        // No context available - general response
        systemPrompt =
            '''You are a friendly gardening expert helping home gardeners.
- Be warm and conversational
- NEVER use ** or markdown formatting
- Use bullet points with emojis (🌱, 💧, ☀️)
- Keep responses SHORT (3-5 key points max)
- Use simple, easy-to-understand language
- End with an encouraging note''';

        userPrompt =
            'A gardener asked: "$userMessage". Give friendly, practical advice with emojis and bullet points.';
      }

      widget.geminiService.startNewChat();
      final response = await widget.geminiService.sendChatMessage(
        '$systemPrompt\n\n$userPrompt',
      );

      final aiResponse = contextPrefix + widget.humanizeResponse(response);

      await widget.communityService.sendAIComment(
        collectionName: widget.collection,
        itemId: widget.itemId,
        message: aiResponse,
      );

      // Show notification that AI responded
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF7A3FFF), Color(0xFF00C2FF)],
                    ),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.auto_awesome,
                    size: 14,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(width: 10),
                const Expanded(child: Text('AgroAI answered your comment')),
              ],
            ),
            backgroundColor: const Color(0xFF2E7D32),
            duration: const Duration(seconds: 3),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      developer.log('Error sending AI response: $e');
      await widget.communityService.sendAIComment(
        collectionName: widget.collection,
        itemId: widget.itemId,
        message: 'Sorry, I encountered an error. Please try asking again!',
      );
    }
  }
}

// Comment Bubble Widget
class _CommentBubble extends StatelessWidget {
  final String userName;
  final String message;
  final bool isAI;
  final dynamic timestamp;

  const _CommentBubble({
    required this.userName,
    required this.message,
    required this.isAI,
    this.timestamp,
  });

  @override
  Widget build(BuildContext context) {
    final isAnalyzing = message.contains('AgroAI is analyzing');

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        gradient: isAI
            ? LinearGradient(
                colors: isAnalyzing
                    ? [Colors.orange.shade400, Colors.orange.shade600]
                    : [const Color(0xFF7A3FFF), const Color(0xFF00C2FF)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              )
            : null,
        color: isAI ? null : Colors.grey.shade100,
        borderRadius: BorderRadius.circular(12),
        border: isAI
            ? Border.all(color: Colors.white.withValues(alpha: 0.3), width: 2)
            : null,
        boxShadow: isAI
            ? [
                BoxShadow(
                  color: isAnalyzing
                      ? Colors.orange.withValues(alpha: 0.3)
                      : Colors.purple.withValues(alpha: 0.3),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ]
            : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (isAI) ...[
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.2),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    isAnalyzing ? Icons.hourglass_empty : Icons.auto_awesome,
                    size: 16,
                    color: Colors.white,
                  ),
                ),
              ] else
                Icon(Icons.person, size: 16, color: Colors.grey.shade700),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  userName,
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                    color: isAI ? Colors.white : Colors.grey.shade800,
                  ),
                ),
              ),
              if (isAI) ...[
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.1),
                        blurRadius: 4,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.verified,
                        size: 12,
                        color: isAnalyzing
                            ? Colors.orange.shade700
                            : const Color(0xFF7A3FFF),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        isAnalyzing ? 'ANALYZING...' : 'AI RESPONSE',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          color: isAnalyzing
                              ? Colors.orange.shade700
                              : const Color(0xFF7A3FFF),
                          letterSpacing: 0.5,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 10),
          Text(
            message,
            style: TextStyle(
              fontSize: 14,
              color: isAI ? Colors.white : Colors.black87,
              height: 1.4,
            ),
          ),
          if (isAI && !isAnalyzing) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.lightbulb_outline, size: 12, color: Colors.white),
                  SizedBox(width: 4),
                  Text(
                    'Powered by AgroAI',
                    style: TextStyle(
                      fontSize: 10,
                      color: Colors.white,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

// Create Post Sheet Widget - Comprehensive Media Support
class _CreatePostSheet extends StatefulWidget {
  final String userId;
  final String userName;
  final String replyPreference;
  final bool isDemoMode;
  final Function(String) onReplyPreferenceChanged;
  final Function(
    String postId,
    String content,
    bool hasMedia,
    DateTime createdTime,
    String? imageUrl,
  )
  onPostCreated;

  const _CreatePostSheet({
    required this.userId,
    required this.userName,
    required this.replyPreference,
    required this.isDemoMode,
    required this.onReplyPreferenceChanged,
    required this.onPostCreated,
  });

  @override
  State<_CreatePostSheet> createState() => _CreatePostSheetState();
}

class _CreatePostSheetState extends State<_CreatePostSheet>
    with TranslationMixin {
  final TextEditingController _contentController = TextEditingController();
  final ImagePicker _picker = ImagePicker();
  final GardenCommunityService _communityService = GardenCommunityService();

  final List<XFile> _selectedMedia = [];
  bool _isPosting = false;
  String _mediaType = 'none'; // 'none', 'image', 'video'

  @override
  void dispose() {
    _contentController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFF2E7D32),
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(20),
                ),
              ),
              child: Row(
                children: [
                  const Icon(Icons.post_add, color: Colors.white),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Text(
                      'Create New Post',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, color: Colors.white),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
            ),

            // Content Input
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Text Input
                  TextField(
                    controller: _contentController,
                    maxLines: 5,
                    maxLength: 500,
                    decoration: InputDecoration(
                      hintText: tr(
                        'Share your gardening story, tips, or questions...\n\n💬 Type your message\n📷 Add photos or videos\n🌱 Connect with gardeners',
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      filled: true,
                      fillColor: Colors.grey.shade50,
                    ),
                  ),

                  const SizedBox(height: 16),

                  // Reply Preference Toggle
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.blue.shade50,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.blue.shade200),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(
                              Icons.settings,
                              size: 18,
                              color: Colors.blue.shade700,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              tr('Reply Preference'),
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: Colors.blue.shade900,
                                fontSize: 14,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Expanded(
                              child: InkWell(
                                onTap: () {
                                  widget.onReplyPreferenceChanged('user');
                                },
                                borderRadius: BorderRadius.circular(8),
                                child: Container(
                                  padding: const EdgeInsets.all(8),
                                  decoration: BoxDecoration(
                                    color: widget.replyPreference == 'user'
                                        ? Colors.green.shade50
                                        : Colors.transparent,
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(
                                      color: widget.replyPreference == 'user'
                                          ? Colors.green
                                          : Colors.grey.shade300,
                                      width: 2,
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      Icon(
                                        widget.replyPreference == 'user'
                                            ? Icons.radio_button_checked
                                            : Icons.radio_button_unchecked,
                                        color: widget.replyPreference == 'user'
                                            ? Colors.green
                                            : Colors.grey,
                                        size: 20,
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Row(
                                              children: [
                                                const Icon(
                                                  Icons.people,
                                                  size: 16,
                                                  color: Colors.green,
                                                ),
                                                const SizedBox(width: 4),
                                                Text(
                                                  tr('Users First'),
                                                  style: const TextStyle(
                                                    fontSize: 13,
                                                    fontWeight: FontWeight.w500,
                                                  ),
                                                ),
                                              ],
                                            ),
                                            const SizedBox(height: 2),
                                            Text(
                                              tr('AI replies after 2 min'),
                                              style: TextStyle(
                                                fontSize: 11,
                                                color: Colors.grey.shade600,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: InkWell(
                                onTap: () {
                                  widget.onReplyPreferenceChanged('ai');
                                },
                                borderRadius: BorderRadius.circular(8),
                                child: Container(
                                  padding: const EdgeInsets.all(8),
                                  decoration: BoxDecoration(
                                    color: widget.replyPreference == 'ai'
                                        ? Colors.purple.shade50
                                        : Colors.transparent,
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(
                                      color: widget.replyPreference == 'ai'
                                          ? Colors.purple
                                          : Colors.grey.shade300,
                                      width: 2,
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      Icon(
                                        widget.replyPreference == 'ai'
                                            ? Icons.radio_button_checked
                                            : Icons.radio_button_unchecked,
                                        color: widget.replyPreference == 'ai'
                                            ? Colors.purple
                                            : Colors.grey,
                                        size: 20,
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Row(
                                              children: [
                                                const Icon(
                                                  Icons.smart_toy,
                                                  size: 16,
                                                  color: Colors.purple,
                                                ),
                                                const SizedBox(width: 4),
                                                Text(
                                                  tr('AI Quick'),
                                                  style: const TextStyle(
                                                    fontSize: 13,
                                                    fontWeight: FontWeight.w500,
                                                  ),
                                                ),
                                              ],
                                            ),
                                            const SizedBox(height: 2),
                                            Text(
                                              tr('AI replies in 30 sec'),
                                              style: TextStyle(
                                                fontSize: 11,
                                                color: Colors.grey.shade600,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 16),

                  // Media Preview
                  if (_selectedMedia.isNotEmpty) ...[
                    Container(
                      height: 120,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.grey.shade300),
                      ),
                      child: ListView.builder(
                        scrollDirection: Axis.horizontal,
                        itemCount: _selectedMedia.length,
                        itemBuilder: (context, index) {
                          return Stack(
                            children: [
                              Container(
                                width: 120,
                                margin: const EdgeInsets.all(8),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(8),
                                  image: DecorationImage(
                                    image: FileImage(
                                      File(_selectedMedia[index].path),
                                    ),
                                    fit: BoxFit.cover,
                                  ),
                                ),
                              ),
                              Positioned(
                                top: 12,
                                right: 12,
                                child: GestureDetector(
                                  onTap: () {
                                    setState(() {
                                      _selectedMedia.removeAt(index);
                                      if (_selectedMedia.isEmpty) {
                                        _mediaType = 'none';
                                      }
                                    });
                                  },
                                  child: Container(
                                    padding: const EdgeInsets.all(4),
                                    decoration: const BoxDecoration(
                                      color: Colors.red,
                                      shape: BoxShape.circle,
                                    ),
                                    child: const Icon(
                                      Icons.close,
                                      color: Colors.white,
                                      size: 16,
                                    ),
                                  ),
                                ),
                              ),
                              if (_mediaType == 'video')
                                Positioned(
                                  bottom: 16,
                                  left: 16,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.black87,
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                    child: const Row(
                                      children: [
                                        Icon(
                                          Icons.videocam,
                                          color: Colors.white,
                                          size: 14,
                                        ),
                                        SizedBox(width: 4),
                                        Text(
                                          'VIDEO',
                                          style: TextStyle(
                                            color: Colors.white,
                                            fontSize: 10,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                            ],
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],

                  // Media Action Buttons
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _isPosting
                              ? null
                              : () => _pickMedia('image', ImageSource.gallery),
                          icon: const Icon(Icons.photo_library, size: 20),
                          label: const Text(
                            'Gallery',
                            style: TextStyle(fontSize: 13),
                          ),
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _isPosting
                              ? null
                              : () => _pickMedia('image', ImageSource.camera),
                          icon: const Icon(Icons.camera_alt, size: 20),
                          label: const Text(
                            'Camera',
                            style: TextStyle(fontSize: 13),
                          ),
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _isPosting
                              ? null
                              : () => _pickMedia('video', ImageSource.gallery),
                          icon: const Icon(Icons.videocam, size: 20),
                          label: const Text(
                            'Video',
                            style: TextStyle(fontSize: 13),
                          ),
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 16),

                  // Post Button
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: _isPosting ? null : _createPost,
                      icon: _isPosting
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.send),
                      label: Text(_isPosting ? 'Posting...' : 'Share Post'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF2E7D32),
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        textStyle: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 8),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _pickMedia(String type, ImageSource source) async {
    try {
      if (type == 'image') {
        final XFile? image = await _picker.pickImage(
          source: source,
          imageQuality: 85,
          maxWidth: 1920,
          maxHeight: 1080,
        );

        if (image != null) {
          setState(() {
            _selectedMedia.add(image);
            _mediaType = 'image';
          });
        }
      } else if (type == 'video') {
        final XFile? video = await _picker.pickVideo(
          source: source,
          maxDuration: const Duration(minutes: 2),
        );

        if (video != null) {
          setState(() {
            _selectedMedia.add(video);
            _mediaType = 'video';
          });
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error picking media: $e')));
      }
    }
  }

  Future<void> _createPost() async {
    final content = _contentController.text.trim();

    if (content.isEmpty && _selectedMedia.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please add some content or media to your post'),
        ),
      );
      return;
    }

    // In demo mode, check if user wants to switch to live mode
    if (widget.isDemoMode) {
      if (mounted) {
        showDialog(
          context: context,
          builder: (context) => AlertDialog(
            title: Row(
              children: [
                Icon(Icons.info_outline, color: Colors.blue.shade700),
                const SizedBox(width: 12),
                const Text('Demo Mode'),
              ],
            ),
            content: const Text(
              'You are in Demo Mode. To create real posts:\n\n'
              '1. Tap the green "Live" button at the top\n'
              '2. Sign in to your account\n'
              '3. Your posts will be saved and shared with the community\n\n'
              'Demo posts are for preview only and won\'t be saved.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text(tr('OK')),
              ),
            ],
          ),
        );
      }
      return;
    }

    // Check if user is authenticated (only in Live Mode)
    final currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser == null) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.warning_amber, color: Colors.white),
                const SizedBox(width: 12),
                Expanded(child: Text(tr('Please sign in to create posts'))),
              ],
            ),
            backgroundColor: Colors.orange.shade700,
            duration: const Duration(seconds: 3),
            action: SnackBarAction(
              label: tr('Sign In'),
              textColor: Colors.white,
              onPressed: () {
                // Navigate to login screen if available
                Navigator.pop(context);
              },
            ),
          ),
        );
      }
      return;
    }

    setState(() => _isPosting = true);

    try {
      debugPrint('🌱 Starting post creation...');

      // Upload media files
      List<String> mediaUrls = [];
      if (_selectedMedia.isNotEmpty) {
        debugPrint('📸 Uploading ${_selectedMedia.length} media file(s)...');
        for (var media in _selectedMedia) {
          try {
            final url = await _communityService.uploadImage(
              imageFile: File(media.path),
              folder: _mediaType == 'video' ? 'videos' : 'posts',
              userId: widget.userId,
            );
            mediaUrls.add(url);
            debugPrint('✅ Media uploaded: $url');
          } catch (uploadError) {
            debugPrint('❌ Error uploading media: $uploadError');
            // Continue with other media files
          }
        }
      }

      // Create post using service with retry logic
      debugPrint('💾 Saving post to Firestore...');
      final now = DateTime.now();
      final postId = await _communityService.sendPost(
        author: widget.userName,
        content: content,
        userId: widget.userId,
        imageUrl: mediaUrls.isNotEmpty ? mediaUrls.first : null,
        mediaUrls: mediaUrls.isNotEmpty ? mediaUrls : null,
        mediaType: _mediaType,
        replyPreference: widget.replyPreference,
      );

      debugPrint('✅ Post created successfully: $postId');

      // Notify parent to schedule AI response with imageUrl
      final imageUrl = mediaUrls.isNotEmpty ? mediaUrls.first : null;
      widget.onPostCreated(
        postId,
        content,
        mediaUrls.isNotEmpty,
        now,
        imageUrl,
      );

      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.check_circle, color: Colors.white),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    widget.replyPreference == 'user'
                        ? tr(
                            '✅ Post shared! AI will reply if no response in 2 minutes',
                          )
                        : tr('✅ Post shared! AI will reply in 30 seconds'),
                  ),
                ),
              ],
            ),
            backgroundColor: Colors.green,
            duration: const Duration(seconds: 4),
          ),
        );
      }
    } catch (e) {
      debugPrint('❌ Error creating post: $e');
      if (mounted) {
        setState(() => _isPosting = false);

        String errorMessage;
        if (e.toString().contains('permission') ||
            e.toString().contains('denied') ||
            e.toString().contains('Access denied')) {
          errorMessage = tr(
            'Permission denied. Please sign in to create posts.',
          );
        } else if (e.toString().contains('internet') ||
            e.toString().contains('connection') ||
            e.toString().contains('unavailable')) {
          errorMessage = tr(
            'No internet connection. Please check your connection and try again.',
          );
        } else {
          errorMessage = tr('Error creating post. Please try again.');
        }

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.error_outline, color: Colors.white),
                const SizedBox(width: 12),
                Expanded(child: Text(errorMessage)),
              ],
            ),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 5),
            action: SnackBarAction(
              label: tr('Dismiss'),
              textColor: Colors.white,
              onPressed: () {},
            ),
          ),
        );
      }
    }
  }
}
