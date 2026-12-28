import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'growing_guide_ai_service.dart';
import 'youtube_service.dart';
import '/services/config.dart';
import '/services/translation/translation_mixin.dart';

/// Growing Guides Library Screen
/// Comprehensive growing guides with step-by-step instructions, video tutorials,
/// composting guides, pest control, companion planting, and seasonal tips
class GrowingGuidesScreen extends StatefulWidget {
  const GrowingGuidesScreen({super.key});

  @override
  State<GrowingGuidesScreen> createState() => _GrowingGuidesScreenState();
}

class _GrowingGuidesScreenState extends State<GrowingGuidesScreen>
    with TranslationMixin {
  final TextEditingController _searchController = TextEditingController();
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  static const String _guidesCollection = 'growing_guides';

  List<Map<String, dynamic>> _guides = [];
  List<Map<String, dynamic>> _bookmarkedGuides = [];
  String _selectedCategory = 'All';
  String _searchQuery = '';
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    // Load local guides immediately (instant display)
    _guides = List<Map<String, dynamic>>.from(_guidesDatabase);
    _loading = false;
    debugPrint('✅ Loaded ${_guides.length} guides from local database');

    _setupRealtimeListeners();
    _loadBookmarks();
    _initializeDefaultGuides();
  }

  void _setupRealtimeListeners() {
    // Real-time listener for guides with error handling
    _firestore
        .collection(_guidesCollection)
        .orderBy('views', descending: true)
        .limit(100)
        .snapshots()
        .listen(
          (snapshot) {
            if (mounted) {
              if (snapshot.docs.isEmpty) {
                // No guides in Firestore, use local database
                debugPrint('⚠️ No guides in Firestore, using local database');
                setState(() {
                  _guides = List<Map<String, dynamic>>.from(_guidesDatabase);
                  _loading = false;
                });
              } else {
                setState(() {
                  _guides = snapshot.docs.map((doc) {
                    final data = doc.data();
                    data['id'] = doc.id;
                    return data;
                  }).toList();
                  _loading = false;
                });
                debugPrint('✅ Loaded ${_guides.length} guides from Firestore');
              }
            }
          },
          onError: (error) {
            debugPrint('⚠️ Firestore guides error: $error');
            // Fallback to local database on error
            if (mounted) {
              setState(() {
                _guides = List<Map<String, dynamic>>.from(_guidesDatabase);
                _loading = false;
              });
              debugPrint(
                '✅ Using ${_guides.length} guides from local database',
              );
            }
          },
        );
  }

  Future<void> _initializeDefaultGuides() async {
    try {
      // Check if guides collection is empty and initialize with default data
      final guidesSnapshot = await _firestore
          .collection(_guidesCollection)
          .limit(1)
          .get()
          .timeout(const Duration(seconds: 5));

      if (guidesSnapshot.docs.isEmpty) {
        debugPrint('🔄 Initializing default guides in Firestore...');
        // Add default guides to Firestore (batch operation for efficiency)
        final batch = _firestore.batch();
        for (var guide in _guidesDatabase) {
          final docRef = _firestore.collection(_guidesCollection).doc();
          batch.set(docRef, {
            ...guide,
            'timestamp': FieldValue.serverTimestamp(),
            'views': 0,
            'bookmarks': 0,
            'ratings': [],
            'averageRating': 0.0,
          });
        }
        await batch.commit();
        debugPrint(
          '✅ Initialized ${_guidesDatabase.length} guides in Firestore',
        );
      }
    } catch (e) {
      debugPrint('⚠️ Error initializing default guides: $e');
      // Continue using local database - no problem
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadBookmarks() async {
    setState(() => _loading = true);

    final sp = await SharedPreferences.getInstance();
    final bookmarksJson = sp.getStringList('garden_guide_bookmarks_v1') ?? [];

    _bookmarkedGuides = bookmarksJson
        .map((s) {
          try {
            return jsonDecode(s) as Map<String, dynamic>;
          } catch (_) {
            return <String, dynamic>{};
          }
        })
        .where((m) => m.isNotEmpty)
        .toList();

    setState(() => _loading = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F9F5),
      body: CustomScrollView(
        slivers: [
          _buildAppBar(),
          SliverToBoxAdapter(child: _buildSearchBar()),
          SliverToBoxAdapter(child: _buildCategoryFilter()),
          SliverToBoxAdapter(child: _buildAIFeatures()),
          _buildGuidesList(),
        ],
      ),
      floatingActionButton: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          FloatingActionButton(
            heroTag: 'ai_guide_generator',
            onPressed: _showAIGuideGenerator,
            backgroundColor: Colors.purple,
            child: const Icon(Icons.auto_awesome),
          ),
          const SizedBox(height: 12),
          FloatingActionButton(
            heroTag: 'ai_assistant',
            onPressed: _showAIAssistant,
            backgroundColor: const Color(0xFF6A1B9A),
            child: const Icon(Icons.chat),
          ),
        ],
      ),
    );
  }

  Widget _buildAppBar() {
    return SliverAppBar(
      expandedHeight: 140,
      floating: false,
      pinned: true,
      backgroundColor: const Color(0xFF6A1B9A),
      flexibleSpace: FlexibleSpaceBar(
        title: Text(
          tr('📚 Growing Guides'),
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
              colors: [Color(0xFF6A1B9A), Color(0xFF4A148C)],
            ),
          ),
          child: Stack(
            children: [
              Positioned(
                right: -30,
                bottom: -30,
                child: Icon(
                  Icons.menu_book,
                  size: 140,
                  color: Colors.white.withValues(alpha: 0.1),
                ),
              ),
              Positioned(
                left: 16,
                bottom: 50,
                child: Text(
                  tr('Expert Growing Knowledge'),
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

  Widget _buildSearchBar() {
    return Container(
      padding: const EdgeInsets.all(16),
      color: Colors.white,
      child: TextField(
        controller: _searchController,
        decoration: InputDecoration(
          hintText: tr('Search guides...'),
          prefixIcon: const Icon(Icons.search, color: Color(0xFF6A1B9A)),
          suffixIcon: _searchQuery.isNotEmpty
              ? IconButton(
                  icon: const Icon(Icons.clear),
                  onPressed: () {
                    _searchController.clear();
                    setState(() => _searchQuery = '');
                  },
                )
              : null,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: Colors.grey.shade300),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: Color(0xFF6A1B9A), width: 2),
          ),
          filled: true,
          fillColor: Colors.grey.shade50,
        ),
        onChanged: (value) {
          setState(() => _searchQuery = value.toLowerCase());
        },
      ),
    );
  }

  Widget _buildCategoryFilter() {
    final categories = [
      {'name': 'All', 'icon': Icons.apps},
      {'name': 'Planting', 'icon': Icons.park},
      {'name': 'Care', 'icon': Icons.healing},
      {'name': 'Pest Control', 'icon': Icons.bug_report},
      {'name': 'Composting', 'icon': Icons.recycling},
      {'name': 'Harvesting', 'icon': Icons.agriculture},
      {'name': 'Seasonal', 'icon': Icons.wb_sunny},
    ];

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16),
      color: Colors.white,
      child: SizedBox(
        height: 100,
        child: ListView.builder(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 8),
          itemCount: categories.length,
          itemBuilder: (context, i) {
            final category = categories[i];
            final isSelected = _selectedCategory == category['name'];

            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: GestureDetector(
                onTap: () {
                  setState(
                    () => _selectedCategory = category['name'] as String,
                  );
                },
                child: Column(
                  children: [
                    Container(
                      width: 60,
                      height: 60,
                      decoration: BoxDecoration(
                        color: isSelected
                            ? const Color(0xFF6A1B9A)
                            : Colors.grey.shade100,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: isSelected
                              ? const Color(0xFF6A1B9A)
                              : Colors.grey.shade300,
                          width: 2,
                        ),
                      ),
                      child: Icon(
                        category['icon'] as IconData,
                        color: isSelected ? Colors.white : Colors.grey.shade700,
                        size: 28,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      tr(category['name'] as String),
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: isSelected
                            ? FontWeight.bold
                            : FontWeight.normal,
                        color: isSelected
                            ? const Color(0xFF6A1B9A)
                            : Colors.grey.shade700,
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildAIFeatures() {
    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF6A1B9A), Color(0xFF4A148C)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF6A1B9A).withValues(alpha: 0.3),
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(
                  Icons.auto_awesome,
                  color: Colors.white,
                  size: 28,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      tr('AI-Powered Features'),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      tr('Personalized gardening guidance'),
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _buildAIFeatureButton(
                  icon: Icons.add_circle,
                  label: tr('Generate Guide'),
                  onTap: _showAIGuideGenerator,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildAIFeatureButton(
                  icon: Icons.tips_and_updates,
                  label: tr('Get Tips'),
                  onTap: _showSeasonalTips,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _buildAIFeatureButton(
            icon: Icons.video_library,
            label: tr('Watch Tutorial Videos'),
            onTap: _showYouTubeVideos,
            fullWidth: true,
          ),
        ],
      ),
    );
  }

  Widget _buildAIFeatureButton({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    bool fullWidth = false,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.white.withValues(alpha: 0.3)),
        ),
        child: Row(
          mainAxisSize: fullWidth ? MainAxisSize.max : MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: Colors.white, size: 20),
            const SizedBox(width: 8),
            Text(
              label,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildGuidesList() {
    if (_loading) {
      return const SliverFillRemaining(
        child: Center(
          child: CircularProgressIndicator(color: Color(0xFF6A1B9A)),
        ),
      );
    }

    final filteredGuides = _getFilteredGuides();

    if (filteredGuides.isEmpty) {
      return SliverFillRemaining(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.search_off, size: 80, color: Colors.grey[300]),
                const SizedBox(height: 16),
                Text(
                  tr('No guides found'),
                  style: TextStyle(fontSize: 18, color: Colors.grey[600]),
                ),
                const SizedBox(height: 8),
                Text(
                  'Try a different category or search term',
                  style: TextStyle(color: Colors.grey[500]),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
      );
    }

    return SliverPadding(
      padding: const EdgeInsets.all(16),
      sliver: SliverList(
        delegate: SliverChildBuilderDelegate(
          (context, index) => _buildGuideCard(filteredGuides[index]),
          childCount: filteredGuides.length,
        ),
      ),
    );
  }

  Widget _buildGuideCard(Map<String, dynamic> guide) {
    final title = guide['title'] ?? '';
    final category = guide['category'] ?? '';
    final difficulty = guide['difficulty'] ?? 'Medium';
    final duration = guide['duration'] ?? '';
    final steps = guide['steps'] as List? ?? [];
    final hasVideo =
        guide['videoUrl'] != null && (guide['videoUrl'] as String).isNotEmpty;
    final isBookmarked = _isBookmarked(guide);

    // Real-time stats from Firestore
    final views = guide['views'] ?? 0;
    final bookmarks = guide['bookmarks'] ?? 0;
    final ratings = guide['ratings'] as List? ?? [];
    final averageRating = guide['averageRating'] ?? 0.0;

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      elevation: 2,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  _getCategoryColor(category).withValues(alpha: 0.2),
                  _getCategoryColor(category).withValues(alpha: 0.1),
                ],
              ),
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(16),
              ),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: _getCategoryColor(category),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    _getCategoryIcon(category),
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
                        title,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          _buildBadge(
                            category,
                            _getCategoryColor(category),
                            Icons.category,
                          ),
                          const SizedBox(width: 8),
                          _buildBadge(
                            difficulty,
                            _getDifficultyColor(difficulty),
                            Icons.bar_chart,
                          ),
                          if (duration.isNotEmpty) ...[
                            const SizedBox(width: 8),
                            _buildBadge(
                              duration,
                              Colors.blue,
                              Icons.access_time,
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: Icon(
                    isBookmarked ? Icons.bookmark : Icons.bookmark_border,
                    color: isBookmarked ? Colors.amber : Colors.grey,
                  ),
                  onPressed: () => _toggleBookmark(guide),
                ),
              ],
            ),
          ),

          // Steps Preview
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Steps:',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF6A1B9A),
                  ),
                ),
                const SizedBox(height: 8),
                ...steps
                    .take(3)
                    .toList()
                    .asMap()
                    .entries
                    .map(
                      (entry) => Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              width: 24,
                              height: 24,
                              decoration: BoxDecoration(
                                color: const Color(
                                  0xFF6A1B9A,
                                ).withValues(alpha: 0.2),
                                shape: BoxShape.circle,
                              ),
                              child: Center(
                                child: Text(
                                  '${entry.key + 1}',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                    color: Color(0xFF6A1B9A),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                entry.value.toString(),
                                style: TextStyle(
                                  fontSize: 13,
                                  color: Colors.grey[700],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                if (steps.length > 3)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      '+ ${steps.length - 3} more steps',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey[600],
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  ),
              ],
            ),
          ),

          // Real-time Stats Bar
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: Colors.grey.shade50,
              border: Border(top: BorderSide(color: Colors.grey.shade200)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildStatItem(
                  Icons.visibility_outlined,
                  '$views',
                  tr('Views'),
                ),
                _buildStatItem(
                  Icons.bookmark_border,
                  '$bookmarks',
                  tr('Bookmarks'),
                ),
                if (ratings.isNotEmpty)
                  _buildStatItem(
                    Icons.star,
                    averageRating.toStringAsFixed(1),
                    tr(
                      '{count} ratings',
                    ).replaceAll('{count}', '${ratings.length}'),
                  ),
              ],
            ),
          ),

          // Action Buttons
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _viewFullGuide(guide),
                    icon: const Icon(Icons.visibility),
                    label: Text(tr('View Full Guide')),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFF6A1B9A),
                      side: const BorderSide(color: Color(0xFF6A1B9A)),
                    ),
                  ),
                ),
                if (hasVideo) ...[
                  const SizedBox(width: 12),
                  ElevatedButton.icon(
                    onPressed: () => _playVideo(guide['videoUrl'] as String),
                    icon: const Icon(Icons.play_circle_fill),
                    label: Text(tr('Video')),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.red,
                      foregroundColor: Colors.white,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBadge(String label, Color color, IconData icon) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: color),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              color: color,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  // HELPER METHODS
  List<Map<String, dynamic>> _getFilteredGuides() {
    var guides = List<Map<String, dynamic>>.from(_guides);

    // Filter by category
    if (_selectedCategory != 'All') {
      guides = guides.where((g) => g['category'] == _selectedCategory).toList();
    }

    // Filter by search
    if (_searchQuery.isNotEmpty) {
      guides = guides.where((g) {
        final title = (g['title'] as String? ?? '').toLowerCase();
        final category = (g['category'] as String? ?? '').toLowerCase();
        final steps = (g['steps'] as List? ?? [])
            .map((s) => s.toString().toLowerCase())
            .join(' ');

        return title.contains(_searchQuery) ||
            category.contains(_searchQuery) ||
            steps.contains(_searchQuery);
      }).toList();
    }

    return guides;
  }

  Widget _buildStatItem(IconData icon, String value, String label) {
    return Column(
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 16,
              color: icon == Icons.star ? Colors.amber : Colors.grey.shade600,
            ),
            const SizedBox(width: 4),
            Text(
              value,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: Color(0xFF6A1B9A),
              ),
            ),
          ],
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: TextStyle(fontSize: 10, color: Colors.grey.shade600),
        ),
      ],
    );
  }

  bool _isBookmarked(Map<String, dynamic> guide) {
    return _bookmarkedGuides.any((b) => b['title'] == guide['title']);
  }

  Color _getCategoryColor(String category) {
    switch (category) {
      case 'Planting':
        return Colors.green;
      case 'Care':
        return Colors.blue;
      case 'Pest Control':
        return Colors.orange;
      case 'Composting':
        return Colors.brown;
      case 'Harvesting':
        return Colors.purple;
      case 'Seasonal':
        return Colors.teal;
      default:
        return Colors.grey;
    }
  }

  IconData _getCategoryIcon(String category) {
    switch (category) {
      case 'Planting':
        return Icons.park;
      case 'Care':
        return Icons.healing;
      case 'Pest Control':
        return Icons.bug_report;
      case 'Composting':
        return Icons.recycling;
      case 'Harvesting':
        return Icons.agriculture;
      case 'Seasonal':
        return Icons.wb_sunny;
      default:
        return Icons.help_outline;
    }
  }

  Color _getDifficultyColor(String difficulty) {
    switch (difficulty.toLowerCase()) {
      case 'easy':
      case 'beginner':
        return Colors.green;
      case 'medium':
      case 'intermediate':
        return Colors.orange;
      case 'hard':
      case 'advanced':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  // ACTIONS
  Future<void> _viewFullGuide(Map<String, dynamic> guide) async {
    // Increment view count in Firestore
    final guideId = guide['id'] as String?;
    if (guideId != null) {
      try {
        await _firestore.collection(_guidesCollection).doc(guideId).update({
          'views': FieldValue.increment(1),
        });
      } catch (e) {
        debugPrint('Error updating views: $e');
      }
    }

    if (!mounted) return;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.9,
        minChildSize: 0.5,
        maxChildSize: 0.95,
        builder: (context, scrollController) => Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
          ),
          child: Column(
            children: [
              // Handle
              Container(
                margin: const EdgeInsets.symmetric(vertical: 12),
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey[300],
                  borderRadius: BorderRadius.circular(2),
                ),
              ),

              // Content
              Expanded(
                child: ListView(
                  controller: scrollController,
                  padding: const EdgeInsets.all(24),
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: _getCategoryColor(guide['category'] ?? ''),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Icon(
                            _getCategoryIcon(guide['category'] ?? ''),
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
                                guide['title'] ?? '',
                                style: const TextStyle(
                                  fontSize: 24,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                guide['category'] ?? '',
                                style: TextStyle(
                                  fontSize: 14,
                                  color: Colors.grey[600],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 24),
                    const Divider(),
                    const SizedBox(height: 16),

                    const Text(
                      'Complete Steps:',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF6A1B9A),
                      ),
                    ),
                    const SizedBox(height: 16),

                    ...(guide['steps'] as List? ?? []).asMap().entries.map(
                      (entry) => Padding(
                        padding: const EdgeInsets.only(bottom: 20),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              width: 36,
                              height: 36,
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(
                                  colors: [
                                    Color(0xFF6A1B9A),
                                    Color(0xFF4A148C),
                                  ],
                                ),
                                borderRadius: BorderRadius.circular(18),
                              ),
                              child: Center(
                                child: Text(
                                  '${entry.key + 1}',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 16,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Text(
                                entry.value.toString(),
                                style: const TextStyle(
                                  fontSize: 15,
                                  height: 1.5,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                    if (guide['tips'] != null) ...[
                      const SizedBox(height: 24),
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.amber.shade50,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: Colors.amber.shade200),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(Icons.lightbulb, color: Colors.amber[700]),
                                const SizedBox(width: 8),
                                Text(
                                  'Pro Tips',
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.amber[900],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            ...(guide['tips'] as List? ?? []).map(
                              (tip) => Padding(
                                padding: const EdgeInsets.only(bottom: 8),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      '• ',
                                      style: TextStyle(
                                        fontSize: 14,
                                        color: Colors.amber[900],
                                      ),
                                    ),
                                    Expanded(
                                      child: Text(
                                        tip.toString(),
                                        style: TextStyle(
                                          fontSize: 14,
                                          color: Colors.amber[900],
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],

                    // Rating Section
                    const SizedBox(height: 24),
                    const Divider(),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        const Text(
                          'Rate this guide:',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF6A1B9A),
                          ),
                        ),
                        const SizedBox(width: 16),
                        ...List.generate(5, (index) {
                          return IconButton(
                            icon: Icon(
                              index < (guide['averageRating'] ?? 0).round()
                                  ? Icons.star
                                  : Icons.star_border,
                              color: Colors.amber,
                            ),
                            onPressed: () => _rateGuide(guide, index + 1),
                          );
                        }),
                      ],
                    ),
                    if ((guide['ratings'] as List?)?.isNotEmpty ?? false)
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Text(
                          '⭐ ${(guide['averageRating'] ?? 0).toStringAsFixed(1)} / 5 (${(guide['ratings'] as List).length} ratings)',
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.grey[600],
                          ),
                        ),
                      ),

                    const SizedBox(height: 32),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _rateGuide(Map<String, dynamic> guide, int rating) async {
    final guideId = guide['id'] as String?;
    if (guideId == null) return;

    try {
      final docRef = _firestore.collection(_guidesCollection).doc(guideId);
      final ratings = List<int>.from(guide['ratings'] ?? []);

      // Add new rating
      ratings.add(rating);

      // Calculate new average
      final average = ratings.reduce((a, b) => a + b) / ratings.length;

      await docRef.update({'ratings': ratings, 'averageRating': average});

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            tr('⭐ Rated {rating} stars!').replaceAll('{rating}', '$rating'),
          ),
          duration: const Duration(seconds: 1),
        ),
      );

      // Close the modal
      Navigator.pop(context);
    } catch (e) {
      debugPrint('Error rating guide: $e');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            tr('❌ Error rating guide: {error}').replaceAll('{error}', '$e'),
          ),
        ),
      );
    }
  }

  Future<void> _playVideo(String videoUrl) async {
    final uri = Uri.parse(videoUrl);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } else {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(tr('Could not open video')),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _toggleBookmark(Map<String, dynamic> guide) async {
    final isBookmarked = _isBookmarked(guide);
    final guideId = guide['id'] as String?;

    if (isBookmarked) {
      _bookmarkedGuides.removeWhere((b) => b['title'] == guide['title']);

      // Decrement bookmark count in Firestore
      if (guideId != null) {
        try {
          await _firestore.collection(_guidesCollection).doc(guideId).update({
            'bookmarks': FieldValue.increment(-1),
          });
        } catch (e) {
          debugPrint('Error updating bookmarks: $e');
        }
      }
    } else {
      _bookmarkedGuides.add(guide);

      // Increment bookmark count in Firestore
      if (guideId != null) {
        try {
          await _firestore.collection(_guidesCollection).doc(guideId).update({
            'bookmarks': FieldValue.increment(1),
          });
        } catch (e) {
          debugPrint('Error updating bookmarks: $e');
        }
      }
    }

    // Save to local storage for user-specific bookmarks
    final sp = await SharedPreferences.getInstance();
    final list = _bookmarkedGuides.map((g) => jsonEncode(g)).toList();
    await sp.setStringList('garden_guide_bookmarks_v1', list);

    setState(() {});

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          isBookmarked ? tr('🔖 Bookmark removed') : tr('⭐ Guide bookmarked!'),
        ),
        duration: const Duration(seconds: 1),
      ),
    );
  }

  // GUIDES DATABASE
  static final List<Map<String, dynamic>> _guidesDatabase = [
    {
      'title': 'Starting Seeds Indoors',
      'category': 'Planting',
      'difficulty': 'Easy',
      'duration': '15 min',
      'steps': [
        'Choose appropriate containers with drainage holes',
        'Fill containers with seed starting mix',
        'Plant seeds at recommended depth (usually 2x seed size)',
        'Water gently to moisten soil',
        'Cover with plastic wrap to maintain humidity',
        'Place in warm location with indirect light',
        'Remove cover once seedlings emerge',
        'Transplant when seedlings have 2-3 true leaves',
      ],
      'tips': [
        'Label containers with plant name and date',
        'Keep soil moist but not waterlogged',
        'Provide bottom heat for faster germination',
      ],
      'videoUrl': 'https://youtube.com/watch?v=example',
    },
    {
      'title': 'Building a Compost Bin',
      'category': 'Composting',
      'difficulty': 'Medium',
      'duration': '1 hour',
      'steps': [
        'Choose location with good drainage and partial shade',
        'Gather materials: wire mesh, posts, or wooden pallets',
        'Create bin at least 3x3x3 feet for proper decomposition',
        'Ensure good air circulation with ventilation holes',
        'Start with brown layer (leaves, cardboard)',
        'Add green layer (kitchen scraps, grass)',
        'Water to maintain moisture like wrung-out sponge',
        'Turn compost every 2-3 weeks',
      ],
      'tips': [
        'Maintain 3:1 ratio of brown to green materials',
        'Chop materials smaller for faster decomposition',
        'Avoid meat, dairy, and oily foods',
      ],
    },
    {
      'title': 'Organic Pest Control',
      'category': 'Pest Control',
      'difficulty': 'Medium',
      'duration': '20 min',
      'steps': [
        'Identify pest type and damage patterns',
        'Remove affected plant parts if severely damaged',
        'Create neem oil spray: 2 tbsp neem oil + 1 tsp dish soap + 1 gallon water',
        'Spray thoroughly on all plant surfaces',
        'Apply in early morning or evening to prevent leaf burn',
        'Repeat every 7-14 days until pests are controlled',
        'Introduce beneficial insects like ladybugs',
        'Maintain plant health with proper watering and fertilizing',
      ],
      'tips': [
        'Test spray on small area first',
        'Avoid spraying during hot sunlight',
        'Companion plant with pest-repelling herbs',
      ],
    },
    {
      'title': 'Proper Watering Techniques',
      'category': 'Care',
      'difficulty': 'Easy',
      'duration': '10 min',
      'steps': [
        'Water in early morning to reduce evaporation',
        'Feel soil 2 inches deep - water if dry',
        'Water deeply at root zone, not leaves',
        'Use soaker hoses or drip irrigation for efficiency',
        'Apply 1-2 inches of water per week',
        'Mulch around plants to retain moisture',
        'Adjust frequency based on weather and plant needs',
      ],
      'tips': [
        'Wilting in evening means underwatered',
        'Yellow leaves may indicate overwatering',
        'Clay soil needs less frequent watering than sandy soil',
      ],
    },
    {
      'title': 'Harvesting Tomatoes',
      'category': 'Harvesting',
      'difficulty': 'Easy',
      'duration': '5 min',
      'steps': [
        'Wait until tomatoes are fully colored',
        'Gently twist and pull fruit from vine',
        'Leave slightly underripe tomatoes to ripen on counter',
        'Harvest regularly to encourage more production',
        'Store at room temperature, not refrigerator',
        'Use within 7-10 days for best flavor',
      ],
      'tips': [
        'Harvest in morning for best flavor',
        'Don\'t wash until ready to use',
        'Green tomatoes can be ripened in paper bag',
      ],
    },
    {
      'title': 'Spring Garden Preparation',
      'category': 'Seasonal',
      'difficulty': 'Medium',
      'duration': '2 hours',
      'steps': [
        'Remove winter debris and dead plants',
        'Test soil pH and nutrients',
        'Add compost or aged manure to beds',
        'Turn soil to depth of 8-12 inches',
        'Level and rake beds smooth',
        'Install trellises and supports',
        'Plan crop rotation from last year',
        'Start cool-season crops first',
      ],
      'tips': [
        'Don\'t work wet soil - it can compact',
        'Add organic matter to improve soil structure',
        'Wait until soil reaches 50°F to plant',
      ],
    },
    {
      'title': 'Companion Planting Guide',
      'category': 'Planting',
      'difficulty': 'Medium',
      'duration': '30 min',
      'steps': [
        'Learn beneficial plant combinations',
        'Plant tomatoes with basil and marigolds',
        'Grow carrots with onions and leeks',
        'Pair beans with corn and squash (Three Sisters)',
        'Plant herbs like rosemary to repel pests',
        'Avoid planting incompatible crops nearby',
        'Rotate plant families each season',
        'Observe and adjust based on results',
      ],
      'tips': [
        'Flowers attract pollinators and beneficials',
        'Strong-scented herbs confuse pests',
        'Some plants release growth-inhibiting chemicals',
      ],
    },
    {
      'title': 'Pruning Vegetables',
      'category': 'Care',
      'difficulty': 'Medium',
      'duration': '15 min',
      'steps': [
        'Sterilize pruning shears with rubbing alcohol',
        'Remove suckers from tomato plants weekly',
        'Pinch back cucumber and squash runners',
        'Trim damaged or diseased leaves immediately',
        'Remove lower leaves to improve air circulation',
        'Cut at 45-degree angle just above node',
        'Prune in morning so cuts dry quickly',
        'Don\'t remove more than 25% at once',
      ],
      'tips': [
        'Determinate tomatoes need minimal pruning',
        'Indeterminate varieties benefit from regular pruning',
        'Clean tools between plants to prevent disease',
      ],
    },

    // PLANT-SPECIFIC GUIDES
    {
      'title': 'Growing Perfect Tomatoes',
      'category': 'Planting',
      'difficulty': 'Easy',
      'duration': '30 min',
      'steps': [
        'Choose sunny location with 6-8 hours direct sunlight',
        'Prepare soil with compost and organic fertilizer',
        'Plant seedlings 2-3 feet apart for air circulation',
        'Bury stem deep - roots will grow along buried portion',
        'Install stakes or cages at planting time',
        'Water deeply 2-3 times per week, avoid overhead watering',
        'Mulch around plants to retain moisture and prevent disease',
        'Feed every 2 weeks with tomato fertilizer once fruiting begins',
        'Remove suckers from indeterminate varieties',
        'Harvest when fully colored and slightly soft',
      ],
      'tips': [
        'Morning watering prevents fungal diseases',
        'Calcium spray prevents blossom end rot',
        'Companion plant with basil for flavor and pest control',
        'Rotate location each year to prevent soil-borne diseases',
        'Cherry tomatoes are easiest for beginners',
      ],
    },
    {
      'title': 'Basil Care Guide',
      'category': 'Care',
      'difficulty': 'Easy',
      'duration': '10 min',
      'steps': [
        'Plant in well-draining soil with full sun (6+ hours)',
        'Space plants 12-18 inches apart',
        'Water when top inch of soil feels dry',
        'Pinch off flower buds to encourage leaf growth',
        'Harvest leaves regularly to promote bushiness',
        'Fertilize monthly with balanced organic fertilizer',
        'Protect from temperatures below 50°F',
        'Bring containers indoors before first frost',
      ],
      'tips': [
        'Pinch tips when plant reaches 6 inches tall',
        'Harvest in morning for strongest flavor',
        'Never harvest more than 1/3 of plant at once',
        'Basil repels flies and mosquitoes naturally',
        'Grows well in containers on sunny windowsills',
      ],
    },
    {
      'title': 'Lettuce Growing Success',
      'category': 'Planting',
      'difficulty': 'Easy',
      'duration': '20 min',
      'steps': [
        'Plant in early spring or fall for best results',
        'Choose location with partial shade in hot climates',
        'Sow seeds 1/4 inch deep, 1 inch apart',
        'Thin seedlings to 6-8 inches apart',
        'Keep soil consistently moist but not waterlogged',
        'Harvest outer leaves continuously (cut-and-come-again)',
        'Provide shade cloth in temperatures above 75°F',
        'Plant successive crops every 2 weeks for continuous harvest',
      ],
      'tips': [
        'Loose-leaf varieties are easier than head lettuce',
        'Lettuce bolts (goes to seed) in hot weather',
        'Grows well in containers and window boxes',
        'Ready to harvest in 30-45 days from seed',
        'Add compost tea for lush, tender leaves',
      ],
    },
    {
      'title': 'Pepper Plant Care',
      'category': 'Care',
      'difficulty': 'Medium',
      'duration': '25 min',
      'steps': [
        'Plant in full sun after last frost date',
        'Space plants 18-24 inches apart',
        'Water deeply once or twice weekly',
        'Mulch with organic material to regulate soil temperature',
        'Support plants with stakes as they grow heavy with fruit',
        'Feed with balanced fertilizer every 3-4 weeks',
        'Remove early flowers for stronger plant development',
        'Harvest peppers with pruning shears to avoid damaging plant',
      ],
      'tips': [
        'Hot peppers need less water than sweet peppers',
        'Peppers prefer consistent moisture - not wet/dry cycles',
        'Yellowing leaves often indicate nutrient deficiency',
        'Green peppers left on plant will ripen to red/yellow',
        'Companion plant with basil, oregano, and tomatoes',
      ],
    },
    {
      'title': 'Cucumber Growing Guide',
      'category': 'Planting',
      'difficulty': 'Easy',
      'duration': '30 min',
      'steps': [
        'Plant after soil warms to 70°F',
        'Create mounds or hills for better drainage',
        'Plant 3-4 seeds per hill, thin to 2 strongest',
        'Install trellis for vertical growing (saves space)',
        'Water deeply and consistently - 1-2 inches per week',
        'Mulch heavily to retain moisture',
        'Fertilize when vines start running and when flowering',
        'Harvest cucumbers when firm and green, before yellowing',
        'Pick regularly to encourage continued production',
      ],
      'tips': [
        'Vertical growing prevents curved cucumbers',
        'Bitter cucumbers result from water stress',
        'Plant bush varieties for containers',
        'Bees are essential for pollination',
        'Pickle cucumbers when 2-4 inches, slicing when 6-8 inches',
      ],
    },
    {
      'title': 'Carrot Growing Essentials',
      'category': 'Planting',
      'difficulty': 'Medium',
      'duration': '45 min',
      'steps': [
        'Prepare loose, stone-free soil at least 12 inches deep',
        'Sow seeds directly - carrots don\'t transplant well',
        'Plant seeds 1/4 inch deep, cover lightly with soil',
        'Keep soil consistently moist until germination (10-14 days)',
        'Thin seedlings to 2-3 inches apart',
        'Mulch to keep soil cool and moist',
        'Avoid nitrogen-heavy fertilizers (causes forked roots)',
        'Harvest when tops are 3/4 to 1 inch in diameter',
      ],
      'tips': [
        'Mix carrot seeds with sand for easier sowing',
        'Choose short varieties for heavy or shallow soil',
        'Carrots sweeten after light frost',
        'Leave in ground with mulch for winter storage',
        'Companion plant with onions to repel carrot fly',
      ],
    },
    {
      'title': 'Growing Leafy Greens',
      'category': 'Planting',
      'difficulty': 'Easy',
      'duration': '20 min',
      'steps': [
        'Plant spinach, kale, chard in cool weather',
        'Choose location with partial shade in hot climates',
        'Sow seeds 1/2 inch deep, 2 inches apart',
        'Thin to 6-8 inches apart for full-sized plants',
        'Water regularly to keep leaves tender',
        'Harvest outer leaves continuously',
        'Provide shade cloth when temperatures exceed 80°F',
        'Plant every 2-3 weeks for continuous harvest',
      ],
      'tips': [
        'Kale tastes better after frost exposure',
        'Swiss chard tolerates heat better than spinach',
        'Collards are the most heat-tolerant greens',
        'Baby greens ready in 21-30 days',
        'Grow in containers for easy succession planting',
      ],
    },
    {
      'title': 'Herb Garden Basics',
      'category': 'Planting',
      'difficulty': 'Easy',
      'duration': '30 min',
      'steps': [
        'Choose sunny location (6+ hours for most herbs)',
        'Plant Mediterranean herbs (rosemary, thyme) in well-draining soil',
        'Give mint its own container (spreads aggressively)',
        'Space plants according to mature size',
        'Water when top inch of soil is dry',
        'Harvest regularly to encourage bushy growth',
        'Pinch back flowering stems on leafy herbs',
        'Mulch around plants to suppress weeds',
      ],
      'tips': [
        'Herbs have fewer pest problems than vegetables',
        'Most herbs prefer slightly dry conditions',
        'Harvest in morning after dew dries for best oils',
        'Perennial herbs: rosemary, thyme, oregano, sage',
        'Annual herbs: basil, cilantro, dill, parsley',
      ],
    },
    {
      'title': 'Growing Strawberries',
      'category': 'Planting',
      'difficulty': 'Medium',
      'duration': '40 min',
      'steps': [
        'Choose June-bearing or ever-bearing varieties',
        'Plant in early spring in full sun location',
        'Space plants 12-18 inches apart in raised beds',
        'Set crown at soil level - not too deep or shallow',
        'Remove flowers first year for stronger plants',
        'Water deeply once or twice per week',
        'Fertilize monthly during growing season',
        'Mulch with straw to keep berries clean',
        'Remove runners unless propagating new plants',
      ],
      'tips': [
        'Replace plants every 3-4 years for best production',
        'Protect from birds with netting when fruiting',
        'Alpine strawberries grow well in shade',
        'Hanging baskets work great for small spaces',
        'Companion plant with borage to improve flavor',
      ],
    },
    {
      'title': 'Bean Growing Guide',
      'category': 'Planting',
      'difficulty': 'Easy',
      'duration': '25 min',
      'steps': [
        'Plant after last frost when soil is warm',
        'Choose bush beans for easy care or pole beans for space',
        'Plant seeds 1 inch deep, 3-4 inches apart',
        'Install trellises for pole beans before planting',
        'Water regularly but avoid overhead watering',
        'Don\'t over-fertilize (beans fix their own nitrogen)',
        'Harvest regularly to encourage production',
        'Pick beans when pods are firm and seeds small',
      ],
      'tips': [
        'Bush beans mature faster but produce shorter period',
        'Pole beans produce longer but need support',
        'Plant successive crops every 2 weeks',
        'Beans improve soil nitrogen for next crop',
        'Companion plant with corn, squash (Three Sisters)',
      ],
    },
    {
      'title': 'Zucchini Success Tips',
      'category': 'Planting',
      'difficulty': 'Easy',
      'duration': '30 min',
      'steps': [
        'Plant after all danger of frost has passed',
        'Space plants 3-4 feet apart (they spread!)',
        'Plant in mounds for better drainage',
        'Water deeply at base of plant, not leaves',
        'Mulch around plants to suppress weeds',
        'Hand-pollinate if you see flowers but no fruit',
        'Harvest when 6-8 inches long for best flavor',
        'Check daily - zucchini grows fast!',
      ],
      'tips': [
        'One or two plants enough for most families',
        'Pick small for tender texture and better taste',
        'Zucchini flowers are edible and delicious',
        'Watch for squash vine borers at stem base',
        'Companion plant with nasturtiums to repel pests',
      ],
    },
    {
      'title': 'Growing Garlic Successfully',
      'category': 'Planting',
      'difficulty': 'Easy',
      'duration': '35 min',
      'steps': [
        'Plant individual cloves in fall (October-November)',
        'Choose largest cloves from healthy bulbs',
        'Plant pointed end up, 2 inches deep',
        'Space cloves 6 inches apart in rows',
        'Mulch heavily with straw after planting',
        'Water regularly during spring growth',
        'Cut off flower stalks (scapes) when they appear',
        'Harvest when lower leaves turn brown (June-July)',
        'Cure bulbs in dry, shaded area for 2-3 weeks',
      ],
      'tips': [
        'Hardneck varieties better for cold climates',
        'Softneck varieties store longer',
        'Garlic scapes are delicious in stir-fries',
        'Save biggest bulbs for replanting',
        'Companion plant with tomatoes and roses',
      ],
    },
    {
      'title': 'Onion Growing Guide',
      'category': 'Planting',
      'difficulty': 'Medium',
      'duration': '40 min',
      'steps': [
        'Choose day-length appropriate for your region',
        'Plant sets, transplants, or seeds in early spring',
        'Space plants 4-6 inches apart',
        'Plant in full sun with well-draining soil',
        'Keep soil consistently moist but not soggy',
        'Fertilize every 2-3 weeks with nitrogen fertilizer',
        'Stop watering when tops fall over',
        'Cure onions in warm, dry place for 2 weeks',
      ],
      'tips': [
        'Long-day onions for northern climates',
        'Short-day onions for southern regions',
        'Mulch helps with weed control',
        'Don\'t break tops over - let them fall naturally',
        'Store in cool, dry place with good air circulation',
      ],
    },
    {
      'title': 'Potato Growing Essentials',
      'category': 'Planting',
      'difficulty': 'Medium',
      'duration': '1 hour',
      'steps': [
        'Use certified seed potatoes, not grocery store',
        'Cut large potatoes into pieces with 2-3 eyes',
        'Let cut pieces dry 24 hours before planting',
        'Plant 4 inches deep in loose, well-draining soil',
        'Space 12 inches apart in rows',
        'Hill soil around plants as they grow',
        'Water regularly, especially during tuber formation',
        'Harvest new potatoes when plants flower',
        'Harvest mature potatoes after foliage dies back',
      ],
      'tips': [
        'Never eat green potatoes - they contain toxins',
        'Grow in containers or bags if space limited',
        'Mulch heavily instead of hilling to reduce work',
        'Avoid planting near tomatoes (same family)',
        'Store in cool, dark place - not refrigerator',
      ],
    },
    {
      'title': 'Growing Peas Successfully',
      'category': 'Planting',
      'difficulty': 'Easy',
      'duration': '30 min',
      'steps': [
        'Plant in early spring as soon as soil can be worked',
        'Choose location with full sun to partial shade',
        'Install trellis or support before planting',
        'Sow seeds 1 inch deep, 2 inches apart',
        'Water regularly to keep soil moist',
        'Mulch to keep roots cool in spring',
        'No fertilizer needed - peas fix nitrogen',
        'Harvest snow peas when pods are flat',
        'Harvest snap peas when pods are plump but tender',
        'Pick shell peas when pods are full',
      ],
      'tips': [
        'Peas prefer cool weather - plant early',
        'Edible-podded varieties don\'t need shelling',
        'Pick daily for continued production',
        'Plant fall crop 8-10 weeks before first frost',
        'Leaves and tendrils are edible too',
      ],
    },
    {
      'title': 'Radish Quick Growing',
      'category': 'Planting',
      'difficulty': 'Easy',
      'duration': '15 min',
      'steps': [
        'Plant every 2 weeks for continuous harvest',
        'Sow seeds 1/2 inch deep, 1 inch apart',
        'Thin to 2 inches apart for proper development',
        'Keep soil consistently moist',
        'Harvest when roots are 1 inch diameter',
        'Don\'t let radishes get too mature (woody)',
        'Pull entire plant when harvesting',
      ],
      'tips': [
        'Ready to harvest in just 21-30 days',
        'Perfect crop for kids and beginners',
        'Plant between slow-growing crops',
        'Radish greens are edible and nutritious',
        'Hot, dry conditions make radishes spicy and woody',
      ],
    },
    {
      'title': 'Growing Eggplant',
      'category': 'Planting',
      'difficulty': 'Medium',
      'duration': '35 min',
      'steps': [
        'Start seeds indoors 8-10 weeks before last frost',
        'Transplant when soil is warm (70°F+)',
        'Space plants 24-30 inches apart',
        'Provide full sun and rich, well-draining soil',
        'Mulch heavily to maintain soil warmth',
        'Water deeply and regularly',
        'Stake plants to support heavy fruit',
        'Fertilize every 2-3 weeks during production',
        'Harvest when skin is glossy and firm',
      ],
      'tips': [
        'Eggplant needs warm weather - be patient',
        'Flea beetles are common pest - use row covers',
        'Harvest frequently to encourage production',
        'Japanese varieties are easier than large Italian',
        'Companion plant with beans and thyme',
      ],
    },
    {
      'title': 'Squash and Pumpkin Care',
      'category': 'Care',
      'difficulty': 'Medium',
      'duration': '40 min',
      'steps': [
        'Plant in hills with rich compost',
        'Space plants 4-6 feet apart (they spread wide)',
        'Water deeply at base, avoid wetting leaves',
        'Hand-pollinate early morning if needed',
        'Mulch around plants to suppress weeds',
        'Watch for squash vine borers at stem base',
        'Support heavy fruits with boards or slings',
        'Harvest summer squash when small and tender',
        'Harvest winter squash when skin is hard',
      ],
      'tips': [
        'Plant on south side of corn for shade',
        'Powdery mildew is common - ensure air circulation',
        'Cure winter squash in sun for 10-14 days',
        'Leave stem attached when harvesting pumpkins',
        'Save seeds for planting or roasting',
      ],
    },

    // Additional Plant-Specific Guides for Complete Coverage
    {
      'title': 'Growing Spinach Successfully',
      'category': 'Planting',
      'difficulty': 'Easy',
      'duration': '20 min',
      'steps': [
        'Plant in early spring or fall for cool weather',
        'Choose location with full sun to partial shade',
        'Sow seeds 1/2 inch deep, 2 inches apart',
        'Thin seedlings to 4-6 inches apart',
        'Keep soil consistently moist',
        'Harvest outer leaves when 3-4 inches long',
        'Plant successive crops every 2 weeks',
      ],
      'tips': [
        'Spinach bolts quickly in hot weather',
        'Savoy varieties are cold-hardy',
        'Rich in iron and vitamins',
        'Grows well in containers',
      ],
    },
    {
      'title': 'Watering Schedule Guide',
      'category': 'Care',
      'difficulty': 'Easy',
      'duration': '15 min',
      'steps': [
        'Check soil moisture daily by feeling 2 inches deep',
        'Water early morning (6-10 AM) for best results',
        'Apply water at soil level, not on leaves',
        'Water deeply to encourage root growth',
        'Adjust frequency based on temperature and rainfall',
        'Container plants need more frequent watering',
        'Reduce watering in cloudy or cool weather',
      ],
      'tips': [
        'Drooping in morning means underwatered',
        'Yellow leaves may indicate overwatering',
        'Mulch reduces watering frequency by 50%',
        'Install drip irrigation for efficiency',
      ],
    },
    {
      'title': 'Natural Aphid Control',
      'category': 'Pest Control',
      'difficulty': 'Easy',
      'duration': '20 min',
      'steps': [
        'Spray aphids off plants with strong water stream',
        'Mix 1 tbsp dish soap with 1 quart water',
        'Spray soapy water on affected areas',
        'Introduce ladybugs (natural predators)',
        'Plant nasturtiums as trap crop',
        'Remove heavily infested leaves',
        'Repeat treatment every 2-3 days',
      ],
      'tips': [
        'Ladybugs eat up to 50 aphids per day',
        'Garlic spray also repels aphids',
        'Check undersides of leaves',
        'Ants farm aphids - control ants too',
      ],
    },
    {
      'title': 'Kitchen Scrap Composting',
      'category': 'Composting',
      'difficulty': 'Easy',
      'duration': '10 min',
      'steps': [
        'Collect vegetable scraps, fruit peels, coffee grounds',
        'Avoid meat, dairy, oils, and pet waste',
        'Chop large pieces into smaller bits',
        'Layer greens with browns (leaves, cardboard)',
        'Keep compost moist like wrung-out sponge',
        'Turn pile weekly to aerate',
        'Compost ready when dark and earthy smelling (2-6 months)',
      ],
      'tips': [
        'Eggshells add calcium',
        'Coffee grounds count as green material',
        'Banana peels are high in potassium',
        'Add newspaper for carbon',
      ],
    },
    {
      'title': 'When to Harvest Vegetables',
      'category': 'Harvesting',
      'difficulty': 'Medium',
      'duration': '15 min',
      'steps': [
        'Tomatoes: when fully colored and slightly soft',
        'Peppers: green or wait for color change',
        'Cucumbers: before yellowing, firm and green',
        'Zucchini: 6-8 inches for best flavor',
        'Lettuce: outer leaves when 4-6 inches',
        'Beans: pods firm, seeds small',
        'Carrots: when tops are 3/4-1 inch diameter',
      ],
      'tips': [
        'Harvest in morning for best quality',
        'Use clean, sharp tools',
        'Regular harvesting encourages production',
        'Don\'t wash until ready to use',
      ],
    },
    {
      'title': 'Fall Garden Cleanup',
      'category': 'Seasonal',
      'difficulty': 'Medium',
      'duration': '2 hours',
      'steps': [
        'Remove dead plants and debris',
        'Compost healthy plant material',
        'Burn or trash diseased plants',
        'Add compost or manure to empty beds',
        'Plant cover crops (clover, rye)',
        'Mulch perennial beds heavily',
        'Clean and store garden tools',
        'Drain and store hoses',
      ],
      'tips': [
        'Leave some seed heads for birds',
        'Mark perennial locations',
        'Take soil sample for testing',
        'Plan crop rotation for next season',
      ],
    },
    {
      'title': 'Growing Kale Year-Round',
      'category': 'Planting',
      'difficulty': 'Easy',
      'duration': '25 min',
      'steps': [
        'Plant in spring or late summer',
        'Space plants 12-18 inches apart',
        'Provide full sun to partial shade',
        'Water regularly, especially in heat',
        'Mulch around plants to retain moisture',
        'Fertilize monthly with balanced fertilizer',
        'Harvest outer leaves when 8-10 inches',
        'Kale sweetens after frost exposure',
      ],
      'tips': [
        'Lacinato (dinosaur) kale is most flavorful',
        'Curly kale is most cold-hardy',
        'Massage raw kale to tenderize',
        'Continues producing through winter',
      ],
    },
    {
      'title': 'Fertilizing Garden Plants',
      'category': 'Care',
      'difficulty': 'Medium',
      'duration': '30 min',
      'steps': [
        'Test soil to determine nutrient needs',
        'Apply compost as base fertilizer',
        'Use balanced 10-10-10 for general feeding',
        'High nitrogen (20-10-10) for leafy greens',
        'High phosphorus (10-20-10) for flowers/fruits',
        'Follow package directions for amounts',
        'Water after applying granular fertilizer',
        'Feed every 2-4 weeks during growing season',
      ],
      'tips': [
        'Organic options: compost, manure, fish emulsion',
        'Over-fertilizing causes more harm than good',
        'Foliar feeding for quick nutrient boost',
        'Stop fertilizing 6 weeks before frost',
      ],
    },
    {
      'title': 'Slug and Snail Control',
      'category': 'Pest Control',
      'difficulty': 'Easy',
      'duration': '20 min',
      'steps': [
        'Remove hiding places (boards, debris)',
        'Create beer traps in shallow containers',
        'Sprinkle diatomaceous earth around plants',
        'Use copper tape on raised beds',
        'Hand-pick at night with flashlight',
        'Encourage natural predators (birds, toads)',
        'Apply iron phosphate bait (organic)',
      ],
      'tips': [
        'Slugs/snails feed at night',
        'Most active in wet conditions',
        'Eggshells don\'t work well',
        'Coffee grounds may deter them',
      ],
    },
    {
      'title': 'Making Worm Compost',
      'category': 'Composting',
      'difficulty': 'Medium',
      'duration': '1 hour',
      'steps': [
        'Get or build worm bin with drainage',
        'Add bedding: shredded newspaper, cardboard',
        'Purchase red wiggler worms (1 lb for starter)',
        'Bury food scraps under bedding',
        'Keep bin moist but not wet',
        'Feed worms weekly',
        'Harvest castings every 3-6 months',
        'Separate worms from finished compost',
      ],
      'tips': [
        'Worms eat their weight in food daily',
        'Keep bin in 60-80°F temperature',
        'Avoid citrus, onions, garlic in excess',
        'Worm castings are black gold for gardens',
      ],
    },
    {
      'title': 'Storing Harvest Properly',
      'category': 'Harvesting',
      'difficulty': 'Medium',
      'duration': '30 min',
      'steps': [
        'Cure root vegetables in cool, dry place',
        'Store tomatoes at room temperature',
        'Refrigerate leafy greens in plastic bags',
        'Keep onions and garlic in mesh bags',
        'Freeze excess herbs in ice cube trays with oil',
        'Can tomatoes and pickles for long storage',
        'Dehydrate herbs and peppers',
        'Root cellar ideal for winter squash',
      ],
      'tips': [
        'Never refrigerate tomatoes',
        'Separate ethylene producers (apples) from others',
        'Check stored produce weekly',
        'Use damaged produce first',
      ],
    },
    {
      'title': 'Winter Garden Preparation',
      'category': 'Seasonal',
      'difficulty': 'Medium',
      'duration': '2 hours',
      'steps': [
        'Harvest remaining warm-season crops',
        'Plant cold-hardy vegetables (kale, spinach)',
        'Apply heavy mulch to perennial beds',
        'Protect tender plants with row covers',
        'Drain irrigation systems',
        'Add compost to empty beds',
        'Store garden tools properly',
        'Plan next season\'s garden layout',
      ],
      'tips': [
        'Cold frames extend growing season',
        'Garlic planted in fall for summer harvest',
        'Leaves make excellent free mulch',
        'Winter is ideal for soil improvement',
      ],
    },
    {
      'title': 'Growing Swiss Chard',
      'category': 'Planting',
      'difficulty': 'Easy',
      'duration': '20 min',
      'steps': [
        'Plant in spring after last frost',
        'Sow seeds 1/2 inch deep, 3 inches apart',
        'Thin to 6-8 inches between plants',
        'Provide full sun to partial shade',
        'Water regularly to keep leaves tender',
        'Harvest outer leaves when 6-8 inches',
        'Continues producing all season',
      ],
      'tips': [
        'Rainbow chard is colorful and nutritious',
        'More heat-tolerant than spinach',
        'High in vitamins A, K, and C',
        'Grows well in containers',
      ],
    },
    {
      'title': 'Mulching Best Practices',
      'category': 'Care',
      'difficulty': 'Easy',
      'duration': '30 min',
      'steps': [
        'Choose organic mulch (wood chips, straw, leaves)',
        'Apply 2-4 inches thick around plants',
        'Keep mulch 2-3 inches from plant stems',
        'Refresh mulch as it decomposes',
        'Use in spring after soil warms',
        'Apply in fall to protect roots',
        'Water before and after mulching',
      ],
      'tips': [
        'Mulch reduces watering by 50%',
        'Suppresses weeds effectively',
        'Regulates soil temperature',
        'Improves soil as it breaks down',
      ],
    },
    {
      'title': 'Tomato Hornworm Control',
      'category': 'Pest Control',
      'difficulty': 'Easy',
      'duration': '15 min',
      'steps': [
        'Inspect plants daily for damage',
        'Look for large green caterpillars',
        'Hand-pick and destroy hornworms',
        'Check for white cocoons (parasitic wasps)',
        'Leave parasitized hornworms on plant',
        'Apply BT (Bacillus thuringiensis) spray',
        'Plant marigolds and borage to deter',
      ],
      'tips': [
        'Hornworms can strip plant overnight',
        'Look for dark droppings on leaves',
        'Wasps are beneficial - protect them',
        'Till soil in fall to disrupt pupae',
      ],
    },
    {
      'title': 'Compost Tea Brewing',
      'category': 'Composting',
      'difficulty': 'Medium',
      'duration': '24 hours',
      'steps': [
        'Fill 5-gallon bucket with water',
        'Add 2 cups finished compost in mesh bag',
        'Add 1 tbsp molasses to feed microbes',
        'Use aquarium pump for aeration',
        'Brew for 24-48 hours with constant air',
        'Dilute 1:10 with water',
        'Apply to soil or spray on leaves',
        'Use within 4 hours of brewing',
      ],
      'tips': [
        'Aeration is critical for good bacteria',
        'Smell should be earthy, not rotten',
        'Boosts plant immunity and growth',
        'Apply every 2 weeks during growing season',
      ],
    },
    {
      'title': 'Harvesting and Drying Herbs',
      'category': 'Harvesting',
      'difficulty': 'Easy',
      'duration': '1 hour',
      'steps': [
        'Harvest in morning after dew dries',
        'Cut stems just before flowering',
        'Rinse gently and pat dry',
        'Bundle stems with rubber band',
        'Hang upside down in dark, dry place',
        'Dry for 1-2 weeks until crumbly',
        'Strip leaves from stems',
        'Store in airtight containers',
      ],
      'tips': [
        'Label containers with name and date',
        'Keep away from heat and light',
        'Dried herbs last 1 year',
        'Use dehydrator for faster drying',
      ],
    },
    {
      'title': 'Summer Garden Maintenance',
      'category': 'Seasonal',
      'difficulty': 'Medium',
      'duration': '1 hour',
      'steps': [
        'Water deeply in early morning',
        'Mulch heavily to retain moisture',
        'Harvest vegetables regularly',
        'Deadhead flowers for continued blooms',
        'Monitor for pests and diseases',
        'Provide shade for cool-season crops',
        'Feed plants every 2-3 weeks',
        'Stake tomatoes and support heavy fruits',
      ],
      'tips': [
        'Morning watering reduces disease',
        'Afternoon shade helps lettuce',
        'Regular harvesting increases yields',
        'Plant succession crops',
      ],
    },
    {
      'title': 'Growing Bell Peppers',
      'category': 'Planting',
      'difficulty': 'Medium',
      'duration': '30 min',
      'steps': [
        'Start seeds indoors 8 weeks before last frost',
        'Transplant when soil is 70°F+',
        'Space plants 18-24 inches apart',
        'Plant in full sun location',
        'Water deeply once or twice weekly',
        'Stake plants as they grow',
        'Fertilize when flowering begins',
        'Harvest green or wait for color',
      ],
      'tips': [
        'Green peppers are unripe colored peppers',
        'Red peppers are sweetest',
        'Companion plant with basil',
        'Peppers need consistent moisture',
      ],
    },
    {
      'title': 'Soil pH Management',
      'category': 'Care',
      'difficulty': 'Medium',
      'duration': '45 min',
      'steps': [
        'Test soil pH with kit or meter (ideal: 6.0-7.0)',
        'Add lime to raise pH (make less acidic)',
        'Add sulfur to lower pH (make more acidic)',
        'Mix amendments into top 6-8 inches',
        'Retest after 30 days',
        'Adjust gradually over time',
        'Maintain with organic matter',
      ],
      'tips': [
        'Blueberries prefer acidic soil (4.5-5.5)',
        'Most vegetables prefer 6.0-7.0',
        'Wood ash raises pH quickly',
        'Coffee grounds slightly acidify soil',
      ],
    },
    {
      'title': 'Whitefly Management',
      'category': 'Pest Control',
      'difficulty': 'Medium',
      'duration': '25 min',
      'steps': [
        'Identify tiny white flies on leaf undersides',
        'Use yellow sticky traps to monitor',
        'Spray with insecticidal soap',
        'Apply neem oil every 7 days',
        'Vacuum adults off plants gently',
        'Remove heavily infested leaves',
        'Introduce parasitic wasps',
        'Reflective mulch deters whiteflies',
      ],
      'tips': [
        'Check new plants before bringing home',
        'Whiteflies spread viruses',
        'Spray early morning or evening',
        'Multiple treatments necessary',
      ],
    },
    {
      'title': 'Bokashi Composting Method',
      'category': 'Composting',
      'difficulty': 'Medium',
      'duration': '30 min',
      'steps': [
        'Get bokashi bucket with tight lid',
        'Add food scraps in layers',
        'Sprinkle bokashi bran between layers',
        'Press down to remove air pockets',
        'Drain liquid (bokashi tea) every 2-3 days',
        'Fill bucket over 2-3 weeks',
        'Ferment sealed for 2 weeks',
        'Bury in garden or add to compost bin',
      ],
      'tips': [
        'Can compost meat, dairy, citrus',
        'Bokashi tea is powerful fertilizer (dilute 1:100)',
        'Fermented material breaks down quickly in soil',
        'Indoor-friendly composting method',
      ],
    },
    {
      'title': 'Curing and Storing Pumpkins',
      'category': 'Harvesting',
      'difficulty': 'Easy',
      'duration': '30 min',
      'steps': [
        'Harvest when skin is hard and fully colored',
        'Leave 3-4 inches of stem attached',
        'Cure in sun for 10-14 days',
        'Or cure indoors at 80-85°F',
        'Clean dirt with dry cloth (don\'t wash)',
        'Store in cool (50-55°F), dry place',
        'Check monthly for soft spots',
        'Use damaged pumpkins first',
      ],
      'tips': [
        'Properly cured pumpkins last 2-3 months',
        'Don\'t carry by stem - it may break',
        'Frost-damaged pumpkins won\'t store',
        'Save seeds for planting or roasting',
      ],
    },
  ];

  // AI FEATURES METHODS

  void _showAIGuideGenerator() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => AIGuideGeneratorDialog(),
    );
  }

  void _showSeasonalTips() {
    final now = DateTime.now();
    final season = _getCurrentSeason(now);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => SeasonalTipsDialog(season: season),
    );
  }

  void _showYouTubeVideos() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => const YouTubeVideosDialog(),
    );
  }

  void _showAIAssistant() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => const AIAssistantDialog(),
    );
  }

  String _getCurrentSeason(DateTime date) {
    final month = date.month;
    if (month >= 3 && month <= 5) return 'Spring';
    if (month >= 6 && month <= 8) return 'Summer';
    if (month >= 9 && month <= 11) return 'Fall';
    return 'Winter';
  }
}

