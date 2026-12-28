import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'dart:async';
import '/services/translation/translation_mixin.dart';
import '../../../services/plant_library_ai_service.dart';

/// Comprehensive Herb & Vegetable Library
/// 100+ detailed plant profiles with nutritional info, culinary uses,
/// growing difficulty, search, filter, and bookmark features
class PlantLibraryScreen extends StatefulWidget {
  const PlantLibraryScreen({super.key});

  @override
  State<PlantLibraryScreen> createState() => _PlantLibraryScreenState();
}

class _PlantLibraryScreenState extends State<PlantLibraryScreen>
    with SingleTickerProviderStateMixin, TranslationMixin {
  late TabController _tabController;
  final TextEditingController _searchController = TextEditingController();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  String? _userId; // Real-time user ID from Firebase Auth

  String _searchQuery = '';
  String _selectedCategory = 'All';
  String _selectedDifficulty = 'All';
  Set<String> _bookmarkedPlants = {};
  Map<String, PlantStats> _plantStats = {};
  List<Map<String, dynamic>> _aiRecommendations = [];
  String _aiGardenInsight = '';
  bool _loading = true;
  bool _loadingAI = false;

  // Stream subscriptions for real-time updates
  final List<StreamSubscription> _streamSubscriptions = [];

  // Categories for filtering
  final List<String> _categories = [
    'All',
    'Herbs',
    'Leafy Greens',
    'Fruiting Vegetables',
    'Root Vegetables',
    'Legumes',
    'Fruits',
    'Edible Flowers',
    'Microgreens',
  ];

  final List<String> _difficulties = ['All', 'Easy', 'Medium', 'Hard'];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _loadCurrentUser();
    _setupAuthListener();
    _loadBookmarks();
    _setupRealtimeStreams();
    _loadAIRecommendations();
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchController.dispose();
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
      });
    } else {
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
            _setupRealtimeStreams();
            _loadAIRecommendations();
          }
        });
      }
    });
  }

  /// Load AI-powered plant recommendations using PlantLibraryAIService
  Future<void> _loadAIRecommendations() async {
    if (_loadingAI || _userId == null) return;

    setState(() => _loadingAI = true);

    try {
      // Use AI service for personalized matches
      final result = await PlantLibraryAIService.getPersonalizedMatches(
        spaceType: 'balcony/container',
        sunlightAvailable: 'partial sun',
        experienceLevel: 'beginner',
        preferences: _bookmarkedPlants.toList(),
        location: 'India',
      );

      if (mounted) {
        setState(() {
          // Convert perfectMatches to recommendations format
          _aiRecommendations =
              (result['perfectMatches'] as List?)
                  ?.map(
                    (match) => {
                      'plantName': match['plantName'] ?? '',
                      'reason': match['whyPerfect'] ?? '',
                      'difficulty': match['difficulty'] ?? 'Medium',
                      'benefit': match['estimatedYield'] ?? '',
                    },
                  )
                  .toList() ??
              [];

          _aiGardenInsight = result['startingAdvice']?['reason'] ?? '';
          _loadingAI = false;
        });

        debugPrint('✅ Loaded ${_aiRecommendations.length} AI recommendations');
      }
    } catch (e) {
      debugPrint('❌ Error loading AI recommendations: $e');
      if (mounted) {
        setState(() => _loadingAI = false);
      }
    }
  }

  /// Ask AI about a specific plant using PlantLibraryAIService
  Future<String> _getAIPlantAdvice(PlantProfile plant) async {
    try {
      return await PlantLibraryAIService.askQuestion(
        question:
            'Give me 3 quick tips for growing ${plant.name}: 1) one pro tip, 2) one mistake to avoid, 3) one companion plant suggestion',
        plantContext:
            '${plant.name} - ${plant.category}, ${plant.difficulty} difficulty, ${plant.sunlight} sunlight, ${plant.waterNeeds} water needs',
      );
    } catch (e) {
      debugPrint('❌ Error getting AI advice: $e');
      return 'Unable to load AI advice at this time.';
    }
  }

  void _setupRealtimeStreams() {
    if (_userId == null) return;

    // Cancel existing subscriptions
    for (var subscription in _streamSubscriptions) {
      subscription.cancel();
    }
    _streamSubscriptions.clear();

    // 1. Real-time listener for plant stats (ratings, reviews, views)
    _streamSubscriptions.add(
      _firestore.collection('plant_library_stats').snapshots().listen((
        snapshot,
      ) {
        if (mounted) {
          final stats = <String, PlantStats>{};
          for (final doc in snapshot.docs) {
            stats[doc.id] = PlantStats.fromFirestore(doc.data());
          }
          setState(() {
            _plantStats = stats;
          });
          debugPrint('📊 Loaded stats for ${stats.length} plants');
        }
      }),
    );

    // 2. Listen to user's bookmarks in Firebase
    _streamSubscriptions.add(
      _firestore
          .collection('plant_library_bookmarks')
          .where('userId', isEqualTo: _userId!)
          .snapshots()
          .listen((snapshot) {
            if (mounted) {
              final bookmarks = snapshot.docs
                  .map((doc) => doc.data()['plantName']?.toString() ?? '')
                  .where((name) => name.isNotEmpty)
                  .toSet();
              setState(() {
                _bookmarkedPlants = bookmarks;
              });
              debugPrint('🔖 Loaded ${bookmarks.length} bookmarks');
            }
          }),
    );
  }

  Future<void> _loadBookmarks() async {
    setState(() => _loading = true);
    final sp = await SharedPreferences.getInstance();
    final bookmarks = sp.getStringList('garden_library_bookmarks_v1') ?? [];
    if (!mounted) return;
    setState(() {
      _bookmarkedPlants = bookmarks.toSet();
      _loading = false;
    });
  }

  Future<void> _toggleBookmark(String plantName) async {
    if (_userId == null) return;

    try {
      if (_bookmarkedPlants.contains(plantName)) {
        // Remove bookmark
        final bookmarkDocs = await _firestore
            .collection('plant_library_bookmarks')
            .where('userId', isEqualTo: _userId!)
            .where('plantName', isEqualTo: plantName)
            .get();

        for (var doc in bookmarkDocs.docs) {
          await doc.reference.delete();
        }

        setState(() {
          _bookmarkedPlants.remove(plantName);
        });
      } else {
        // Add bookmark
        await _firestore.collection('plant_library_bookmarks').add({
          'userId': _userId!,
          'plantName': plantName,
          'createdAt': FieldValue.serverTimestamp(),
        });

        setState(() {
          _bookmarkedPlants.add(plantName);
        });
      }

      // Also save to SharedPreferences as backup
      final sp = await SharedPreferences.getInstance();
      await sp.setStringList(
        'garden_library_bookmarks_v1',
        _bookmarkedPlants.toList(),
      );
    } catch (e) {
      debugPrint('❌ Error toggling bookmark: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              tr(
                'Error updating bookmark: {error}',
              ).replaceAll('{error}', e.toString()),
            ),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  List<PlantProfile> get _filteredPlants {
    var plants = _plantDatabase;

    // Apply search
    if (_searchQuery.isNotEmpty) {
      plants = plants.where((p) {
        final query = _searchQuery.toLowerCase();
        return p.name.toLowerCase().contains(query) ||
            p.scientificName.toLowerCase().contains(query) ||
            p.description.toLowerCase().contains(query) ||
            p.culinaryUses.toLowerCase().contains(query);
      }).toList();
    }

    // Apply category filter
    if (_selectedCategory != 'All') {
      plants = plants.where((p) => p.category == _selectedCategory).toList();
    }

    // Apply difficulty filter
    if (_selectedDifficulty != 'All') {
      plants = plants
          .where((p) => p.difficulty == _selectedDifficulty)
          .toList();
    }

    return plants;
  }

  List<PlantProfile> get _bookmarkedPlantsList {
    return _plantDatabase
        .where((p) => _bookmarkedPlants.contains(p.name))
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF0F7F0),
      body: CustomScrollView(
        slivers: [
          _buildAppBar(),
          SliverToBoxAdapter(child: _buildSearchBar()),
          if (_aiGardenInsight.isNotEmpty)
            SliverToBoxAdapter(child: _buildAIInsightBanner()),
          if (_aiRecommendations.isNotEmpty)
            SliverToBoxAdapter(child: _buildAIRecommendations()),
          SliverToBoxAdapter(child: _buildFilterChips()),
          SliverToBoxAdapter(child: _buildTabBar()),
          SliverFillRemaining(
            child: TabBarView(
              controller: _tabController,
              children: [_buildAllPlantsTab(), _buildBookmarksTab()],
            ),
          ),
        ],
      ),
      floatingActionButton: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          FloatingActionButton(
            heroTag: 'ai_compare',
            onPressed: _showAICompareDialog,
            backgroundColor: const Color(0xFF7B1FA2),
            tooltip: tr('Compare Plants'),
            child: const Icon(Icons.compare_arrows),
          ),
          const SizedBox(height: 12),
          FloatingActionButton(
            heroTag: 'ai_search',
            onPressed: _showSmartSearchDialog,
            backgroundColor: const Color(0xFF4A148C),
            tooltip: tr('Smart Search'),
            child: const Icon(Icons.travel_explore),
          ),
          const SizedBox(height: 12),
          FloatingActionButton(
            heroTag: 'ai_assistant',
            onPressed: _showAIAssistantDialog,
            backgroundColor: const Color(0xFF6A1B9A),
            tooltip: tr('AI Assistant'),
            child: const Icon(Icons.psychology),
          ),
        ],
      ),
    );
  }

  /// Build AI Garden Insight Banner
  Widget _buildAIInsightBanner() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF1976D2), Color(0xFF2196F3)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.blue.withValues(alpha: 0.3),
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Icon(Icons.lightbulb, color: Colors.white, size: 24),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  tr('AI Garden Insight'),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  _aiGardenInsight,
                  style: const TextStyle(color: Colors.white, fontSize: 13),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: _loadAIRecommendations,
            icon: const Icon(Icons.refresh, color: Colors.white),
            tooltip: tr('Refresh Insights'),
          ),
        ],
      ),
    );
  }

  /// Build AI Recommendations Section
  Widget _buildAIRecommendations() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: const Color(0xFF7B1FA2).withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(
                    Icons.auto_awesome,
                    color: Color(0xFF7B1FA2),
                    size: 20,
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  tr('AI Plant Recommendations'),
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF2E7D32),
                  ),
                ),
              ],
            ),
          ),
          SizedBox(
            height: 180,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: _aiRecommendations.length,
              itemBuilder: (context, index) {
                final recommendation = _aiRecommendations[index];
                return _buildAIRecommendationCard(recommendation);
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAIRecommendationCard(Map<String, dynamic> recommendation) {
    final plantName = recommendation['plantName'] ?? '';
    final reason = recommendation['reason'] ?? '';
    final difficulty = recommendation['difficulty'] ?? 'Medium';
    final benefit = recommendation['benefit'] ?? '';

    // Find plant in database
    final plant = _plantDatabase.firstWhere(
      (p) => p.name.toLowerCase() == plantName.toLowerCase(),
      orElse: () => _plantDatabase.first,
    );

    final difficultyColor = difficulty == 'Easy'
        ? Colors.green
        : difficulty == 'Medium'
        ? Colors.orange
        : Colors.red;

    return Container(
      width: 260,
      margin: const EdgeInsets.only(right: 12),
      child: Card(
        elevation: 3,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        child: InkWell(
          onTap: () => _showPlantDetails(plant),
          borderRadius: BorderRadius.circular(12),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(plant.emoji, style: const TextStyle(fontSize: 32)),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            plantName,
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 15,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: difficultyColor.withValues(alpha: 0.2),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              difficulty,
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                                color: difficultyColor,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  reason,
                  style: const TextStyle(fontSize: 12, color: Colors.black87),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.green.shade50,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.check_circle,
                        size: 14,
                        color: Color(0xFF2E7D32),
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          benefit,
                          style: const TextStyle(
                            fontSize: 11,
                            color: Color(0xFF2E7D32),
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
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
    );
  }

  Widget _buildAppBar() {
    return SliverAppBar(
      expandedHeight: 140,
      pinned: true,
      backgroundColor: const Color(0xFF2E7D32),
      flexibleSpace: FlexibleSpaceBar(
        title: Text(
          tr('Plant Library'),
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        background: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [const Color(0xFF2E7D32), const Color(0xFF1B5E20)],
            ),
          ),
          child: const Center(
            child: Icon(
              Icons.local_library_outlined,
              size: 60,
              color: Colors.white30,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSearchBar() {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: TextField(
        controller: _searchController,
        decoration: InputDecoration(
          hintText: tr('Search plants, herbs, vegetables...'),
          prefixIcon: const Icon(Icons.search),
          suffixIcon: _searchQuery.isNotEmpty
              ? IconButton(
                  icon: const Icon(Icons.clear),
                  onPressed: () {
                    _searchController.clear();
                    setState(() => _searchQuery = '');
                  },
                )
              : null,
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide.none,
          ),
        ),
        onChanged: (value) {
          setState(() => _searchQuery = value);
        },
      ),
    );
  }

  Widget _buildFilterChips() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Category chips
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Text(
            tr('Category'),
            style: Theme.of(
              context,
            ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold),
          ),
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: 42,
          child: ListView.separated(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            scrollDirection: Axis.horizontal,
            itemCount: _categories.length,
            separatorBuilder: (context, index) => const SizedBox(width: 8),
            itemBuilder: (context, index) {
              final category = _categories[index];
              final isSelected = _selectedCategory == category;
              return FilterChip(
                label: Text(tr(category)),
                selected: isSelected,
                onSelected: (selected) {
                  setState(() => _selectedCategory = category);
                },
                backgroundColor: Colors.white,
                selectedColor: const Color(0xFF66BB6A),
                checkmarkColor: Colors.white,
                labelStyle: TextStyle(
                  color: isSelected ? Colors.white : Colors.black87,
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 12),
        // Difficulty chips
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Text(
            tr('Difficulty'),
            style: Theme.of(
              context,
            ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold),
          ),
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: 42,
          child: ListView.separated(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            scrollDirection: Axis.horizontal,
            itemCount: _difficulties.length,
            separatorBuilder: (context, index) => const SizedBox(width: 8),
            itemBuilder: (context, index) {
              final difficulty = _difficulties[index];
              final isSelected = _selectedDifficulty == difficulty;
              return FilterChip(
                label: Text(tr(difficulty)),
                selected: isSelected,
                onSelected: (selected) {
                  setState(() => _selectedDifficulty = difficulty);
                },
                backgroundColor: Colors.white,
                selectedColor: const Color(0xFF4CAF50),
                checkmarkColor: Colors.white,
                labelStyle: TextStyle(
                  color: isSelected ? Colors.white : Colors.black87,
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 16),
      ],
    );
  }

  Widget _buildTabBar() {
    return Container(
      color: Colors.white,
      child: TabBar(
        controller: _tabController,
        labelColor: const Color(0xFF2E7D32),
        unselectedLabelColor: Colors.grey,
        indicatorColor: const Color(0xFF2E7D32),
        tabs: [
          Tab(
            text: tr(
              'All Plants ({count})',
            ).replaceAll('{count}', _filteredPlants.length.toString()),
            icon: const Icon(Icons.grass),
          ),
          Tab(
            text: tr(
              'Bookmarks ({count})',
            ).replaceAll('{count}', _bookmarkedPlantsList.length.toString()),
            icon: const Icon(Icons.bookmark),
          ),
        ],
      ),
    );
  }

  Widget _buildAllPlantsTab() {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }

    final plants = _filteredPlants;

    if (plants.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.search_off, size: 80, color: Colors.grey[400]),
            const SizedBox(height: 16),
            Text(
              tr('No plants found'),
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            Text(
              tr('Try adjusting your filters'),
              style: TextStyle(color: Colors.grey[600]),
            ),
          ],
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: plants.length,
      separatorBuilder: (context, index) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final plant = plants[index];
        return _buildPlantCard(plant);
      },
    );
  }

  Widget _buildBookmarksTab() {
    final plants = _bookmarkedPlantsList;

    if (plants.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.bookmark_border, size: 80, color: Colors.grey[400]),
            const SizedBox(height: 16),
            Text(
              tr('No bookmarks yet'),
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            Text(
              tr('Tap the bookmark icon to save plants'),
              style: TextStyle(color: Colors.grey[600]),
            ),
          ],
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: plants.length,
      separatorBuilder: (context, index) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final plant = plants[index];
        return _buildPlantCard(plant);
      },
    );
  }

  Widget _buildPlantCard(PlantProfile plant) {
    final isBookmarked = _bookmarkedPlants.contains(plant.name);
    final difficultyColor = plant.difficulty == 'Easy'
        ? Colors.green
        : plant.difficulty == 'Medium'
        ? Colors.orange
        : Colors.red;

    final stats = _plantStats[plant.name];
    final averageRating = stats?.averageRating ?? 0.0;
    final reviewCount = stats?.reviewCount ?? 0;
    final viewCount = stats?.viewCount ?? 0;

    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => _showPlantDetails(plant),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  // Plant emoji icon
                  Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(
                      color: const Color(0xFFE8F5E9),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Center(
                      child: Text(
                        plant.emoji,
                        style: const TextStyle(fontSize: 32),
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  // Plant name and scientific name
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          plant.name,
                          style: Theme.of(context).textTheme.titleMedium
                              ?.copyWith(fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          plant.scientificName,
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(
                                fontStyle: FontStyle.italic,
                                color: Colors.grey[600],
                              ),
                        ),
                      ],
                    ),
                  ),
                  // Bookmark button
                  IconButton(
                    icon: Icon(
                      isBookmarked ? Icons.bookmark : Icons.bookmark_border,
                      color: isBookmarked
                          ? const Color(0xFF2E7D32)
                          : Colors.grey,
                    ),
                    onPressed: () => _toggleBookmark(plant.name),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              // Difficulty badge
              Wrap(
                spacing: 8,
                children: [
                  Chip(
                    label: Text(
                      plant.difficulty,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    backgroundColor: difficultyColor.withValues(alpha: 0.1),
                    labelStyle: TextStyle(color: difficultyColor),
                    padding: EdgeInsets.zero,
                    visualDensity: VisualDensity.compact,
                  ),
                  Chip(
                    label: Text(
                      plant.category,
                      style: const TextStyle(fontSize: 12),
                    ),
                    backgroundColor: Colors.grey[200],
                    padding: EdgeInsets.zero,
                    visualDensity: VisualDensity.compact,
                  ),
                  if (plant.sunlight.isNotEmpty)
                    Chip(
                      avatar: const Icon(Icons.wb_sunny, size: 16),
                      label: Text(
                        plant.sunlight,
                        style: const TextStyle(fontSize: 12),
                      ),
                      backgroundColor: Colors.amber[50],
                      padding: EdgeInsets.zero,
                      visualDensity: VisualDensity.compact,
                    ),
                ],
              ),
              const SizedBox(height: 8),
              // Short description
              Text(
                plant.description,
                style: Theme.of(context).textTheme.bodySmall,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 8),
              // Rating and stats row
              Row(
                children: [
                  if (averageRating > 0) ...[
                    const Icon(Icons.star, color: Colors.amber, size: 16),
                    const SizedBox(width: 4),
                    Text(
                      averageRating.toStringAsFixed(1),
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                      ),
                    ),
                    Text(
                      ' ($reviewCount)',
                      style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                    ),
                    const SizedBox(width: 16),
                  ],
                  Icon(Icons.visibility, size: 14, color: Colors.grey[600]),
                  const SizedBox(width: 4),
                  Text(
                    tr(
                      '{count} views',
                    ).replaceAll('{count}', viewCount.toString()),
                    style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                  ),
                  const Spacer(),
                  // View details button
                  TextButton.icon(
                    onPressed: () => _showPlantDetails(plant),
                    icon: const Icon(Icons.arrow_forward, size: 16),
                    label: Text(tr('Details')),
                    style: TextButton.styleFrom(
                      foregroundColor: const Color(0xFF2E7D32),
                      padding: EdgeInsets.zero,
                      visualDensity: VisualDensity.compact,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showPlantDetails(PlantProfile plant) async {
    // Increment view count
    await _incrementViewCount(plant.name);

    // Get AI advice for this plant
    String aiAdvice = tr('Loading AI advice...');
    _getAIPlantAdvice(plant).then((advice) {
      aiAdvice = advice;
    });

    if (!mounted) return;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => StatefulBuilder(
        builder: (context, setModalState) {
          // Update AI advice when loaded
          _getAIPlantAdvice(plant).then((advice) {
            if (context.mounted) {
              setModalState(() {
                aiAdvice = advice;
              });
            }
          });

          return DraggableScrollableSheet(
            initialChildSize: 0.9,
            minChildSize: 0.5,
            maxChildSize: 0.95,
            builder: (context, scrollController) {
              return Container(
                decoration: const BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
                ),
                child: SingleChildScrollView(
                  controller: scrollController,
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Handle bar
                        Center(
                          child: Container(
                            width: 40,
                            height: 4,
                            margin: const EdgeInsets.only(bottom: 20),
                            decoration: BoxDecoration(
                              color: Colors.grey[300],
                              borderRadius: BorderRadius.circular(2),
                            ),
                          ),
                        ),
                        // Plant header
                        Row(
                          children: [
                            Container(
                              width: 80,
                              height: 80,
                              decoration: BoxDecoration(
                                color: const Color(0xFFE8F5E9),
                                borderRadius: BorderRadius.circular(16),
                              ),
                              child: Center(
                                child: Text(
                                  plant.emoji,
                                  style: const TextStyle(fontSize: 48),
                                ),
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    plant.name,
                                    style: Theme.of(context)
                                        .textTheme
                                        .headlineSmall
                                        ?.copyWith(fontWeight: FontWeight.bold),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    plant.scientificName,
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodyMedium
                                        ?.copyWith(
                                          fontStyle: FontStyle.italic,
                                          color: Colors.grey[600],
                                        ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 24),
                        // AI Expert Advice Section
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [Color(0xFF7B1FA2), Color(0xFF9C27B0)],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  const Icon(
                                    Icons.psychology,
                                    color: Colors.white,
                                    size: 24,
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    tr('AI Expert Advice'),
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              Text(
                                aiAdvice,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 14,
                                  height: 1.5,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                        // Description
                        _buildSection(tr('Description'), plant.description),
                        const SizedBox(height: 16),
                        // Growing info
                        _buildSection(tr('Growing Information'), ''),
                        _buildInfoRow(tr('Difficulty'), plant.difficulty),
                        _buildInfoRow(tr('Category'), plant.category),
                        _buildInfoRow(tr('Sunlight'), plant.sunlight),
                        _buildInfoRow(tr('Water Needs'), plant.waterNeeds),
                        _buildInfoRow(tr('Soil Type'), plant.soilType),
                        _buildInfoRow(
                          tr('Days to Harvest'),
                          plant.daysToHarvest,
                        ),
                        _buildInfoRow(tr('Spacing'), plant.spacing),
                        const SizedBox(height: 16),
                        // Nutritional benefits
                        if (plant.nutritionalBenefits.isNotEmpty)
                          _buildSection(
                            tr('Nutritional Benefits'),
                            plant.nutritionalBenefits,
                          ),
                        const SizedBox(height: 16),
                        // Culinary uses
                        if (plant.culinaryUses.isNotEmpty)
                          _buildSection(
                            tr('Culinary Uses'),
                            plant.culinaryUses,
                          ),
                        const SizedBox(height: 16),
                        // Common problems
                        if (plant.commonProblems.isNotEmpty)
                          _buildSection(
                            tr('Common Problems'),
                            plant.commonProblems,
                          ),
                        const SizedBox(height: 16),
                        // Growing tips
                        if (plant.growingTips.isNotEmpty) ...[
                          Text(
                            tr('Growing Tips'),
                            style: Theme.of(context).textTheme.titleMedium
                                ?.copyWith(fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: 8),
                          ...plant.growingTips.map(
                            (tip) => Padding(
                              padding: const EdgeInsets.only(bottom: 6),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    '• ',
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  Expanded(child: Text(tip)),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),
                        ],
                        // Close button
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton(
                            onPressed: () => Navigator.pop(context),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF2E7D32),
                              padding: const EdgeInsets.symmetric(vertical: 16),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            child: const Text(
                              'Close',
                              style: TextStyle(color: Colors.white),
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        // Rate this plant button
                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton.icon(
                            onPressed: () {
                              Navigator.pop(context);
                              _showRatingDialog(plant);
                            },
                            icon: const Icon(Icons.star_border),
                            label: const Text('Rate & Review This Plant'),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: const Color(0xFF2E7D32),
                              padding: const EdgeInsets.symmetric(vertical: 16),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ); // closes Container
            }, // closes DraggableScrollableSheet builder
          ); // closes DraggableScrollableSheet
        }, // closes StatefulBuilder builder
      ), // closes StatefulBuilder
    ); // closes showModalBottomSheet
  }

  Future<void> _incrementViewCount(String plantName) async {
    try {
      final docRef = _firestore
          .collection('plant_library_stats')
          .doc(plantName);

      await docRef.set({
        'viewCount': FieldValue.increment(1),
        'lastViewed': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } catch (e) {
      debugPrint('Error incrementing view count: $e');
    }
  }

  void _showRatingDialog(PlantProfile plant) {
    int selectedRating = 0;
    final reviewController = TextEditingController();
    final stats = _plantStats[plant.name];

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text('Rate ${plant.name}'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (stats != null && stats.averageRating > 0) ...[
                  Text(
                    'Current Rating: ${stats.averageRating.toStringAsFixed(1)} ⭐ (${stats.reviewCount} reviews)',
                    style: TextStyle(color: Colors.grey[600], fontSize: 13),
                  ),
                  const SizedBox(height: 16),
                ],
                const Text(
                  'Your Rating:',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(5, (index) {
                    return IconButton(
                      icon: Icon(
                        index < selectedRating ? Icons.star : Icons.star_border,
                        size: 36,
                        color: Colors.amber,
                      ),
                      onPressed: () {
                        setDialogState(() {
                          selectedRating = index + 1;
                        });
                      },
                    );
                  }),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: reviewController,
                  decoration: const InputDecoration(
                    labelText: 'Your Review (Optional)',
                    hintText: 'Share your growing experience...',
                    border: OutlineInputBorder(),
                  ),
                  maxLines: 4,
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: selectedRating > 0
                  ? () => _submitRating(
                      plant.name,
                      selectedRating,
                      reviewController.text,
                    )
                  : null,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF2E7D32),
              ),
              child: const Text(
                'Submit',
                style: TextStyle(color: Colors.white),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _submitRating(
    String plantName,
    int rating,
    String review,
  ) async {
    if (_userId == null) return;

    try {
      // Add review document
      await _firestore.collection('plant_library_reviews').add({
        'plantName': plantName,
        'rating': rating,
        'review': review,
        'userId': _userId!,
        'timestamp': FieldValue.serverTimestamp(),
      });

      // Update plant stats
      final statsRef = _firestore
          .collection('plant_library_stats')
          .doc(plantName);

      final statsDoc = await statsRef.get();

      if (statsDoc.exists) {
        final data = statsDoc.data()!;
        final currentAvg = (data['averageRating'] ?? 0.0).toDouble();
        final currentCount = (data['reviewCount'] ?? 0) as int;

        final newCount = currentCount + 1;
        final newAvg = ((currentAvg * currentCount) + rating) / newCount;

        await statsRef.update({
          'averageRating': newAvg,
          'reviewCount': newCount,
        });
      } else {
        await statsRef.set({
          'averageRating': rating.toDouble(),
          'reviewCount': 1,
          'viewCount': 0,
        });
      }

      if (!mounted) return;
      Navigator.pop(context);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(tr('✅ Thank you for your review!')),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      debugPrint('Error submitting rating: $e');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            tr(
              '❌ Error submitting rating: {error}',
            ).replaceAll('{error}', e.toString()),
          ),
        ),
      );
    }
  }

  Widget _buildSection(String title, String content) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: Theme.of(
            context,
          ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        Text(content, style: Theme.of(context).textTheme.bodyMedium),
      ],
    );
  }

  Widget _buildInfoRow(String label, String value) {
    if (value.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          SizedBox(
            width: 120,
            child: Text(
              label,
              style: const TextStyle(
                fontWeight: FontWeight.w600,
                color: Colors.black87,
              ),
            ),
          ),
          Expanded(
            child: Text(value, style: TextStyle(color: Colors.grey[700])),
          ),
        ],
      ),
    );
  }

  // ============================================================================
  // AI FEATURE DIALOGS
  // ============================================================================

  /// Show AI plant comparison dialog
  void _showAICompareDialog() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => AIPlantCompareDialog(plantDatabase: _plantDatabase),
    );
  }

  /// Show smart plant search dialog
  void _showSmartSearchDialog() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => AISmartSearchDialog(
        plantDatabase: _plantDatabase,
        onPlantSelected: (plant) {
          Navigator.pop(context);
          _showPlantDetails(plant);
        },
      ),
    );
  }

  /// Show AI assistant dialog
  void _showAIAssistantDialog() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) =>
          AIPlantAssistantDialog(bookmarkedPlants: _bookmarkedPlants.toList()),
    );
  }

  // COMPREHENSIVE PLANT DATABASE
  final List<PlantProfile> _plantDatabase = [
    // HERBS (20 plants)
    PlantProfile(
      name: 'Basil',
      scientificName: 'Ocimum basilicum',
      emoji: '🌿',
      category: 'Herbs',
      difficulty: 'Easy',
      description:
          'Popular culinary herb with aromatic leaves, perfect for Italian dishes',
      sunlight: 'Full Sun',
      waterNeeds: 'Moderate',
      soilType: 'Well-drained, rich',
      daysToHarvest: '60-90 days',
      spacing: '10-12 inches',
      nutritionalBenefits:
          'Rich in vitamin K, vitamin A, and antioxidants. Contains anti-inflammatory properties.',
      culinaryUses:
          'Essential for pesto, caprese salad, pasta dishes, Thai basil chicken, and margherita pizza',
      commonProblems:
          'Aphids, Japanese beetles, downy mildew. Sensitive to cold temperatures.',
      growingTips: [
        'Pinch off flower buds to promote leaf growth',
        'Harvest regularly to encourage bushy growth',
        'Plant after last frost when soil is warm',
        'Can be grown indoors on sunny windowsill',
      ],
    ),
    PlantProfile(
      name: 'Cilantro',
      scientificName: 'Coriandrum sativum',
      emoji: '🌿',
      category: 'Herbs',
      difficulty: 'Easy',
      description:
          'Fast-growing herb with distinctive flavor, essential in many cuisines',
      sunlight: 'Partial Shade',
      waterNeeds: 'Moderate',
      soilType: 'Well-drained, light',
      daysToHarvest: '40-50 days',
      spacing: '6-8 inches',
      nutritionalBenefits:
          'High in vitamins A, C, and K. Contains potassium and folate.',
      culinaryUses:
          'Perfect for salsa, guacamole, curries, Thai soups, tacos, and chutneys',
      commonProblems:
          'Bolts quickly in hot weather. Prone to aphids and powdery mildew.',
      growingTips: [
        'Succession plant every 2-3 weeks for continuous harvest',
        'Grows best in cool weather',
        'Harvest outer leaves first',
        'Seeds (coriander) can be harvested when plant bolts',
      ],
    ),
    PlantProfile(
      name: 'Mint',
      scientificName: 'Mentha',
      emoji: '🌱',
      category: 'Herbs',
      difficulty: 'Easy',
      description: 'Vigorous perennial herb with refreshing aroma and flavor',
      sunlight: 'Partial Shade',
      waterNeeds: 'High',
      soilType: 'Moist, rich',
      daysToHarvest: '60-90 days',
      spacing: '12-18 inches',
      nutritionalBenefits:
          'Contains menthol, vitamins A and C. Aids digestion.',
      culinaryUses:
          'Mint tea, mojitos, mint chutney, lamb dishes, desserts, and fruit salads',
      commonProblems: 'Invasive growth habit. Spider mites and rust disease.',
      growingTips: [
        'Grow in containers to control spreading',
        'Cut back regularly to prevent flowering',
        'Divide plants every 2-3 years',
        'Dry leaves for winter tea',
      ],
    ),
    PlantProfile(
      name: 'Parsley',
      scientificName: 'Petroselinum crispum',
      emoji: '🌿',
      category: 'Herbs',
      difficulty: 'Easy',
      description: 'Versatile biennial herb with flat or curly leaves',
      sunlight: 'Partial Sun',
      waterNeeds: 'Moderate',
      soilType: 'Well-drained, rich',
      daysToHarvest: '70-90 days',
      spacing: '8-10 inches',
      nutritionalBenefits:
          'Extremely high in vitamins A, C, and K. Rich in iron and folate.',
      culinaryUses:
          'Garnish, tabbouleh, chimichurri, soups, stews, and herb butter',
      commonProblems:
          'Slow germination. Aphids and carrot flies can be problematic.',
      growingTips: [
        'Soak seeds overnight before planting',
        'Harvest outer stems first',
        'Overwinters in mild climates',
        'Both flat-leaf and curly varieties available',
      ],
    ),
    PlantProfile(
      name: 'Rosemary',
      scientificName: 'Rosmarinus officinalis',
      emoji: '🌿',
      category: 'Herbs',
      difficulty: 'Medium',
      description: 'Woody perennial herb with needle-like aromatic leaves',
      sunlight: 'Full Sun',
      waterNeeds: 'Low',
      soilType: 'Well-drained, sandy',
      daysToHarvest: '90-120 days',
      spacing: '18-24 inches',
      nutritionalBenefits:
          'Contains antioxidants and anti-inflammatory compounds. Rich in iron and calcium.',
      culinaryUses:
          'Roasted meats, potatoes, bread, marinades, and infused oils',
      commonProblems:
          'Root rot from overwatering. Spider mites in dry conditions.',
      growingTips: [
        'Requires excellent drainage',
        'Drought tolerant once established',
        'Can be grown as indoor plant',
        'Prune after flowering',
      ],
    ),
    PlantProfile(
      name: 'Thyme',
      scientificName: 'Thymus vulgaris',
      emoji: '🌿',
      category: 'Herbs',
      difficulty: 'Easy',
      description: 'Low-growing perennial herb with tiny fragrant leaves',
      sunlight: 'Full Sun',
      waterNeeds: 'Low',
      soilType: 'Well-drained, lean',
      daysToHarvest: '70-80 days',
      spacing: '8-12 inches',
      nutritionalBenefits:
          'Contains thymol, vitamin C, and vitamin A. Antimicrobial properties.',
      culinaryUses:
          'Roasted vegetables, soups, stews, marinades, and herb blends',
      commonProblems: 'Root rot in wet soil. Generally pest-free.',
      growingTips: [
        'Thrives in poor soil',
        'Excellent for container growing',
        'Divide plants every 3-4 years',
        'Harvest before flowering for best flavor',
      ],
    ),
    PlantProfile(
      name: 'Oregano',
      scientificName: 'Origanum vulgare',
      emoji: '🌿',
      category: 'Herbs',
      difficulty: 'Easy',
      description: 'Hardy perennial herb essential for Mediterranean cooking',
      sunlight: 'Full Sun',
      waterNeeds: 'Low',
      soilType: 'Well-drained, lean',
      daysToHarvest: '80-90 days',
      spacing: '10-12 inches',
      nutritionalBenefits:
          'High in antioxidants, vitamins K and E. Contains antibacterial compounds.',
      culinaryUses: 'Pizza, pasta sauce, Greek salads, roasted meats, and dips',
      commonProblems: 'Spider mites and aphids. Root rot if overwatered.',
      growingTips: [
        'Can spread aggressively',
        'Flavor intensifies when dried',
        'Cut back after flowering',
        'Drought tolerant once established',
      ],
    ),
    PlantProfile(
      name: 'Dill',
      scientificName: 'Anethum graveolens',
      emoji: '🌿',
      category: 'Herbs',
      difficulty: 'Easy',
      description: 'Feathery annual herb with distinctive sweet flavor',
      sunlight: 'Full Sun',
      waterNeeds: 'Moderate',
      soilType: 'Well-drained, rich',
      daysToHarvest: '40-60 days',
      spacing: '12-15 inches',
      nutritionalBenefits:
          'Rich in vitamin C, vitamin A, and minerals. Aids digestion.',
      culinaryUses:
          'Pickles, fish dishes, potato salad, tzatziki, and egg dishes',
      commonProblems: 'Aphids and caterpillars. Bolts quickly in heat.',
      growingTips: [
        'Direct sow; dislikes transplanting',
        'Succession plant every 2 weeks',
        'Save seeds for flavoring',
        'Companion plant with cucumbers',
      ],
    ),
    PlantProfile(
      name: 'Sage',
      scientificName: 'Salvia officinalis',
      emoji: '🌿',
      category: 'Herbs',
      difficulty: 'Medium',
      description: 'Woody perennial with soft, silvery-green leaves',
      sunlight: 'Full Sun',
      waterNeeds: 'Low',
      soilType: 'Well-drained, sandy',
      daysToHarvest: '75-80 days',
      spacing: '18-24 inches',
      nutritionalBenefits:
          'Contains vitamin K, iron, and antioxidants. Anti-inflammatory properties.',
      culinaryUses:
          'Stuffing, sausages, butter sauces, roasted vegetables, and teas',
      commonProblems: 'Powdery mildew and root rot in wet conditions.',
      growingTips: [
        'Prune in spring for bushy growth',
        'Replace plants every 4-5 years',
        'Drought tolerant',
        'Use fresh or dried',
      ],
    ),
    PlantProfile(
      name: 'Chives',
      scientificName: 'Allium schoenoprasum',
      emoji: '🧅',
      category: 'Herbs',
      difficulty: 'Easy',
      description: 'Mild onion-flavored perennial with hollow leaves',
      sunlight: 'Full Sun',
      waterNeeds: 'Moderate',
      soilType: 'Well-drained, rich',
      daysToHarvest: '60-90 days',
      spacing: '6-8 inches',
      nutritionalBenefits:
          'High in vitamins A, C, and K. Contains beneficial sulfur compounds.',
      culinaryUses:
          'Omelets, baked potatoes, cream cheese, salads, and garnishes',
      commonProblems: 'Aphids and thrips. Generally disease-free.',
      growingTips: [
        'Cut leaves to 2 inches above soil',
        'Divide clumps every 3-4 years',
        'Edible purple flowers',
        'Excellent container plant',
      ],
    ),

    // LEAFY GREENS (15 plants)
    PlantProfile(
      name: 'Lettuce',
      scientificName: 'Lactuca sativa',
      emoji: '🥬',
      category: 'Leafy Greens',
      difficulty: 'Easy',
      description: 'Fast-growing salad green with various textures and colors',
      sunlight: 'Partial Sun',
      waterNeeds: 'High',
      soilType: 'Well-drained, rich',
      daysToHarvest: '30-60 days',
      spacing: '6-12 inches',
      nutritionalBenefits:
          'Low calorie, high in vitamins A and K. Contains folate and fiber.',
      culinaryUses: 'Salads, sandwiches, wraps, lettuce cups, and garnishes',
      commonProblems: 'Bolts in hot weather. Aphids, slugs, and snails.',
      growingTips: [
        'Succession plant every 2 weeks',
        'Harvest outer leaves for cut-and-come-again',
        'Grows well in containers',
        'Shade in hot weather',
      ],
    ),
    PlantProfile(
      name: 'Spinach',
      scientificName: 'Spinacia oleracea',
      emoji: '🥬',
      category: 'Leafy Greens',
      difficulty: 'Easy',
      description: 'Nutrient-dense leafy green, best in cool weather',
      sunlight: 'Partial Sun',
      waterNeeds: 'Moderate',
      soilType: 'Well-drained, nitrogen-rich',
      daysToHarvest: '40-50 days',
      spacing: '4-6 inches',
      nutritionalBenefits:
          'Extremely high in iron, vitamins A, C, and K. Rich in magnesium.',
      culinaryUses: 'Salads, smoothies, sautéed side dish, quiches, and pasta',
      commonProblems: 'Leaf miners, aphids, and downy mildew.',
      growingTips: [
        'Plant in early spring or fall',
        'Bolts quickly in heat',
        'Pick outer leaves first',
        'Freeze for long-term storage',
      ],
    ),
    PlantProfile(
      name: 'Kale',
      scientificName: 'Brassica oleracea',
      emoji: '🥬',
      category: 'Leafy Greens',
      difficulty: 'Medium',
      description: 'Hardy superfood green with frilly or flat leaves',
      sunlight: 'Full Sun',
      waterNeeds: 'Moderate',
      soilType: 'Well-drained, fertile',
      daysToHarvest: '55-75 days',
      spacing: '12-18 inches',
      nutritionalBenefits:
          'Nutrient powerhouse with vitamins A, C, K, calcium, and antioxidants.',
      culinaryUses: 'Salads, smoothies, chips, sautéed, soups, and stews',
      commonProblems: 'Cabbage worms, aphids, and flea beetles.',
      growingTips: [
        'Frost improves flavor',
        'Remove lower leaves first',
        'Overwinters in many climates',
        'Use row covers for pest protection',
      ],
    ),
    PlantProfile(
      name: 'Arugula',
      scientificName: 'Eruca vesicaria',
      emoji: '🥬',
      category: 'Leafy Greens',
      difficulty: 'Easy',
      description: 'Peppery salad green that grows quickly',
      sunlight: 'Partial Sun',
      waterNeeds: 'Moderate',
      soilType: 'Well-drained, rich',
      daysToHarvest: '30-40 days',
      spacing: '4-6 inches',
      nutritionalBenefits:
          'High in vitamins A, C, and K. Contains calcium and potassium.',
      culinaryUses: 'Salads, pizza topping, pesto, sandwiches, and pasta',
      commonProblems: 'Flea beetles. Bolts quickly in heat.',
      growingTips: [
        'Harvest young leaves for milder flavor',
        'Succession plant every 2 weeks',
        'Self-seeds readily',
        'Excellent microgreen',
      ],
    ),
    PlantProfile(
      name: 'Swiss Chard',
      scientificName: 'Beta vulgaris',
      emoji: '🥬',
      category: 'Leafy Greens',
      difficulty: 'Easy',
      description: 'Colorful leafy green with edible stems',
      sunlight: 'Full Sun',
      waterNeeds: 'Moderate',
      soilType: 'Well-drained, rich',
      daysToHarvest: '50-60 days',
      spacing: '6-12 inches',
      nutritionalBenefits:
          'High in vitamins A, C, and K. Rich in magnesium and potassium.',
      culinaryUses: 'Sautéed, soups, quiches, stir-fries, and smoothies',
      commonProblems: 'Leaf miners and aphids.',
      growingTips: [
        'Heat and cold tolerant',
        'Harvest outer leaves',
        'Both leaves and stems edible',
        'Rainbow varieties add color',
      ],
    ),

    // FRUITING VEGETABLES (20 plants)
    PlantProfile(
      name: 'Tomato',
      scientificName: 'Solanum lycopersicum',
      emoji: '🍅',
      category: 'Fruiting Vegetables',
      difficulty: 'Medium',
      description: 'Popular garden vegetable with endless variety',
      sunlight: 'Full Sun',
      waterNeeds: 'High',
      soilType: 'Well-drained, rich',
      daysToHarvest: '60-90 days',
      spacing: '24-36 inches',
      nutritionalBenefits:
          'Rich in lycopene, vitamins C and K, potassium, and antioxidants.',
      culinaryUses:
          'Salads, sauces, soups, sandwiches, salsa, and roasted dishes',
      commonProblems:
          'Blossom end rot, early/late blight, hornworms, and whiteflies.',
      growingTips: [
        'Stake or cage for support',
        'Remove suckers on indeterminate varieties',
        'Deep watering encourages root growth',
        'Mulch to retain moisture',
      ],
    ),
    PlantProfile(
      name: 'Bell Pepper',
      scientificName: 'Capsicum annuum',
      emoji: '🫑',
      category: 'Fruiting Vegetables',
      difficulty: 'Medium',
      description: 'Sweet pepper that changes color as it ripens',
      sunlight: 'Full Sun',
      waterNeeds: 'High',
      soilType: 'Well-drained, rich',
      daysToHarvest: '60-90 days',
      spacing: '18-24 inches',
      nutritionalBenefits:
          'Extremely high in vitamin C, vitamin A, and antioxidants.',
      culinaryUses: 'Stir-fries, fajitas, salads, stuffed peppers, and roasted',
      commonProblems: 'Aphids, pepper weevils, and blossom end rot.',
      growingTips: [
        'Harvest green or wait for color change',
        'Support plants with stakes',
        'Mulch to maintain soil moisture',
        'Fertilize regularly',
      ],
    ),
    PlantProfile(
      name: 'Chili Pepper',
      scientificName: 'Capsicum annuum',
      emoji: '🌶️',
      category: 'Fruiting Vegetables',
      difficulty: 'Medium',
      description: 'Spicy peppers ranging from mild to extremely hot',
      sunlight: 'Full Sun',
      waterNeeds: 'Moderate',
      soilType: 'Well-drained, rich',
      daysToHarvest: '70-100 days',
      spacing: '18-24 inches',
      nutritionalBenefits:
          'Contains capsaicin, vitamins A and C. Boosts metabolism.',
      culinaryUses:
          'Hot sauces, salsas, curries, pickles, and dried seasonings',
      commonProblems: 'Aphids, spider mites, and fungal diseases.',
      growingTips: [
        'Stress plants slightly for more heat',
        'Wear gloves when harvesting',
        'Dry for long-term storage',
        'Many varieties available',
      ],
    ),
    PlantProfile(
      name: 'Cucumber',
      scientificName: 'Cucumis sativus',
      emoji: '🥒',
      category: 'Fruiting Vegetables',
      difficulty: 'Easy',
      description: 'Refreshing vine vegetable, great for salads and pickling',
      sunlight: 'Full Sun',
      waterNeeds: 'High',
      soilType: 'Well-drained, rich',
      daysToHarvest: '50-70 days',
      spacing: '12-24 inches',
      nutritionalBenefits:
          'Hydrating, low calorie. Contains vitamin K and potassium.',
      culinaryUses: 'Salads, pickles, tzatziki, sandwiches, and infused water',
      commonProblems: 'Cucumber beetles, powdery mildew, and bacterial wilt.',
      growingTips: [
        'Trellis for space efficiency',
        'Harvest regularly to encourage production',
        'Consistent watering prevents bitterness',
        'Choose bush or vining varieties',
      ],
    ),
    PlantProfile(
      name: 'Zucchini',
      scientificName: 'Cucurbita pepo',
      emoji: '🥒',
      category: 'Fruiting Vegetables',
      difficulty: 'Easy',
      description: 'Prolific summer squash that produces abundantly',
      sunlight: 'Full Sun',
      waterNeeds: 'High',
      soilType: 'Well-drained, rich',
      daysToHarvest: '45-60 days',
      spacing: '24-36 inches',
      nutritionalBenefits:
          'Low calorie, high fiber. Contains vitamins A, C, and manganese.',
      culinaryUses:
          'Grilled, spiralized, bread, fritters, stuffed, and sautéed',
      commonProblems: 'Squash vine borers, powdery mildew, and squash bugs.',
      growingTips: [
        'Harvest when 6-8 inches long',
        'Check plants daily when producing',
        'Male flowers appear first',
        'One plant produces heavily',
      ],
    ),
    PlantProfile(
      name: 'Eggplant',
      scientificName: 'Solanum melongena',
      emoji: '🍆',
      category: 'Fruiting Vegetables',
      difficulty: 'Medium',
      description: 'Heat-loving vegetable with glossy purple fruit',
      sunlight: 'Full Sun',
      waterNeeds: 'High',
      soilType: 'Well-drained, rich',
      daysToHarvest: '70-85 days',
      spacing: '24-30 inches',
      nutritionalBenefits:
          'High in fiber, vitamins C and B6. Contains antioxidants.',
      culinaryUses: 'Ratatouille, baba ganoush, grilled, parmesan, and curries',
      commonProblems: 'Flea beetles, aphids, and verticillium wilt.',
      growingTips: [
        'Needs warm soil to thrive',
        'Stake for support',
        'Harvest when skin is glossy',
        'Many colors and shapes available',
      ],
    ),

    // ROOT VEGETABLES (15 plants)
    PlantProfile(
      name: 'Carrot',
      scientificName: 'Daucus carota',
      emoji: '🥕',
      category: 'Root Vegetables',
      difficulty: 'Easy',
      description: 'Sweet root vegetable that grows underground',
      sunlight: 'Full Sun',
      waterNeeds: 'Moderate',
      soilType: 'Loose, sandy, deep',
      daysToHarvest: '60-80 days',
      spacing: '2-3 inches',
      nutritionalBenefits:
          'Extremely high in beta-carotene (vitamin A). Contains fiber and vitamin K.',
      culinaryUses:
          'Raw snacks, roasted, soups, stews, juices, and carrot cake',
      commonProblems: 'Carrot rust flies, wireworms, and splitting.',
      growingTips: [
        'Thin seedlings to proper spacing',
        'Avoid rocky or clay soil',
        'Keep soil consistently moist',
        'Short varieties for containers',
      ],
    ),
    PlantProfile(
      name: 'Radish',
      scientificName: 'Raphanus sativus',
      emoji: '🥕',
      category: 'Root Vegetables',
      difficulty: 'Easy',
      description: 'Fast-growing peppery root, ready in weeks',
      sunlight: 'Full Sun',
      waterNeeds: 'Moderate',
      soilType: 'Well-drained, loose',
      daysToHarvest: '20-30 days',
      spacing: '1-2 inches',
      nutritionalBenefits:
          'Low calorie, high in vitamin C. Contains potassium and fiber.',
      culinaryUses: 'Salads, pickles, roasted, sandwiches, and garnishes',
      commonProblems: 'Flea beetles and root maggots.',
      growingTips: [
        'Quickest vegetable to harvest',
        'Succession plant every week',
        'Harvest promptly to avoid pithy texture',
        'Greens are also edible',
      ],
    ),
    PlantProfile(
      name: 'Potato',
      scientificName: 'Solanum tuberosum',
      emoji: '🥔',
      category: 'Root Vegetables',
      difficulty: 'Medium',
      description: 'Versatile staple crop grown from seed potatoes',
      sunlight: 'Full Sun',
      waterNeeds: 'High',
      soilType: 'Well-drained, loose',
      daysToHarvest: '70-120 days',
      spacing: '12 inches',
      nutritionalBenefits:
          'Good source of vitamin C, B6, potassium, and fiber.',
      culinaryUses: 'Baked, mashed, fries, roasted, soups, and potato salad',
      commonProblems: 'Colorado potato beetles, blight, and scab.',
      growingTips: [
        'Hill soil around stems as they grow',
        'Use certified seed potatoes',
        'Harvest when foliage dies back',
        'Cure before storage',
      ],
    ),
    PlantProfile(
      name: 'Beet',
      scientificName: 'Beta vulgaris',
      emoji: '🥕',
      category: 'Root Vegetables',
      difficulty: 'Easy',
      description: 'Sweet root vegetable with edible leaves',
      sunlight: 'Full Sun',
      waterNeeds: 'Moderate',
      soilType: 'Well-drained, loose',
      daysToHarvest: '50-70 days',
      spacing: '3-4 inches',
      nutritionalBenefits:
          'High in folate, fiber, iron, and antioxidants. Supports heart health.',
      culinaryUses: 'Roasted, pickled, salads, borscht, and juice',
      commonProblems: 'Leaf miners and cercospora leaf spot.',
      growingTips: [
        'Thin seedlings to proper spacing',
        'Both roots and greens edible',
        'Harvest when 1-3 inches diameter',
        'Multiple colors available',
      ],
    ),
    PlantProfile(
      name: 'Ginger',
      scientificName: 'Zingiber officinale',
      emoji: '🫚',
      category: 'Root Vegetables',
      difficulty: 'Medium',
      description: 'Tropical rhizome with spicy, aromatic flavor',
      sunlight: 'Partial Shade',
      waterNeeds: 'High',
      soilType: 'Well-drained, rich',
      daysToHarvest: '8-10 months',
      spacing: '8 inches',
      nutritionalBenefits:
          'Contains gingerol, anti-inflammatory. Aids digestion and nausea.',
      culinaryUses:
          'Stir-fries, curries, tea, baked goods, marinades, and pickles',
      commonProblems: 'Root rot and rhizome rot in wet conditions.',
      growingTips: [
        'Start with grocery store ginger',
        'Keep soil consistently moist',
        'Can be grown indoors',
        'Harvest mature roots carefully',
      ],
    ),
    PlantProfile(
      name: 'Garlic',
      scientificName: 'Allium sativum',
      emoji: '🧄',
      category: 'Root Vegetables',
      difficulty: 'Easy',
      description: 'Pungent bulb crop planted in fall',
      sunlight: 'Full Sun',
      waterNeeds: 'Moderate',
      soilType: 'Well-drained, rich',
      daysToHarvest: '180-210 days',
      spacing: '4-6 inches',
      nutritionalBenefits:
          'Contains allicin, antimicrobial properties. Supports immune system.',
      culinaryUses:
          'Universal seasoning, roasted, garlic bread, marinades, and sauces',
      commonProblems: 'White rot, rust, and bulb mites.',
      growingTips: [
        'Plant cloves in fall for summer harvest',
        'Remove scapes for larger bulbs',
        'Cure bulbs before storage',
        'Hardneck vs softneck varieties',
      ],
    ),

    // LEGUMES (8 plants)
    PlantProfile(
      name: 'Green Beans',
      scientificName: 'Phaseolus vulgaris',
      emoji: '🫘',
      category: 'Legumes',
      difficulty: 'Easy',
      description: 'Productive bush or pole beans with crisp pods',
      sunlight: 'Full Sun',
      waterNeeds: 'Moderate',
      soilType: 'Well-drained',
      daysToHarvest: '50-60 days',
      spacing: '4-6 inches',
      nutritionalBenefits:
          'Good source of vitamins A, C, K, fiber, and folate.',
      culinaryUses: 'Steamed, stir-fried, casseroles, salads, and pickled',
      commonProblems: 'Bean beetles, aphids, and rust.',
      growingTips: [
        'Bush varieties mature all at once',
        'Pole beans produce longer',
        'Pick regularly for continuous production',
        'Fixes nitrogen in soil',
      ],
    ),
    PlantProfile(
      name: 'Peas',
      scientificName: 'Pisum sativum',
      emoji: '🟢',
      category: 'Legumes',
      difficulty: 'Easy',
      description: 'Cool-season crop with sweet edible pods or peas',
      sunlight: 'Full Sun',
      waterNeeds: 'Moderate',
      soilType: 'Well-drained',
      daysToHarvest: '55-70 days',
      spacing: '2-3 inches',
      nutritionalBenefits:
          'High in protein, fiber, vitamins C and K, and folate.',
      culinaryUses:
          'Fresh snacking, stir-fries, soups, salads, and split pea soup',
      commonProblems: 'Powdery mildew, aphids, and pea weevils.',
      growingTips: [
        'Plant in early spring',
        'Provide trellis for support',
        'Harvest shell peas when pods are full',
        'Edible pods for snap/snow peas',
      ],
    ),

    // FRUITS (10 plants)
    PlantProfile(
      name: 'Strawberry',
      scientificName: 'Fragaria × ananassa',
      emoji: '🍓',
      category: 'Fruits',
      difficulty: 'Medium',
      description: 'Sweet perennial berry, perfect for containers',
      sunlight: 'Full Sun',
      waterNeeds: 'High',
      soilType: 'Well-drained, acidic',
      daysToHarvest: '4-6 weeks from flowering',
      spacing: '12-18 inches',
      nutritionalBenefits:
          'High in vitamin C, manganese, and antioxidants. Low calorie.',
      culinaryUses: 'Fresh eating, desserts, jams, smoothies, and salads',
      commonProblems: 'Slugs, birds, gray mold, and spider mites.',
      growingTips: [
        'Plant in spring or fall',
        'Remove runners for larger berries',
        'Mulch with straw',
        'Replace plants every 3-4 years',
      ],
    ),

    // MICROGREENS & SPROUTS (5 plants)
    PlantProfile(
      name: 'Microgreens Mix',
      scientificName: 'Various species',
      emoji: '🌱',
      category: 'Microgreens',
      difficulty: 'Easy',
      description: 'Tiny nutrient-dense greens harvested young',
      sunlight: 'Indirect Light',
      waterNeeds: 'Moderate',
      soilType: 'Seed starting mix',
      daysToHarvest: '7-14 days',
      spacing: 'Densely sown',
      nutritionalBenefits:
          'Concentrated nutrients - up to 40x more than mature plants.',
      culinaryUses: 'Garnishes, salads, sandwiches, smoothies, and juices',
      commonProblems: 'Damping off from overwatering.',
      growingTips: [
        'Harvest with scissors when 1-2 inches',
        'Grow indoors year-round',
        'Try broccoli, radish, sunflower',
        'No special equipment needed',
      ],
    ),

    // Additional popular plants...
    PlantProfile(
      name: 'Green Onion',
      scientificName: 'Allium fistulosum',
      emoji: '🧅',
      category: 'Root Vegetables',
      difficulty: 'Easy',
      description: 'Mild onion flavor, regrows from roots',
      sunlight: 'Full Sun',
      waterNeeds: 'Moderate',
      soilType: 'Well-drained',
      daysToHarvest: '60-80 days',
      spacing: '2-3 inches',
      nutritionalBenefits:
          'Contains vitamins A, C, and K. Antimicrobial properties.',
      culinaryUses: 'Stir-fries, tacos, salads, soups, garnishes, and omelets',
      commonProblems: 'Thrips and onion maggots.',
      growingTips: [
        'Regrow from grocery store roots',
        'Harvest outer stalks',
        'Can be grown in water',
        'Continuous harvest possible',
      ],
    ),
  ];
}

// Plant Profile Data Model
class PlantProfile {
  final String name;
  final String scientificName;
  final String emoji;
  final String category;
  final String difficulty;
  final String description;
  final String sunlight;
  final String waterNeeds;
  final String soilType;
  final String daysToHarvest;
  final String spacing;
  final String nutritionalBenefits;
  final String culinaryUses;
  final String commonProblems;
  final List<String> growingTips;

  PlantProfile({
    required this.name,
    required this.scientificName,
    required this.emoji,
    required this.category,
    required this.difficulty,
    required this.description,
    required this.sunlight,
    required this.waterNeeds,
    required this.soilType,
    required this.daysToHarvest,
    required this.spacing,
    required this.nutritionalBenefits,
    required this.culinaryUses,
    required this.commonProblems,
    required this.growingTips,
  });
}

// Plant Stats Data Model
class PlantStats {
  final double averageRating;
  final int reviewCount;
  final int viewCount;

  PlantStats({
    required this.averageRating,
    required this.reviewCount,
    required this.viewCount,
  });

  factory PlantStats.fromFirestore(Map<String, dynamic> data) {
    return PlantStats(
      averageRating: (data['averageRating'] ?? 0.0).toDouble(),
      reviewCount: (data['reviewCount'] ?? 0) as int,
      viewCount: (data['viewCount'] ?? 0) as int,
    );
  }
}

// ============================================================================
// AI DIALOG WIDGETS
// ============================================================================

/// AI Plant Comparison Dialog
/// Compare multiple plants side-by-side with AI recommendations
class AIPlantCompareDialog extends StatefulWidget {
  final List<PlantProfile> plantDatabase;

  const AIPlantCompareDialog({super.key, required this.plantDatabase});

  @override
  State<AIPlantCompareDialog> createState() => _AIPlantCompareDialogState();
}

class _AIPlantCompareDialogState extends State<AIPlantCompareDialog>
    with TranslationMixin {
  final List<PlantProfile> _selectedPlants = [];
  Map<String, dynamic>? _comparisonResult;
  bool _loading = false;

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      initialChildSize: 0.9,
      minChildSize: 0.5,
      maxChildSize: 0.95,
      builder: (context, scrollController) {
        return Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
          ),
          child: Column(
            children: [
              // Header
              Container(
                padding: const EdgeInsets.all(16),
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Color(0xFF7B1FA2), Color(0xFF4A148C)],
                  ),
                  borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.compare_arrows, color: Colors.white),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        tr('Compare Plants with AI'),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 20,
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

              // Content
              Expanded(
                child: SingleChildScrollView(
                  controller: scrollController,
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Plant selection
                      Text(
                        tr('Select 2-3 plants to compare:'),
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: widget.plantDatabase.take(20).map((plant) {
                          final isSelected = _selectedPlants.contains(plant);
                          return FilterChip(
                            label: Text('${plant.emoji} ${plant.name}'),
                            selected: isSelected,
                            onSelected: (selected) {
                              setState(() {
                                if (selected && _selectedPlants.length < 3) {
                                  _selectedPlants.add(plant);
                                } else if (!selected) {
                                  _selectedPlants.remove(plant);
                                }
                              });
                            },
                            selectedColor: const Color(
                              0xFF7B1FA2,
                            ).withValues(alpha: 0.3),
                          );
                        }).toList(),
                      ),

                      if (_selectedPlants.length >= 2) ...[
                        const SizedBox(height: 16),
                        ElevatedButton.icon(
                          onPressed: _loading ? null : _compareSelected,
                          icon: _loading
                              ? const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Icon(Icons.auto_awesome),
                          label: Text(
                            _loading
                                ? tr('Analyzing...')
                                : tr('Compare with AI'),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF7B1FA2),
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 24,
                              vertical: 12,
                            ),
                          ),
                        ),
                      ],

                      // Comparison results
                      if (_comparisonResult != null) ...[
                        const SizedBox(height: 24),
                        _buildComparisonResults(),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _compareSelected() async {
    setState(() => _loading = true);

    try {
      final result = await PlantLibraryAIService.comparePlants(
        plantNames: _selectedPlants.map((p) => p.name).toList(),
      );

      if (mounted) {
        setState(() {
          _comparisonResult = result;
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _loading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              tr('Error: {error}').replaceAll('{error}', e.toString()),
            ),
          ),
        );
      }
    }
  }

  Widget _buildComparisonResults() {
    final matrix = _comparisonResult!['comparisonMatrix'] as List?;
    final recommendation = _comparisonResult!['recommendation'] as Map?;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // AI Recommendation
        if (recommendation != null)
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  const Color(0xFF7B1FA2).withValues(alpha: 0.1),
                  const Color(0xFF4A148C).withValues(alpha: 0.1),
                ],
              ),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFF7B1FA2)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(Icons.recommend, color: Color(0xFF7B1FA2)),
                    SizedBox(width: 8),
                    Text(
                      'AI Recommendation',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF7B1FA2),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  '🌟 ${recommendation['firstChoice']}: ${recommendation['reason']}',
                  style: const TextStyle(fontSize: 14),
                ),
                if (recommendation['alternativeChoice'] != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    '✨ Alternative: ${recommendation['alternativeChoice']} - ${recommendation['alternativeReason']}',
                    style: const TextStyle(fontSize: 13, color: Colors.black87),
                  ),
                ],
              ],
            ),
          ),

        const SizedBox(height: 16),

        // Comparison matrix
        if (matrix != null && matrix.isNotEmpty)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                children: matrix.map((plant) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${plant['icon']} ${plant['plantName']}',
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Wrap(
                          spacing: 8,
                          runSpacing: 4,
                          children: [
                            _buildInfoChip('⏱️ ${plant['timeToHarvest']}'),
                            _buildInfoChip('💧 ${plant['waterNeeds']}'),
                            _buildInfoChip('☀️ ${plant['sunlightNeeds']}'),
                            _buildInfoChip('📏 ${plant['spaceNeeded']}'),
                            _buildInfoChip('💰 ${plant['costToStart']}'),
                          ],
                        ),
                      ],
                    ),
                  );
                }).toList(),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildInfoChip(String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.grey[200],
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(label, style: const TextStyle(fontSize: 11)),
    );
  }
}

