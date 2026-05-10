// Keertan Service - Bilingual Keertan Search and Display
// Calls the new bilingual APIs

import 'package:http/http.dart' as http;
import 'dart:convert';
import '../models/keertan_model.dart';

class KiritanService {
  // API Base URL - Update this to your backend URL
  static const String API_BASE_URL = 'http://apiknmam.kripalunidhi.org/api';
  static const String BACKUP_URL =
      'http://localhost:8000/api'; // For local development

  /// Search keertans by title in bilingual mode
  /// lang: 'en' for English only, 'hi' for Hindi only, 'both' for bilingual
  static Future<List<KiritanSearchResult>> searchKeertans(
    String query, {
    String lang = 'both',
  }) async {
    if (query.isEmpty) {
      return [];
    }

    try {
      final apiUrl =
          '$API_BASE_URL/api_search_keertans_bilingual.php'
          '?q=${Uri.encodeComponent(query)}&lang=$lang';

      final response = await http
          .get(Uri.parse(apiUrl), headers: {'Accept': 'application/json'})
          .timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final data =
            jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;

        if (data['success'] == true) {
          final results =
              (data['data'] as List?)
                  ?.map(
                    (item) => KiritanSearchResult.fromJson(
                      item as Map<String, dynamic>,
                    ),
                  )
                  .toList() ??
              [];
          return results;
        } else {
          throw Exception(data['error'] ?? 'Search failed');
        }
      } else {
        throw Exception('Failed to search keertans (${response.statusCode})');
      }
    } catch (e) {
      throw Exception('Error searching keertans: $e');
    }
  }

  /// Get full keertan lyrics with bilingual display
  static Future<KiritanLyricsDisplay> getKiritanLyrics(
    int kiritanTitleId,
  ) async {
    try {
      final apiUrl =
          '$API_BASE_URL/api_keertan_lyrics_display.php'
          '?keertan_id=$kiritanTitleId';

      final response = await http
          .get(Uri.parse(apiUrl), headers: {'Accept': 'application/json'})
          .timeout(const Duration(seconds: 15));

      if (response.statusCode == 200) {
        final data =
            jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;

        if (data['success'] == true) {
          return KiritanLyricsDisplay.fromJson(data);
        } else {
          throw Exception(data['error'] ?? 'Failed to load lyrics');
        }
      } else {
        throw Exception('Failed to load lyrics (${response.statusCode})');
      }
    } catch (e) {
      throw Exception('Error loading lyrics: $e');
    }
  }

  /// Clean text by removing backslashes and special characters
  static String cleanText(String text) {
    if (text.isEmpty) return text;
    return text.replaceAll('\\', '');
  }
}
