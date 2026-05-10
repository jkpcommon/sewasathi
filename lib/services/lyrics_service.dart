import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'auth_service.dart';

class LyricsData {
  final String? title;
  final String? lyrics;
  final String? code;
  final String? artist;
  final String? duration;
  final String? audioUrl;
  final int? titleId;
  final String? previewText;
  final String? previewLanguage;
  final int? lineNumber;
  final Map<String, dynamic> rawData;

  LyricsData({
    this.title,
    this.lyrics,
    this.code,
    this.artist,
    this.duration,
    this.audioUrl,
    this.titleId,
    this.previewText,
    this.previewLanguage,
    this.lineNumber,
    required this.rawData,
  });

  factory LyricsData.fromJson(Map<String, dynamic> json) {
    return LyricsData(
      title:
          json['title'] ??
          json['keertan_title'] ??
          json['kirtan_name'] ??
          json['name'],
      lyrics: json['lyrics'] ?? json['data'] ?? json['content'],
      code:
          json['code'] ??
          json['keertan_code'] ??
          json['kirtan_code'] ??
          json['id']?.toString(),
      artist: json['artist'] ?? json['singer'] ?? json['creator'],
      duration: json['duration']?.toString(),
      audioUrl: json['audio_url'] ?? json['url'],
      titleId: json['title_id'] ?? (json['id'] is int ? json['id'] : null),
      previewText: json['preview_text'],
      previewLanguage: json['preview_language'],
      lineNumber: json['line_number'],
      rawData: json,
    );
  }
}

class LyricsService {
  static const String _baseUrl = 'https://cfapi.kripalunidhi.org/medias/api/v2';

  /// Fetch lyrics and audio details by audio ID
  static Future<LyricsData?> fetchLyricsByAudioId(String audioId) async {
    if (audioId.isEmpty) return null;

    try {
      debugPrint('[Lyrics] Fetching by audio ID: $audioId');
      final response = await http
          .get(
            Uri.parse('$_baseUrl/get-audio-lyrics?audio=$audioId'),
            headers: {
              'Content-Type': 'application/json',
              'Accept': 'application/json',
            },
          )
          .timeout(const Duration(seconds: 10));

      debugPrint('[Lyrics] Status: ${response.statusCode}');
      debugPrint('[Lyrics] Response body: ${response.body}');

      if (response.statusCode == 200) {
        final data = json.decode(response.body);

        // Handle both direct object and nested 'data' key
        Map<String, dynamic> lyricsData;
        if (data is Map) {
          if (data['data'] is Map && (data['data'] as Map).isNotEmpty) {
            lyricsData = Map<String, dynamic>.from(data['data']);
          } else if (data.isNotEmpty) {
            lyricsData = Map<String, dynamic>.from(data);
          } else {
            debugPrint('[Lyrics] Empty response for audio ID: $audioId');
            return null;
          }
        } else {
          return null;
        }

        final lyrics = LyricsData.fromJson(lyricsData);
        if (lyrics.lyrics != null && lyrics.lyrics!.isNotEmpty) {
          debugPrint('[Lyrics] Found lyrics for audio ID: $audioId');
          return lyrics;
        }
      } else {
        debugPrint(
          '[Lyrics] Error Status ${response.statusCode} for audio ID: $audioId',
        );
      }
    } catch (e) {
      debugPrint('[Lyrics] Exception: $e');
    }
    return null;
  }