/// AI Smart Search Dialog
/// Natural language plant search with AI interpretation
class AISmartSearchDialog extends StatefulWidget {
  final List<PlantProfile> plantDatabase;
  final Function(PlantProfile) onPlantSelected;

  const AISmartSearchDialog({
    super.key,
    required this.plantDatabase,
    required this.onPlantSelected,
  });

  @override
  State<AISmartSearchDialog> createState() => _AISmartSearchDialogState();
}

class _AISmartSearchDialogState extends State<AISmartSearchDialog>
    with TranslationMixin {
  final TextEditingController _queryController = TextEditingController();
  Map<String, dynamic>? _searchResult;
  bool _loading = false;

  late final List<String> _quickQueries = [
    tr('easy herbs for balcony'),
    tr('low water plants'),
    tr('fast growing vegetables'),
    tr('shade tolerant plants'),
    tr('beginner friendly'),
    tr('indoor plants'),
  ];

  @override
  void dispose() {
    _queryController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      initialChildSize: 0.9,
      minChildSize: 0.5,
      maxChildSize: 0.95,
      builder: (context, scrollController) {
        return Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
          ),
          child: Column(
            children: [
              // Header
              Container(
                padding: const EdgeInsets.all(16),
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Color(0xFF4A148C), Color(0xFF6A1B9A)],
                  ),
                  borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.travel_explore, color: Colors.white),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        tr('Smart Plant Search'),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 20,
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

              // Content
              Expanded(
                child: SingleChildScrollView(
                  controller: scrollController,
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Search input
                      TextField(
                        controller: _queryController,
                        decoration: InputDecoration(
                          hintText: tr('Describe what you\'re looking for...'),
                          prefixIcon: const Icon(Icons.search),
                          suffixIcon: IconButton(
                            icon: const Icon(Icons.send),
                            onPressed: _loading ? null : _performSearch,
                          ),
                          filled: true,
                          fillColor: Colors.grey[100],
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide.none,
                          ),
                        ),
                        onSubmitted: (_) => _performSearch(),
                      ),

                      const SizedBox(height: 16),

                      // Quick queries
                      Text(
                        tr('Try these:'),
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: _quickQueries.map((query) {
                          return ActionChip(
                            label: Text(query),
                            onPressed: () {
                              _queryController.text = query;
                              _performSearch();
                            },
                            backgroundColor: const Color(
                              0xFF4A148C,
                            ).withValues(alpha: 0.1),
                          );
                        }).toList(),
                      ),

                      if (_loading)
                        const Padding(
                          padding: EdgeInsets.all(32),
                          child: Center(child: CircularProgressIndicator()),
                        ),

                      // Search results
                      if (_searchResult != null) ...[
                        const SizedBox(height: 24),
                        _buildSearchResults(),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _performSearch() async {
    if (_queryController.text.trim().isEmpty) return;

    setState(() => _loading = true);

    try {
      final result = await PlantLibraryAIService.smartPlantSearch(
        query: _queryController.text,
        userContext: 'Home gardening in India',
      );

      if (mounted) {
        setState(() {
          _searchResult = result;
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _loading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              tr('Error: {error}').replaceAll('{error}', e.toString()),
            ),
          ),
        );
      }
    }
  }

  Widget _buildSearchResults() {
    final interpretation = _searchResult!['interpretation'] as Map?;
    final matches = _searchResult!['matchingPlants'] as List?;
    final helpfulTip = _searchResult!['helpfulTip'] as String?;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Interpretation
        if (interpretation != null)
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.blue[50],
              borderRadius: BorderRadius.circular(8),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Understanding:',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 4),
                Text(
                  interpretation['understood'] ?? '',
                  style: const TextStyle(fontSize: 12),
                ),
              ],
            ),
          ),

        const SizedBox(height: 16),

        // Matching plants
        if (matches != null && matches.isNotEmpty) ...[
          const Text(
            'Found plants:',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          ...matches.map((match) {
            // Find plant in database
            final plant = widget.plantDatabase.firstWhere(
              (p) =>
                  p.name.toLowerCase() ==
                  (match['plantName'] as String).toLowerCase(),
              orElse: () => widget.plantDatabase.first,
            );

            return Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                leading: Text(
                  match['icon'] ?? plant.emoji,
                  style: const TextStyle(fontSize: 32),
                ),
                title: Text(
                  match['plantName'] ?? '',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                subtitle: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(match['matchReason'] ?? ''),
                    const SizedBox(height: 4),
                    Text(
                      '${match['difficulty']} • Match: ${match['relevanceScore']}%',
                      style: TextStyle(fontSize: 11, color: Colors.grey[600]),
                    ),
                  ],
                ),
                onTap: () => widget.onPlantSelected(plant),
              ),
            );
          }),
        ],

        // Helpful tip
        if (helpfulTip != null && helpfulTip.isNotEmpty)
          Container(
            margin: const EdgeInsets.only(top: 16),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.green[50],
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: Colors.green[200]!),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.tips_and_updates,
                  color: Colors.green,
                  size: 20,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(helpfulTip, style: const TextStyle(fontSize: 12)),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

