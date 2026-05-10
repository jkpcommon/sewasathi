import 'package:http/http.dart' as http;
import 'dart:convert';
import '../models/lyrics_model.dart';
import '../models/kirtan_lyrics_api_model.dart';
import '../models/keertan_title_model.dart';

class KirtanService {
  static const String API_BASE_URL = 'http://apiknmam.kripalunidhi.org/api';

  // Static cache for Kirtan data to avoid repeated API calls
  static List<KirtanLyricsAPI> _cachedKirtans = [];

  /// Check if Kirtan data is already cached
  static bool isCached() => _cachedKirtans.isNotEmpty;

  /// Get cached Kirtan data without making API call
  static List<KirtanLyricsAPI> getCachedKirtans() => _cachedKirtans;

  /// Clear cached Kirtan data to force reload on next fetch
  static void clearCache() {
    _cachedKirtans.clear();
  }

  /// Fetch all Keertan Titles from keertan_titles table
  static Future<List<KirtanTitle>> fetchKirtanTitles() async {
    try {
      print('🔄 Fetching Keertan Titles from API...');
      final response = await http
          .get(
            Uri.parse('$API_BASE_URL/keertan-titles'),
            headers: {'Accept': 'application/json'},
          )
          .timeout(const Duration(seconds: 15));

      if (response.statusCode == 200) {
        final jsonData = jsonDecode(response.body);
        print('✅ Keertan Titles Response: ${jsonData['count']} titles found');

        if (jsonData['data'] != null) {
          final List<dynamic> dataList = jsonData['data'];
          return dataList.map((item) => KirtanTitle.fromJson(item)).toList();
        }
        return [];
      } else {
        print('❌ API Error: ${response.statusCode}');
        return [];
      }
    } catch (e) {
      print('❌ Error fetching from API: $e');
      return [];
    }
  }

  /// Search Keertan Titles by query
  static Future<List<KirtanTitle>> searchKirtanTitles(String query) async {
    try {
      if (query.isEmpty) {
        return await fetchKirtanTitles();
      }

      print('🔄 Searching Keertan Titles with query: $query');
      final response = await http
          .get(
            Uri.parse('$API_BASE_URL/keertan-titles/search?q=$query'),
            headers: {'Accept': 'application/json'},
          )
          .timeout(const Duration(seconds: 15));

      if (response.statusCode == 200) {
        final jsonData = jsonDecode(response.body);
        print('✅ Search Results: ${jsonData['count']} titles found');

        if (jsonData['data'] != null) {
          final List<dynamic> dataList = jsonData['data'];
          return dataList.map((item) => KirtanTitle.fromJson(item)).toList();
        }
        return [];
      } else {
        print('❌ Search Error: ${response.statusCode}');
        return [];
      }
    } catch (e) {
      print('❌ Error searching: $e');
      return [];
    }
  }

  /// Fetch Kirtan Lyrics from Live API with pagination
  /// Uses cache if available, otherwise fetches all pages and caches result
  static Future<List<KirtanLyricsAPI>> fetchKirtanLyricsFromAPI({
    int page = 1,
    int perPage = 100,
  }) async {
    try {
      // Return cached data if available (skip API call)
      if (_cachedKirtans.isNotEmpty) {
        print('⚡ Using cached Kirtan data (${_cachedKirtans.length} kirtans)');
        return _cachedKirtans;
      }

      final allKirtans = <KirtanLyricsAPI>[];
      var currentPage = page;
      var lastPage = page;

      do {
        print(
          '🔄 Fetching Kirtan Lyrics (page $currentPage, $perPage per page)...',
        );

        final response = await http
            .get(
              Uri.parse(
                '$API_BASE_URL/keertan-lyrics/all/search?page=$currentPage&per_page=$perPage',
              ),
              headers: {'Accept': 'application/json'},
            )
            .timeout(const Duration(seconds: 20));

        if (response.statusCode != 200) {
          print('❌ API Error on page $currentPage: ${response.statusCode}');
          print('Response: ${response.body}');
          return [];
        }

        final jsonData = jsonDecode(response.body);
        lastPage = (jsonData['last_page'] as num?)?.toInt() ?? currentPage;

        print(
          '✅ API Response: ${jsonData['count']} kirtans on page $currentPage (total: ${jsonData['total']}, last_page: $lastPage)',
        );

        final dataList = jsonData['data'] as List<dynamic>?;
        if (dataList != null && dataList.isNotEmpty) {
          allKirtans.addAll(
            dataList.map((item) => KirtanLyricsAPI.fromJson(item)),
          );
        }

        currentPage++;
      } while (currentPage <= lastPage);

      // Cache the fetched data for subsequent calls
      _cachedKirtans = allKirtans;
      print('✅ Cached ${_cachedKirtans.length} total kirtans from all pages');
      return _cachedKirtans;
    } catch (e) {
      print('❌ Error fetching from API: $e');
      return [];
    }
  }

