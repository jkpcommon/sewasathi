class YoutubeVideoModel {
  final String youtubeId;
  final String title;
  final String? channelName;
  final int? duration;
  final DateTime? uploadDate;
  final int? viewCount;
  final String? thumbnailUrl;
  final String? description;
  final String url;

  YoutubeVideoModel({
    required this.youtubeId,
    required this.title,
    this.channelName,
    this.duration,
    this.uploadDate,
    this.viewCount,
    this.thumbnailUrl,
    this.description,
    required this.url,
  });

  factory YoutubeVideoModel.fromJson(Map<String, dynamic> json) {
    return YoutubeVideoModel(
      youtubeId: json['youtube_id'] ?? '',
      title: json['title'] ?? 'Untitled',
      channelName: json['channel_name'],
      duration: json['duration'],
      uploadDate:
          json['upload_date'] != null
              ? DateTime.parse(json['upload_date'])
              : null,
      viewCount: json['view_count'],
      thumbnailUrl: json['thumbnail_url'],
      description: json['description'],
      url: json['url'] ?? '',
    );
  }

  String get formattedDuration {
    if (duration == null) return '0:00';
    final minutes = duration! ~/ 60;
    final seconds = duration! % 60;
    return '$minutes:${seconds.toString().padLeft(2, '0')}';
  }

  String get thumbnail {
    if (thumbnailUrl != null && thumbnailUrl!.isNotEmpty) {
      return thumbnailUrl!;
    }
    return 'https://img.youtube.com/vi/$youtubeId/mqdefault.jpg';
  }
}