// AI GUIDE GENERATOR DIALOG
class AIGuideGeneratorDialog extends StatefulWidget {
  const AIGuideGeneratorDialog({super.key});

  @override
  State<AIGuideGeneratorDialog> createState() => _AIGuideGeneratorDialogState();
}

class _AIGuideGeneratorDialogState extends State<AIGuideGeneratorDialog> {
  final _plantController = TextEditingController();
  String _experienceLevel = 'Beginner';
  String _climate = 'Tropical';
  String _gardenType = 'Container Garden';
  bool _isGenerating = false;
  Map<String, dynamic>? _generatedGuide;

  @override
  void dispose() {
    _plantController.dispose();
    super.dispose();
  }

  Future<void> _generateGuide() async {
    if (_plantController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a plant name')),
      );
      return;
    }

    setState(() {
      _isGenerating = true;
      _generatedGuide = null;
    });

    final result = await GrowingGuideAIService.generateCustomGuide(
      plantName: _plantController.text.trim(),
      experienceLevel: _experienceLevel,
      climate: _climate,
      gardenType: _gardenType,
    );

    setState(() {
      _isGenerating = false;
      if (result['success'] == true) {
        try {
          _generatedGuide = jsonDecode(result['guide']);
        } catch (e) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text('Error parsing guide: $e')));
        }
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(result['error'] ?? 'Failed to generate guide'),
          ),
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: MediaQuery.of(context).size.height * 0.9,
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Column(
        children: [
          Container(
            margin: const EdgeInsets.symmetric(vertical: 12),
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.grey[300],
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF6A1B9A), Color(0xFF4A148C)],
              ),
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(20),
              ),
            ),
            child: Row(
              children: [
                const Icon(Icons.auto_awesome, color: Colors.white, size: 28),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'AI Guide Generator',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        'Create custom growing guide',
                        style: TextStyle(color: Colors.white70, fontSize: 12),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close, color: Colors.white),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                TextField(
                  controller: _plantController,
                  decoration: const InputDecoration(
                    labelText: 'Plant Name',
                    hintText: 'e.g., Tomatoes, Basil, Lettuce',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.eco, color: Color(0xFF6A1B9A)),
                  ),
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  initialValue: _experienceLevel,
                  decoration: const InputDecoration(
                    labelText: 'Experience Level',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.star, color: Color(0xFF6A1B9A)),
                  ),
                  items: ['Beginner', 'Intermediate', 'Advanced']
                      .map(
                        (level) =>
                            DropdownMenuItem(value: level, child: Text(level)),
                      )
                      .toList(),
                  onChanged: (val) => setState(() => _experienceLevel = val!),
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  initialValue: _climate,
                  decoration: const InputDecoration(
                    labelText: 'Climate',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.wb_sunny, color: Color(0xFF6A1B9A)),
                  ),
                  items: ['Tropical', 'Temperate', 'Arid', 'Humid']
                      .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                      .toList(),
                  onChanged: (val) => setState(() => _climate = val!),
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  initialValue: _gardenType,
                  decoration: const InputDecoration(
                    labelText: 'Garden Type',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.yard, color: Color(0xFF6A1B9A)),
                  ),
                  items:
                      [
                            'Container Garden',
                            'Raised Bed',
                            'Ground Garden',
                            'Vertical Garden',
                          ]
                          .map(
                            (type) => DropdownMenuItem(
                              value: type,
                              child: Text(type),
                            ),
                          )
                          .toList(),
                  onChanged: (val) => setState(() => _gardenType = val!),
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: _isGenerating ? null : _generateGuide,
                    icon: _isGenerating
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              valueColor: AlwaysStoppedAnimation<Color>(
                                Colors.white,
                              ),
                            ),
                          )
                        : const Icon(Icons.auto_awesome),
                    label: Text(
                      _isGenerating ? 'Generating...' : 'Generate Custom Guide',
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF6A1B9A),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.all(16),
                    ),
                  ),
                ),
                if (_generatedGuide != null) ...[
                  const SizedBox(height: 24),
                  Card(
                    color: Colors.purple.shade50,
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _generatedGuide!['title'] ?? 'Custom Guide',
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF6A1B9A),
                            ),
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              _buildInfoChip(
                                _generatedGuide!['difficulty'] ?? 'Medium',
                                Icons.bar_chart,
                              ),
                              const SizedBox(width: 8),
                              _buildInfoChip(
                                _generatedGuide!['duration'] ?? '',
                                Icons.access_time,
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          const Text(
                            'Steps:',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF6A1B9A),
                            ),
                          ),
                          const SizedBox(height: 8),
                          ...(_generatedGuide!['steps'] as List? ?? [])
                              .asMap()
                              .entries
                              .map(
                                (entry) => Padding(
                                  padding: const EdgeInsets.only(bottom: 12),
                                  child: Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Container(
                                        width: 28,
                                        height: 28,
                                        decoration: const BoxDecoration(
                                          color: Color(0xFF6A1B9A),
                                          shape: BoxShape.circle,
                                        ),
                                        child: Center(
                                          child: Text(
                                            '${entry.key + 1}',
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontWeight: FontWeight.bold,
                                              fontSize: 12,
                                            ),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Text(
                                          entry.value.toString(),
                                          style: const TextStyle(fontSize: 13),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                          if (_generatedGuide!['tips'] != null) ...[
                            const SizedBox(height: 16),
                            const Text(
                              'Pro Tips:',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF6A1B9A),
                              ),
                            ),
                            const SizedBox(height: 8),
                            ...(_generatedGuide!['tips'] as List).map(
                              (tip) => Padding(
                                padding: const EdgeInsets.only(bottom: 6),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Icon(
                                      Icons.lightbulb,
                                      size: 16,
                                      color: Colors.amber,
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        tip.toString(),
                                        style: const TextStyle(fontSize: 12),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoChip(String label, IconData icon) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: const Color(0xFF6A1B9A).withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: const Color(0xFF6A1B9A)),
          const SizedBox(width: 4),
          Text(
            label,
            style: const TextStyle(
              fontSize: 11,
              color: Color(0xFF6A1B9A),
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

// SEASONAL TIPS DIALOG
class SeasonalTipsDialog extends StatefulWidget {
  final String season;

  const SeasonalTipsDialog({super.key, required this.season});

  @override
  State<SeasonalTipsDialog> createState() => _SeasonalTipsDialogState();
}

class _SeasonalTipsDialogState extends State<SeasonalTipsDialog> {
  String _climate = 'Tropical';
  String _gardenType = 'Container Garden';
  bool _isLoading = false;
  String? _tips;

  @override
  void initState() {
    super.initState();
    _loadTips();
  }

  Future<void> _loadTips() async {
    setState(() => _isLoading = true);

    final tips = await GrowingGuideAIService.getSeasonalRecommendations(
      season: widget.season,
      climate: _climate,
      gardenType: _gardenType,
    );

    setState(() {
      _tips = tips;
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: MediaQuery.of(context).size.height * 0.85,
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Column(
        children: [
          Container(
            margin: const EdgeInsets.symmetric(vertical: 12),
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.grey[300],
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF6A1B9A), Color(0xFF4A148C)],
              ),
            ),
            child: Row(
              children: [
                const Icon(Icons.wb_sunny, color: Colors.white, size: 28),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${widget.season} Gardening Tips',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const Text(
                        'Seasonal recommendations',
                        style: TextStyle(color: Colors.white70, fontSize: 12),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close, color: Colors.white),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<String>(
                    initialValue: _climate,
                    decoration: const InputDecoration(
                      labelText: 'Climate',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                    items: ['Tropical', 'Temperate', 'Arid', 'Humid']
                        .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                        .toList(),
                    onChanged: (val) {
                      setState(() => _climate = val!);
                      _loadTips();
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: DropdownButtonFormField<String>(
                    initialValue: _gardenType,
                    decoration: const InputDecoration(
                      labelText: 'Garden Type',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                    items: ['Container Garden', 'Raised Bed', 'Ground Garden']
                        .map(
                          (type) =>
                              DropdownMenuItem(value: type, child: Text(type)),
                        )
                        .toList(),
                    onChanged: (val) {
                      setState(() => _gardenType = val!);
                      _loadTips();
                    },
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: _isLoading
                ? const Center(
                    child: CircularProgressIndicator(color: Color(0xFF6A1B9A)),
                  )
                : _tips != null
                ? SingleChildScrollView(
                    padding: const EdgeInsets.all(20),
                    child: Card(
                      color: Colors.green.shade50,
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Text(
                          _tips!,
                          style: const TextStyle(fontSize: 14, height: 1.6),
                        ),
                      ),
                    ),
                  )
                : const Center(child: Text('No tips available')),
          ),
        ],
      ),
    );
  }
}

// YOUTUBE VIDEOS DIALOG
class YouTubeVideosDialog extends StatefulWidget {
  const YouTubeVideosDialog({super.key});

  @override
  State<YouTubeVideosDialog> createState() => _YouTubeVideosDialogState();
}

class _YouTubeVideosDialogState extends State<YouTubeVideosDialog> {
  final _searchController = TextEditingController();
  List<Map<String, dynamic>> _videos = [];
  bool _isLoading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    if (AppConfig.hasYouTubeKey) {
      _searchVideos('tomato planting tutorial');
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _searchVideos(String query) async {
    if (!AppConfig.hasYouTubeKey) {
      setState(() {
        _error = 'YouTube API key not configured';
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final videos = await YouTubeService.searchVideos(query: query);
      setState(() {
        _videos = videos;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _error = e.toString();
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: MediaQuery.of(context).size.height * 0.9,
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Column(
        children: [
          Container(
            margin: const EdgeInsets.symmetric(vertical: 12),
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.grey[300],
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: const BoxDecoration(color: Colors.red),
            child: Row(
              children: [
                const Icon(
                  Icons.play_circle_fill,
                  color: Colors.white,
                  size: 28,
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Tutorial Videos',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        'Learn from YouTube experts',
                        style: TextStyle(color: Colors.white70, fontSize: 12),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close, color: Colors.white),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Search gardening tutorials...',
                border: const OutlineInputBorder(),
                prefixIcon: const Icon(Icons.search),
                suffixIcon: IconButton(
                  icon: const Icon(Icons.search),
                  onPressed: () => _searchVideos(_searchController.text),
                ),
              ),
              onSubmitted: _searchVideos,
            ),
          ),
          if (!AppConfig.hasYouTubeKey)
            Expanded(
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.all(32),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.key_off, size: 64, color: Colors.grey),
                      const SizedBox(height: 16),
                      const Text(
                        'YouTube API Key Not Configured',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Please add your YouTube Data API key to AppConfig',
                        style: TextStyle(color: Colors.grey[600]),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
              ),
            )
          else if (_isLoading)
            const Expanded(
              child: Center(
                child: CircularProgressIndicator(color: Colors.red),
              ),
            )
          else if (_error != null)
            Expanded(
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.all(32),
                  child: Text(
                    _error!,
                    style: const TextStyle(color: Colors.red),
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
            )
          else
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: _videos.length,
                itemBuilder: (context, index) {
                  final video = _videos[index];
                  return Card(
                    margin: const EdgeInsets.only(bottom: 12),
                    child: InkWell(
                      onTap: () async {
                        final uri = Uri.parse(video['url']);
                        if (await canLaunchUrl(uri)) {
                          await launchUrl(
                            uri,
                            mode: LaunchMode.externalApplication,
                          );
                        }
                      },
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (video['thumbnail'] != null &&
                              video['thumbnail'].isNotEmpty)
                            Stack(
                              children: [
                                Image.network(
                                  video['thumbnail'],
                                  width: double.infinity,
                                  height: 200,
                                  fit: BoxFit.cover,
                                ),
                                Positioned(
                                  bottom: 8,
                                  right: 8,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 6,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.black87,
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                    child: Text(
                                      video['duration'] ?? '',
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 12,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          Padding(
                            padding: const EdgeInsets.all(12),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  video['title'] ?? '',
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.bold,
                                  ),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                const SizedBox(height: 8),
                                Row(
                                  children: [
                                    const Icon(
                                      Icons.person,
                                      size: 14,
                                      color: Colors.grey,
                                    ),
                                    const SizedBox(width: 4),
                                    Expanded(
                                      child: Text(
                                        video['channelTitle'] ?? '',
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: Colors.grey[600],
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Row(
                                  children: [
                                    const Icon(
                                      Icons.visibility,
                                      size: 14,
                                      color: Colors.grey,
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      '${video['viewCount']} views',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: Colors.grey[600],
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
        ],
      ),
    );
  }
}

// AI ASSISTANT DIALOG
class AIAssistantDialog extends StatefulWidget {
  const AIAssistantDialog({super.key});

  @override
  State<AIAssistantDialog> createState() => _AIAssistantDialogState();
}

class _AIAssistantDialogState extends State<AIAssistantDialog> {
  final _questionController = TextEditingController();
  String? _answer;
  bool _isLoading = false;

  @override
  void dispose() {
    _questionController.dispose();
    super.dispose();
  }

  Future<void> _askQuestion() async {
    if (_questionController.text.trim().isEmpty) return;

    setState(() {
      _isLoading = true;
      _answer = null;
    });

    final answer = await GrowingGuideAIService.askQuestion(
      question: _questionController.text.trim(),
    );

    setState(() {
      _answer = answer;
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: MediaQuery.of(context).size.height * 0.85,
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Column(
        children: [
          Container(
            margin: const EdgeInsets.symmetric(vertical: 12),
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.grey[300],
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [Color(0xFF6A1B9A), Color(0xFF4A148C)],
              ),
            ),
            child: Row(
              children: [
                const Icon(Icons.chat, color: Colors.white, size: 28),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'AI Gardening Assistant',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        'Ask me anything about gardening',
                        style: TextStyle(color: Colors.white70, fontSize: 12),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close, color: Colors.white),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                const Text(
                  'Quick Questions:',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _buildQuickQuestion('When to plant tomatoes?'),
                    _buildQuickQuestion('Best organic pest control?'),
                    _buildQuickQuestion('How often to water?'),
                    _buildQuickQuestion('Composting basics?'),
                  ],
                ),
                const SizedBox(height: 20),
                TextField(
                  controller: _questionController,
                  maxLines: 4,
                  decoration: InputDecoration(
                    labelText: 'Your Question',
                    hintText: 'Ask anything about gardening...',
                    border: const OutlineInputBorder(),
                    suffixIcon: IconButton(
                      icon: const Icon(Icons.send),
                      onPressed: _isLoading ? null : _askQuestion,
                    ),
                  ),
                  onSubmitted: (_) => _askQuestion(),
                ),
                if (_isLoading) ...[
                  const SizedBox(height: 24),
                  const Center(
                    child: CircularProgressIndicator(color: Color(0xFF6A1B9A)),
                  ),
                ],
                if (_answer != null) ...[
                  const SizedBox(height: 20),
                  Card(
                    color: Colors.purple.shade50,
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Row(
                            children: [
                              Icon(Icons.lightbulb, color: Color(0xFF6A1B9A)),
                              SizedBox(width: 8),
                              Text(
                                'AI Answer',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF6A1B9A),
                                  fontSize: 16,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Text(
                            _answer!,
                            style: const TextStyle(fontSize: 14, height: 1.6),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickQuestion(String question) {
    return ActionChip(
      label: Text(question, style: const TextStyle(fontSize: 12)),
      onPressed: () {
        _questionController.text = question;
        _askQuestion();
      },
      backgroundColor: Colors.purple.shade100,
    );
  }
}