  /// Search lyrics by kirtan name or code - primary method
  static Future<List<LyricsData>> searchLyrics(String query) async {
    if (query.isEmpty) return [];

    debugPrint('[Lyrics] Searching for: $query');

    try {
      final response = await http
          .get(
            Uri.parse('$_baseUrl/search?q=$query'),
            headers: {
              'Content-Type': 'application/json',
              'Accept': 'application/json',
            },
          )
          .timeout(const Duration(seconds: 10));

      debugPrint('[Lyrics Search] Status: ${response.statusCode}');

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        debugPrint('[Lyrics Search] Response: $data');

        final results = data['results'] ?? data['data'] ?? data['medias'] ?? [];

        if (results is List && results.isNotEmpty) {
          final lyrics =
              (results)
                  .map<LyricsData>(
                    (item) => LyricsData.fromJson(
                      item is Map
                          ? Map<String, dynamic>.from(item)
                          : <String, dynamic>{},
                    ),
                  )
                  .where((l) => l.lyrics != null && l.lyrics!.isNotEmpty)
                  .toList();

          debugPrint(
            '[Lyrics Search] Found ${lyrics.length} results with lyrics',
          );
          return lyrics;
        } else {
          debugPrint('[Lyrics Search] Empty results for: $query');
        }
      } else {
        debugPrint('[Lyrics Search] Error Status: ${response.statusCode}');
      }
    } catch (e) {
      debugPrint('[Lyrics Search] Exception: $e');
    }
    return [];
  }

  /// Search keertans by partial lyrics from local backend
  /// Returns keertan titles with preview text
  static Future<List<LyricsData>> searchKeertalyrics(String query) async {
    if (query.isEmpty) return [];

    try {
      final apiUrl = AuthService.getApiBaseUrl();
      debugPrint('[Keertan Search] Searching: $query');

      final response = await http
          .get(
            Uri.parse(
              '$apiUrl/keertan-lyrics/search/by-text?q=${Uri.encodeComponent(query)}',
            ),
            headers: {
              'Content-Type': 'application/json',
              'Accept': 'application/json',
            },
          )
          .timeout(const Duration(seconds: 15));

      debugPrint('[Keertan Search] Status: ${response.statusCode}');

      if (response.statusCode == 200) {
        final data = json.decode(response.body);

        if (data['success'] == true) {
          final results = data['results'] ?? [];

          if (results is List && results.isNotEmpty) {
            final keertans =
                results
                    .map<LyricsData>(
                      (item) => LyricsData.fromJson(
                        item is Map
                            ? Map<String, dynamic>.from(item)
                            : <String, dynamic>{},
                      ),
                    )
                    .toList();

            debugPrint('[Keertan Search] Found ${keertans.length} results');
            return keertans;
          } else {
            debugPrint('[Keertan Search] Empty results for: $query');
          }
        }
      } else {
        debugPrint('[Keertan Search] Error Status: ${response.statusCode}');
      }
    } catch (e) {
      debugPrint('[Keertan Search] Exception: $e');
    }
    return [];
  }

  /// Fetch full keertan lyrics by title ID
  /// Returns complete lyrics with English and Hindi translations
  static Future<LyricsData?> fetchKeertalyricsByTitleId(int titleId) async {
    try {
      final apiUrl = AuthService.getApiBaseUrl();
      debugPrint('[Keertan Fetch] Getting lyrics for title ID: $titleId');

      final response = await http
          .get(
            Uri.parse('$apiUrl/keertan-lyrics/$titleId/display'),
            headers: {
              'Content-Type': 'application/json',
              'Accept': 'application/json',
            },
          )
          .timeout(const Duration(seconds: 15));

      debugPrint('[Keertan Fetch] Status: ${response.statusCode}');

      if (response.statusCode == 200) {
        final data = json.decode(response.body);

        if (data['success'] == true) {
          final lyricsData = {
            'title': data['meta']['keertan_title'],
            'title_id': data['meta']['keertan_title_id'],
            'code': data['meta']['keertan_code'],
            'lyrics': data['lyrics'],
            'meta': data['meta'],
            'rawData': data,
          };

          final lyrics = LyricsData.fromJson(lyricsData);
          debugPrint('[Keertan Fetch] Got lyrics for: ${lyrics.title}');
          return lyrics;
        }
      } else {
        debugPrint('[Keertan Fetch] Error Status: ${response.statusCode}');
      }
    } catch (e) {
      debugPrint('[Keertan Fetch] Exception: $e');
    }
    return null;
  }
}
