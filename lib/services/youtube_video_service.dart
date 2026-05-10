import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:flutter/material.dart';
import '../models/youtube_video_model.dart';
import 'auth_service.dart';

class YoutubeVideoService {
  static String get _baseUrl => AuthService.baseUrl;

  /// Fetch all active YouTube videos
  static Future<List<YoutubeVideoModel>> fetchVideos({
    int perPage = 20,
    int page = 1,
    String sortBy = 'upload_date',
    String order = 'desc',
    String? channel,
  }) async {
    try {
      String urlString =
          '$_baseUrl/api/youtube-videos?per_page=$perPage&page=$page&sort_by=$sortBy&order=$order';
      if (channel != null && channel.isNotEmpty) {
        urlString += '&channel=$channel';
      }

      final url = Uri.parse(urlString);

      debugPrint('📺 Fetching YouTube videos from: $url');

      final response = await http.get(url).timeout(const Duration(seconds: 15));

      debugPrint('📺 Response status: ${response.statusCode}');

      if (response.statusCode == 200) {
        try {
          final data = jsonDecode(response.body);

          if (data['success'] == true && data['data'] is List) {
            final videos =
                (data['data'] as List)
                    .map(
                      (item) => YoutubeVideoModel.fromJson(
                        item as Map<String, dynamic>,
                      ),
                    )
                    .toList();

            debugPrint('📺 Fetched ${videos.length} videos from API');

            // If API returned videos, use them; otherwise use demo
            if (videos.isNotEmpty) {
              return videos;
            }
          }
        } catch (e) {
          debugPrint('📺 Error parsing JSON: $e');
        }
      }

      debugPrint('📺 API returned empty or error. Using demo videos...');
      final demoVideos = _getDemoVideos();
      debugPrint('📺 Returning ${demoVideos.length} demo videos');
      return demoVideos;
    } catch (e) {
      debugPrint('❌ Error fetching YouTube videos: $e');
      // Return demo videos when API is unavailable
      debugPrint('📺 Returning demo videos as fallback');
      return _getDemoVideos();
    }
  }

  /// Get recently uploaded videos
  static Future<List<YoutubeVideoModel>> getRecentVideos({
    int limit = 10,
  }) async {
    try {
      final url = Uri.parse('$_baseUrl/api/youtube-videos/recent?limit=$limit');

      debugPrint('📺 Fetching recent YouTube videos');

      final response = await http.get(url).timeout(const Duration(seconds: 15));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);

        if (data['success'] == true && data['data'] is List) {
          return (data['data'] as List)
              .map(
                (item) =>
                    YoutubeVideoModel.fromJson(item as Map<String, dynamic>),
              )
              .toList();
        }
      }

      return [];
    } catch (e) {
      debugPrint('❌ Error fetching recent YouTube videos: $e');
      return [];
    }
  }

  /// Search YouTube videos by query
  static Future<List<YoutubeVideoModel>> searchVideos(String query) async {
    if (query.isEmpty) return [];

    try {
      final url = Uri.parse('$_baseUrl/api/youtube-videos/search?q=$query');

      debugPrint('📺 Searching YouTube videos: $query');

      final response = await http.get(url).timeout(const Duration(seconds: 15));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);

        if (data['success'] == true && data['data'] is List) {
          return (data['data'] as List)
              .map(
                (item) =>
                    YoutubeVideoModel.fromJson(item as Map<String, dynamic>),
              )
              .toList();
        }
      }

      return [];
    } catch (e) {
      debugPrint('❌ Error searching YouTube videos: $e');
      return [];
    }
  }

  /// Get video statistics
  static Future<Map<String, dynamic>> getStats() async {
    try {
      final url = Uri.parse('$_baseUrl/api/youtube-videos/stats');

      final response = await http.get(url).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);

        if (data['success'] == true) {
          return data['data'] as Map<String, dynamic>;
        }
      }

      return {};
    } catch (e) {
      debugPrint('❌ Error fetching stats: $e');
      return {};
    }
  }

  /// Get demo/sample videos for testing
  static List<YoutubeVideoModel> _getDemoVideos() {
    final now = DateTime.now();
    return [
      YoutubeVideoModel(
        youtubeId: 'dQw4w9WgXcQ',
        title: 'Jagadguru Sri Kripalu Ji Maharaj - Bhakti Pravachan',
        channelName: 'Jagadguru Kripalu Ji Maharaj',
        duration: 1842,
        uploadDate: now.subtract(Duration(days: 10)),
        viewCount: 1500000,
        thumbnailUrl:
            'https://img.youtube.com/vi/dQw4w9WgXcQ/maxresdefault.jpg',
        description:
            'A divine discourse on the importance of devotion and spiritual practice.',
        url: 'https://www.youtube.com/watch?v=dQw4w9WgXcQ',
      ),
      YoutubeVideoModel(
        youtubeId: 'jNQXAC9IVRw',
        title: 'Sri Krishna Leela - Eternal Divine Play',
        channelName: 'Jagadguru Kripalu Ji Maharaj',
        duration: 1524,
        uploadDate: now.subtract(Duration(days: 15)),
        viewCount: 1200000,
        thumbnailUrl:
            'https://img.youtube.com/vi/jNQXAC9IVRw/maxresdefault.jpg',
        description:
            'Exploring the mystical pastimes and divine activities of Lord Krishna.',
        url: 'https://www.youtube.com/watch?v=jNQXAC9IVRw',
      ),
      YoutubeVideoModel(
        youtubeId: 'V7ScGV5128A',
        title: 'Path of Love and Surrender',
        channelName: 'Jagadguru Kripalu Ji Maharaj',
        duration: 1368,
        uploadDate: now.subtract(Duration(days: 24)),
        viewCount: 980000,
        thumbnailUrl:
            'https://img.youtube.com/vi/V7ScGV5128A/maxresdefault.jpg',
        description:
            'Understanding the sweetness of divine love through surrender.',
        url: 'https://www.youtube.com/watch?v=V7ScGV5128A',
      ),
      YoutubeVideoModel(
        youtubeId: '2Vv-BfVoq4g',
        title: 'Radha Krishna Naam Kirtan',
        channelName: 'Jagadguru Kripalu Ji Maharaj',
        duration: 612,
        uploadDate: now.subtract(Duration(days: 25)),
        viewCount: 850000,
        thumbnailUrl:
            'https://img.youtube.com/vi/2Vv-BfVoq4g/maxresdefault.jpg',
        description:
            'A melodious kirtan celebrating the divine names of Radha and Krishna.',
        url: 'https://www.youtube.com/watch?v=2Vv-BfVoq4g',
      ),
      YoutubeVideoModel(
        youtubeId: 'E8RPorI6bis',
        title: 'Meditation on Divine Form',
        channelName: 'Jagadguru Kripalu Ji Maharaj',
        duration: 1080,
        uploadDate: now.subtract(Duration(days: 33)),
        viewCount: 720000,
        thumbnailUrl:
            'https://img.youtube.com/vi/E8RPorI6bis/maxresdefault.jpg',
        description:
            'Guidance on meditation practices to connect with the divine.',
        url: 'https://www.youtube.com/watch?v=E8RPorI6bis',
      ),
    ];
  }
}
