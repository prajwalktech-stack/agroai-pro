// Three-tier translation: Google Translation API → Azure Translation API → Offline Static Translations
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '/app/local_store.dart';
import '/services/translation/translation_mixin.dart';
import 'services/enhanced_knowledge_service.dart';

class EnhancedKnowledgeHubScreen extends StatefulWidget {
  const EnhancedKnowledgeHubScreen({super.key});

  @override
  State<EnhancedKnowledgeHubScreen> createState() =>
      _EnhancedKnowledgeHubScreenState();
}

class _EnhancedKnowledgeHubScreenState extends State<EnhancedKnowledgeHubScreen>
    with TranslationMixin, SingleTickerProviderStateMixin {
  final EnhancedKnowledgeService _knowledgeService = EnhancedKnowledgeService();
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();

  late TabController _tabController;
  String _fieldOfStudy = 'Agriculture';
  List<String> _tabs = [];

  // Cache for different data types
  final Map<String, List<YouTubeVideoResult>> _cachedYouTubeVideos = {};
  final Map<String, List<AIVideoRecommendation>> _cachedAIRecommendations = {};
  final Map<String, TopicOverview?> _cachedTopicOverviews = {};

  bool _isLoading = false;
  String? _currentTopic;
  bool _showSearchResults = false;
  List<YouTubeVideoResult> _searchResults = [];
  List<AIVideoRecommendation> _aiRecommendations = [];

  @override
  void initState() {
    super.initState();
    _preloadKnowledgeHubTranslations();
    _loadProfile();
  }

  void _preloadKnowledgeHubTranslations() {
    // Screen title and header
    tr('Knowledge Hub');
    tr('📚 Knowledge Hub');
    tr('Refresh');

    // Search functionality
    tr('Search agricultural videos...');
    tr('Searching videos...');
    tr('No results found');
    tr('Try different keywords');
    tr('Search error');
    tr('Could not open YouTube');

    // Tab topics
    tr('Modern Agriculture');
    tr('Sustainable Farming');
    tr('Pest Management');
    tr('Crop Science');
    tr('Soil Health');
    tr('Irrigation Systems');
    tr('Farm Technology');
    tr('Organic Farming');
    tr('Agricultural Economics');
    tr('Food Technology');
    tr('Plant Biology');
    tr('Agricultural Genetics');
    tr('Microbiology');
    tr('Biotechnology');

    // Content loading states
    tr('Loading educational content...');
    tr('No content available');
    tr('Load Content');
    tr('Error loading content');

    // YouTube Videos Section
    tr('YouTube Videos');
    tr('🎥 YouTube Videos');
    tr('Real YouTube Videos');
    tr('🎥 Real YouTube Videos');

    // AI Recommendations Section
    tr('AI Recommendations');
    tr('✨ AI Recommendations');
    tr('AI Curated Recommendations');
    tr('✨ AI Curated Recommendations');
    tr('AI + YouTube Integration');

    // Topic Overview
    tr('✨ Key Points');
    tr('Key Learning Points');
    tr('🎯 Key Learning Points');
    tr('Topics Covered');
    tr('📚 Topics Covered');

    // Difficulty levels
    tr('Beginner');
    tr('Intermediate');
    tr('Advanced');
    tr('Expert');
    tr('All Levels');

    // Video card elements
    tr('Watch');
    tr('Watch Video');
    tr('Find on YouTube');
    tr('Open on YouTube');
    tr('Play');
    tr('Duration');
    tr('Views');
    tr('Channel');

    // AI Recommendation details
    tr('Why Watch');
    tr('Description');
    tr('Key Points');
    tr('Topics');
    tr('Level');
    tr('Estimated Duration');
    tr('Search Query');

    // Field of study options
    tr('Agriculture');
    tr('Agricultural Engineering');
    tr('Horticulture');
    tr('Animal Husbandry');
    tr('Veterinary Science');
    tr('Forestry');
    tr('Fisheries');
    tr('Agronomy');
    tr('Soil Science');
    tr('Plant Pathology');
    tr('Entomology');
    tr('Plant Breeding');
    tr('Biology');
    tr('Bio');

    // Content categories
    tr('Education');
    tr('Research');
    tr('Practical');
    tr('Tutorial');
    tr('Course');
    tr('Lecture');
    tr('Demonstration');
    tr('Case Study');
    tr('Field Study');
    tr('Laboratory');

    // Video topics and keywords
    tr('Farming Techniques');
    tr('Crop Production');
    tr('Plant Diseases');
    tr('Pest Control');
    tr('Soil Management');
    tr('Water Management');
    tr('Fertilizers');
    tr('Seeds');
    tr('Harvesting');
    tr('Post Harvest');
    tr('Storage');
    tr('Marketing');
    tr('Farm Machinery');
    tr('Agricultural Tools');
    tr('Climate');
    tr('Weather');
    tr('Seasons');
    tr('Monsoon');
    tr('Drought');
    tr('Flood');

    // Learning objectives
    tr('Learn about');
    tr('Understand');
    tr('Master');
    tr('Explore');
    tr('Discover');
    tr('Practice');
    tr('Apply');
    tr('Implement');

    // Quality indicators
    tr('Verified');
    tr('Recommended');
    tr('Popular');
    tr('Trending');
    tr('New');
    tr('Updated');
    tr('Latest');
    tr('Top Rated');
    tr('Most Viewed');

    // Time durations
    tr('minutes');
    tr('min');
    tr('hours');
    tr('hr');
    tr('Short');
    tr('Medium');
    tr('Long');
    tr('Full Course');
    tr('Quick Guide');
    tr('In-depth Tutorial');

    // Channel types
    tr('Official Channel');
    tr('Educational Institution');
    tr('Expert');
    tr('Professor');
    tr('Researcher');
    tr('Farmer');
    tr('Extension Officer');
    tr('Agricultural Scientist');

    // Content types
    tr('Video Tutorial');
    tr('Lecture Series');
    tr('Workshop');
    tr('Webinar');
    tr('Documentary');
    tr('Interview');
    tr('Q&A Session');
    tr('Live Demo');
    tr('Field Visit');
    tr('Lab Experiment');

    // Action buttons
    tr('Watch Now');
    tr('Learn More');
    tr('View Details');
    tr('Save');
    tr('Bookmark');
    tr('Share');
    tr('Download');
    tr('Subscribe');
    tr('Follow');

    // Error messages
    tr('Failed to load');
    tr('Connection error');
    tr('Try again');
    tr('Retry');
    tr('Check connection');
    tr('Service unavailable');

    // Success messages
    tr('Content loaded');
    tr('Search completed');
    tr('Videos found');
    tr('Recommendations ready');

    // Info messages
    tr('Swipe to refresh');
    tr('Pull down to refresh');
    tr('Tap to watch');
    tr('Tap for details');
    tr('Hold to preview');

    // Statistical info
    tr('K views');
    tr('M views');
    tr('B views');
    tr('subscribers');
    tr('videos');
    tr('likes');
    tr('comments');

    // Filters and sorting
    tr('Filter by');
    tr('Sort by');
    tr('Relevance');
    tr('Date');
    tr('View Count');
    tr('Rating');
    tr('Newest First');
    tr('Oldest First');
    tr('Most Popular');

    // Additional UI elements
    tr('Clear');
    tr('Cancel');
    tr('OK');
    tr('Close');
    tr('Back');
    tr('Next');
    tr('Previous');
    tr('Skip');
    tr('Done');

    debugPrint('✅ Enhanced Knowledge Hub Screen: All translations preloaded');
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchController.dispose();
    _searchFocusNode.dispose();
    super.dispose();
  }

  Future<void> _loadProfile() async {
    final profile = await LocalStore.loadProfile();
    final fieldOfStudy = profile?['fieldOfStudy']?.toString() ?? 'Agriculture';

    setState(() {
      _fieldOfStudy = fieldOfStudy;
      _tabs = _getTabsForFieldOfStudy(fieldOfStudy);
      _tabController = TabController(length: _tabs.length, vsync: this);
      _tabController.addListener(_onTabChanged);
    });

    // Load first tab content
    if (_tabs.isNotEmpty) {
      await _loadTabContent(_tabs[0]);
    }
  }

  List<String> _getTabsForFieldOfStudy(String field) {
    final commonTabs = [
      'Modern Agriculture',
      'Sustainable Farming',
      'Pest Management',
      'Crop Science',
      'Soil Health',
      'Irrigation Systems',
      'Farm Technology',
      'Organic Farming',
      'Agricultural Economics',
      'Food Technology',
    ];

    if (field.toLowerCase().contains('biology') ||
        field.toLowerCase().contains('bio')) {
      return [
        ...commonTabs,
        'Plant Biology',
        'Agricultural Genetics',
        'Microbiology',
        'Biotechnology',
      ];
    }

    return commonTabs;
  }

  void _onTabChanged() {
    if (_tabController.indexIsChanging) {
      final topic = _tabs[_tabController.index];
      _loadTabContent(topic);
      setState(() {
        _showSearchResults = false;
      });
    }
  }

  Future<void> _loadTabContent(String topic) async {
    setState(() {
      _isLoading = true;
      _currentTopic = topic;
    });

    // Check cache first
    if (_cachedYouTubeVideos.containsKey(topic) &&
        _cachedAIRecommendations.containsKey(topic) &&
        _cachedTopicOverviews.containsKey(topic)) {
      setState(() => _isLoading = false);
      return;
    }

    try {
      // Load data in parallel
      final results = await Future.wait([
        _knowledgeService.searchYouTubeVideos(query: topic, maxResults: 15),
        _knowledgeService.generateAIVideoRecommendations(
          topic: topic,
          fieldOfStudy: _fieldOfStudy,
          count: 12,
        ),
        _knowledgeService.generateTopicOverview(
          topic: topic,
          fieldOfStudy: _fieldOfStudy,
        ),
      ]);

      setState(() {
        _cachedYouTubeVideos[topic] = results[0] as List<YouTubeVideoResult>;
        _cachedAIRecommendations[topic] =
            results[1] as List<AIVideoRecommendation>;
        _cachedTopicOverviews[topic] = results[2] as TopicOverview?;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error loading content: $e')));
      }
    }
  }

  Future<void> _performSearch(String query) async {
    if (query.trim().isEmpty) {
      setState(() {
        _showSearchResults = false;
        _searchResults = [];
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _showSearchResults = true;
    });

    try {
      // Search both YouTube and get AI recommendations
      final results = await Future.wait([
        _knowledgeService.searchYouTubeVideos(query: query, maxResults: 20),
        _knowledgeService.generateAIVideoRecommendations(
          topic: query,
          fieldOfStudy: _fieldOfStudy,
          count: 10,
        ),
      ]);

      setState(() {
        _searchResults = results[0] as List<YouTubeVideoResult>;
        _aiRecommendations = results[1] as List<AIVideoRecommendation>;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Search error: $e')));
      }
    }
  }

  Future<void> _openYouTube(String url) async {
    final uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } else {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Could not open YouTube')));
      }
    }
  }

  Future<void> _searchOnYouTube(String query) async {
    final encodedQuery = Uri.encodeComponent(query);
    final url = 'https://www.youtube.com/results?search_query=$encodedQuery';
    await _openYouTube(url);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    if (_tabs.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: Text(tr('Knowledge Hub'))),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(tr('📚 Knowledge Hub')),
            Text(
              _fieldOfStudy,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(100),
          child: Column(
            children: [
              // Search Bar
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                child: TextField(
                  controller: _searchController,
                  focusNode: _searchFocusNode,
                  decoration: InputDecoration(
                    hintText: tr('Search agricultural videos...'),
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: _searchController.text.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear),
                            onPressed: () {
                              _searchController.clear();
                              setState(() {
                                _showSearchResults = false;
                                _searchResults = [];
                              });
                            },
                          )
                        : null,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(30),
                    ),
                    filled: true,
                    fillColor: theme.colorScheme.surface,
                  ),
                  onSubmitted: _performSearch,
                  onChanged: (value) {
                    if (value.isEmpty) {
                      setState(() {
                        _showSearchResults = false;
                        _searchResults = [];
                      });
                    }
                  },
                ),
              ),
              // Tabs
              if (!_showSearchResults)
                TabBar(
                  controller: _tabController,
                  isScrollable: true,
                  tabs: _tabs.map((tab) => Tab(text: tab)).toList(),
                ),
            ],
          ),
        ),
        actions: [
          if (!_showSearchResults && _currentTopic != null)
            IconButton(
              icon: const Icon(Icons.refresh),
              onPressed: () async {
                _cachedYouTubeVideos.remove(_currentTopic);
                _cachedAIRecommendations.remove(_currentTopic);
                _cachedTopicOverviews.remove(_currentTopic);
                await _loadTabContent(_currentTopic!);
              },
              tooltip: tr('Refresh'),
            ),
        ],
      ),
      body: _showSearchResults
          ? _buildSearchResults()
          : TabBarView(
              controller: _tabController,
              children: _tabs
                  .map((topic) => _buildTopicContent(topic))
                  .toList(),
            ),
    );
  }

  Widget _buildSearchResults() {
    if (_isLoading) {
      return _buildLoadingIndicator('Searching videos...');
    }

    if (_searchResults.isEmpty && _aiRecommendations.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.search_off, size: 64, color: Colors.grey[400]),
            const SizedBox(height: 16),
            Text(tr('No results found')),
            const SizedBox(height: 8),
            Text(
              tr('Try different keywords'),
              style: TextStyle(color: Colors.grey[600]),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: () => _performSearch(_searchController.text),
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // YouTube Results
          if (_searchResults.isNotEmpty) ...[
            Row(
              children: [
                const Icon(Icons.play_circle, color: Colors.red),
                const SizedBox(width: 8),
                Text(
                  '🎥 ${tr("YouTube Videos")} (${_searchResults.length})',
                  style: Theme.of(
                    context,
                  ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const SizedBox(height: 12),
            ..._searchResults.map((video) => _buildYouTubeVideoCard(video)),
            const SizedBox(height: 24),
          ],

          // AI Recommendations
          if (_aiRecommendations.isNotEmpty) ...[
            Row(
              children: [
                const Icon(Icons.auto_awesome, color: Colors.purple),
                const SizedBox(width: 8),
                Text(
                  '✨ ${tr("AI Recommendations")} (${_aiRecommendations.length})',
                  style: Theme.of(
                    context,
                  ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const SizedBox(height: 12),
            ..._aiRecommendations.map((rec) => _buildAIRecommendationCard(rec)),
          ],
        ],
      ),
    );
  }

  Widget _buildTopicContent(String topic) {
    final youtubeVideos = _cachedYouTubeVideos[topic];
    final aiRecommendations = _cachedAIRecommendations[topic];
    final overview = _cachedTopicOverviews[topic];

    if (_isLoading && _currentTopic == topic) {
      return _buildLoadingIndicator('Loading educational content...');
    }

    if (youtubeVideos == null || aiRecommendations == null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.error_outline, size: 64, color: Colors.grey[400]),
            const SizedBox(height: 16),
            Text(tr('No content available')),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: () => _loadTabContent(topic),
              icon: const Icon(Icons.refresh),
              label: Text(tr('Load Content')),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: () async {
        _cachedYouTubeVideos.remove(topic);
        _cachedAIRecommendations.remove(topic);
        _cachedTopicOverviews.remove(topic);
        await _loadTabContent(topic);
      },
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Topic Overview
          if (overview != null) ...[
            _buildTopicOverview(overview),
            const SizedBox(height: 24),
          ],

          // YouTube Videos Section
          if (youtubeVideos.isNotEmpty) ...[
            Row(
              children: [
                const Icon(Icons.play_circle, color: Colors.red),
                const SizedBox(width: 8),
                Text(
                  '🎥 ${tr("Real YouTube Videos")} (${youtubeVideos.length})',
                  style: Theme.of(
                    context,
                  ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const SizedBox(height: 12),
            ...youtubeVideos.map((video) => _buildYouTubeVideoCard(video)),
            const SizedBox(height: 24),
          ],

          // AI Recommendations Section
          if (aiRecommendations.isNotEmpty) ...[
            Row(
              children: [
                const Icon(Icons.auto_awesome, color: Colors.purple),
                const SizedBox(width: 8),
                Text(
                  '✨ ${tr("AI Curated Recommendations")} (${aiRecommendations.length})',
                  style: Theme.of(
                    context,
                  ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const SizedBox(height: 12),
            ...aiRecommendations.map((rec) => _buildAIRecommendationCard(rec)),
          ],
        ],
      ),
    );
  }

  Widget _buildLoadingIndicator(String message) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const CircularProgressIndicator(),
          const SizedBox(height: 16),
          Text(tr(message), style: const TextStyle(fontSize: 16)),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.green.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.auto_awesome, size: 16, color: Colors.green),
                SizedBox(width: 6),
                Text(
                  'AI + YouTube Integration',
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.green,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTopicOverview(TopicOverview overview) {
    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    overview.title,
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: _getDifficultyColor(
                      overview.difficulty,
                    ).withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    overview.difficulty,
                    style: TextStyle(
                      fontSize: 12,
                      color: _getDifficultyColor(overview.difficulty),
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(overview.overview, style: const TextStyle(height: 1.5)),
            const SizedBox(height: 16),

            // Key Points
            if (overview.keyPoints.isNotEmpty) ...[
              Text(
                tr('✨ Key Points'),
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
              const SizedBox(height: 8),
              ...overview.keyPoints.map(
                (point) => Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(
                        Icons.check_circle,
                        size: 16,
                        color: Colors.green,
                      ),
                      const SizedBox(width: 8),
                      Expanded(child: Text(point)),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildYouTubeVideoCard(YouTubeVideoResult video) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 2,
      child: InkWell(
        onTap: () => _openYouTube(video.youtubeUrl),
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              // Thumbnail
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: video.thumbnailUrl.isNotEmpty
                    ? Image.network(
                        video.thumbnailUrl,
                        width: 120,
                        height: 80,
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) =>
                            _buildDefaultThumbnail(video.duration),
                      )
                    : _buildDefaultThumbnail(video.duration),
              ),
              const SizedBox(width: 12),
              // Content
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      video.title,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        const Icon(Icons.person, size: 12, color: Colors.grey),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            video.channelTitle,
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
                        if (video.viewCount > 0) ...[
                          const Icon(
                            Icons.visibility,
                            size: 12,
                            color: Colors.grey,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            _knowledgeService.formatViewCount(video.viewCount),
                            style: TextStyle(
                              fontSize: 10,
                              color: Colors.grey[600],
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
              const Icon(Icons.play_arrow, color: Colors.red, size: 32),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDefaultThumbnail(String duration) {
    return Container(
      width: 120,
      height: 80,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [Colors.red.shade600, Colors.red.shade400],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          const Icon(Icons.play_circle_filled, color: Colors.white, size: 40),
          if (duration.isNotEmpty)
            Positioned(
              bottom: 4,
              right: 4,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                decoration: BoxDecoration(
                  color: Colors.black87,
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  duration,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildAIRecommendationCard(AIVideoRecommendation recommendation) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 1,
      child: InkWell(
        onTap: () => _showAIRecommendationDetails(recommendation),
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
                      recommendation.title,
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
                      color: _getLevelColor(
                        recommendation.level,
                      ).withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      recommendation.level,
                      style: TextStyle(
                        fontSize: 10,
                        color: _getLevelColor(recommendation.level),
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  const Icon(Icons.person, size: 12, color: Colors.grey),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      recommendation.channel,
                      style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                    ),
                  ),
                  Text(
                    recommendation.estimatedDuration,
                    style: TextStyle(fontSize: 11, color: Colors.grey[600]),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                recommendation.description,
                style: const TextStyle(fontSize: 12),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: Wrap(
                      spacing: 4,
                      runSpacing: 4,
                      children: recommendation.topics.take(3).map((topic) {
                        return Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.purple.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            topic,
                            style: const TextStyle(
                              fontSize: 10,
                              color: Colors.purple,
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                  TextButton.icon(
                    onPressed: () =>
                        _searchOnYouTube(recommendation.searchQuery),
                    icon: const Icon(Icons.search, size: 16),
                    label: const Text('Watch', style: TextStyle(fontSize: 12)),
                    style: TextButton.styleFrom(
                      foregroundColor: Colors.red,
                      padding: const EdgeInsets.symmetric(horizontal: 8),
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

  void _showAIRecommendationDetails(AIVideoRecommendation recommendation) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => DraggableScrollableSheet(
        initialChildSize: 0.75,
        minChildSize: 0.5,
        maxChildSize: 0.9,
        expand: false,
        builder: (context, scrollController) => SingleChildScrollView(
          controller: scrollController,
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey[300],
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Text(
                recommendation.title,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  const Icon(Icons.person, size: 16, color: Colors.grey),
                  const SizedBox(width: 4),
                  Text(
                    recommendation.channel,
                    style: const TextStyle(fontSize: 14, color: Colors.grey),
                  ),
                  const Spacer(),
                  _buildInfoChip(
                    recommendation.level,
                    Icons.signal_cellular_alt,
                    _getLevelColor(recommendation.level),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.blue.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.info_outline, color: Colors.blue),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        recommendation.whyWatch,
                        style: const TextStyle(fontSize: 13),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Text(
                recommendation.description,
                style: const TextStyle(fontSize: 14, height: 1.5),
              ),
              const SizedBox(height: 20),
              Text(
                tr('🎯 Key Learning Points'),
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),
              ...recommendation.keyPoints.map(
                (point) => Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(
                        Icons.check_circle,
                        size: 18,
                        color: Colors.green,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          point,
                          style: const TextStyle(fontSize: 14),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Text(
                tr('📚 Topics Covered'),
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: recommendation.topics.map((topic) {
                  return Chip(
                    label: Text(topic),
                    visualDensity: VisualDensity.compact,
                    backgroundColor: Colors.purple.withValues(alpha: 0.1),
                  );
                }).toList(),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () {
                    Navigator.pop(ctx);
                    _searchOnYouTube(recommendation.searchQuery);
                  },
                  icon: const Icon(Icons.search),
                  label: Text(tr('Find on YouTube')),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.red,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.all(16),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildInfoChip(String label, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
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
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Color _getDifficultyColor(String difficulty) {
    switch (difficulty.toLowerCase()) {
      case 'beginner':
        return Colors.green;
      case 'intermediate':
        return Colors.orange;
      case 'advanced':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  Color _getLevelColor(String level) {
    switch (level.toLowerCase()) {
      case 'beginner':
        return Colors.green;
      case 'intermediate':
        return Colors.orange;
      case 'advanced':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }
}