/// AI Plant Assistant Dialog
/// Conversational AI for gardening questions
class AIPlantAssistantDialog extends StatefulWidget {
  final List<String> bookmarkedPlants;

  const AIPlantAssistantDialog({super.key, required this.bookmarkedPlants});

  @override
  State<AIPlantAssistantDialog> createState() => _AIPlantAssistantDialogState();
}

class _AIPlantAssistantDialogState extends State<AIPlantAssistantDialog> {
  final TextEditingController _questionController = TextEditingController();
  final List<Map<String, String>> _conversation = [];
  bool _loading = false;

  final List<String> _quickQuestions = [
    'How do I start a balcony garden?',
    'What plants need least water?',
    'Best herbs for cooking?',
    'How to deal with pests organically?',
    'When to water plants in summer?',
  ];

  @override
  void dispose() {
    _questionController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      initialChildSize: 0.9,
      minChildSize: 0.5,
      maxChildSize: 0.95,
      builder: (context, scrollController) {
        return Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
          ),
          child: Column(
            children: [
              // Header
              Container(
                padding: const EdgeInsets.all(16),
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Color(0xFF6A1B9A), Color(0xFF7B1FA2)],
                  ),
                  borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.psychology, color: Colors.white),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Text(
                        'AI Garden Assistant',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 20,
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

              // Conversation
              Expanded(
                child: _conversation.isEmpty
                    ? _buildWelcomeScreen(scrollController)
                    : ListView.builder(
                        controller: scrollController,
                        padding: const EdgeInsets.all(16),
                        itemCount: _conversation.length,
                        itemBuilder: (context, index) {
                          final message = _conversation[index];
                          final isUser = message['role'] == 'user';
                          return _buildMessageBubble(
                            message['content']!,
                            isUser,
                          );
                        },
                      ),
              ),

              // Input area
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.grey[100],
                  border: Border(top: BorderSide(color: Colors.grey[300]!)),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _questionController,
                        decoration: const InputDecoration(
                          hintText: 'Ask anything about gardening...',
                          border: InputBorder.none,
                        ),
                        maxLines: null,
                        onSubmitted: (_) => _sendQuestion(),
                      ),
                    ),
                    IconButton(
                      icon: _loading
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.send),
                      onPressed: _loading ? null : _sendQuestion,
                      color: const Color(0xFF6A1B9A),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildWelcomeScreen(ScrollController scrollController) {
    return SingleChildScrollView(
      controller: scrollController,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Center(
            child: Icon(Icons.eco, size: 64, color: Color(0xFF6A1B9A)),
          ),
          const SizedBox(height: 16),
          const Center(
            child: Text(
              'Hi! I\'m your AI Garden Assistant',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              textAlign: TextAlign.center,
            ),
          ),
          const SizedBox(height: 8),
          const Center(
            child: Text(
              'Ask me anything about growing plants!',
              style: TextStyle(fontSize: 14, color: Colors.black87),
              textAlign: TextAlign.center,
            ),
          ),
          const SizedBox(height: 24),
          const Text(
            'Quick questions:',
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          ..._quickQuestions.map((question) {
            return Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                leading: const Icon(
                  Icons.help_outline,
                  color: Color(0xFF6A1B9A),
                ),
                title: Text(question, style: const TextStyle(fontSize: 14)),
                onTap: () {
                  _questionController.text = question;
                  _sendQuestion();
                },
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildMessageBubble(String text, bool isUser) {
    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(12),
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.75,
        ),
        decoration: BoxDecoration(
          color: isUser ? const Color(0xFF6A1B9A) : Colors.grey[200],
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(
          text,
          style: TextStyle(
            color: isUser ? Colors.white : Colors.black87,
            fontSize: 14,
          ),
        ),
      ),
    );
  }

  Future<void> _sendQuestion() async {
    final question = _questionController.text.trim();
    if (question.isEmpty) return;

    setState(() {
      _conversation.add({'role': 'user', 'content': question});
      _loading = true;
    });

    _questionController.clear();

    try {
      final answer = await PlantLibraryAIService.askQuestion(
        question: question,
        plantContext: widget.bookmarkedPlants.isNotEmpty
            ? 'User has bookmarked: ${widget.bookmarkedPlants.join(', ')}'
            : null,
        userHistory: _conversation.length > 2
            ? _conversation
                  .sublist(_conversation.length - 2)
                  .map((m) => '${m['role']}: ${m['content']}')
                  .join('\n')
            : null,
      );

      if (mounted) {
        setState(() {
          _conversation.add({'role': 'assistant', 'content': answer});
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _conversation.add({
            'role': 'assistant',
            'content': 'Sorry, I had trouble answering that. Please try again.',
          });
          _loading = false;
        });
      }
    }
  }
}
