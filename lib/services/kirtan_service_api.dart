import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../models/kirtan_model.dart';
import '../models/lyrics_model.dart';

class KirtanServiceAPI {
  // Updated to use your backend API
  static const String _baseUrl = 'https://test.shrikripalujimaharaj.org.in/api';

  /// Fetch all keertan titles from database
  static Future<List<KirtanRecord>> fetchAllTitlesFromDatabase() async {
    try {
      debugPrint('[KirtanAPI] Fetching all titles from database');

      final response = await http
          .get(
            Uri.parse('$_baseUrl/keertan-lyrics/titles'),
            headers: {
              'Content-Type': 'application/json',
              'Accept': 'application/json',
            },
          )
          .timeout(const Duration(seconds: 10));

      debugPrint('[KirtanAPI] Status: ${response.statusCode}');

      if (response.statusCode == 200) {
        final data = json.decode(response.body);

        if (data['success'] == true && data['data'] is List) {
          final titles =
              (data['data'] as List)
                  .map(
                    (item) => KirtanRecord(
                      kirtanName: item['title'] ?? '',
                      keertanTitleTranslated: item['hindi_keertan_title'] ?? '',
                      sankirtanCode: item['keertan_code'] ?? '',
                      keertanCode: item['keertan_code'] ?? '',
                      madhuri: item['madhuri_name'] ?? '',
                    ),
                  )
                  .toList();

          debugPrint(
            '[KirtanAPI] Loaded ${titles.length} unique titles from database',
          );
          return titles;
        }
      } else {
        debugPrint('[KirtanAPI] Error: ${response.statusCode}');
      }
    } catch (e) {
      debugPrint('[KirtanAPI] Exception: $e');
      debugPrint('[KirtanAPI] Loading from CSV backup...');
      return await _loadTitlesFromCSV();
    }
    return [];
  }

  /// Search keertan titles from database
  static Future<List<KirtanRecord>> searchTitlesInDatabase(String query) async {
    if (query.isEmpty) return [];

    try {
      debugPrint('[KirtanAPI] Searching for: $query');

      final response = await http
          .get(
            Uri.parse('$_baseUrl/keertan-lyrics/search?q=$query'),
            headers: {
              'Content-Type': 'application/json',
              'Accept': 'application/json',
            },
          )
          .timeout(const Duration(seconds: 10));

      debugPrint('[KirtanAPI Search] Status: ${response.statusCode}');

      if (response.statusCode == 200) {
        final data = json.decode(response.body);

        if (data['success'] == true && data['data'] is List) {
          final titles =
              (data['data'] as List)
                  .map(
                    (item) => KirtanRecord(
                      kirtanName: item['title'] ?? '',
                      keertanTitleTranslated: item['hindi_keertan_title'] ?? '',
                      sankirtanCode: item['keertan_code'] ?? '',
                      keertanCode: item['keertan_code'] ?? '',
                      madhuri: item['madhuri_name'] ?? '',
                      kirtanNumber: item['keertan_number'] ?? '',
                      pageNumber: item['page_number'] ?? '',
                    ),
                  )
                  .toList();

          debugPrint(
            '[KirtanAPI] Found ${titles.length} titles matching "$query"',
          );
          return titles;
        }
      }
    } catch (e) {
      debugPrint('[KirtanAPI] Search exception: $e');
      debugPrint('[KirtanAPI] Loading from CSV backup...');
      return await _searchTitlesInCSV(query);
    }
    return [];
  }

  /// Get all lyrics for a specific keertan by code
  static Future<List<LyricsRecord>> getLyricsForKirtanFromDatabase(
    String keeertanCode,
  ) async {
    if (keeertanCode.isEmpty) return [];

    try {
      debugPrint('[KirtanAPI] Fetching lyrics for code: $keeertanCode');

      final response = await http
          .get(
            Uri.parse('$_baseUrl/keertan-lyrics/$keeertanCode/display'),
            headers: {
              'Content-Type': 'application/json',
              'Accept': 'application/json',
            },
          )
          .timeout(const Duration(seconds: 15));

      debugPrint('[KirtanAPI Lyrics] Status: ${response.statusCode}');

      if (response.statusCode == 200) {
        final data = json.decode(response.body);

        if (data['success'] == true && data['lyrics'] is List) {
          final lyrics =
              (data['lyrics'] as List)
                  .map(
                    (item) => LyricsRecord(
                      keertan_id: item['id']?.toString() ?? '',
                      keertan_code: item['keertan_code'] ?? '',
                      keertan_title: item['title'] ?? '',
                      keertan_title_translated:
                          item['hindi_keertan_title'] ?? '',
                      keertan_number: item['keertan_number'] ?? '',
                      page_number: item['page_number'] ?? '',
                      line_text: item['line_text'] ?? '',
                      line_text_translated: item['hindi_line_text'] ?? '',
                      line_meaning: item['line_meaning'] ?? '',
                      line_meaning_translated: item['hindi_line_meaning'] ?? '',
                    ),
                  )
                  .toList();

          debugPrint(
            '[KirtanAPI] Loaded ${lyrics.length} lyrics lines for code: $keeertanCode',
          );
          return lyrics;
        }
      } else if (response.statusCode == 404) {
        debugPrint('[KirtanAPI] Lyrics not found for code: $keeertanCode');
      }
    } catch (e) {
      debugPrint('[KirtanAPI Lyrics] Exception: $e');
    }
    return [];
  }

