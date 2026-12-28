/// Video Library Screen with Three-Tier Translation System
///
/// Translation Priority:
/// 1. Google Cloud Translation API (Primary) - Dynamic translation with caching
/// 2. Azure Translator API (Secondary) - Fallback if Google fails
/// 3. Offline Fallback Translations (Tertiary) - Static translations for offline support
///
/// This screen uses TranslationMixin which automatically leverages UnifiedTranslationService
/// for the three-tier translation chain. Integrates YouTube API for agricultural video content.
library;

import 'package:flutter/material.dart';
import 'package:youtube_player_flutter/youtube_player_flutter.dart';
import '../../../services/youtube_service.dart';
import '/services/translation/translation_mixin.dart';

class VideoLibraryScreen extends StatefulWidget {
  const VideoLibraryScreen({super.key});

  @override
  State<VideoLibraryScreen> createState() => _VideoLibraryScreenState();
}

class _VideoLibraryScreenState extends State<VideoLibraryScreen>
    with TranslationMixin {
  final YouTubeService _youtubeService = YouTubeService();
  final TextEditingController _searchController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  List<VideoInfo> _videos = [];
  List<VideoInfo> _filteredVideos = [];
  final Set<String> _bookmarkedVideos = {};

  String _selectedCategory = 'All';
  bool _isLoading = false;
  bool _isLoadingMore = false;
  String? _error;
  String? _nextPageToken;
  String _currentLanguage = 'en';

  List<String> get _categories => [
    tr('All'),
    tr('Techniques'),
    tr('Equipment'),
    tr('Pest Control'),
    tr('Sustainability'),
    tr('Irrigation'),
    tr('General'),
  ];

  @override
  void initState() {
    super.initState();

    // Preload all translations for video library screen
    preloadTranslations([
      // App bar and navigation
      'Video Library',
      ' English',
      ' हिंदी',
      ' తెలుగు',
      ' தமிழ்',
      ' ಕನ್ನಡ',

      // Search and filters
      'Search agricultural videos...',

      // Categories
      'All',
      'Techniques',
      'Equipment',
      'Pest Control',
      'Sustainability',
      'Irrigation',
      'General',

      // Error and loading states
      'Error',
      'No videos found',
      'Load videos',
      'Retry',

      // Video player sheet
      'Close',
    ]);

    _loadInitialVideos();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _searchController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent * 0.9) {
      _loadMoreVideos();
    }
  }

  Future<void> _loadInitialVideos() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final result = await _youtubeService.searchVideos(
        query: 'farming agriculture',
        languageCode: _currentLanguage,
        maxResults: 20,
      );

      if (mounted) {
        setState(() {
          _videos = result['videos'];
          _filteredVideos = _videos;
          _nextPageToken = result['nextPageToken'];
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e.toString();
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _loadMoreVideos() async {
    if (_isLoadingMore || _nextPageToken == null) return;

    setState(() {
      _isLoadingMore = true;
    });

    try {
      final result = await _youtubeService.searchVideos(
        query: _searchController.text.isEmpty
            ? 'farming agriculture'
            : _searchController.text,
        languageCode: _currentLanguage,
        maxResults: 20,
        pageToken: _nextPageToken,
      );

      if (mounted) {
        setState(() {
          _videos.addAll(result['videos']);
          _filteredVideos = _applyFilters(_videos);
          _nextPageToken = result['nextPageToken'];
          _isLoadingMore = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoadingMore = false;
        });
      }
    }
  }

  Future<void> _performSearch() async {
    if (_searchController.text.trim().isEmpty) {
      _loadInitialVideos();
      return;
    }

    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final result = await _youtubeService.searchVideos(
        query: _searchController.text.trim(),
        languageCode: _currentLanguage,
        maxResults: 20,
      );

      if (mounted) {
        setState(() {
          _videos = result['videos'];
          _filteredVideos = _applyFilters(_videos);
          _nextPageToken = result['nextPageToken'];
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e.toString();
          _isLoading = false;
        });
      }
    }
  }

  List<VideoInfo> _applyFilters(List<VideoInfo> videos) {
    if (_selectedCategory == 'All') {
      return videos;
    }
    return videos.where((v) => v.category == _selectedCategory).toList();
  }

  void _filterByCategory(String category) {
    setState(() {
      _selectedCategory = category;
      _filteredVideos = _applyFilters(_videos);
    });
  }

  void _toggleBookmark(String videoId) {
    setState(() {
      if (_bookmarkedVideos.contains(videoId)) {
        _bookmarkedVideos.remove(videoId);
      } else {
        _bookmarkedVideos.add(videoId);
      }
    });
  }

  void _playVideo(VideoInfo video) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => VideoPlayerSheet(video: video),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(tr('Video Library')),
        actions: [
          PopupMenuButton<String>(
            icon: const Icon(Icons.language),
            onSelected: (String languageCode) {
              setState(() {
                _currentLanguage = languageCode;
              });
              _loadInitialVideos();
            },
            itemBuilder: (BuildContext context) => [
              PopupMenuItem(value: 'en', child: Text(tr(' English'))),
              PopupMenuItem(value: 'hi', child: Text(tr(' हिंदी'))),
              PopupMenuItem(value: 'te', child: Text(tr(' తెలుగు'))),
              PopupMenuItem(value: 'ta', child: Text(tr(' தமிழ்'))),
              PopupMenuItem(value: 'kn', child: Text(tr(' ಕನ್ನಡ'))),
            ],
          ),
        ],
      ),
      body: Column(
        children: [
          // Search Bar
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: tr('Search agricultural videos...'),
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchController.clear();
                          _loadInitialVideos();
                        },
                      )
                    : null,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              onSubmitted: (_) => _performSearch(),
            ),
          ),

          // Category Filter
          SizedBox(
            height: 50,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: _categories.length,
              itemBuilder: (context, index) {
                final category = _categories[index];
                final isSelected = category == _selectedCategory;
                return Padding(
                  padding: const EdgeInsets.only(right: 8.0),
                  child: FilterChip(
                    label: Text(category),
                    selected: isSelected,
                    onSelected: (_) => _filterByCategory(category),
                  ),
                );
              },
            ),
          ),

          const SizedBox(height: 8),

          // Video Grid or Loading/Error
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _error != null
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(
                          Icons.error_outline,
                          size: 64,
                          color: Colors.red,
                        ),
                        const SizedBox(height: 16),
                        Text('${tr('Error')}: $_error'),
                        const SizedBox(height: 16),
                        ElevatedButton.icon(
                          onPressed: _loadInitialVideos,
                          icon: const Icon(Icons.refresh),
                          label: Text(tr('Retry')),
                        ),
                      ],
                    ),
                  )
                : _filteredVideos.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.video_library_outlined, size: 64),
                        const SizedBox(height: 16),
                        Text(tr('No videos found')),
                        const SizedBox(height: 8),
                        TextButton(
                          onPressed: _loadInitialVideos,
                          child: Text(tr('Load videos')),
                        ),
                      ],
                    ),
                  )
                : GridView.builder(
                    controller: _scrollController,
                    padding: const EdgeInsets.all(16),
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          crossAxisSpacing: 12,
                          mainAxisSpacing: 12,
                          childAspectRatio: 0.75,
                        ),
                    itemCount:
                        _filteredVideos.length + (_isLoadingMore ? 1 : 0),
                    itemBuilder: (context, index) {
                      if (index == _filteredVideos.length) {
                        return const Center(
                          child: Padding(
                            padding: EdgeInsets.all(16.0),
                            child: CircularProgressIndicator(),
                          ),
                        );
                      }

                      final video = _filteredVideos[index];
                      final isBookmarked = _bookmarkedVideos.contains(video.id);

                      return Card(
                        clipBehavior: Clip.antiAlias,
                        child: InkWell(
                          onTap: () => _playVideo(video),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // Thumbnail
                              AspectRatio(
                                aspectRatio: 16 / 9,
                                child: Stack(
                                  fit: StackFit.expand,
                                  children: [
                                    Image.network(
                                      video.thumbnailUrl,
                                      fit: BoxFit.cover,
                                      errorBuilder: (context, error, stack) =>
                                          Container(
                                            color: Colors.grey[300],
                                            child: const Icon(
                                              Icons.video_library,
                                            ),
                                          ),
                                    ),
                                    // Play overlay
                                    Container(
                                      color: Colors.black26,
                                      child: const Center(
                                        child: Icon(
                                          Icons.play_circle_outline,
                                          size: 48,
                                          color: Colors.white,
                                        ),
                                      ),
                                    ),
                                    // Duration
                                    if (video.duration.isNotEmpty)
                                      Positioned(
                                        right: 8,
                                        bottom: 8,
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 6,
                                            vertical: 2,
                                          ),
                                          decoration: BoxDecoration(
                                            color: Colors.black87,
                                            borderRadius: BorderRadius.circular(
                                              4,
                                            ),
                                          ),
                                          child: Text(
                                            video.duration,
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontSize: 12,
                                              fontWeight: FontWeight.w500,
                                            ),
                                          ),
                                        ),
                                      ),
                                    // Bookmark button
                                    Positioned(
                                      top: 4,
                                      right: 4,
                                      child: IconButton(
                                        icon: Icon(
                                          isBookmarked
                                              ? Icons.bookmark
                                              : Icons.bookmark_border,
                                          color: Colors.white,
                                        ),
                                        onPressed: () =>
                                            _toggleBookmark(video.id),
                                      ),
                                    ),
                                  ],
                                ),
                              ),

                              // Video Info
                              Expanded(
                                child: Padding(
                                  padding: const EdgeInsets.all(8.0),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        video.title,
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style: Theme.of(context)
                                            .textTheme
                                            .titleSmall
                                            ?.copyWith(
                                              fontWeight: FontWeight.w600,
                                            ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        video.channelTitle,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: Theme.of(context)
                                            .textTheme
                                            .bodySmall
                                            ?.copyWith(color: Colors.grey[600]),
                                      ),
                                      const Spacer(),
                                      // Category Badge
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 4,
                                        ),
                                        decoration: BoxDecoration(
                                          color: Theme.of(
                                            context,
                                          ).primaryColor.withValues(alpha: 0.1),
                                          borderRadius: BorderRadius.circular(
                                            8,
                                          ),
                                        ),
                                        child: Text(
                                          video.category,
                                          style: TextStyle(
                                            fontSize: 11,
                                            color: Theme.of(
                                              context,
                                            ).primaryColor,
                                            fontWeight: FontWeight.w500,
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
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

class VideoPlayerSheet extends StatefulWidget {
  final VideoInfo video;

  const VideoPlayerSheet({super.key, required this.video});

  @override
  State<VideoPlayerSheet> createState() => _VideoPlayerSheetState();
}

class _VideoPlayerSheetState extends State<VideoPlayerSheet>
    with TranslationMixin {
  late YoutubePlayerController _controller;

  @override
  void initState() {
    super.initState();
    _controller = YoutubePlayerController(
      initialVideoId: widget.video.id,
      flags: const YoutubePlayerFlags(autoPlay: true, mute: false),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      initialChildSize: 0.7,
      minChildSize: 0.5,
      maxChildSize: 0.9,
      builder: (context, scrollController) {
        return Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
          ),
          child: Column(
            children: [
              // Handle bar
              Container(
                margin: const EdgeInsets.symmetric(vertical: 8),
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey[300],
                  borderRadius: BorderRadius.circular(2),
                ),
              ),

              // Video Player
              YoutubePlayer(
                controller: _controller,
                showVideoProgressIndicator: true,
                progressIndicatorColor: Theme.of(context).primaryColor,
                progressColors: ProgressBarColors(
                  playedColor: Theme.of(context).primaryColor,
                  handleColor: Theme.of(context).primaryColor,
                ),
              ),

              // Video Details
              Expanded(
                child: ListView(
                  controller: scrollController,
                  padding: const EdgeInsets.all(16),
                  children: [
                    Text(
                      widget.video.title,
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        const Icon(Icons.person, size: 16),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            widget.video.channelTitle,
                            style: Theme.of(context).textTheme.bodyMedium,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Chip(
                          label: Text(widget.video.category),
                          avatar: const Icon(Icons.category, size: 16),
                        ),
                        if (widget.video.duration.isNotEmpty) ...[
                          const SizedBox(width: 8),
                          Chip(
                            label: Text(widget.video.duration),
                            avatar: const Icon(Icons.schedule, size: 16),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 16),
                    ElevatedButton.icon(
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.close),
                      label: Text(tr('Close')),
                      style: ElevatedButton.styleFrom(
                        minimumSize: const Size.fromHeight(48),
                      ),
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
}
