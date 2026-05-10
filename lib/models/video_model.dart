class VideoRecord {
  final String videoTitle;
  final String singerName;
  final String youtubeLink;

  VideoRecord({
    required this.videoTitle,
    required this.singerName,
    required this.youtubeLink,
  });

  bool matchesQuery(String query) {
    final lowerQuery = query.toLowerCase();
    return videoTitle.toLowerCase().contains(lowerQuery) ||
        singerName.toLowerCase().contains(lowerQuery);
  }
}
