import 'package:flutter/material.dart';
import '../models/youtube_video_model.dart';
import '../services/youtube_video_service.dart';
import '../utils/hindi_transliteration.dart';
import 'video_detail_screen.dart';

// Channel configuration
const List<String> AVAILABLE_CHANNELS = [
  'Jagadguru-Speech',
  'Sankirtan',
  'Bhakti Mandir',
  'Kirti Mandir',
  'Jagadguru Shorts',
  'Prem Mandir',
];

class YoutubeVideosScreen extends StatefulWidget {
  const YoutubeVideosScreen({super.key});

  @override
  State<YoutubeVideosScreen> createState() => _YoutubeVideosScreenState();
}

class _YoutubeVideosScreenState extends State<YoutubeVideosScreen>
    with TickerProviderStateMixin {
  late TabController _tabController;
  late ScrollController _scrollController;

  // Dynamic channel state management
  late Map<String, ChannelState> _channelStates;

  // Sorting state
  String sortBy = 'upload_date';
  String sortOrder = 'desc';

  final TextEditingController searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    
    // Initialize state for all channels
    _channelStates = {};
    for (String channel in AVAILABLE_CHANNELS) {
      _channelStates[channel] = ChannelState();
    }

    _tabController = TabController(length: AVAILABLE_CHANNELS.length, vsync: this);
    _scrollController = ScrollController();
    _scrollController.addListener(_onScroll);
    _tabController.addListener(_onTabChanged);

    debugPrint('🎬 YoutubeVideosScreen: initState called');
    debugPrint('📺 Channels: ${AVAILABLE_CHANNELS.join(', ')}');
    
    // Load first channel
    _loadChannelVideos(AVAILABLE_CHANNELS[0]);
  }

  void _onTabChanged() {
    final currentChannel = AVAILABLE_CHANNELS[_tabController.index];
    debugPrint('📱 Tab changed to: $currentChannel');
    
    final state = _channelStates[currentChannel]!;
    if (state.allVideos.isEmpty && !state.isLoading) {
      _loadChannelVideos(currentChannel);
    }
  }

  void _onScroll() {
    final currentChannel = AVAILABLE_CHANNELS[_tabController.index];
    final state = _channelStates[currentChannel]!;

    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 500) {
      if (!state.isLoadingMore) {
        _loadMoreChannelVideos(currentChannel);
      }
    }

    // Prefetch next page
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 1500) {
      _prefetchNextPage(currentChannel);
    }
  }

  Future<void> _loadChannelVideos(String channel) async {
    final state = _channelStates[channel]!;
    
    try {
      debugPrint('🎬 Loading $channel videos - Page ${state.currentPage}');
      
      setState(() {
        state.isLoading = true;
      });

      final videos = await YoutubeVideoService.fetchVideos(
        perPage: 50,
        page: state.currentPage,
        channel: channel,
      );

      setState(() {
        state.allVideos.addAll(videos);
        state.filteredVideos = List.from(state.allVideos);
        state.isLoading = false;
        debugPrint(
          '🎬 Loaded ${videos.length} videos from $channel - Total: ${state.allVideos.length}',
        );
      });
    } catch (error) {
      debugPrint('❌ Error loading $channel videos: $error');
      setState(() {
        state.isLoading = false;
      });
    }
  }

  Future<void> _loadMoreChannelVideos(String channel) async {
    final state = _channelStates[channel]!;
    
    if (state.isLoadingMore) return;

    setState(() {
      state.isLoadingMore = true;
    });

    try {
      state.currentPage++;
      debugPrint('🎬 Loading more $channel videos - Page ${state.currentPage}');

      final videos = await YoutubeVideoService.fetchVideos(
        perPage: 50,
        page: state.currentPage,
        channel: channel,
      );

      setState(() {
        state.allVideos.addAll(videos);
        state.filteredVideos = List.from(state.allVideos);
        state.isLoadingMore = false;
        debugPrint(
          '🎬 Loaded more ${videos.length} videos - Total: ${state.allVideos.length}',
        );
      });
    } catch (error) {
      debugPrint('❌ Error loading more videos: $error');
      setState(() {
        state.isLoadingMore = false;
      });
    }
  }

  Future<void> _prefetchNextPage(String channel) async {
    final state = _channelStates[channel]!;
    
    try {
      final nextPage = state.currentPage + 1;
      debugPrint('⚡ Prefetching $channel page $nextPage');

      await YoutubeVideoService.fetchVideos(
        perPage: 50,
        page: nextPage,
        channel: channel,
      );
      debugPrint('⚡ Prefetch completed for $channel page $nextPage');
    } catch (error) {
      debugPrint('⚠️ Prefetch error: $error');
    }
  }

  void _filterVideos() {
    final query = searchController.text;
    final currentChannel = AVAILABLE_CHANNELS[_tabController.index];
    final state = _channelStates[currentChannel]!;

    setState(() {
      if (query.isEmpty) {
        state.filteredVideos = List.from(state.allVideos);
      } else {
        state.filteredVideos = state.allVideos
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
    final currentChannel = AVAILABLE_CHANNELS[_tabController.index];
    final state = _channelStates[currentChannel]!;

    setState(() {
      if (sortBy == 'views') {
        state.filteredVideos.sort((a, b) {
          final viewCountA = a.viewCount ?? 0;
          final viewCountB = b.viewCount ?? 0;
          return sortOrder == 'desc'
              ? viewCountB.compareTo(viewCountA)
              : viewCountA.compareTo(viewCountB);
        });
      } else if (sortBy == 'upload_date') {
        state.filteredVideos.sort((a, b) {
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
          isScrollable: true,
          tabs: AVAILABLE_CHANNELS
              .map((channel) => Tab(text: channel))
              .toList(),
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: AVAILABLE_CHANNELS
            .map(
              (channel) => _buildVideoTab(
                channel: channel,
                state: _channelStates[channel]!,
              ),
            )
            .toList(),
      ),
    );
  }

  Widget _buildVideoTab({
    required String channel,
    required ChannelState state,
  }) {
    return Column(
      children: [
        // Sorting toolbar
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 8.0),
          child: Row(
            children: [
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

        // Search bar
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
            state.filteredVideos.isEmpty
                ? 'No videos found'
                : '${state.filteredVideos.length} video${state.filteredVideos.length == 1 ? '' : 's'}',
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
              state.isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : state.filteredVideos.isEmpty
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
                    itemCount: state.filteredVideos.length +
                        (state.isLoadingMore ? 1 : 0),
                    itemBuilder: (context, index) {
                      if (index == state.filteredVideos.length &&
                          state.isLoadingMore) {
                        return const Center(
                            child: CircularProgressIndicator());
                      }
                      return YoutubeVideoTile(
                        video: state.filteredVideos[index],
                        onTap: () =>
                            _openYouTubeVideo(state.filteredVideos[index]),
                      );
                    },
                  ),
        ),
      ],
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

// Channel state model
class ChannelState {
  List<YoutubeVideoModel> allVideos = [];
  List<YoutubeVideoModel> filteredVideos = [];
  int currentPage = 1;
  bool isLoading = false;
  bool isLoadingMore = false;
}

class YoutubeVideoTile extends StatelessWidget {
  final YoutubeVideoModel video;
  final VoidCallback onTap;

  const YoutubeVideoTile(
      {super.key, required this.video, required this.onTap});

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
                        child: const Center(
                            child: CircularProgressIndicator()),
                      );
                    },
                  ),
                ),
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
              ],
            ),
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
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      video.channelName ?? 'Unknown Channel',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 10,
                        color: Colors.grey[600],
                      ),
                    ),
                    const Spacer(),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        if (video.viewCount != null)
                          Text(
                            _formatViewCount(video.viewCount!),
                            style: const TextStyle(fontSize: 10),
                          ),
                        if (video.uploadDate != null)
                          Text(
                            _formatDate(video.uploadDate!),
                            style: const TextStyle(fontSize: 10),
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

  String _formatViewCount(int count) {
    if (count >= 1000000) {
      return '${(count / 1000000).toStringAsFixed(1)}M';
    } else if (count >= 1000) {
      return '${(count / 1000).toStringAsFixed(1)}K';
    }
    return count.toString();
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year}';
  }
}
