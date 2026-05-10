import 'package:flutter/material.dart';
import '../models/youtube_video_model.dart';
import '../services/youtube_video_service.dart';
import '../utils/hindi_transliteration.dart';
import 'video_detail_screen.dart';

class YoutubeVideosScreen extends StatefulWidget {
  const YoutubeVideosScreen({super.key});

  @override
  State<YoutubeVideosScreen> createState() => _YoutubeVideosScreenState();
}

class _YoutubeVideosScreenState extends State<YoutubeVideosScreen>
    with TickerProviderStateMixin {
  late TabController _tabController;
  late ScrollController _scrollController;

  // Jagadguru-Speech tab state
  List<YoutubeVideoModel> jagadguruAllVideos = [];
  List<YoutubeVideoModel> jagadguruFilteredVideos = [];
  int jagadguruCurrentPage = 1;
  bool jagadguruIsLoading = true;
  bool jagadguruIsLoadingMore = false;

  // Sankirtan tab state
  List<YoutubeVideoModel> sankirtanAllVideos = [];
  List<YoutubeVideoModel> sankirtanFilteredVideos = [];
  int sankirtanCurrentPage = 1;
  bool sankirtanIsLoading = false;

  // Sorting state
  String sortBy = 'upload_date';
  String sortOrder = 'desc';

  final TextEditingController searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _scrollController = ScrollController();
    _scrollController.addListener(_onScroll);
    _tabController.addListener(_onTabChanged);

    debugPrint('🎬 YoutubeVideosScreen: initState called');
    _loadJagadguruVideos();
  }

  void _onTabChanged() {
    debugPrint('📱 Tab changed to index: ${_tabController.index}');
    if (_tabController.index == 1 && sankirtanAllVideos.isEmpty) {
      // Load Sankirtan videos when tab is tapped
      _loadSankirtanVideos();
    }
  }

  void _onScroll() {
    int currentPage =
        _tabController.index == 0 ? jagadguruCurrentPage : sankirtanCurrentPage;
    bool isLoadingMore =
        _tabController.index == 0
            ? jagadguruIsLoadingMore
            : false; // Only for Jagadguru for now

    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 500) {
      if (_tabController.index == 0 && !jagadguruIsLoadingMore) {
        _loadMoreJagadguruVideos();
      } else if (_tabController.index == 1 && !isLoadingMore) {
        _loadMoreSankirtanVideos();
      }
    }

    // Prefetch next page when scrolling
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 1500) {
      if (_tabController.index == 0 &&
          jagadguruCurrentPage < (jagadguruAllVideos.length / 50).ceil()) {
        _prefetchNextPage('Jagadguru-Speech');
      }
    }
  }

  Future<void> _loadJagadguruVideos() async {
    try {
      debugPrint('🎬 Loading Jagadguru videos - Page $jagadguruCurrentPage');
      final videos = await YoutubeVideoService.fetchVideos(
        perPage: 50,
        page: jagadguruCurrentPage,
        channel: 'Jagadguru-Speech',
      );

      setState(() {
        jagadguruAllVideos.addAll(videos);
        jagadguruFilteredVideos = jagadguruAllVideos;
        jagadguruIsLoading = false;
        debugPrint(
          '🎬 Loaded ${videos.length} Jagadguru videos - Total: ${jagadguruAllVideos.length}',
        );
      });
    } catch (error) {
      debugPrint('❌ Error loading Jagadguru videos: $error');
      setState(() {
        jagadguruIsLoading = false;
      });
    }
  }

  Future<void> _loadMoreJagadguruVideos() async {
    if (jagadguruIsLoadingMore) return;

    setState(() {
      jagadguruIsLoadingMore = true;
    });

    try {
      jagadguruCurrentPage++;
      debugPrint(
        '🎬 Loading more Jagadguru videos - Page $jagadguruCurrentPage',
      );

      final videos = await YoutubeVideoService.fetchVideos(
        perPage: 50,
        page: jagadguruCurrentPage,
        channel: 'Jagadguru-Speech',
      );

      setState(() {
        jagadguruAllVideos.addAll(videos);
        jagadguruFilteredVideos = jagadguruAllVideos;
        jagadguruIsLoadingMore = false;
        debugPrint(
          '🎬 Loaded more ${videos.length} videos - Total: ${jagadguruAllVideos.length}',
        );
      });
    } catch (error) {
      debugPrint('❌ Error loading more videos: $error');
      setState(() {
        jagadguruIsLoadingMore = false;
      });
    }
  }

  Future<void> _loadSankirtanVideos() async {
    try {
      debugPrint('🎵 Loading Sankirtan videos - Page $sankirtanCurrentPage');
      setState(() {
        sankirtanIsLoading = true;
      });

      final videos = await YoutubeVideoService.fetchVideos(
        perPage: 50,
        page: sankirtanCurrentPage,
        channel: 'Sankirtan',
      );

      setState(() {
        sankirtanAllVideos.addAll(videos);
        sankirtanFilteredVideos = sankirtanAllVideos;
        sankirtanIsLoading = false;
        debugPrint(
          '🎵 Loaded ${videos.length} Sankirtan videos - Total: ${sankirtanAllVideos.length}',
        );
      });
    } catch (error) {
      debugPrint('❌ Error loading Sankirtan videos: $error');
      setState(() {
        sankirtanIsLoading = false;
      });
    }
  }

  Future<void> _loadMoreSankirtanVideos() async {
    try {
      sankirtanCurrentPage++;
      debugPrint(
        '🎵 Loading more Sankirtan videos - Page $sankirtanCurrentPage',
      );

      final videos = await YoutubeVideoService.fetchVideos(
        perPage: 50,
        page: sankirtanCurrentPage,
        channel: 'Sankirtan',
      );

      setState(() {
        sankirtanAllVideos.addAll(videos);
        sankirtanFilteredVideos = sankirtanAllVideos;
        debugPrint(
          '🎵 Loaded more ${videos.length} videos - Total: ${sankirtanAllVideos.length}',
        );
      });
    } catch (error) {
      debugPrint('❌ Error loading more Sankirtan videos: $error');
    }
  }

  Future<void> _prefetchNextPage(String channelName) async {
    try {
      int nextPage;
      if (channelName == 'Jagadguru-Speech') {
        nextPage = jagadguruCurrentPage + 1;
      } else {
        nextPage = sankirtanCurrentPage + 1;
      }
      debugPrint('⚡ Prefetching $channelName page $nextPage');

      await YoutubeVideoService.fetchVideos(
        perPage: 50,
        page: nextPage,
        channel: channelName,
      );
      debugPrint('⚡ Prefetch completed for $channelName page $nextPage');
    } catch (error) {
      debugPrint('⚠️ Prefetch error: $error');
    }
  }

  void _filterVideos() {
    final query = searchController.text;
    setState(() {
      if (query.isEmpty) {
        jagadguruFilteredVideos = List.from(jagadguruAllVideos);
        sankirtanFilteredVideos = List.from(sankirtanAllVideos);
      } else {
        // Use Hindi transliteration helper for searching
        jagadguruFilteredVideos =
            jagadguruAllVideos
                .where(
                  (video) =>
                      HindiTransliteration.searchContains(video.title, query) ||
                      (video.channelName != null &&
                          HindiTransliteration.searchContains(
                            video.channelName!,
                            query,
                          )),
                )
                .toList();
        sankirtanFilteredVideos =
            sankirtanAllVideos
                .where(
                  (video) =>
                      HindiTransliteration.searchContains(video.title, query) ||
                      (video.channelName != null &&
                          HindiTransliteration.searchContains(
                            video.channelName!,
                            query,
                          )),
                )
                .toList();
      }

      // Apply sorting after filtering
      _applySorting();
    });
  }

  void _applySorting() {
    setState(() {
      if (sortBy == 'views') {
        jagadguruFilteredVideos.sort((a, b) {
          final viewCountA = a.viewCount ?? 0;
          final viewCountB = b.viewCount ?? 0;
          return sortOrder == 'desc'
              ? viewCountB.compareTo(viewCountA)
              : viewCountA.compareTo(viewCountB);
        });
        sankirtanFilteredVideos.sort((a, b) {
          final viewCountA = a.viewCount ?? 0;
          final viewCountB = b.viewCount ?? 0;
          return sortOrder == 'desc'
              ? viewCountB.compareTo(viewCountA)
              : viewCountA.compareTo(viewCountB);
        });
      } else if (sortBy == 'upload_date') {
        jagadguruFilteredVideos.sort((a, b) {
          final dateA = a.uploadDate ?? DateTime(1970);
          final dateB = b.uploadDate ?? DateTime(1970);
          return sortOrder == 'desc'
              ? dateB.compareTo(dateA)
              : dateA.compareTo(dateB);
        });
        sankirtanFilteredVideos.sort((a, b) {
          final dateA = a.uploadDate ?? DateTime(1970);
          final dateB = b.uploadDate ?? DateTime(1970);
          return sortOrder == 'desc'
              ? dateB.compareTo(dateA)
              : dateA.compareTo(dateB);
        });
      }
    });
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _tabController.dispose();
    searchController.dispose();
    super.dispose();
  }

  Future<void> _openYouTubeVideo(YoutubeVideoModel video) async {
    // Extract original youtube_id (remove _sankirtan suffix if present)
    final videoId = video.youtubeId.split('_')[0];
    debugPrint('🎬 Opening video: $videoId (Original: ${video.youtubeId})');

    if (!mounted) return;

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => VideoDetailScreen(video: video, videoId: videoId),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('YouTube Videos'),
        backgroundColor: Colors.red,
        foregroundColor: Colors.white,
        elevation: 0,
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: Colors.white,
          tabs: const [Tab(text: 'Jagadguru-Speech'), Tab(text: 'Sankirtan')],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          // Jagadguru-Speech Tab
          _buildVideoTab(
            filteredVideos: jagadguruFilteredVideos,
            isLoading: jagadguruIsLoading,
            isLoadingMore: jagadguruIsLoadingMore,
            channelName: 'Jagadguru-Speech',
          ),
          // Sankirtan Tab
          _buildVideoTab(
            filteredVideos: sankirtanFilteredVideos,
            isLoading: sankirtanIsLoading,
            isLoadingMore: false,
            channelName: 'Sankirtan',
          ),
        ],
      ),
    );
  }

  Widget _buildVideoTab({
    required List<YoutubeVideoModel> filteredVideos,
    required bool isLoading,
    required bool isLoadingMore,
    required String channelName,
  }) {
    return Column(
      children: [
        // Sorting toolbar
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 8.0),
          child: Row(
            children: [
              // Sort by dropdown
              Expanded(
                child: DropdownButton<String>(
                  value: sortBy,
                  isExpanded: true,
                  items: const [
                    DropdownMenuItem(
                      value: 'upload_date',
                      child: Text('📅 Upload Date'),
                    ),
                    DropdownMenuItem(value: 'views', child: Text('👁 Views')),
                  ],
                  onChanged: (value) {
                    if (value != null) {
                      setState(() {
                        sortBy = value;
                        _applySorting();
                      });
                    }
                  },
                ),
              ),
              const SizedBox(width: 12),
              // Sort order toggle
              Tooltip(
                message: sortOrder == 'desc' ? 'Descending' : 'Ascending',
                child: IconButton(
                  icon: Icon(
                    sortOrder == 'desc'
                        ? Icons.arrow_downward
                        : Icons.arrow_upward,
                    color: Colors.red,
                  ),
                  onPressed: () {
                    setState(() {
                      sortOrder = sortOrder == 'desc' ? 'asc' : 'desc';
                      _applySorting();
                    });
                  },
                ),
              ),
            ],
          ),
        ),

        // Search bar with Hindi support hint
        Padding(
          padding: const EdgeInsets.all(12.0),
          child: TextField(
            controller: searchController,
            decoration: InputDecoration(
              hintText: 'Search videos... (हिंदी में खोजें)',
              prefixIcon: const Icon(Icons.search),
              suffixIcon:
                  searchController.text.isNotEmpty
                      ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          searchController.clear();
                          _filterVideos();
                        },
                      )
                      : null,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              filled: true,
              fillColor: Colors.grey[100],
            ),
            onChanged: (_) {
              _filterVideos();
            },
          ),
        ),

        // Video count
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0),
          child: Text(
            filteredVideos.isEmpty
                ? 'No videos found'
                : '${filteredVideos.length} video${filteredVideos.length == 1 ? '' : 's'}',
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey[600],
              fontWeight: FontWeight.w500,
            ),
          ),
        ),

        // Video grid
        Expanded(
          child:
              isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : filteredVideos.isEmpty
                  ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.ondemand_video,
                          size: 64,
                          color: Colors.grey[300],
                        ),
                        const SizedBox(height: 16),
                        Text(
                          searchController.text.isEmpty
                              ? 'No videos available'
                              : 'No videos match your search',
                          style: TextStyle(
                            fontSize: 16,
                            color: Colors.grey[500],
                          ),
                        ),
                      ],
                    ),
                  )
                  : GridView.builder(
                    controller: _scrollController,
                    padding: const EdgeInsets.all(6),
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: _getGridColumns(context),
                      childAspectRatio: 2.0,
                      mainAxisSpacing: 10,
                      crossAxisSpacing: 3,
                    ),
                    itemCount: filteredVideos.length + (isLoadingMore ? 1 : 0),
                    itemBuilder: (context, index) {
                      if (index == filteredVideos.length && isLoadingMore) {
                        return const Center(child: CircularProgressIndicator());
                      }
                      return YoutubeVideoTile(
                        video: filteredVideos[index],
                        onTap: () => _openYouTubeVideo(filteredVideos[index]),
                      );
                    },
                  ),
        ),
      ],
    );
  }

  Widget _buildComingSoonTab() {
    return sankirtanIsLoading
        ? const Center(child: CircularProgressIndicator())
        : _buildVideoTab(
          filteredVideos: sankirtanFilteredVideos,
          isLoading: sankirtanIsLoading,
          isLoadingMore: false,
          channelName: 'Sankirtan',
        );
  }

  int _getGridColumns(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    if (width > 1800) {
      return 5;
    } else if (width > 1400) {
      return 4;
    } else if (width > 900) {
      return 3;
    } else if (width > 600) {
      return 2;
    } else {
      return 1;
    }
  }
}

