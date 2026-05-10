import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models/youtube_video_model.dart';
import '../services/youtube_video_service.dart';

class YoutubeVideosScreenEnhanced extends StatefulWidget {
  const YoutubeVideosScreenEnhanced({super.key});

  @override
  State<YoutubeVideosScreenEnhanced> createState() =>
      _YoutubeVideosScreenEnhancedState();
}

class _YoutubeVideosScreenEnhancedState
    extends State<YoutubeVideosScreenEnhanced>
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
  bool sankirtanIsLoadingMore = false;

  final TextEditingController searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _scrollController = ScrollController();
    _scrollController.addListener(_onScroll);
    _tabController.addListener(_onTabChanged);

    debugPrint('🎬 YoutubeVideosScreenEnhanced: initState called');
    _loadJagadguruVideos();
  }

  void _onTabChanged() {
    debugPrint('📱 Tab changed to index: ${_tabController.index}');
    if (_tabController.index == 1 && sankirtanAllVideos.isEmpty) {
      _loadSankirtanVideos();
    }
  }

  void _onScroll() {
    // Check if we're near the bottom (70% of scroll position)
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent * 0.7) {
      if (_tabController.index == 0 && !jagadguruIsLoadingMore) {
        _loadMoreJagadguruVideos();
      } else if (_tabController.index == 1 && !sankirtanIsLoadingMore) {
        _loadMoreSankirtanVideos();
      }
    }
  }

  Future<void> _loadJagadguruVideos() async {
    try {
      debugPrint('🎬 Loading Jagadguru videos - Page 1');
      final videos = await YoutubeVideoService.fetchVideos(
        perPage: 50,
        page: 1,
        channel: 'Jagadguru-Speech',
      );

      if (mounted) {
        setState(() {
          jagadguruAllVideos = videos;
          jagadguruFilteredVideos = videos;
          jagadguruCurrentPage = 1;
          jagadguruIsLoading = false;
          debugPrint(
            '🎬 Loaded ${videos.length} Jagadguru videos - Total: ${jagadguruAllVideos.length}',
          );
        });
      }
    } catch (error) {
      debugPrint('❌ Error loading Jagadguru videos: $error');
      if (mounted) {
        setState(() {
          jagadguruIsLoading = false;
        });
        _showErrorSnackBar('Failed to load Jagadguru videos');
      }
    }
  }

  Future<void> _loadSankirtanVideos() async {
    if (sankirtanAllVideos.isNotEmpty) return;

    try {
      debugPrint('🎵 Loading Sankirtan videos - Page 1');
      setState(() {
        sankirtanIsLoading = true;
      });

      final videos = await YoutubeVideoService.fetchVideos(
        perPage: 50,
        page: 1,
        channel: 'Sankirtan',
      );

      if (mounted) {
        setState(() {
          sankirtanAllVideos = videos;
          sankirtanFilteredVideos = videos;
          sankirtanCurrentPage = 1;
          sankirtanIsLoading = false;
          debugPrint(
            '🎵 Loaded ${videos.length} Sankirtan videos - Total: ${sankirtanAllVideos.length}',
          );
        });
      }
    } catch (error) {
      debugPrint('❌ Error loading Sankirtan videos: $error');
      if (mounted) {
        setState(() {
          sankirtanIsLoading = false;
        });
        _showErrorSnackBar('Failed to load Sankirtan videos');
      }
    }
  }

  Future<void> _loadMoreJagadguruVideos() async {
    if (jagadguruIsLoadingMore) return;

    try {
      setState(() {
        jagadguruIsLoadingMore = true;
      });

      debugPrint(
        '🎬 Loading more Jagadguru videos - Page ${jagadguruCurrentPage + 1}',
      );
      final newVideos = await YoutubeVideoService.fetchVideos(
        perPage: 50,
        page: jagadguruCurrentPage + 1,
        channel: 'Jagadguru-Speech',
      );

      if (mounted) {
        setState(() {
          jagadguruCurrentPage++;
          jagadguruAllVideos.addAll(newVideos);
          jagadguruFilteredVideos = jagadguruAllVideos;
          jagadguruIsLoadingMore = false;
          debugPrint(
            '🎬 Loaded more videos - Total now: ${jagadguruAllVideos.length}',
          );
        });
      }
    } catch (error) {
      debugPrint('❌ Error loading more Jagadguru videos: $error');
      if (mounted) {
        setState(() {
          jagadguruIsLoadingMore = false;
        });
      }
    }
  }

  Future<void> _loadMoreSankirtanVideos() async {
    if (sankirtanIsLoadingMore) return;

    try {
      setState(() {
        sankirtanIsLoadingMore = true;
      });

      debugPrint(
        '🎵 Loading more Sankirtan videos - Page ${sankirtanCurrentPage + 1}',
      );
      final newVideos = await YoutubeVideoService.fetchVideos(
        perPage: 50,
        page: sankirtanCurrentPage + 1,
        channel: 'Sankirtan',
      );

      if (mounted) {
        setState(() {
          sankirtanCurrentPage++;
          sankirtanAllVideos.addAll(newVideos);
          sankirtanFilteredVideos = sankirtanAllVideos;
          sankirtanIsLoadingMore = false;
          debugPrint(
            '🎵 Loaded more videos - Total now: ${sankirtanAllVideos.length}',
          );
        });
      }
    } catch (error) {
      debugPrint('❌ Error loading more Sankirtan videos: $error');
      if (mounted) {
        setState(() {
          sankirtanIsLoadingMore = false;
        });
      }
    }
  }

  void _filterVideos(String query) {
    setState(() {
      if (query.isEmpty) {
        jagadguruFilteredVideos = jagadguruAllVideos;
        sankirtanFilteredVideos = sankirtanAllVideos;
      } else {
        jagadguruFilteredVideos =
            jagadguruAllVideos
                .where(
                  (video) =>
                      video.title.toLowerCase().contains(query.toLowerCase()) ||
                      video.description.toLowerCase().contains(
                        query.toLowerCase(),
                      ),
                )
                .toList();
        sankirtanFilteredVideos =
            sankirtanAllVideos
                .where(
                  (video) =>
                      video.title.toLowerCase().contains(query.toLowerCase()) ||
                      video.description.toLowerCase().contains(
                        query.toLowerCase(),
                      ),
                )
                .toList();
      }
    });
  }

  Future<void> _launchYouTube(String videoId) async {
    final url = Uri.parse('https://www.youtube.com/watch?v=$videoId');
    if (await canLaunchUrl(url)) {
      await launchUrl(url, mode: LaunchMode.externalApplication);
    } else {
      _showErrorSnackBar('Could not launch YouTube');
    }
  }

  void _showErrorSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
        duration: const Duration(seconds: 3),
      ),
    );
  }

  @override
  void dispose() {
    _tabController.dispose();
    _scrollController.dispose();
    searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('🎬 YouTube Videos'),
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(text: '🕉️ Jagadguru-Speech'),
            Tab(text: '🎵 Sankirtan'),
          ],
        ),
      ),
      body: Column(
        children: [
          // Search bar
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: TextField(
              controller: searchController,
              onChanged: _filterVideos,
              decoration: InputDecoration(
                hintText: 'Search videos...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon:
                    searchController.text.isNotEmpty
                        ? IconButton(
                          icon: const Icon(Icons.clear),
                          onPressed: () {
                            searchController.clear();
                            _filterVideos('');
                          },
                        )
                        : null,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),
          // Tab content
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _buildVideoGrid(
                  jagadguruFilteredVideos,
                  jagadguruIsLoading,
                  jagadguruIsLoadingMore,
                  'Jagadguru-Speech',
                ),
                _buildVideoGrid(
                  sankirtanFilteredVideos,
                  sankirtanIsLoading,
                  sankirtanIsLoadingMore,
                  'Sankirtan',
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildVideoGrid(
    List<YoutubeVideoModel> videos,
    bool isLoading,
    bool isLoadingMore,
    String channelName,
  ) {
    if (isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (videos.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.video_library_outlined,
              size: 64,
              color: Colors.grey,
            ),
            const SizedBox(height: 16),
            Text(
              'No videos found for $channelName',
              style: const TextStyle(fontSize: 16, color: Colors.grey),
            ),
          ],
        ),
      );
    }

    return NotificationListener<ScrollNotification>(
      onNotification: (scrollNotification) {
        if (scrollNotification is ScrollEndNotification) {
          if (_scrollController.position.extentAfter < 500) {
            // Trigger load more
          }
        }
        return false;
      },
      child: SingleChildScrollView(
        controller: _scrollController,
        child: Column(
          children: [
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              padding: const EdgeInsets.all(8.0),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                childAspectRatio: 0.65,
              ),
              itemCount: videos.length,
              itemBuilder: (context, index) => _buildVideoCard(videos[index]),
            ),
            if (isLoadingMore)
              Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  children: const [
                    CircularProgressIndicator(),
                    SizedBox(height: 12),
                    Text('Loading more videos...'),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildVideoCard(YoutubeVideoModel video) {
    return GestureDetector(
      onTap: () => _launchYouTube(video.youtubeId),
      child: Card(
        elevation: 4,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Thumbnail with duration
            Stack(
              children: [
                ClipRRect(
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(12),
                  ),
                  child: Image.network(
                    video.thumbnail,
                    height: 120,
                    width: double.infinity,
                    fit: BoxFit.cover,
                    errorBuilder:
                        (context, error, stackTrace) => Container(
                          height: 120,
                          color: Colors.grey[300],
                          child: const Icon(Icons.video_library, size: 48),
                        ),
                  ),
                ),
                // Duration badge
                if (video.duration > 0)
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
                        _formatDuration(video.duration),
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
            // Title and info
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(8.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      video.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    if (video.viewCount > 0)
                      Text(
                        '👁️ ${_formatViewCount(video.viewCount)} views',
                        style: const TextStyle(
                          fontSize: 10,
                          color: Colors.grey,
                        ),
                      ),
                    const SizedBox(height: 4),
                    if (video.uploadDate.isNotEmpty)
                      Text(
                        _formatDate(video.uploadDate),
                        style: const TextStyle(fontSize: 9, color: Colors.grey),
                      ),
                    const Spacer(),
                    ElevatedButton(
                      onPressed: () => _launchYouTube(video.youtubeId),
                      style: ElevatedButton.styleFrom(
                        minimumSize: const Size(double.infinity, 30),
                        backgroundColor: Colors.red,
                      ),
                      child: const Text(
                        'Play',
                        style: TextStyle(fontSize: 12, color: Colors.white),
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
  }

  String _formatDuration(int seconds) {
    final minutes = seconds ~/ 60;
    final secs = seconds % 60;
    return '$minutes:${secs.toString().padLeft(2, '0')}';
  }

  String _formatViewCount(int views) {
    if (views < 1000) return views.toString();
    if (views < 1000000) return '${(views / 1000).toStringAsFixed(1)}K';
    return '${(views / 1000000).toStringAsFixed(1)}M';
  }

  String _formatDate(String dateStr) {
    try {
      final date = DateTime.parse(dateStr);
      return '${date.day}/${date.month}/${date.year}';
    } catch (e) {
      return dateStr;
    }
  }
}
