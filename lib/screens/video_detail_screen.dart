import 'package:flutter/material.dart';
import 'package:youtube_player_flutter/youtube_player_flutter.dart';
import '../models/youtube_video_model.dart';

class VideoDetailScreen extends StatefulWidget {
  final YoutubeVideoModel video;
  final String videoId;

  const VideoDetailScreen({
    super.key,
    required this.video,
    required this.videoId,
  });

  @override
  State<VideoDetailScreen> createState() => _VideoDetailScreenState();
}

class _VideoDetailScreenState extends State<VideoDetailScreen> {
  late YoutubePlayerController _playerController;
  late PlayerState _playerState;
  late YoutubeMetaData _videoMetaData;
  bool _isPlayerReady = false;

  @override
  void initState() {
    super.initState();
    _playerState = PlayerState.unknown;
    _videoMetaData = const YoutubeMetaData();

    _playerController = YoutubePlayerController(
      initialVideoId: widget.videoId,
      flags: const YoutubePlayerFlags(
        mute: false,
        autoPlay: true,
        disableDragSeek: false,
        loop: false,
        isLive: false,
        forceHD: false,
        enableCaption: true,
      ),
    )..addListener(_listener);

    debugPrint(
      '🎬 VideoDetailScreen initialized with video ID: ${widget.videoId}',
    );
  }

  void _listener() {
    _playerState = _playerController.value.playerState;
    _videoMetaData = _playerController.metadata;

    switch (_playerState) {
      case PlayerState.unknown:
        debugPrint('🎬 Player state: Unknown');
        break;
      case PlayerState.unStarted:
        debugPrint('🎬 Player state: Unstarted');
        break;
      case PlayerState.ended:
        debugPrint('🎬 Player ended');
        break;
      case PlayerState.playing:
        debugPrint('🎬 Player playing');
        break;
      case PlayerState.paused:
        debugPrint('🎬 Player paused');
        break;
      case PlayerState.buffering:
        debugPrint('🎬 Player buffering');
        break;
      case PlayerState.cued:
        debugPrint('🎬 Player cued');
        break;
    }
  }

  @override
  void deactivate() {
    _playerController.pause();
    super.deactivate();
  }

  @override
  void dispose() {
    _playerController.dispose();
    super.dispose();
  }

  final List<String> _quality = ['auto', 'hd', 'sd', 'small'];

  @override
  Widget build(BuildContext context) {
    final screenHeight = MediaQuery.of(context).size.height;
    final playerHeight = screenHeight * 0.7; // 70% of screen height

    return Scaffold(
      appBar: AppBar(
        title: const Text('Video Player'),
        backgroundColor: Colors.red,
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          // Menu for future features
          PopupMenuButton<String>(
            onSelected: (String value) {
              if (value == 'share') {
                debugPrint('Share selected');
              }
            },
            itemBuilder:
                (BuildContext context) => <PopupMenuEntry<String>>[
                  const PopupMenuItem<String>(
                    value: 'share',
                    child: Text('Share'),
                  ),
                ],
          ),
        ],
      ),
      body: Column(
        children: [
          // YouTube Player - 70% of screen
          SizedBox(
            height: playerHeight,
            child: Stack(
              children: [
                YoutubePlayer(
                  controller: _playerController,
                  showVideoProgressIndicator: true,
                  progressIndicatorColor: Colors.red,
                  progressColors: const ProgressBarColors(
                    playedColor: Colors.red,
                    handleColor: Colors.redAccent,
                  ),
                  onReady: () {
                    _isPlayerReady = true;
                    debugPrint('🎬 Player is ready');
                  },
                  onEnded: (YoutubeMetaData metaData) {
                    debugPrint('🎬 Video ended');
                  },
                ),
                // Loading/Error overlay
                if (!_isPlayerReady)
                  Container(
                    color: Colors.black87,
                    child: Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const CircularProgressIndicator(
                            valueColor: AlwaysStoppedAnimation<Color>(
                              Colors.red,
                            ),
                          ),
                          const SizedBox(height: 16),
                          const Text(
                            'Loading video...',
                            style: TextStyle(color: Colors.white),
                          ),
                          const SizedBox(height: 24),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
          // Metadata and Description - 30% of screen (scrollable)
          Expanded(
            child: SingleChildScrollView(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16.0,
                  vertical: 12.0,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Title
                    Text(
                      widget.video.title,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 10),
                    // Channel and Stats Row
                    Row(
                      children: [
                        // Channel
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Channel',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: Colors.grey[600],
                                ),
                              ),
                              Text(
                                widget.video.channelName ?? 'Unknown',
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                        // Views
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Views',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: Colors.grey[600],
                                ),
                              ),
                              Text(
                                _formatViewCount(widget.video.viewCount ?? 0),
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                        // Duration
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Duration',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: Colors.grey[600],
                                ),
                              ),
                              Text(
                                widget.video.formattedDuration,
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    // Upload Date
                    Row(
                      children: [
                        Icon(
                          Icons.calendar_today,
                          size: 14,
                          color: Colors.grey,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          widget.video.uploadDate != null
                              ? 'Uploaded: ${_formatDate(widget.video.uploadDate!)}'
                              : 'Upload date unknown',
                          style: TextStyle(
                            fontSize: 11,
                            color: Colors.grey[600],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    // Divider
                    Divider(color: Colors.grey[300], height: 1),
                    const SizedBox(height: 10),
                    // Description
                    Text(
                      'Description',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      widget.video.description ?? 'No description available',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey[700],
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }



  String _formatViewCount(int count) {
    if (count >= 1000000) {
      return '${(count / 1000000).toStringAsFixed(1)}M';
    } else if (count >= 1000) {
      return '${(count / 1000).toStringAsFixed(1)}K';
    } else {
      return count.toString();
    }
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year}';
  }
}
