import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_generative_ai/google_generative_ai.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'dart:async';
import 'package:url_launcher/url_launcher.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '/services/translation/translation_mixin.dart';
import '/config/api_keys.dart';
import '/services/config.dart';

/// Recipe Garden Screen
/// "Grow what you cook" - Recipe-based planting with meal planning,
/// ingredient-to-plant mapping, seasonal recipes, and shopping list generation
class RecipeGardenScreen extends StatefulWidget {
  const RecipeGardenScreen({super.key});

  @override
  State<RecipeGardenScreen> createState() => _RecipeGardenScreenState();
}

class _RecipeGardenScreenState extends State<RecipeGardenScreen>
    with SingleTickerProviderStateMixin, TranslationMixin {
  late TabController _tabController;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  String? _userId; // Real-time user ID from Firebase Auth

  List<Map<String, dynamic>> _myPlants = [];
  List<Map<String, dynamic>> _savedRecipes = [];
  List<Map<String, dynamic>> _mealPlan = [];
  List<Map<String, dynamic>> _communityRecipes = [];
  List<Map<String, dynamic>> _aiRecipeSuggestions = [];
  List<Map<String, dynamic>> _youtubeVideos = [];
  List<Map<String, dynamic>> _gardeningVideos = [];
  Map<String, dynamic> _recipeStats = {};
  Map<String, dynamic> _aiRecipeDetails = {};
  bool _loading = true;
  bool _loadingAI = false;
  bool _loadingVideos = false;
  bool _loadingGardeningVideos = false;
  bool _loadingRecipeDetails = false;
  String _selectedSeason = 'All';

  // Stream subscriptions for real-time updates
  final List<StreamSubscription> _streamSubscriptions = [];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _loadPlantsFromLocalStorage(); // Load plants from local storage immediately
    _loadCurrentUser();
    _setupAuthListener();
    _setupRealtimeStreams();
    _loadAIRecipeSuggestions();
  }

  @override
  void dispose() {
    _tabController.dispose();
    for (var subscription in _streamSubscriptions) {
      subscription.cancel();
    }
    super.dispose();
  }

  /// Load current user from Firebase Auth
  void _loadCurrentUser() {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      setState(() {
        _userId = user.uid;
        _loading = false;
      });
    } else {
      setState(() => _loading = false);
      debugPrint('⚠️ No authenticated user found');
    }
  }

  /// Listen for auth state changes
  void _setupAuthListener() {
    FirebaseAuth.instance.authStateChanges().listen((user) {
      if (mounted) {
        setState(() {
          _userId = user?.uid;
          if (user != null) {
            // Reload data when user logs in
            _setupRealtimeStreams();
            _loadAIRecipeSuggestions();
          }
        });
      }
    });
  }

  /// Load AI-powered recipe suggestions based on user's garden
  Future<void> _loadAIRecipeSuggestions() async {
    if (_loadingAI || _userId == null) return;

    setState(() => _loadingAI = true);

    try {
      final apiKey = ApiKeys.gemini;
      // Try Gemini 3 first, fallback to Gemini 2.0
      GenerativeModel model;
      try {
        model = GenerativeModel(
          model: 'gemini-3-pro-preview', // NEW: Gemini 3 (Nov 18, 2025)
          apiKey: apiKey,
        );
      } catch (e) {
        debugPrint('Gemini 3 not available, using Gemini 2.0: $e');
        model = GenerativeModel(model: 'gemini-2.0-flash-exp', apiKey: apiKey);
      }

      // Get user's plants for context
      final plantsSnapshot = await _firestore
          .collection('my_garden_plants')
          .where('userId', isEqualTo: _userId!)
          .get();

      final plantNames = plantsSnapshot.docs
          .map((doc) => doc.data()['name']?.toString() ?? '')
          .where((name) => name.isNotEmpty)
          .toList();

      // Get language instruction
      String languageInstruction = '';
      try {
        final prefs = await SharedPreferences.getInstance();
        final userLanguage = prefs.getString('selected_language') ?? 'en';
        if (userLanguage != 'en') {
          final languageNames = {
            'en': 'English',
            'hi': 'Hindi',
            'kn': 'Kannada',
            'te': 'Telugu',
            'ta': 'Tamil',
          };
          final userLanguageName = languageNames[userLanguage] ?? 'English';
          languageInstruction =
              '\n\nIMPORTANT: Respond in $userLanguageName language only. Provide all recipe names, descriptions, and tips in $userLanguageName. Keep JSON keys in English.\n';
        }
      } catch (e) {
        // Continue without language preference
      }

      // Build AI prompt
      final prompt =
          '''
You are a culinary garden expert. Based on these plants available in the user's garden:
${plantNames.isEmpty ? "No plants yet - suggest recipes to motivate planting" : plantNames.join(', ')}

Current season: $_selectedSeason$languageInstruction

Generate 5 creative, delicious recipe suggestions that:
1. Use ingredients that can be grown at home
2. Are seasonal and practical
3. Include difficulty level (Easy/Medium/Hard)
4. Include estimated cook time
5. List specific ingredients needed from the garden

Return ONLY a valid JSON array with this exact structure:
[
  {
    "name": "Recipe Name",
    "ingredients": ["ingredient1", "ingredient2", "ingredient3"],
    "season": "Spring/Summer/Fall/Winter/All",
    "difficulty": "Easy/Medium/Hard",
    "cookTime": "XX min",
    "description": "Brief description of the dish",
    "aiReason": "Why this recipe is perfect for your garden"
  }
]

Respond ONLY with the JSON array, no additional text.
''';

      final response = await model.generateContent([Content.text(prompt)]);
      final responseText = response.text ?? '';

      // Parse AI response
      final jsonMatch = RegExp(r'\[[\s\S]*\]').firstMatch(responseText);
      if (jsonMatch != null) {
        final jsonStr = jsonMatch.group(0)!;
        final suggestions = json.decode(jsonStr) as List;

        if (mounted) {
          setState(() {
            _aiRecipeSuggestions = suggestions.cast<Map<String, dynamic>>();
            _loadingAI = false;
          });

          debugPrint(
            '✅ Loaded ${_aiRecipeSuggestions.length} AI recipe suggestions',
          );
        }
      }
    } catch (e) {
      debugPrint('❌ Error loading AI suggestions: $e');
      if (mounted) {
        setState(() => _loadingAI = false);
      }
    }
  }

  /// Generate AI-powered recipe details with cooking guide
  Future<Map<String, dynamic>> _generateAIRecipeDetails(
    Map<String, dynamic> recipe,
  ) async {
    if (!mounted) return {};

    setState(() => _loadingRecipeDetails = true);

    try {
      final apiKey = ApiKeys.gemini;
      // Try Gemini 3 first, fallback to Gemini 2.0
      String modelName = 'gemini-3-pro-preview'; // NEW: Gemini 3 (Nov 18, 2025)
      GenerativeModel model;
      try {
        model = GenerativeModel(
          model: modelName,
          apiKey: apiKey,
          generationConfig: GenerationConfig(
            temperature: 0.8,
            topK: 40,
            topP: 0.95,
            maxOutputTokens: 2048, // Reduced from 3072 for faster response
          ),
        );
      } catch (e) {
        debugPrint('Gemini 3 not available, using Gemini 2.0: $e');
        model = GenerativeModel(
          model: 'gemini-2.0-flash-exp',
          apiKey: apiKey,
          generationConfig: GenerationConfig(
            temperature: 0.8,
            topK: 40,
            topP: 0.95,
            maxOutputTokens: 2048,
          ),
        );
      }

      final recipeName = recipe['name'] ?? 'Recipe';
      final ingredients = recipe['ingredients'] as List? ?? [];
      final difficulty = recipe['difficulty'] ?? 'Medium';
      final cookTime = recipe['cookTime'] ?? '30 min';

      // Get language instruction
      String languageInstruction = '';
      try {
        final prefs = await SharedPreferences.getInstance();
        final userLanguage = prefs.getString('selected_language') ?? 'en';
        if (userLanguage != 'en') {
          final languageNames = {
            'en': 'English',
            'hi': 'Hindi',
            'kn': 'Kannada',
            'te': 'Telugu',
            'ta': 'Tamil',
          };
          final userLanguageName = languageNames[userLanguage] ?? 'English';
          languageInstruction =
              '\n\nIMPORTANT: Respond in $userLanguageName language. Provide all instructions, tips, and descriptions in $userLanguageName. Keep JSON keys in English.\n';
        }
      } catch (e) {
        // Continue without language preference
      }

      // Simplified prompt for faster generation
      final prompt =
          '''
You are a professional chef. Generate a concise cooking guide for: $recipeName$languageInstruction

Ingredients: ${ingredients.join(', ')}
Difficulty: $difficulty | Cook Time: $cookTime

Return ONLY valid JSON with:
{
  "fullIngredients": [{"name": "ingredient", "amount": "quantity", "notes": "prep notes"}],
  "cookingSteps": [{"step": 1, "instruction": "brief step", "time": "X min", "tip": "quick tip"}],
  "nutritionInfo": {"calories": "approx", "protein": "g", "carbs": "g", "benefits": ["benefit"]},
  "chefTips": ["tip 1", "tip 2"],
  "variations": ["variation"],
  "pairingIdeas": ["pairing"],
  "gardeningGuide": {"difficulty": "Easy", "seasonToPlant": "season", "growingTips": ["tip"], "harvestTime": "time", "careInstructions": "care"},
  "storageInstructions": "storage",
  "servingSize": "servings",
  "prepTime": "X min"
}
''';

      final response = await model
          .generateContent([Content.text(prompt)])
          .timeout(
            const Duration(seconds: 15),
            onTimeout: () =>
                throw TimeoutException('AI recipe generation timed out'),
          );

      final responseText = response.text ?? '';

      final jsonMatch = RegExp(r'\{[\s\S]*\}').firstMatch(responseText);
      if (jsonMatch != null) {
        final jsonStr = jsonMatch.group(0)!;
        final details = json.decode(jsonStr) as Map<String, dynamic>;

        if (mounted) {
          setState(() {
            _aiRecipeDetails = details;
            _loadingRecipeDetails = false;
          });
        }

        debugPrint('✅ Generated AI recipe details for $recipeName');
        return details;
      }

      debugPrint('⚠️ No valid JSON in AI response');
      if (mounted) {
        setState(() {
          _aiRecipeDetails = {};
          _loadingRecipeDetails = false;
        });
      }
      return {};
    } catch (e) {
      debugPrint('❌ Error generating recipe details: $e');
      if (mounted) {
        setState(() {
          _aiRecipeDetails = {};
          _loadingRecipeDetails = false;
        });
      }
      return {};
    }
  }

  /// Search YouTube for cooking videos
  Future<void> _searchYouTubeVideos(String recipeName) async {
    if (!mounted) return;

    setState(() => _loadingVideos = true);

    try {
      final apiKey = AppConfig.youtubeApiKey;
      final searchQuery = Uri.encodeComponent(
        '$recipeName recipe cooking tutorial',
      );
      final url =
          'https://www.googleapis.com/youtube/v3/search?'
          'part=snippet&'
          'maxResults=4&' // Reduced from 6 to 4 for faster loading
          'q=$searchQuery&'
          'type=video&'
          'videoCategoryId=26&' // Howto & Style category
          'key=$apiKey';

      final response = await http
          .get(Uri.parse(url))
          .timeout(
            const Duration(seconds: 10),
            onTimeout: () {
              throw TimeoutException('YouTube API request timed out');
            },
          );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final items = data['items'] as List? ?? [];

        if (mounted) {
          setState(() {
            _youtubeVideos = items
                .map((item) {
                  try {
                    return {
                      'videoId': item['id']['videoId'],
                      'title': item['snippet']['title'],
                      'thumbnail':
                          item['snippet']['thumbnails']['medium']['url'],
                      'channelTitle': item['snippet']['channelTitle'],
                      'description': item['snippet']['description'],
                    };
                  } catch (e) {
                    return null;
                  }
                })
                .where((item) => item != null)
                .toList()
                .cast<Map<String, dynamic>>();
            _loadingVideos = false;
          });

          debugPrint(
            '✅ Found ${_youtubeVideos.length} cooking videos for $recipeName',
          );
        }
      } else {
        throw Exception('YouTube API returned status ${response.statusCode}');
      }
    } catch (e) {
      debugPrint('❌ Error searching YouTube videos: $e');
      if (mounted) {
        setState(() {
          _youtubeVideos = [];
          _loadingVideos = false;
        });
      }
    }
  }

  /// Search YouTube for gardening videos
  Future<void> _searchGardeningVideos(List<dynamic> ingredients) async {
    if (!mounted) return;

    setState(() => _loadingGardeningVideos = true);

    try {
      final apiKey = AppConfig.youtubeApiKey;
      final searchQuery = Uri.encodeComponent(
        'how to grow ${ingredients.take(3).join(" ")} home garden guide',
      );
      final url =
          'https://www.googleapis.com/youtube/v3/search?'
          'part=snippet&'
          'maxResults=4&'
          'q=$searchQuery&'
          'type=video&'
          'videoCategoryId=26&'
          'key=$apiKey';

      final response = await http
          .get(Uri.parse(url))
          .timeout(
            const Duration(seconds: 10),
            onTimeout: () =>
                throw TimeoutException('Gardening video search timed out'),
          );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final items = data['items'] as List? ?? [];

        if (mounted) {
          setState(() {
            _gardeningVideos = items
                .map((item) {
                  try {
                    return {
                      'videoId': item['id']['videoId'],
                      'title': item['snippet']['title'],
                      'thumbnail':
                          item['snippet']['thumbnails']['medium']['url'],
                      'channelTitle': item['snippet']['channelTitle'],
                      'description': item['snippet']['description'],
                    };
                  } catch (e) {
                    debugPrint('⚠️ Malformed gardening video item: $e');
                    return null;
                  }
                })
                .where((item) => item != null)
                .toList()
                .cast<Map<String, dynamic>>();
            _loadingGardeningVideos = false;
          });

          debugPrint('✅ Loaded ${_gardeningVideos.length} gardening videos');
        }
      } else {
        debugPrint(
          '⚠️ Gardening video search failed with status ${response.statusCode}',
        );
        if (mounted) {
          setState(() {
            _gardeningVideos = [];
            _loadingGardeningVideos = false;
          });
        }
      }
    } catch (e) {
      debugPrint('❌ Error searching gardening videos: $e');
      if (mounted) {
        setState(() {
          _gardeningVideos = [];
          _loadingGardeningVideos = false;
        });
      }
    }
  }

  /// Open YouTube video
  Future<void> _openYouTubeVideo(String videoId) async {
    final url = Uri.parse('https://www.youtube.com/watch?v=$videoId');
    if (await canLaunchUrl(url)) {
      await launchUrl(url, mode: LaunchMode.externalApplication);
    }
  }

  /// Load plants from local storage (fallback when Firebase fails)
  Future<void> _loadPlantsFromLocalStorage() async {
    try {
      final sp = await SharedPreferences.getInstance();
      const localStorageKey = 'my_garden_plants_local';
      final plantsJson = sp.getString(localStorageKey);

      if (plantsJson != null && plantsJson.isNotEmpty) {
        final List<dynamic> decoded = jsonDecode(plantsJson);
        if (mounted) {
          setState(() {
            _myPlants = decoded
                .map((item) => Map<String, dynamic>.from(item))
                .toList();
            _loading = false;
          });
          debugPrint(
            '🌱 Recipe Garden: Loaded ${_myPlants.length} plants from local storage',
          );
        }
      } else {
        debugPrint('ℹ️ Recipe Garden: No plants in local storage');
        if (mounted) {
          setState(() {
            _myPlants = [];
            _loading = false;
          });
        }
      }
    } catch (e) {
      debugPrint('⚠️ Error loading plants from local storage: $e');
      if (mounted) {
        setState(() {
          _myPlants = [];
          _loading = false;
        });
      }
    }
  }

  /// Setup real-time Firestore listeners for all data
  void _setupRealtimeStreams() {
    setState(() => _loading = true);

    // Cancel existing subscriptions
    for (var subscription in _streamSubscriptions) {
      subscription.cancel();
    }
    _streamSubscriptions.clear();

    // 1. Listen to user's plants from My Garden (NO userId filter - matches My Garden Enhanced)
    _streamSubscriptions.add(
      _firestore
          .collection('my_garden_plants')
          .orderBy('createdAt', descending: true)
          .limit(100)
          .snapshots()
          .listen(
            (snapshot) {
              if (mounted) {
                setState(() {
                  _myPlants = snapshot.docs
                      .map((doc) => {'id': doc.id, ...doc.data()})
                      .toList();
                  _loading = false;
                });
                debugPrint(
                  '🌱 Recipe Garden: Loaded ${_myPlants.length} plants from Firebase',
                );
              }
            },
            onError: (error) {
              debugPrint('⚠️ Firebase plants error: $error');
              // Fallback to local storage
              _loadPlantsFromLocalStorage();
            },
          ),
    );

    // 2. Listen to user's saved recipes
    _streamSubscriptions.add(
      _firestore
          .collection('gardeners')
          .doc(_userId!)
          .collection('recipe_garden_recipes')
          .orderBy('createdAt', descending: true)
          .snapshots()
          .listen((snapshot) {
            if (mounted) {
              setState(() {
                _savedRecipes = snapshot.docs
                    .map((doc) => {'id': doc.id, ...doc.data()})
                    .toList();
                _loading = false; // Set loading to false as data arrives
              });
              debugPrint('📖 Loaded ${_savedRecipes.length} saved recipes');
            }
          }),
    );

    // 3. Listen to user's meal plan
    _streamSubscriptions.add(
      _firestore
          .collection('gardeners')
          .doc(_userId!)
          .collection('recipe_garden_meal_plan')
          .orderBy('day')
          .snapshots()
          .listen((snapshot) {
            if (mounted) {
              setState(() {
                _mealPlan = snapshot.docs
                    .map((doc) => {'id': doc.id, ...doc.data()})
                    .toList();
                _loading = false; // Set loading to false as data arrives
              });
              debugPrint('📅 Loaded ${_mealPlan.length} meal plans');
            }
          }),
    );

    // 4. Listen to community recipes (public recipes from all users)
    _streamSubscriptions.add(
      _firestore
          .collection('recipe_garden_community')
          .orderBy('likes', descending: true)
          .limit(50)
          .snapshots()
          .listen((snapshot) {
            if (mounted) {
              setState(() {
                _communityRecipes = snapshot.docs
                    .map((doc) => {'id': doc.id, ...doc.data()})
                    .toList();
                _loading = false; // Set loading to false as data arrives
              });
              debugPrint(
                '👥 Loaded ${_communityRecipes.length} community recipes',
              );
            }
          }),
    );

    // 5. Listen to recipe statistics
    _streamSubscriptions.add(
      _firestore
          .collection('recipe_garden_statistics')
          .doc(_userId!)
          .snapshots()
          .listen((snapshot) {
            if (snapshot.exists && mounted) {
              setState(() {
                _recipeStats = snapshot.data() ?? {};
                _loading = false; // Set loading to false as data arrives
              });
            }
          }),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F9F5),
      body: CustomScrollView(
        slivers: [
          _buildAppBar(),
          SliverToBoxAdapter(child: _buildSeasonFilter()),
          if (_aiRecipeSuggestions.isNotEmpty)
            SliverToBoxAdapter(child: _buildAISuggestionsBanner()),
          SliverToBoxAdapter(child: _buildTabBar()),
          _buildTabContent(),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showAddRecipeDialog(),
        backgroundColor: const Color(0xFFFF6F00),
        icon: const Icon(Icons.restaurant_menu),
        label: const Text('Add Recipe'),
      ),
    );
  }

  /// Build AI Suggestions Banner
  Widget _buildAISuggestionsBanner() {
    return Container(
      margin: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF7B1FA2), Color(0xFF9C27B0)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.purple.withValues(alpha: 0.3),
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.auto_awesome,
                    color: Colors.white,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        tr('AI Recipe Suggestions'),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        tr('Personalized recipes based on your garden'),
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: _loadAIRecipeSuggestions,
                  icon: const Icon(Icons.refresh, color: Colors.white),
                  tooltip: tr('Refresh Suggestions'),
                ),
              ],
            ),
          ),
          SizedBox(
            height: 180,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.only(left: 16, right: 16, bottom: 16),
              itemCount: _aiRecipeSuggestions.length,
              itemBuilder: (context, index) {
                final suggestion = _aiRecipeSuggestions[index];
                return _buildAISuggestionCard(suggestion);
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAISuggestionCard(Map<String, dynamic> suggestion) {
    return Container(
      width: 280,
      margin: const EdgeInsets.only(right: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => _showAIRecipeDialog(suggestion),
          borderRadius: BorderRadius.circular(12),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        suggestion['name'] ?? '',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: _getDifficultyColor(
                          suggestion['difficulty'] ?? 'Medium',
                        ).withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        suggestion['difficulty'] ?? 'Medium',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          color: _getDifficultyColor(
                            suggestion['difficulty'] ?? 'Medium',
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  suggestion['description'] ?? '',
                  style: const TextStyle(fontSize: 11, color: Colors.grey),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const Spacer(),
                Row(
                  children: [
                    Icon(Icons.timer, size: 14, color: Colors.orange.shade700),
                    const SizedBox(width: 4),
                    Text(
                      suggestion['cookTime'] ?? '',
                      style: const TextStyle(fontSize: 11),
                    ),
                    const Spacer(),
                    ElevatedButton(
                      onPressed: () => _addAISuggestionToRecipes(suggestion),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF7B1FA2),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        minimumSize: Size.zero,
                      ),
                      child: const Text('Add', style: TextStyle(fontSize: 11)),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildAppBar() {
    return SliverAppBar(
      expandedHeight: 140,
      floating: false,
      pinned: true,
      backgroundColor: const Color(0xFFFF6F00),
      flexibleSpace: FlexibleSpaceBar(
        title: Text(
          tr('🍽️ Recipe Garden'),
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
        background: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFFFF6F00), Color(0xFFE65100)],
            ),
          ),
          child: Stack(
            children: [
              Positioned(
                right: -30,
                bottom: -30,
                child: Icon(
                  Icons.restaurant,
                  size: 140,
                  color: Colors.white.withValues(alpha: 0.1),
                ),
              ),
              Positioned(
                left: 16,
                bottom: 50,
                child: Text(
                  tr('Grow What You Cook'),
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 14,
                    fontWeight: FontWeight.w400,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSeasonFilter() {
    final totalRecipes = _recipeStats['totalRecipes'] ?? 0;
    final mealsPlanned = _recipeStats['totalMealsPlanned'] ?? 0;
    final recipesInGarden = _recipeStats['recipesAddedToGarden'] ?? 0;

    return Column(
      children: [
        // Statistics Row
        Container(
          padding: const EdgeInsets.all(16),
          color: Colors.white,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildStatItem(
                Icons.restaurant_menu,
                '$totalRecipes',
                tr('Recipes'),
              ),
              _buildStatItem(
                Icons.calendar_today,
                '$mealsPlanned',
                tr('Planned'),
              ),
              _buildStatItem(Icons.eco, '$recipesInGarden', tr('In Garden')),
            ],
          ),
        ),
        const Divider(height: 1),
        // Season Filter
        Container(
          padding: const EdgeInsets.all(16),
          color: Colors.white,
          child: Row(
            children: [
              const Icon(Icons.wb_sunny, color: Color(0xFFFF6F00), size: 20),
              const SizedBox(width: 12),
              Text(
                tr('Season:'),
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _buildSeasonChip(tr('All')),
                      _buildSeasonChip(tr('Spring')),
                      _buildSeasonChip(tr('Summer')),
                      _buildSeasonChip(tr('Fall')),
                      _buildSeasonChip(tr('Winter')),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildStatItem(IconData icon, String value, String label) {
    return Column(
      children: [
        Icon(icon, color: const Color(0xFFFF6F00), size: 24),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: Color(0xFF2E7D32),
          ),
        ),
        Text(label, style: const TextStyle(fontSize: 12, color: Colors.grey)),
      ],
    );
  }

  Widget _buildSeasonChip(String season) {
    final isSelected = _selectedSeason == season;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: FilterChip(
        label: Text(season),
        selected: isSelected,
        onSelected: (selected) {
          setState(() => _selectedSeason = season);
        },
        selectedColor: const Color(0xFFFF6F00),
        checkmarkColor: Colors.white,
        labelStyle: TextStyle(
          color: isSelected ? Colors.white : Colors.black87,
          fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
        ),
      ),
    );
  }

  Widget _buildTabBar() {
    return Container(
      color: Colors.white,
      child: TabBar(
        controller: _tabController,
        labelColor: const Color(0xFFFF6F00),
        unselectedLabelColor: Colors.grey,
        indicatorColor: const Color(0xFFFF6F00),
        tabs: [
          Tab(icon: const Icon(Icons.menu_book), text: tr('Recipes')),
          Tab(icon: const Icon(Icons.calendar_today), text: tr('Meal Plan')),
          Tab(icon: const Icon(Icons.eco), text: tr('My Garden')),
        ],
      ),
    );
  }

  Widget _buildTabContent() {
    if (_loading) {
      return const SliverFillRemaining(
        child: Center(
          child: CircularProgressIndicator(color: Color(0xFFFF6F00)),
        ),
      );
    }

    return SliverFillRemaining(
      child: TabBarView(
        controller: _tabController,
        children: [
          _buildRecipesTab(),
          _buildMealPlanTab(),
          _buildMyGardenTab(),
        ],
      ),
    );
  }

  // RECIPES TAB
  Widget _buildRecipesTab() {
    final recipes = _getRecipesForSeason();

    if (recipes.isEmpty) {
      return _buildEmptyState(
        tr('No Recipes Found'),
        tr('Add recipes to plan your garden around your favorite meals'),
        Icons.restaurant_menu,
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: recipes.length,
      itemBuilder: (context, i) => _buildRecipeCard(recipes[i], i),
    );
  }

  Widget _buildRecipeCard(Map<String, dynamic> recipe, int index) {
    final name = recipe['name'] ?? 'Untitled Recipe';
    final ingredients = recipe['ingredients'] as List? ?? [];
    final season = recipe['season'] ?? 'All';
    final difficulty = recipe['difficulty'] ?? 'Medium';
    final cookTime = recipe['cookTime'] ?? '30 min';
    final savedInGarden = recipe['savedInGarden'] ?? false;
    final likes = recipe['likes'] ?? 0;
    final timesCooked = recipe['timesCooked'] ?? 0;
    final isCommunityRecipe = recipe['communityRecipe'] == true;

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      elevation: 2,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Recipe Header with Image placeholder
          Container(
            height: 140,
            decoration: BoxDecoration(
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(16),
              ),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  const Color(0xFFFF6F00).withValues(alpha: 0.7),
                  const Color(0xFFE65100).withValues(alpha: 0.9),
                ],
              ),
            ),
            child: Stack(
              children: [
                Center(
                  child: Icon(
                    Icons.restaurant,
                    size: 60,
                    color: Colors.white.withValues(alpha: 0.5),
                  ),
                ),
                Positioned(
                  top: 8,
                  right: 8,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          _getSeasonIcon(season),
                          size: 14,
                          color: const Color(0xFFFF6F00),
                        ),
                        const SizedBox(width: 4),
                        Text(
                          season,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                if (isCommunityRecipe)
                  Positioned(
                    top: 8,
                    left: 8,
                    child: Chip(
                      label: Text(
                        tr('Community'),
                        style: const TextStyle(fontSize: 10),
                      ),
                      backgroundColor: Colors.orange,
                      labelStyle: const TextStyle(color: Colors.white),
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                    ),
                  ),
              ],
            ),
          ),

          // Recipe Content
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),

                // Recipe Meta
                Row(
                  children: [
                    _buildRecipeMetaChip(Icons.timer, cookTime, Colors.blue),
                    const SizedBox(width: 8),
                    _buildRecipeMetaChip(
                      Icons.bar_chart,
                      difficulty,
                      _getDifficultyColor(difficulty),
                    ),
                    if (likes > 0) ...[
                      const SizedBox(width: 8),
                      _buildRecipeMetaChip(
                        Icons.favorite,
                        '$likes',
                        Colors.red,
                      ),
                    ],
                    if (timesCooked > 0) ...[
                      const SizedBox(width: 8),
                      _buildRecipeMetaChip(
                        Icons.restaurant_menu,
                        '$timesCooked',
                        Colors.green,
                      ),
                    ],
                  ],
                ),

                const SizedBox(height: 12),
                const Divider(),

                // Ingredients
                Text(
                  tr('Ingredients from garden:'),
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF2E7D32),
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: ingredients
                      .map(
                        (ing) => Chip(
                          label: Text(
                            ing.toString(),
                            style: const TextStyle(fontSize: 12),
                          ),
                          backgroundColor: _hasIngredient(ing.toString())
                              ? Colors.green.shade50
                              : Colors.grey.shade100,
                          avatar: Icon(
                            _hasIngredient(ing.toString())
                                ? Icons.check_circle
                                : Icons.circle_outlined,
                            size: 16,
                            color: _hasIngredient(ing.toString())
                                ? Colors.green
                                : Colors.grey,
                          ),
                        ),
                      )
                      .toList(),
                ),

                const SizedBox(height: 16),

                // Action Buttons
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    TextButton.icon(
                      onPressed: () => _viewRecipeDetails(recipe),
                      icon: const Icon(Icons.visibility),
                      label: Text(tr('View Recipe')),
                    ),
                    Row(
                      children: [
                        if (!savedInGarden)
                          ElevatedButton.icon(
                            onPressed: () => _addToGarden(index),
                            icon: const Icon(Icons.add, size: 18),
                            label: Text(tr('Add to Garden')),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF2E7D32),
                              foregroundColor: Colors.white,
                            ),
                          )
                        else
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.green.shade50,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: Colors.green),
                            ),
                            child: Row(
                              children: [
                                const Icon(
                                  Icons.check_circle,
                                  color: Colors.green,
                                  size: 16,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  tr('In Garden'),
                                  style: const TextStyle(
                                    color: Colors.green,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRecipeMetaChip(IconData icon, String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              color: color,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  // MEAL PLAN TAB
  Widget _buildMealPlanTab() {
    if (_mealPlan.isEmpty) {
      return _buildEmptyState(
        tr('No Meal Plan'),
        tr('Plan your weekly meals using ingredients from your garden'),
        Icons.calendar_today,
      );
    }

    // Group by day
    final groupedByDay = <String, List<Map<String, dynamic>>>{};
    for (final meal in _mealPlan) {
      final day = meal['day'] ?? 'Monday';
      if (!groupedByDay.containsKey(day)) {
        groupedByDay[day] = [];
      }
      groupedByDay[day]!.add(meal);
    }

    final days = [
      'Monday',
      'Tuesday',
      'Wednesday',
      'Thursday',
      'Friday',
      'Saturday',
      'Sunday',
    ];

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: days.length,
      itemBuilder: (context, i) {
        final day = days[i];
        final meals = groupedByDay[day] ?? [];

        return Card(
          margin: const EdgeInsets.only(bottom: 16),
          child: ExpansionTile(
            title: Text(
              day,
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
            ),
            subtitle: Text(
              tr(
                '{count} meal(s) planned',
              ).replaceAll('{count}', meals.length.toString()),
            ),
            leading: CircleAvatar(
              backgroundColor: const Color(0xFFFF6F00).withValues(alpha: 0.2),
              child: Text(
                day[0],
                style: const TextStyle(
                  color: Color(0xFFFF6F00),
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            children: [
              if (meals.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(
                    tr('No meals planned for this day'),
                    style: const TextStyle(color: Colors.grey),
                  ),
                )
              else
                ...meals.map(
                  (meal) => ListTile(
                    title: Text(meal['recipeName'] ?? ''),
                    subtitle: Text(meal['mealType'] ?? 'Lunch'),
                    leading: Icon(
                      _getMealIcon(meal['mealType'] ?? 'Lunch'),
                      color: const Color(0xFFFF6F00),
                    ),
                    trailing: IconButton(
                      icon: const Icon(Icons.delete, color: Colors.red),
                      onPressed: () => _removeMealPlan(meal),
                    ),
                  ),
                ),
              Padding(
                padding: const EdgeInsets.all(16),
                child: ElevatedButton.icon(
                  onPressed: () => _addMealToDay(day),
                  icon: const Icon(Icons.add),
                  label: Text(tr('Add Meal to {day}').replaceAll('{day}', day)),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFFF6F00),
                    foregroundColor: Colors.white,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  // MY GARDEN TAB
  Widget _buildMyGardenTab() {
    if (_myPlants.isEmpty) {
      return _buildEmptyState(
        tr('No Plants Yet'),
        tr('Add plants to your garden to use in your recipes'),
        Icons.eco,
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _myPlants.length,
      itemBuilder: (context, i) {
        final plant = _myPlants[i];
        final name = plant['name'] ?? 'Unknown';
        final type = plant['type'] ?? 'Vegetable';
        final status = plant['status'] ?? 'Growing';

        return Card(
          margin: const EdgeInsets.only(bottom: 12),
          child: ListTile(
            leading: CircleAvatar(
              backgroundColor: Colors.green.shade100,
              child: Text(
                name[0].toUpperCase(),
                style: const TextStyle(
                  color: Color(0xFF2E7D32),
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            title: Text(name),
            subtitle: Text('$type • $status'),
            trailing: Chip(
              label: Text(
                _canHarvest(status) ? 'Ready!' : 'Growing',
                style: const TextStyle(fontSize: 11),
              ),
              backgroundColor: _canHarvest(status)
                  ? Colors.green.shade100
                  : Colors.orange.shade100,
              avatar: Icon(
                _canHarvest(status)
                    ? Icons.check_circle
                    : Icons.hourglass_empty,
                size: 14,
                color: _canHarvest(status) ? Colors.green : Colors.orange,
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildEmptyState(String title, String subtitle, IconData icon) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 80, color: Colors.grey[300]),
            const SizedBox(height: 16),
            Text(
              title,
              style: TextStyle(fontSize: 18, color: Colors.grey[600]),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              subtitle,
              style: TextStyle(color: Colors.grey[500]),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  // HELPER METHODS
  List<Map<String, dynamic>> _getRecipesForSeason() {
    // Combine built-in database, user's saved recipes, and community recipes
    final allRecipes = <Map<String, dynamic>>[];

    // Add built-in recipes
    allRecipes.addAll(_recipeDatabase);

    // Add user's saved recipes
    allRecipes.addAll(_savedRecipes);

    // Add community recipes
    allRecipes.addAll(_communityRecipes);

    if (_selectedSeason == 'All') {
      return allRecipes;
    }

    return allRecipes.where((r) {
      final season = r['season'];
      return season == _selectedSeason || season == 'All';
    }).toList();
  }

  bool _hasIngredient(String ingredient) {
    return _myPlants.any(
      (p) => (p['name'] as String? ?? '').toLowerCase().contains(
        ingredient.toLowerCase(),
      ),
    );
  }

  bool _canHarvest(String status) {
    return status.toLowerCase().contains('ready') ||
        status.toLowerCase().contains('harvest');
  }

  IconData _getSeasonIcon(String season) {
    switch (season.toLowerCase()) {
      case 'spring':
        return Icons.local_florist;
      case 'summer':
        return Icons.wb_sunny;
      case 'fall':
        return Icons.park;
      case 'winter':
        return Icons.ac_unit;
      default:
        return Icons.calendar_today;
    }
  }

  IconData _getMealIcon(String mealType) {
    switch (mealType.toLowerCase()) {
      case 'breakfast':
        return Icons.free_breakfast;
      case 'lunch':
        return Icons.lunch_dining;
      case 'dinner':
        return Icons.dinner_dining;
      default:
        return Icons.restaurant;
    }
  }

  Color _getDifficultyColor(String difficulty) {
    switch (difficulty.toLowerCase()) {
      case 'easy':
        return Colors.green;
      case 'medium':
        return Colors.orange;
      case 'hard':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  // DIALOG METHODS
  void _showAddRecipeDialog() {
    final nameController = TextEditingController();
    final ingredientsController = TextEditingController();
    final cookTimeController = TextEditingController(text: '30 min');
    String selectedSeason = 'All';
    String selectedDifficulty = 'Medium';

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(tr('Add Custom Recipe')),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameController,
                  decoration: InputDecoration(
                    labelText: tr('Recipe Name'),
                    border: const OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: ingredientsController,
                  decoration: InputDecoration(
                    labelText: tr('Ingredients (comma-separated)'),
                    border: const OutlineInputBorder(),
                    hintText: tr('tomato, basil, onion'),
                  ),
                  maxLines: 3,
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  initialValue: selectedSeason,
                  decoration: InputDecoration(
                    labelText: tr('Season'),
                    border: const OutlineInputBorder(),
                  ),
                  items:
                      [
                            tr('All'),
                            tr('Spring'),
                            tr('Summer'),
                            tr('Fall'),
                            tr('Winter'),
                          ]
                          .map(
                            (s) => DropdownMenuItem(value: s, child: Text(s)),
                          )
                          .toList(),
                  onChanged: (val) {
                    setDialogState(() => selectedSeason = val ?? 'All');
                  },
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  initialValue: selectedDifficulty,
                  decoration: InputDecoration(
                    labelText: tr('Difficulty'),
                    border: const OutlineInputBorder(),
                  ),
                  items: [tr('Easy'), tr('Medium'), tr('Hard')]
                      .map((d) => DropdownMenuItem(value: d, child: Text(d)))
                      .toList(),
                  onChanged: (val) {
                    setDialogState(() => selectedDifficulty = val ?? 'Medium');
                  },
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: cookTimeController,
                  decoration: InputDecoration(
                    labelText: tr('Cook Time'),
                    border: const OutlineInputBorder(),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(tr('Cancel')),
            ),
            ElevatedButton(
              onPressed: () => _addCustomRecipe(
                nameController.text,
                ingredientsController.text,
                selectedSeason,
                selectedDifficulty,
                cookTimeController.text,
              ),
              child: Text(tr('Add')),
            ),
          ],
        ),
      ),
    );
  }

  // DATA OPERATIONS

  /// Show AI Recipe Suggestion Dialog
  void _showAIRecipeDialog(Map<String, dynamic> suggestion) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: Colors.purple.shade50,
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(
                Icons.auto_awesome,
                color: Color(0xFF7B1FA2),
                size: 20,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                suggestion['name'] ?? '',
                style: const TextStyle(fontSize: 18),
              ),
            ),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                suggestion['description'] ?? '',
                style: const TextStyle(fontSize: 14),
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.purple.shade50,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.purple.shade200),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(
                          Icons.lightbulb,
                          size: 16,
                          color: Color(0xFF7B1FA2),
                        ),
                        SizedBox(width: 8),
                        Text(
                          'AI Insight',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF7B1FA2),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      suggestion['aiReason'] ?? '',
                      style: const TextStyle(fontSize: 13),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Ingredients:',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: (suggestion['ingredients'] as List? ?? [])
                    .map(
                      (ing) => Chip(
                        label: Text(
                          ing.toString(),
                          style: const TextStyle(fontSize: 12),
                        ),
                        backgroundColor: Colors.green.shade50,
                        avatar: const Icon(
                          Icons.eco,
                          size: 14,
                          color: Colors.green,
                        ),
                      ),
                    )
                    .toList(),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  const Icon(Icons.timer, size: 16),
                  const SizedBox(width: 4),
                  Text(suggestion['cookTime'] ?? ''),
                  const SizedBox(width: 16),
                  const Icon(Icons.bar_chart, size: 16),
                  const SizedBox(width: 4),
                  Text(suggestion['difficulty'] ?? ''),
                ],
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(tr('Close')),
          ),
          ElevatedButton.icon(
            onPressed: () {
              Navigator.pop(context);
              _addAISuggestionToRecipes(suggestion);
            },
            icon: const Icon(Icons.add),
            label: Text(tr('Add to Recipes')),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF7B1FA2),
              foregroundColor: Colors.white,
            ),
          ),
        ],
      ),
    );
  }

  /// Add AI suggestion to user's saved recipes
  Future<void> _addAISuggestionToRecipes(
    Map<String, dynamic> suggestion,
  ) async {
    if (_userId == null) return;

    try {
      final recipe = {
        'name': suggestion['name'],
        'ingredients': suggestion['ingredients'],
        'season': suggestion['season'],
        'difficulty': suggestion['difficulty'],
        'cookTime': suggestion['cookTime'],
        'description': suggestion['description'],
        'savedInGarden': false,
        'custom': true,
        'aiGenerated': true,
        'aiReason': suggestion['aiReason'],
        'createdAt': FieldValue.serverTimestamp(),
        'userId': _userId!,
        'likes': 0,
        'timesCooked': 0,
      };

      await _firestore
          .collection('gardeners')
          .doc(_userId!)
          .collection('recipe_garden_recipes')
          .add(recipe);

      // Update statistics
      await _firestore
          .collection('gardeners')
          .doc(_userId!)
          .collection('recipe_garden_statistics')
          .doc('stats')
          .set({
            'totalRecipes': FieldValue.increment(1),
            'aiRecipes': FieldValue.increment(1),
            'lastUpdated': FieldValue.serverTimestamp(),
          }, SetOptions(merge: true));

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            tr(
              '{name} added to your recipes!',
            ).replaceAll('{name}', suggestion['name']),
          ),
          backgroundColor: const Color(0xFF7B1FA2),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            tr(
              'Error adding recipe: {error}',
            ).replaceAll('{error}', e.toString()),
          ),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _addCustomRecipe(
    String name,
    String ingredients,
    String season,
    String difficulty,
    String cookTime,
  ) async {
    if (name.isEmpty || ingredients.isEmpty || _userId == null) {
      return;
    }

    final ingredientsList = ingredients
        .split(',')
        .map((i) => i.trim())
        .where((i) => i.isNotEmpty)
        .toList();

    final recipe = {
      'name': name,
      'ingredients': ingredientsList,
      'season': season,
      'difficulty': difficulty,
      'cookTime': cookTime,
      'savedInGarden': false,
      'custom': true,
      'createdAt': FieldValue.serverTimestamp(),
      'userId': _userId!,
      'likes': 0,
      'timesCooked': 0,
    };

    try {
      // Save to user's recipes
      await _firestore
          .collection('gardeners')
          .doc(_userId!)
          .collection('recipe_garden_recipes')
          .add(recipe);

      // Update statistics
      await _firestore
          .collection('gardeners')
          .doc(_userId!)
          .collection('recipe_garden_statistics')
          .doc('stats')
          .set({
            'totalRecipes': FieldValue.increment(1),
            'customRecipes': FieldValue.increment(1),
            'lastUpdated': FieldValue.serverTimestamp(),
          }, SetOptions(merge: true));

      if (!mounted) return;
      Navigator.pop(context);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(tr('Recipe added successfully!')),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            tr(
              'Error adding recipe: {error}',
            ).replaceAll('{error}', e.toString()),
          ),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _addToGarden(int index) async {
    if (_userId == null) return;

    final recipes = _getRecipesForSeason();
    if (index >= recipes.length) return;

    final recipe = recipes[index];
    final recipeName = recipe['name'] ?? 'Unknown Recipe';
    final ingredients = recipe['ingredients'] as List? ?? [];

    try {
      // Mark recipe as added to garden in user's collection
      if (recipe['id'] != null) {
        await _firestore
            .collection('gardeners')
            .doc(_userId!)
            .collection('recipe_garden_recipes')
            .doc(recipe['id'])
            .update({
              'savedInGarden': true,
              'addedToGardenAt': FieldValue.serverTimestamp(),
            });
      }

      // Create planting suggestions for each ingredient
      for (final ingredient in ingredients) {
        await _firestore.collection('recipe_garden_planting_suggestions').add({
          'userId': _userId!,
          'recipeName': recipeName,
          'ingredient': ingredient,
          'status': 'suggested',
          'createdAt': FieldValue.serverTimestamp(),
        });
      }

      // Update statistics
      await _firestore
          .collection('recipe_garden_statistics')
          .doc(_userId!)
          .set({
            'recipesAddedToGarden': FieldValue.increment(1),
            'lastUpdated': FieldValue.serverTimestamp(),
          }, SetOptions(merge: true));

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            tr(
              '{recipeName} ingredients added to planting list!',
            ).replaceAll('{recipeName}', recipeName),
          ),
          backgroundColor: Colors.green,
          action: SnackBarAction(
            label: tr('View'),
            textColor: Colors.white,
            onPressed: () {
              _tabController.animateTo(2); // Go to My Garden tab
            },
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            tr(
              'Error adding to garden: {error}',
            ).replaceAll('{error}', e.toString()),
          ),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  void _viewRecipeDetails(Map<String, dynamic> recipe) {
    final recipeName = recipe['name'] ?? '';
    final isLiked =
        recipe['likedBy'] != null &&
        (recipe['likedBy'] as List).contains(_userId);
    final likes = recipe['likes'] ?? 0;
    final timesCooked = recipe['timesCooked'] ?? 0;
    final isCommunityRecipe = recipe['communityRecipe'] == true;
    final ingredients = recipe['ingredients'] as List? ?? [];

    // Reset state before loading
    setState(() {
      _youtubeVideos = [];
      _gardeningVideos = [];
      _aiRecipeDetails = {};
      _loadingVideos = false;
      _loadingGardeningVideos = false;
      _loadingRecipeDetails = false;
    });

    // Load content asynchronously in background (non-blocking)
    Future.microtask(() {
      if (mounted) {
        _searchYouTubeVideos(recipeName);
        _searchGardeningVideos(ingredients);
        _generateAIRecipeDetails(recipe);
      }
    });

    showDialog(
      context: context,
      builder: (context) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: Container(
          constraints: const BoxConstraints(maxWidth: 700, maxHeight: 800),
          child: Column(
            children: [
              // Header
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFFFF6F00), Color(0xFFE65100)],
                  ),
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(20),
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.restaurant_menu,
                        color: Colors.white,
                        size: 28,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            recipeName,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Row(
                            children: [
                              if (isCommunityRecipe)
                                Container(
                                  margin: const EdgeInsets.only(top: 4),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.orange,
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: const Text(
                                    'Community',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 10,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              const SizedBox(width: 8),
                              Text(
                                '${recipe['difficulty']} • ${recipe['cookTime']}',
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.9),
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.close, color: Colors.white),
                    ),
                  ],
                ),
              ),

              // Content
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Social Stats
                      Row(
                        children: [
                          _buildStatChip(
                            Icons.favorite,
                            '$likes',
                            'Likes',
                            Colors.red,
                          ),
                          const SizedBox(width: 12),
                          _buildStatChip(
                            Icons.restaurant_menu,
                            '$timesCooked',
                            'Cooked',
                            Colors.green,
                          ),
                          const SizedBox(width: 12),
                          _buildStatChip(
                            _getSeasonIcon(recipe['season']),
                            recipe['season'],
                            '',
                            Colors.blue,
                          ),
                        ],
                      ),

                      const SizedBox(height: 24),

                      // AI-Generated Content
                      if (_loadingRecipeDetails)
                        Center(
                          child: Column(
                            children: [
                              const CircularProgressIndicator(
                                color: Color(0xFFFF6F00),
                              ),
                              const SizedBox(height: 12),
                              Text(
                                tr('🤖 AI Chef is preparing your guide...'),
                                style: const TextStyle(
                                  color: Colors.grey,
                                  fontStyle: FontStyle.italic,
                                ),
                              ),
                            ],
                          ),
                        )
                      else if (_aiRecipeDetails.isNotEmpty)
                        _buildAIRecipeContent(_aiRecipeDetails)
                      else
                        _buildBasicRecipeContent(recipe),

                      const SizedBox(height: 24),

                      // Cooking Videos Section
                      _buildVideoSection(
                        tr('🎥 Cooking Tutorials'),
                        _youtubeVideos,
                        _loadingVideos,
                        Colors.red,
                      ),

                      const SizedBox(height: 24),

                      // Gardening Videos Section
                      _buildVideoSection(
                        tr('🌱 Growing Your Ingredients'),
                        _gardeningVideos,
                        _loadingGardeningVideos,
                        Colors.green,
                      ),
                    ],
                  ),
                ),
              ),

              // Action Buttons
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.grey[100],
                  borderRadius: const BorderRadius.vertical(
                    bottom: Radius.circular(20),
                  ),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _toggleLikeRecipe(recipe),
                        icon: Icon(
                          isLiked ? Icons.favorite : Icons.favorite_border,
                          color: Colors.red,
                        ),
                        label: Text(isLiked ? 'Liked' : 'Like'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.red,
                          side: const BorderSide(color: Colors.red),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () => _markAsCooked(recipe),
                        icon: const Icon(Icons.check_circle),
                        label: Text(tr('Mark Cooked')),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF00897B),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                        ),
                      ),
                    ),
                    if (!isCommunityRecipe && recipe['custom'] == true) ...[
                      const SizedBox(width: 12),
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: () => _shareToCommmunity(recipe),
                          icon: const Icon(Icons.share),
                          label: Text(tr('Share')),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.blue,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 12),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildYouTubeVideoCard(Map<String, dynamic> video) {
    return Container(
      width: 160,
      margin: const EdgeInsets.only(right: 8),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => _openYouTubeVideo(video['videoId'] ?? ''),
          borderRadius: BorderRadius.circular(8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Stack(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: Image.network(
                      video['thumbnail'] ?? '',
                      width: 160,
                      height: 90,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) {
                        return Container(
                          width: 160,
                          height: 90,
                          color: Colors.grey[300],
                          child: const Icon(
                            Icons.video_library,
                            color: Colors.grey,
                          ),
                        );
                      },
                    ),
                  ),
                  Positioned(
                    bottom: 4,
                    right: 4,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 4,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.black87,
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.play_arrow, color: Colors.white, size: 12),
                          SizedBox(width: 2),
                          Text(
                            'Watch',
                            style: TextStyle(color: Colors.white, fontSize: 10),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                video['title'] ?? '',
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Build stat chip for recipe details header
  Widget _buildStatChip(
    IconData icon,
    String value,
    String label,
    Color color,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: color),
          const SizedBox(width: 6),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                value,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: color,
                ),
              ),
              if (label.isNotEmpty)
                Text(
                  label,
                  style: TextStyle(fontSize: 10, color: Colors.grey[600]),
                ),
            ],
          ),
        ],
      ),
    );
  }

  /// Build AI-generated recipe content
  Widget _buildAIRecipeContent(Map<String, dynamic> aiDetails) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // AI Badge
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF7B1FA2), Color(0xFF9C27B0)],
            ),
            borderRadius: BorderRadius.circular(20),
          ),
          child: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.auto_awesome, color: Colors.white, size: 16),
              SizedBox(width: 6),
              Text(
                'AI-Generated Cooking Guide',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 20),

        // Ingredients Section
        _buildAISection(
          '📋 Ingredients',
          Colors.blue,
          Column(
            children:
                (aiDetails['fullIngredients'] as List?)
                    ?.map(
                      (ing) => Padding(
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(
                              Icons.check_circle,
                              size: 18,
                              color: Colors.green,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '${ing['amount']} ${ing['name']}',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  if (ing['notes'] != null)
                                    Text(
                                      ing['notes'],
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: Colors.grey[600],
                                        fontStyle: FontStyle.italic,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                    .toList() ??
                [],
          ),
        ),

        const SizedBox(height: 20),

        // Cooking Steps
        _buildAISection(
          '👨‍🍳 Cooking Steps',
          Colors.orange,
          Column(
            children:
                (aiDetails['cookingSteps'] as List?)
                    ?.map(
                      (step) => Container(
                        margin: const EdgeInsets.only(bottom: 16),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.orange[50],
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: Colors.orange[200]!),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(8),
                                  decoration: const BoxDecoration(
                                    color: Color(0xFFFF6F00),
                                    shape: BoxShape.circle,
                                  ),
                                  child: Text(
                                    '${step['step']}',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Text(
                                    step['instruction'],
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                                if (step['time'] != null)
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Row(
                                      children: [
                                        const Icon(
                                          Icons.timer,
                                          size: 14,
                                          color: Colors.orange,
                                        ),
                                        const SizedBox(width: 4),
                                        Text(
                                          step['time'],
                                          style: const TextStyle(fontSize: 12),
                                        ),
                                      ],
                                    ),
                                  ),
                              ],
                            ),
                            if (step['tip'] != null) ...[
                              const SizedBox(height: 8),
                              Container(
                                padding: const EdgeInsets.all(8),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Row(
                                  children: [
                                    const Icon(
                                      Icons.lightbulb,
                                      size: 14,
                                      color: Colors.amber,
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        '💡 ${step['tip']}',
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: Colors.grey[700],
                                          fontStyle: FontStyle.italic,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    )
                    .toList() ??
                [],
          ),
        ),

        const SizedBox(height: 20),

        // Nutrition Info
        if (aiDetails['nutritionInfo'] != null)
          _buildAISection(
            tr('🥗 Nutrition & Benefits'),
            Colors.green,
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _buildNutritionChip(
                      tr('Calories'),
                      aiDetails['nutritionInfo']['calories'],
                      Icons.local_fire_department,
                    ),
                    _buildNutritionChip(
                      tr('Protein'),
                      aiDetails['nutritionInfo']['protein'],
                      Icons.fitness_center,
                    ),
                    _buildNutritionChip(
                      tr('Carbs'),
                      aiDetails['nutritionInfo']['carbs'],
                      Icons.rice_bowl,
                    ),
                  ],
                ),
                if (aiDetails['nutritionInfo']['benefits'] != null) ...[
                  const SizedBox(height: 12),
                  Text(
                    tr('Health Benefits:'),
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  ...(aiDetails['nutritionInfo']['benefits'] as List).map(
                    (benefit) => Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.favorite,
                            size: 14,
                            color: Colors.red,
                          ),
                          const SizedBox(width: 8),
                          Expanded(child: Text(benefit)),
                        ],
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),

        const SizedBox(height: 20),

        // Chef Tips
        if (aiDetails['chefTips'] != null)
          _buildAISection(
            tr('👨‍🍳 Chef Tips'),
            Colors.purple,
            Column(
              children: (aiDetails['chefTips'] as List)
                  .map(
                    (tip) => Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.purple[50],
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.star, size: 18, color: Colors.amber),
                          const SizedBox(width: 10),
                          Expanded(child: Text(tip)),
                        ],
                      ),
                    ),
                  )
                  .toList(),
            ),
          ),

        const SizedBox(height: 20),

        // Gardening Guide
        if (aiDetails['gardeningGuide'] != null)
          _buildAISection(
            '🌱 Growing Your Ingredients',
            Colors.green,
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 8,
                  children: [
                    _buildInfoChip(
                      'Season',
                      aiDetails['gardeningGuide']['seasonToPlant'],
                    ),
                    _buildInfoChip(
                      'Difficulty',
                      aiDetails['gardeningGuide']['difficulty'],
                    ),
                    _buildInfoChip(
                      'Harvest',
                      aiDetails['gardeningGuide']['harvestTime'],
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  aiDetails['gardeningGuide']['careInstructions'] ?? '',
                  style: TextStyle(color: Colors.grey[700]),
                ),
                const SizedBox(height: 12),
                const Text(
                  'Growing Tips:',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                ...(aiDetails['gardeningGuide']['growingTips'] as List?)
                        ?.map(
                          (tip) => Padding(
                            padding: const EdgeInsets.symmetric(vertical: 4),
                            child: Row(
                              children: [
                                const Icon(
                                  Icons.eco,
                                  size: 14,
                                  color: Colors.green,
                                ),
                                const SizedBox(width: 8),
                                Expanded(child: Text(tip)),
                              ],
                            ),
                          ),
                        )
                        .toList() ??
                    [],
              ],
            ),
          ),
      ],
    );
  }

  /// Build basic recipe content (fallback)
  Widget _buildBasicRecipeContent(Map<String, dynamic> recipe) {
    final ingredients = recipe['ingredients'] as List? ?? [];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Ingredients:',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
        ),
        const SizedBox(height: 12),
        ...ingredients.map(
          (ing) => Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Row(
              children: [
                Icon(
                  _hasIngredient(ing.toString())
                      ? Icons.check_circle
                      : Icons.circle_outlined,
                  size: 18,
                  color: _hasIngredient(ing.toString())
                      ? Colors.green
                      : Colors.grey,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    ing.toString(),
                    style: const TextStyle(fontSize: 15),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  /// Build AI section with header
  Widget _buildAISection(String title, Color color, Widget content) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 4,
              height: 20,
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(width: 10),
            Text(
              title,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        content,
      ],
    );
  }

  /// Build nutrition chip
  Widget _buildNutritionChip(String label, String value, IconData icon) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.green[50],
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.green[200]!),
      ),
      child: Column(
        children: [
          Icon(icon, color: Colors.green[700], size: 20),
          const SizedBox(height: 4),
          Text(
            value,
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
          ),
          Text(label, style: TextStyle(fontSize: 11, color: Colors.grey[600])),
        ],
      ),
    );
  }

  /// Build info chip
  Widget _buildInfoChip(String label, String value) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.green[100],
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 10,
              color: Colors.grey[700],
              fontWeight: FontWeight.w600,
            ),
          ),
          Text(
            value,
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  /// Build video section
  Widget _buildVideoSection(
    String title,
    List<Map<String, dynamic>> videos,
    bool loading,
    Color color,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(Icons.video_library, color: color, size: 20),
            const SizedBox(width: 10),
            Text(
              title,
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
            const Spacer(),
            if (loading)
              const SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
          ],
        ),
        const SizedBox(height: 12),
        if (videos.isEmpty && !loading)
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.grey[100],
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Row(
              children: [
                Icon(Icons.info_outline, color: Colors.grey),
                SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'No videos found. Try again later!',
                    style: TextStyle(color: Colors.grey),
                  ),
                ),
              ],
            ),
          )
        else
          SizedBox(
            height: 140,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: videos.length,
              itemBuilder: (context, i) {
                final video = videos[i];
                return _buildYouTubeVideoCard(video);
              },
            ),
          ),
      ],
    );
  }

  Future<void> _toggleLikeRecipe(Map<String, dynamic> recipe) async {
    if (_userId == null) return;

    final recipeId = recipe['id'];
    if (recipeId == null) return;

    final isLiked =
        recipe['likedBy'] != null &&
        (recipe['likedBy'] as List).contains(_userId);

    try {
      if (isLiked) {
        // Unlike
        await _firestore
            .collection('recipe_garden_community')
            .doc(recipeId)
            .update({
              'likes': FieldValue.increment(-1),
              'likedBy': FieldValue.arrayRemove([_userId!]),
            });
      } else {
        // Like
        await _firestore
            .collection('recipe_garden_community')
            .doc(recipeId)
            .update({
              'likes': FieldValue.increment(1),
              'likedBy': FieldValue.arrayUnion([_userId!]),
            });
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(isLiked ? 'Recipe unliked' : 'Recipe liked!'),
          backgroundColor: isLiked ? Colors.grey : Colors.red,
          duration: const Duration(seconds: 1),
        ),
      );
    } catch (e) {
      // Error handling
    }
  }

  Future<void> _markAsCooked(Map<String, dynamic> recipe) async {
    if (_userId == null) return;

    final recipeId = recipe['id'];
    if (recipeId == null) return;

    try {
      // Increment times cooked
      await _firestore
          .collection('recipe_garden_community')
          .doc(recipeId)
          .update({'timesCooked': FieldValue.increment(1)});

      // Log in user's cooking history
      await _firestore.collection('recipe_garden_cooking_history').add({
        'userId': _userId!,
        'recipeName': recipe['name'],
        'recipeId': recipeId,
        'cookedAt': FieldValue.serverTimestamp(),
      });

      if (!mounted) return;
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(tr('Marked as cooked! 👨‍🍳')),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      // Error handling
    }
  }

  Future<void> _shareToCommmunity(Map<String, dynamic> recipe) async {
    if (_userId == null) return;

    try {
      // Add to community recipes
      await _firestore.collection('recipe_garden_community').add({
        ...recipe,
        'communityRecipe': true,
        'sharedBy': _userId!,
        'sharedAt': FieldValue.serverTimestamp(),
        'likes': 0,
        'likedBy': [],
        'timesCooked': 0,
      });

      // Update statistics
      await _firestore
          .collection('recipe_garden_statistics')
          .doc(_userId!)
          .set({
            'communityRecipes': FieldValue.increment(1),
            'lastUpdated': FieldValue.serverTimestamp(),
          }, SetOptions(merge: true));

      if (!mounted) return;
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(tr('Recipe shared with community! 🎉')),
          backgroundColor: Colors.blue,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            tr(
              'Error sharing recipe: {error}',
            ).replaceAll('{error}', e.toString()),
          ),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  void _addMealToDay(String day) {
    showDialog(
      context: context,
      builder: (context) {
        String? selectedRecipe;
        String selectedMealType = 'Lunch';

        return StatefulBuilder(
          builder: (context, setDialogState) => AlertDialog(
            title: Text(tr('Add Meal to {day}').replaceAll('{day}', day)),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  initialValue: selectedRecipe,
                  decoration: InputDecoration(
                    labelText: tr('Select Recipe'),
                    border: const OutlineInputBorder(),
                  ),
                  items: _savedRecipes
                      .map(
                        (r) => DropdownMenuItem(
                          value: r['name']?.toString(),
                          child: Text(r['name']?.toString() ?? tr('Unknown')),
                        ),
                      )
                      .toList(),
                  onChanged: (val) {
                    setDialogState(() => selectedRecipe = val);
                  },
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  initialValue: selectedMealType,
                  decoration: InputDecoration(
                    labelText: tr('Meal Type'),
                    border: const OutlineInputBorder(),
                  ),
                  items:
                      [tr('Breakfast'), tr('Lunch'), tr('Dinner'), tr('Snack')]
                          .map(
                            (type) => DropdownMenuItem(
                              value: type,
                              child: Text(type),
                            ),
                          )
                          .toList(),
                  onChanged: (val) {
                    setDialogState(() => selectedMealType = val ?? tr('Lunch'));
                  },
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text(tr('Cancel')),
              ),
              ElevatedButton(
                onPressed: selectedRecipe == null
                    ? null
                    : () =>
                          _saveMealPlan(day, selectedRecipe!, selectedMealType),
                child: Text(tr('Add')),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _saveMealPlan(
    String day,
    String recipeName,
    String mealType,
  ) async {
    if (_userId == null) return;

    try {
      await _firestore
          .collection('gardeners')
          .doc(_userId!)
          .collection('recipe_garden_meal_plan')
          .add({
            'userId': _userId!,
            'day': day,
            'recipeName': recipeName,
            'mealType': mealType,
            'createdAt': FieldValue.serverTimestamp(),
            'completed': false,
          });

      // Update statistics
      await _firestore
          .collection('gardeners')
          .doc(_userId!)
          .collection('recipe_garden_statistics')
          .doc('stats')
          .set({
            'totalMealsPlanned': FieldValue.increment(1),
            'lastUpdated': FieldValue.serverTimestamp(),
          }, SetOptions(merge: true));

      if (!mounted) return;
      Navigator.pop(context);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            tr(
              '{recipeName} added to {day}',
            ).replaceAll('{recipeName}', recipeName).replaceAll('{day}', day),
          ),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            tr(
              'Error adding meal: {error}',
            ).replaceAll('{error}', e.toString()),
          ),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _removeMealPlan(Map<String, dynamic> meal) async {
    final mealId = meal['id'];
    if (mealId == null) return;

    try {
      await _firestore
          .collection('recipe_garden_meal_plan')
          .doc(mealId)
          .delete();

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(tr('Meal removed from plan')),
          backgroundColor: Colors.orange,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            tr(
              'Error removing meal: {error}',
            ).replaceAll('{error}', e.toString()),
          ),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  // RECIPE DATABASE
  static final List<Map<String, dynamic>> _recipeDatabase = [
    {
      'name': 'Garden Fresh Salad',
      'ingredients': ['tomato', 'lettuce', 'cucumber', 'carrot'],
      'season': 'Summer',
      'difficulty': 'Easy',
      'cookTime': '10 min',
      'savedInGarden': false,
    },
    {
      'name': 'Tomato Basil Pasta',
      'ingredients': ['tomato', 'basil', 'garlic', 'onion'],
      'season': 'Summer',
      'difficulty': 'Medium',
      'cookTime': '25 min',
      'savedInGarden': false,
    },
    {
      'name': 'Roasted Vegetable Medley',
      'ingredients': ['zucchini', 'bell pepper', 'eggplant', 'tomato'],
      'season': 'Fall',
      'difficulty': 'Easy',
      'cookTime': '40 min',
      'savedInGarden': false,
    },
    {
      'name': 'Spring Pea Soup',
      'ingredients': ['peas', 'mint', 'onion', 'potato'],
      'season': 'Spring',
      'difficulty': 'Medium',
      'cookTime': '35 min',
      'savedInGarden': false,
    },
    {
      'name': 'Herb Garden Omelette',
      'ingredients': ['parsley', 'chives', 'basil', 'tomato'],
      'season': 'All',
      'difficulty': 'Easy',
      'cookTime': '15 min',
      'savedInGarden': false,
    },
    {
      'name': 'Winter Root Vegetable Stew',
      'ingredients': ['carrot', 'potato', 'onion', 'parsley'],
      'season': 'Winter',
      'difficulty': 'Medium',
      'cookTime': '1 hour',
      'savedInGarden': false,
    },
  ];
}
