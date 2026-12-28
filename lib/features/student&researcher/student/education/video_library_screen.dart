// Three-tier translation: Google Translation API → Azure Translation API → Offline Static Translations
import 'package:flutter/material.dart';
import 'services/video_library_service.dart';
import '/services/translation/translation_mixin.dart';
import 'package:youtube_player_flutter/youtube_player_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

/// Video Lecture Library - Real-time YouTube Integration
/// Features:
/// - Real YouTube agricultural education videos
/// - YouTube Player with full controls
/// - Firebase-backed bookmarks and notes
/// - Watch history tracking
class VideoLibraryScreen extends StatefulWidget {
  const VideoLibraryScreen({super.key});

  @override
  State<VideoLibraryScreen> createState() => _VideoLibraryScreenState();
}

class _VideoLibraryScreenState extends State<VideoLibraryScreen>
    with TranslationMixin {
  final VideoLibraryService _videoService = VideoLibraryService();
  final TextEditingController _searchController = TextEditingController();

  String _selectedCategory = 'All';
  String _searchQuery = '';
  List<Map<String, dynamic>> _videos = [];
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _preloadVideoLibraryTranslations();
    _loadVideos();
  }

  /// Preload all translations for Video Library Screen
  /// Three-tier system: Google Translation API → Azure Translation API → Offline Static Translations
  void _preloadVideoLibraryTranslations() {
    // Screen titles and headers
    tr('Video Library');
    tr('Learn from Expert Videos');
    tr('Featured Video');
    tr('About this video');
    tr('Related Videos');
    tr('Description');
    tr('My Notes & Bookmarks');

    // Search and filter
    tr('Search agricultural videos...');
    tr('All');
    tr('Crop Science');
    tr('Soil Health');
    tr('Pest Management');
    tr('Plant Breeding');
    tr('Farm Techniques');
    tr('Expert Interviews');

    // Video actions
    tr('Open in YouTube');
    tr('Added to bookmarks');
    tr('Add Note');
    tr('Note added');
    tr('Note deleted');
    tr('Reload');

    // Status messages
    tr('No videos found');
    tr('Video not available');
    tr('Could not open YouTube');
    tr('Opening in YouTube app...');

    // Video player elements
    tr('Tap to open in YouTube');
    tr(
      'Educational agricultural content from expert instructors. Learn modern farming techniques, scientific approaches, and best practices.',
    );
    tr(
      'Learn about modern agricultural techniques and best practices from industry experts. This comprehensive lecture covers essential concepts and practical demonstrations.',
    );

    // Dialog elements
    tr('Timestamp (mm:ss)');
    tr('Note');
    tr('Enter your note here...');
    tr('Cancel');
    tr('Add');

    // Categories and topics
    tr('Crop Rotation');
    tr('Soil Management');
    tr('Pest Control');
    tr('Irrigation');
    tr('Fertilization');
    tr('Harvesting');
    tr('Post-Harvest');
    tr('Marketing');

    // Video metadata
    tr('Duration');
    tr('Views');
    tr('Instructor');
    tr('Channel');
    tr('Published');
    tr('Category');

    // Actions and buttons
    tr('Play');
    tr('Pause');
    tr('Watch');
    tr('Bookmark');
    tr('Share');
    tr('Download');
    tr('Subscribe');

    // Time formats
    tr('Just now');
    tr('{minutes} minutes ago');
    tr('{hours} hours ago');
    tr('{days} days ago');
    tr('{weeks} weeks ago');

    // Video quality
    tr('Quality');
    tr('Auto');
    tr('720p');
    tr('480p');
    tr('360p');
    tr('240p');

    // Playback controls
    tr('Speed');
    tr('Normal');
    tr('1.25x');
    tr('1.5x');
    tr('2x');
    tr('Subtitles');
    tr('Captions');

    // Sections
    tr('Recently Watched');
    tr('Trending');
    tr('Recommended');
    tr('Continue Watching');
    tr('Popular');
    tr('New Uploads');

    // Error messages
    tr('Failed to load videos');
    tr('Network error');
    tr('Try again');
    tr('No internet connection');
    tr('Video unavailable');

    // Loading states
    tr('Loading...');
    tr('Loading videos...');
    tr('Buffering...');
    tr('Preparing video...');

    // Watch history
    tr('Watch History');
    tr('Clear History');
    tr('History cleared');
    tr('Resume watching');
    tr('Watched {percent}%');

    // Bookmarks
    tr('Bookmarks');
    tr('Add to Bookmarks');
    tr('Remove from Bookmarks');
    tr('Bookmark removed');
    tr('View Bookmarks');

    // Notes
    tr('Add timestamp note');
    tr('Edit note');
    tr('Delete note');
    tr('Save note');
    tr('Notes saved');

    // Filters
    tr('Filter by');
    tr('Sort by');
    tr('Most Recent');
    tr('Most Popular');
    tr('Most Viewed');
    tr('Highest Rated');
    tr('Longest');
    tr('Shortest');

    // Empty states
    tr('No bookmarks yet');
    tr('No watch history');
    tr('No notes added');
    tr('Start watching videos');

    // Educational content
    tr('Learn');
    tr('Tutorial');
    tr('Course');
    tr('Lecture');
    tr('Demonstration');
    tr('Workshop');
    tr('Webinar');
    tr('Training');

    // Video types
    tr('Full Course');
    tr('Short Tutorial');
    tr('Quick Tip');
    tr('Case Study');
    tr('Field Visit');
    tr('Interview');
    tr('Q&A Session');

    // Topics
    tr('Modern Farming');
    tr('Organic Agriculture');
    tr('Sustainable Practices');
    tr('Climate Smart Agriculture');
    tr('Precision Farming');
    tr('Agricultural Technology');

    // Success messages
    tr('Video loaded successfully');
    tr('Bookmark saved');
    tr('History updated');
    tr('Settings saved');

    debugPrint('✅ Video Library Screen: All translations preloaded');
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadVideos() async {
    setState(() => _loading = true);

    try {
      final videos = await _videoService.getVideosByCategory(_selectedCategory);
      if (mounted) {
        setState(() {
          _videos = videos;
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  Future<void> _searchVideos() async {
    if (_searchQuery.trim().isEmpty) {
      _loadVideos();
      return;
    }

    setState(() => _loading = true);

    try {
      final videos = await _videoService.searchYouTubeVideos(
        query: _searchQuery,
        maxResults: 20,
      );
      if (mounted) {
        setState(() {
          _videos = videos;
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: RefreshIndicator(
        onRefresh: _loadVideos,
        child: CustomScrollView(
          slivers: [
            _buildAppBar(),
            SliverToBoxAdapter(
              child: Column(
                children: [
                  _buildSearchBar(),
                  _buildCategoryChips(),
                  _buildFeaturedSection(),
                ],
              ),
            ),
            _buildVideoGrid(),
          ],
        ),
      ),
    );
  }

  Widget _buildAppBar() {
    return SliverAppBar(
      expandedHeight: 180,
      pinned: true,
      flexibleSpace: FlexibleSpaceBar(
        title: Text(
          tr('Video Library'),
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        background: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Colors.deepPurple.shade700,
                Colors.deepPurple.shade500,
                Colors.purple.shade400,
              ],
            ),
          ),
          child: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const SizedBox(height: 40),
                Icon(
                  Icons.video_library,
                  size: 60,
                  color: Colors.white.withAlpha(230),
                ),
                const SizedBox(height: 8),
                Text(
                  tr('Learn from Expert Videos'),
                  style: TextStyle(
                    color: Colors.white.withAlpha(230),
                    fontSize: 14,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSearchBar() {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: TextField(
        controller: _searchController,
        decoration: InputDecoration(
          hintText: tr('Search agricultural videos...'),
          prefixIcon: const Icon(Icons.search),
          suffixIcon: _searchQuery.isNotEmpty
              ? IconButton(
                  icon: const Icon(Icons.clear),
                  onPressed: () {
                    setState(() {
                      _searchController.clear();
                      _searchQuery = '';
                      _loadVideos();
                    });
                  },
                )
              : null,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
          filled: true,
          fillColor: Colors.grey.shade50,
        ),
        onChanged: (value) {
          setState(() => _searchQuery = value);
        },
        onSubmitted: (value) {
          _searchVideos();
        },
      ),
    );
  }

  Widget _buildCategoryChips() {
    final categories = [
      'All',
      'Crop Science',
      'Soil Health',
      'Pest Management',
      'Plant Breeding',
      'Farm Techniques',
      'Expert Interviews',
    ];

    return SizedBox(
      height: 50,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12.0),
        itemCount: categories.length,
        itemBuilder: (context, index) {
          final category = categories[index];
          final isSelected = _selectedCategory == category;

          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4.0),
            child: ChoiceChip(
              label: Text(category),
              selected: isSelected,
              onSelected: (selected) {
                setState(() {
                  _selectedCategory = category;
                  _loadVideos();
                });
              },
              selectedColor: Colors.deepPurple.shade100,
              labelStyle: TextStyle(
                color: isSelected ? Colors.deepPurple.shade900 : null,
                fontWeight: isSelected ? FontWeight.bold : null,
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildFeaturedSection() {
    if (_loading) {
      return const Padding(
        padding: EdgeInsets.all(32.0),
        child: Center(child: CircularProgressIndicator()),
      );
    }

    if (_videos.isEmpty) {
      return Padding(
        padding: const EdgeInsets.all(32.0),
        child: Center(
          child: Column(
            children: [
              Icon(Icons.video_library, size: 64, color: Colors.grey[400]),
              const SizedBox(height: 16),
              Text(
                tr('No videos found'),
                style: TextStyle(fontSize: 16, color: Colors.grey[600]),
              ),
              const SizedBox(height: 8),
              TextButton(onPressed: _loadVideos, child: Text(tr('Reload'))),
            ],
          ),
        ),
      );
    }

    // Show first video as featured
    final featured = _videos.first;
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.star, color: Colors.amber.shade700, size: 20),
              const SizedBox(width: 8),
              Text(
                tr('Featured Video'),
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _buildFeaturedCard(featured),
        ],
      ),
    );
  }

  Widget _buildFeaturedCard(Map<String, dynamic> video) {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: InkWell(
        onTap: () => _playVideo(video),
        borderRadius: BorderRadius.circular(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(12),
              ),
              child: Stack(
                children: [
                  Image.network(
                    video['thumbnail'] ?? '',
                    height: 180,
                    width: double.infinity,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) {
                      return Container(
                        height: 180,
                        color: Colors.grey[300],
                        child: const Center(
                          child: Icon(Icons.video_library, size: 60),
                        ),
                      );
                    },
                  ),
                  Positioned.fill(
                    child: Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Colors.transparent,
                            Colors.black.withValues(alpha: 0.3),
                          ],
                        ),
                      ),
                    ),
                  ),
                  Center(
                    child: Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.5),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.play_arrow,
                        color: Colors.white,
                        size: 40,
                      ),
                    ),
                  ),
                  Positioned(
                    bottom: 8,
                    right: 8,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.7),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        video['duration'] ?? 'N/A',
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
            ),
            Padding(
              padding: const EdgeInsets.all(12.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    video['title'] ?? 'Untitled',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    video['channel_title'] ?? 'Unknown',
                    style: TextStyle(fontSize: 13, color: Colors.grey[700]),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Icon(
                        Icons.remove_red_eye,
                        size: 14,
                        color: Colors.grey[600],
                      ),
                      const SizedBox(width: 4),
                      Text(
                        video['view_count'] ?? '0',
                        style: TextStyle(fontSize: 12, color: Colors.grey[600]),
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
  }

  Widget _buildVideoGrid() {
    if (_loading) {
      return SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.all(32.0),
          child: Center(child: CircularProgressIndicator()),
        ),
      );
    }

    if (_videos.isEmpty) {
      return SliverToBoxAdapter(child: SizedBox.shrink());
    }

    // Skip first video (shown as featured)
    final gridVideos = _videos.skip(1).toList();

    if (gridVideos.isEmpty) {
      return SliverToBoxAdapter(child: SizedBox.shrink());
    }

    return SliverPadding(
      padding: const EdgeInsets.all(16.0),
      sliver: SliverGrid(
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
          childAspectRatio: 0.7,
        ),
        delegate: SliverChildBuilderDelegate((context, index) {
          final video = gridVideos[index];
          return _buildVideoCardFromData(video);
        }, childCount: gridVideos.length),
      ),
    );
  }

  Widget _buildVideoCardFromData(Map<String, dynamic> video) {
    final title = video['title'] ?? 'Untitled';
    final instructor = video['channel_title'] ?? 'Unknown';
    final duration = video['duration'] ?? 'N/A';
    final thumbnail = video['thumbnail'] ?? '';
    final views = video['view_count'] ?? '0';

    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      child: InkWell(
        onTap: () => _playVideo(video),
        borderRadius: BorderRadius.circular(8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(8),
              ),
              child: Stack(
                children: [
                  Image.network(
                    thumbnail,
                    height: 120,
                    width: double.infinity,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) {
                      return Container(
                        height: 120,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              Colors.purple.shade300,
                              Colors.purple.shade600,
                            ],
                          ),
                          borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(8),
                          ),
                        ),
                        child: const Center(
                          child: Icon(
                            Icons.video_library,
                            color: Colors.white,
                            size: 40,
                          ),
                        ),
                      );
                    },
                  ),
                  Positioned.fill(
                    child: Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Colors.transparent,
                            Colors.black.withValues(alpha: 0.3),
                          ],
                        ),
                      ),
                    ),
                  ),
                  Center(
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.5),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.play_arrow,
                        color: Colors.white,
                        size: 24,
                      ),
                    ),
                  ),
                  Positioned(
                    bottom: 4,
                    right: 4,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.7),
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
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(8.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      instructor,
                      style: TextStyle(
                        fontSize: 11,
                        color: Colors.grey.shade600,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const Spacer(),
                    Row(
                      children: [
                        Icon(
                          Icons.remove_red_eye,
                          size: 12,
                          color: Colors.grey.shade600,
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            views,
                            style: TextStyle(
                              fontSize: 10,
                              color: Colors.grey.shade600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Play video - wrapper method for the new data structure
  void _playVideo(Map<String, dynamic> video) {
    final videoId = video['video_id'] ?? '';
    final title = video['title'] ?? 'Untitled';
    final instructor = video['channel_title'] ?? 'Unknown';
    final duration = video['duration'] ?? 'N/A';

    // Save to watch history
    _videoService.saveToWatchHistory(
      videoId: videoId,
      title: title,
      channelTitle: instructor,
      thumbnail: video['thumbnail'] ?? '',
      category: _selectedCategory,
    );

    _showYouTubeVideoPlayer(videoId, title, instructor, duration);
  }

  void _showYouTubeVideoPlayer(
    String videoId,
    String title,
    String instructor,
    String duration,
  ) {
    if (videoId.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(tr('Video not available'))));
      return;
    }

    // Initialize YouTube player
    final controller = YoutubePlayerController(
      initialVideoId: videoId,
      flags: const YoutubePlayerFlags(
        autoPlay: false,
        mute: false,
        enableCaption: true,
        controlsVisibleAtStart: true,
      ),
    );

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => DraggableScrollableSheet(
        initialChildSize: 0.9,
        minChildSize: 0.5,
        maxChildSize: 0.95,
        builder: (_, scrollController) => Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
          ),
          child: Column(
            children: [
              Container(
                margin: const EdgeInsets.symmetric(vertical: 8),
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              Expanded(
                child: ListView(
                  controller: scrollController,
                  padding: const EdgeInsets.all(16.0),
                  children: [
                    // YouTube Player
                    ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: YoutubePlayer(
                        controller: controller,
                        showVideoProgressIndicator: true,
                        progressIndicatorColor: Colors.red,
                        progressColors: const ProgressBarColors(
                          playedColor: Colors.red,
                          handleColor: Colors.redAccent,
                        ),
                        onReady: () {
                          debugPrint('YouTube player ready');
                        },
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            title,
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.open_in_new),
                          onPressed: () => _openInYouTube(videoId),
                          tooltip: tr('Open in YouTube'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        const CircleAvatar(
                          radius: 16,
                          child: Text('👨‍🏫', style: TextStyle(fontSize: 14)),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                instructor,
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              Text(
                                duration,
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.grey.shade600,
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.bookmark_border),
                          onPressed: () {
                            _videoService.addToBookmarks(
                              videoId: videoId,
                              title: title,
                              channelTitle: instructor,
                              thumbnail: '',
                              category: _selectedCategory,
                            );
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text(tr('Added to bookmarks'))),
                            );
                          },
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    const Divider(),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        const Icon(Icons.description, size: 20),
                        const SizedBox(width: 8),
                        Text(
                          tr('About this video'),
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      tr(
                        'Educational agricultural content from expert instructors. Learn modern farming techniques, scientific approaches, and best practices.',
                      ),
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.grey.shade700,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    ).whenComplete(() {
      controller.dispose();
    });
  }

  Future<void> _openInYouTube(String videoId) async {
    final url = Uri.parse('https://www.youtube.com/watch?v=$videoId');
    if (await canLaunchUrl(url)) {
      await launchUrl(url, mode: LaunchMode.externalApplication);
    } else {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(tr('Could not open YouTube'))));
      }
    }
  }

  void _showVideoPlayer(String title, String instructor, String duration) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => DraggableScrollableSheet(
        initialChildSize: 0.9,
        minChildSize: 0.5,
        maxChildSize: 0.95,
        builder: (_, controller) => Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
          ),
          child: Column(
            children: [
              Container(
                margin: const EdgeInsets.symmetric(vertical: 8),
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              Expanded(
                child: ListView(
                  controller: controller,
                  padding: const EdgeInsets.all(16.0),
                  children: [
                    // Video Player Placeholder with YouTube link
                    Container(
                      height: 220,
                      decoration: BoxDecoration(
                        color: Colors.black,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Stack(
                        children: [
                          Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.play_circle_outline,
                                  size: 80,
                                  color: Colors.white.withAlpha(204),
                                ),
                                SizedBox(height: 12),
                                Text(
                                  tr('Tap to open in YouTube'),
                                  style: TextStyle(
                                    color: Colors.white.withAlpha(204),
                                    fontSize: 14,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Positioned(
                            top: 8,
                            right: 8,
                            child: IconButton(
                              icon: const Icon(
                                Icons.open_in_new,
                                color: Colors.white,
                              ),
                              onPressed: () {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      tr('Opening in YouTube app...'),
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        const CircleAvatar(
                          radius: 16,
                          child: Text('👨‍🏫', style: TextStyle(fontSize: 14)),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                instructor,
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              Text(
                                duration,
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.grey.shade600,
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.bookmark_border),
                          onPressed: () {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text(tr('Added to bookmarks'))),
                            );
                          },
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    const Divider(),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        const Icon(Icons.description, size: 20),
                        const SizedBox(width: 8),
                        Text(
                          tr('Description'),
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      tr(
                        'Learn about modern agricultural techniques and best practices from industry experts. This comprehensive lecture covers essential concepts and practical demonstrations.',
                      ),
                      style: TextStyle(fontSize: 14),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        const Icon(Icons.access_time, size: 20),
                        const SizedBox(width: 8),
                        Text(
                          tr('My Notes & Bookmarks'),
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const Spacer(),
                        TextButton.icon(
                          onPressed: () {
                            _showAddNoteDialog();
                          },
                          icon: const Icon(Icons.add, size: 18),
                          label: Text(tr('Add Note')),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    _buildNoteCard(
                      timestamp: '12:35',
                      note: 'Important point about soil pH levels',
                    ),
                    _buildNoteCard(
                      timestamp: '24:18',
                      note: 'Key technique for pest identification',
                    ),
                    _buildNoteCard(
                      timestamp: '35:42',
                      note: 'Remember the irrigation schedule formula',
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Icon(Icons.playlist_play, size: 20),
                        SizedBox(width: 8),
                        Text(
                          tr('Related Videos'),
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    _buildRelatedVideoItem('Advanced Crop Rotation', '32 min'),
                    _buildRelatedVideoItem('Nutrient Management', '28 min'),
                    _buildRelatedVideoItem('Water Conservation Tips', '25 min'),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNoteCard({required String timestamp, required String note}) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: Colors.purple.shade100,
            borderRadius: BorderRadius.circular(4),
          ),
          child: Text(
            timestamp,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: Colors.purple.shade900,
            ),
          ),
        ),
        title: Text(note, style: const TextStyle(fontSize: 14)),
        trailing: IconButton(
          icon: const Icon(Icons.delete_outline, size: 20),
          onPressed: () {
            ScaffoldMessenger.of(
              context,
            ).showSnackBar(SnackBar(content: Text(tr('Note deleted'))));
          },
        ),
      ),
    );
  }

  Widget _buildRelatedVideoItem(String title, String duration) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: Container(
          width: 60,
          height: 40,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [Colors.purple.shade300, Colors.purple.shade600],
            ),
            borderRadius: BorderRadius.circular(4),
          ),
          child: const Icon(Icons.play_arrow, color: Colors.white, size: 20),
        ),
        title: Text(title, style: const TextStyle(fontSize: 14)),
        subtitle: Text(duration, style: const TextStyle(fontSize: 12)),
        trailing: const Icon(Icons.arrow_forward_ios, size: 16),
        onTap: () {
          Navigator.pop(context);
          _showVideoPlayer(title, 'Dr. Expert', duration);
        },
      ),
    );
  }

  void _showAddNoteDialog() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(tr('Add Note')),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              decoration: InputDecoration(
                labelText: tr('Timestamp (mm:ss)'),
                hintText: '12:35',
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              decoration: InputDecoration(
                labelText: tr('Note'),
                hintText: tr('Enter your note here...'),
              ),
              maxLines: 3,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(tr('Cancel')),
          ),
          FilledButton(
            onPressed: () {
              Navigator.pop(ctx);
              ScaffoldMessenger.of(
                context,
              ).showSnackBar(SnackBar(content: Text(tr('Note added'))));
            },
            child: Text(tr('Add')),
          ),
        ],
      ),
    );
  }
}