  /// Search Kirtan Lyrics from API
  static Future<List<KirtanLyricsAPI>> searchKirtanLyricsAPI(
    String query,
  ) async {
    try {
      final response = await http
          .get(
            Uri.parse('$API_BASE_URL/kirtan-lyrics/search?q=$query'),
            headers: {'Accept': 'application/json'},
          )
          .timeout(const Duration(seconds: 15));

      if (response.statusCode == 200) {
        final jsonData = jsonDecode(response.body);
        if (jsonData['data'] != null) {
          final List<dynamic> dataList = jsonData['data'];
          return dataList
              .map((item) => KirtanLyricsAPI.fromJson(item))
              .toList();
        }
        return [];
      }
      return [];
    } catch (e) {
      print('Error searching API: $e');
      return [];
    }
  }

  /// Get Kirtan by Code from API
  static Future<KirtanLyricsAPI?> getKirtanByCodeAPI(String code) async {
    try {
      final response = await http
          .get(
            Uri.parse('$API_BASE_URL/kirtan-lyrics/code/$code'),
            headers: {'Accept': 'application/json'},
          )
          .timeout(const Duration(seconds: 15));

      if (response.statusCode == 200) {
        final jsonData = jsonDecode(response.body);
        if (jsonData['data'] != null) {
          return KirtanLyricsAPI.fromJson(jsonData['data']);
        }
      }
      return null;
    } catch (e) {
      print('Error fetching kirtan by code: $e');
      return null;
    }
  }

  /// Get Lyrics by Keertan ID from API
  static Future<KirtanLyricsAPI?> getKirtanLyricsById(int kiertanId) async {
    try {
      print('🔄 Fetching lyrics for keertan_id: $kiertanId');
      final response = await http
          .get(
            Uri.parse('$API_BASE_URL/kirtan-lyrics/keertan-id/$kiertanId'),
            headers: {'Accept': 'application/json'},
          )
          .timeout(const Duration(seconds: 15));

      if (response.statusCode == 200) {
        final jsonData = jsonDecode(response.body);
        print('✅ Lyrics fetched successfully');
        if (jsonData['data'] != null) {
          return KirtanLyricsAPI.fromJson(jsonData['data']);
        }
      } else {
        print('❌ API Error: ${response.statusCode}');
      }
      return null;
    } catch (e) {
      print('❌ Error fetching lyrics by keertan_id: $e');
      return null;
    }
  }

  static List<String> _splitIntoLines(String content) {
    return content.split(RegExp(r'\r?\n'));
  }

  /// Fetch lyrics by title search from external API
  static Future<String?> fetchLyricsFromAPI(String title) async {
    if (title.isEmpty) return null;

    try {
      final encodedTitle = Uri.encodeComponent(title);
      final url =
          'https://songlyrics.in/app/api/search-by-title?title=$encodedTitle';

      print('DEBUG: Fetching lyrics from: $url');

      final response = await http
          .get(
            Uri.parse(url),
            headers: {
              'User-Agent': 'Mozilla/5.0',
              'Accept': 'application/json, text/plain, */*',
            },
          )
          .timeout(const Duration(seconds: 10));

      print('DEBUG: API Status: ${response.statusCode}');
      print('DEBUG: API Response:\n${response.body}');

      if (response.statusCode == 200) {
        final jsonData = jsonDecode(response.body);

        // Handle both single result and array results
        Map<String, dynamic>? resultMap;

        if (jsonData is Map) {
          // Single result object
          resultMap = jsonData as Map<String, dynamic>;
        } else if (jsonData is List && jsonData.isNotEmpty) {
          // Array of results - take the first one
          resultMap = jsonData[0] as Map<String, dynamic>;
        }

        if (resultMap != null) {
          String? lyrics = resultMap['lyrics'] as String?;

          // Check nested fields if lyrics is null
          if ((lyrics == null || lyrics.isEmpty) &&
              resultMap.containsKey('data')) {
            final dataField = resultMap['data'];
            if (dataField is Map) {
              lyrics = dataField['lyrics'] as String?;
            } else if (dataField is List && dataField.isNotEmpty) {
              final firstData = dataField[0];
              if (firstData is Map) {
                lyrics = firstData['lyrics'] as String?;
              }
            }
          }

          if (lyrics != null && lyrics.isNotEmpty) {
            print(
              'DEBUG: Successfully fetched ${lyrics.length} characters of lyrics',
            );
            return lyrics;
          }
        }

        print('DEBUG: No lyrics found in API response');
        return null;
      } else {
        print('DEBUG: API error - Status ${response.statusCode}');
        return null;
      }
    } catch (e) {
      print('DEBUG: Error fetching lyrics: $e');
      return null;
    }
  }

  /// Fetch all lyrics for search screen
  static Future<List<LyricsRecord>> getAllLyrics() async {
    try {
      print('🔄 Fetching all lyrics for search...');
      final response = await http
          .get(
            Uri.parse('$API_BASE_URL/keertan-lyrics/all'),
            headers: {'Accept': 'application/json'},
          )
          .timeout(const Duration(seconds: 20));

      if (response.statusCode == 200) {
        final jsonData = jsonDecode(response.body);
        if (jsonData['data'] != null) {
          final List<dynamic> dataList = jsonData['data'];
          return dataList.map((item) => LyricsRecord.fromJson(item)).toList();
        }
        return [];
      } else {
        print('❌ API Error: ${response.statusCode}');
        return [];
      }
    } catch (e) {
      print('❌ Error fetching all lyrics: $e');
      return [];
    }
  }
}