  /// Get database statistics
  static Future<Map<String, dynamic>> getDatabaseStats() async {
    try {
      debugPrint('[KirtanAPI] Fetching database statistics');

      final response = await http
          .get(
            Uri.parse('$_baseUrl/keertan-lyrics/stats/info'),
            headers: {
              'Content-Type': 'application/json',
              'Accept': 'application/json',
            },
          )
          .timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final data = json.decode(response.body);

        if (data['success'] == true) {
          debugPrint('[KirtanAPI Stats] ${data['stats']}');
          return data['stats'] ?? {};
        }
      }
    } catch (e) {
      debugPrint('[KirtanAPI Stats] Exception: $e');
    }
    return {};
  }

  /// Load kirtan titles from CSV backup when API is offline
  static Future<List<KirtanRecord>> _loadTitlesFromCSV() async {
    try {
      final file = File(
        'E:\\Software Development\\KN_Manager\\view_keertan_with_lyric.csv',
      );

      if (!file.existsSync()) {
        debugPrint('[KirtanCSV] CSV file not found');
        return [];
      }

      final lines = await file.readAsLines();
      if (lines.isEmpty) return [];

      final titles = <String, KirtanRecord>{};

      // Skip header row
      for (int i = 1; i < lines.length; i++) {
        try {
          final fields = _parseCSVLine(lines[i]);
          if (fields.length < 3) continue;

          final kirtanCode = fields[1].trim();
          final title = _cleanBackslashes(fields[2].trim().replaceAll('"', ''));
          final madhuri =
              fields.length > 11 ? _cleanBackslashes(fields[11].trim()) : '';

          if (kirtanCode.isEmpty || title.isEmpty) continue;

          // Create unique entry (avoid duplicates)
          if (!titles.containsKey(kirtanCode)) {
            titles[kirtanCode] = KirtanRecord(
              kirtanName: title,
              keertanTitleTranslated: '',
              sankirtanCode: kirtanCode,
              keertanCode: kirtanCode,
              madhuri: madhuri,
            );
          }
        } catch (e) {
          continue;
        }
      }

      final result = titles.values.toList();
      debugPrint('[KirtanCSV] Loaded ${result.length} titles from CSV');
      return result;
    } catch (e) {
      debugPrint('[KirtanCSV] Exception: $e');
      return [];
    }
  }

  /// Search in CSV backup
  static Future<List<KirtanRecord>> _searchTitlesInCSV(String query) async {
    final allTitles = await _loadTitlesFromCSV();
    final lowerQuery = query.toLowerCase();

    return allTitles
        .where(
          (title) =>
              title.kirtanName.toLowerCase().contains(lowerQuery) ||
              title.sankirtanCode.toLowerCase().contains(lowerQuery) ||
              title.madhuri.toLowerCase().contains(lowerQuery),
        )
        .toList();
  }

  /// Clean backslashes from text
  static String _cleanBackslashes(String text) {
    return text.replaceAll('\\', '');
  }

  /// Parse CSV line respecting quoted fields
  static List<String> _parseCSVLine(String line) {
    final fields = <String>[];
    var current = StringBuffer();
    var inQuotes = false;

    for (int i = 0; i < line.length; i++) {
      final char = line[i];
      final nextChar = i + 1 < line.length ? line[i + 1] : null;

      if (char == '"') {
        if (inQuotes && nextChar == '"') {
          current.write('"');
          i++;
        } else {
          inQuotes = !inQuotes;
        }
      } else if (char == ',' && !inQuotes) {
        fields.add(current.toString());
        current.clear();
      } else {
        current.write(char);
      }
    }

    fields.add(current.toString());
    return fields;
  }
}