class YoutubeVideoTile extends StatelessWidget {
  final YoutubeVideoModel video;
  final VoidCallback onTap;

  const YoutubeVideoTile({super.key, required this.video, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.all(0),
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Thumbnail
            Stack(
              children: [
                ClipRRect(
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(8),
                  ),
                  child: Image.network(
                    video.thumbnail,
                    height: 120,
                    width: double.infinity,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) {
                      return Container(
                        height: 120,
                        color: Colors.grey[300],
                        child: const Center(
                          child: Icon(
                            Icons.image_not_supported,
                            size: 40,
                            color: Colors.grey,
                          ),
                        ),
                      );
                    },
                    loadingBuilder: (context, child, loadingProgress) {
                      if (loadingProgress == null) return child;
                      return Container(
                        height: 120,
                        color: Colors.grey[200],
                        child: const Center(child: CircularProgressIndicator()),
                      );
                    },
                  ),
                ),
                // Play button overlay
                Positioned.fill(
                  child: Center(
                    child: Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: Colors.red.withOpacity(0.9),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.play_arrow,
                        color: Colors.white,
                        size: 24,
                      ),
                    ),
                  ),
                ),
                // Duration badge
                if (video.duration != null)
                  Positioned(
                    bottom: 8,
                    right: 8,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 4,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.black87,
                        borderRadius: BorderRadius.circular(3),
                      ),
                      child: Text(
                        video.formattedDuration,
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

            // Video info
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Title
                  Text(
                    video.title,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: Colors.black87,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),

                  const SizedBox(height: 4),

                  // Channel name only
                  if (video.channelName != null)
                    Text(
                      video.channelName!,
                      style: TextStyle(fontSize: 10, color: Colors.grey[600]),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _formatDate(DateTime date) {
    final now = DateTime.now();
    final difference = now.difference(date);

    if (difference.inDays == 0) {
      return 'Today';
    } else if (difference.inDays == 1) {
      return 'Yesterday';
    } else if (difference.inDays < 7) {
      return '${difference.inDays}d ago';
    } else if (difference.inDays < 30) {
      return '${(difference.inDays / 7).floor()}w ago';
    } else if (difference.inDays < 365) {
      return '${(difference.inDays / 30).floor()}m ago';
    } else {
      return '${(difference.inDays / 365).floor()}y ago';
    }
  }

  String _formatViewCount(int count) {
    if (count < 1000) return count.toString();
    if (count < 1000000) return '${(count / 1000).toStringAsFixed(1)}K';
    return '${(count / 1000000).toStringAsFixed(1)}M';
  }
}
