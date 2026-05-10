import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:flutter/services.dart';
import '../models/kirtan_lyrics_api_model.dart';
import '../services/kirtan_service.dart';
import 'sankirtan_lyrics_detail_screen.dart';

class RecordedKirtanData {
  final String sankirtanCode;
  final String editors;
  final String videoId;
  final String date;
  final String kirtanName;
  final String displayKirtanTitle;
  final String location;
  final String singerName;
  final String editorStatus;

  RecordedKirtanData({
    required this.sankirtanCode,
    required this.editors,
    required this.videoId,
    required this.date,
    required this.kirtanName,
    required this.displayKirtanTitle,
    required this.location,
    required this.singerName,
    required this.editorStatus,
  });
}

class RecordedKirtanListItem {
  final RecordedKirtanData recordedData;
  final KirtanLyricsAPI? matchedKirtan;

  const RecordedKirtanListItem({
    required this.recordedData,
    required this.matchedKirtan,
  });
}

class FullLyricsSearchScreen extends StatefulWidget {
  final FocusNode? searchFocusNode;
  const FullLyricsSearchScreen({super.key, this.searchFocusNode});

  @override
  State<FullLyricsSearchScreen> createState() => _FullLyricsSearchScreenState();
}

class _FullLyricsSearchScreenState extends State<FullLyricsSearchScreen> {
  final TextEditingController _searchController = TextEditingController();
  late FocusNode _searchFocusNode;
  bool _ownsFocusNode = false;
  List<KirtanLyricsAPI> _allKirtans = [];
  List<KirtanLyricsAPI> _filteredKirtans = [];
  final bool _isLoading = false;
  bool _dataLoaded = false;
  bool _onlineMode = true; // Online by default
  String _selectedMadhoriFilter = 'All Madhuri';
  String _selectedBookFilter = 'All Books';
  String _selectedLanguage = 'english';
  String _recordedFilter = 'All'; // 'All', 'Recorded', 'Unrecorded'
  String _viewMode = 'card'; // 'card', 'table', '3d'
  Timer? _debounceTimer; // Debounce timer to avoid multiple API calls
  final Set<String> _selectedLyricsKirtans =
      {}; // Track selected kirtan codes in lyrics view
  final Set<String> _selectedRecordedKirtans =
      {}; // Track selected recorded kirtan codes

  final Map<String, RecordedKirtanData> _recordedKirtans =
      {}; // Full records from Google Sheets indexed by code
  final List<RecordedKirtanData> _recordedSheetRows = [];
  final Map<String, KirtanLyricsAPI> _allKirtansByCode = {};
  List<Map<String, String>> _csvKirtanData =
      []; // Offline CSV data loaded from assets
  Set<String> _madhoriOptions = {};
  final Set<String> _bookOptions = {
    'All Books',
    'Prem Ras Madira',
    'Braj Ras Madhuri - 1',
    'Braj Ras Madhuri - 2',
    'Braj Ras Madhuri - 3',
    'Yugal Ras',
    'Yugal shatak',
    'Yugal Madhuri',
    'Bhakti Shatak',
    'Radha Govind Geet',
    'Shyama Shyam Geet',
    'Shri Krishna Dwadashi',
    'Shri Radha Trayodashi',
  };

  bool _isPartialCache(List<KirtanLyricsAPI> cachedKirtans) {
    // Old builds cached only page-1 (~100 rows). Force refresh when cache is too small.
    return cachedKirtans.length < 500;
  }

  /// Search keertan titles directly from MySQL database in ONLINE mode
  /// Queries /api/keertan-titles/search?q=query endpoint
  /// Also supports special search patterns:
  /// - "pg 47" or "page 47" -> page_number=47
  /// - "prm" -> keertan_code like 'PRM%'
  /// - "brm" -> keertan_code like 'BRM%'
  Future<List<Map<String, dynamic>>> _searchOnlineKirtans(String query) async {
    try {
      if (query.trim().isEmpty) {
        debugPrint('🔍 Empty query - skipping online search');
        return [];
      }

      // Check for special search patterns
      final lowerQuery = query.toLowerCase().trim();

      // Page number search: "pg 47" or "page 47"
      if (lowerQuery.startsWith('pg ') || lowerQuery.startsWith('page ')) {
        final prefix = lowerQuery.startsWith('pg ') ? 'pg ' : 'page ';
        final numberStr = lowerQuery.substring(prefix.length).trim();
        if (int.tryParse(numberStr) != null) {
          final pageNum = int.parse(numberStr);
          final url = Uri.parse(
            'http://apiknmam.kripalunidhi.org/api/keertan-titles/search?page_number=$pageNum',
          );
          debugPrint('🔍 Searching online for page_number=$pageNum at $url');

          final response = await http
              .get(url)
              .timeout(
                const Duration(seconds: 10),
                onTimeout: () {
                  throw 'Search timeout - server not responding';
                },
              );

          if (response.statusCode == 200) {
            final json = jsonDecode(response.body);
            final data = json['data'] as List<dynamic>;
            final titles = data.cast<Map<String, dynamic>>().toList();
            debugPrint(
              '✅ Online search found ${titles.length} results for page_number=$pageNum',
            );
            return titles;
          } else {
            debugPrint('❌ Online search failed: ${response.statusCode}');
            return [];
          }
        }
      }

      // Code prefix search: "prm" or "brm"
      if (lowerQuery == 'prm' || lowerQuery == 'brm') {
        final codePrefix = lowerQuery.toUpperCase();
        final url = Uri.parse(
          'http://apiknmam.kripalunidhi.org/api/keertan-titles/search?code_prefix=$codePrefix',
        );
        debugPrint('🔍 Searching online for code_prefix=$codePrefix at $url');

        final response = await http
            .get(url)
            .timeout(
              const Duration(seconds: 10),
              onTimeout: () {
                throw 'Search timeout - server not responding';
              },
            );

        if (response.statusCode == 200) {
          final json = jsonDecode(response.body);
          final data = json['data'] as List<dynamic>;
          final titles = data.cast<Map<String, dynamic>>().toList();
          debugPrint(
            '✅ Online search found ${titles.length} results for code_prefix=$codePrefix',
          );
          return titles;
        } else {
          debugPrint('❌ Online search failed: ${response.statusCode}');
          return [];
        }
      }

      // Regular text search
      final url = Uri.parse(
        'http://apiknmam.kripalunidhi.org/api/keertan-titles/search?q=${Uri.encodeComponent(query)}',
      );

      debugPrint('🔍 Searching online for: "$query" at $url');

      final response = await http
          .get(url)
          .timeout(
            const Duration(seconds: 10),
            onTimeout: () {
              throw 'Search timeout - server not responding';
            },
          );

      if (response.statusCode == 200) {
        final json = jsonDecode(response.body);
        final data = json['data'] as List<dynamic>;
        final titles = data.cast<Map<String, dynamic>>().toList();

        debugPrint(
          '✅ Online search found ${titles.length} results for "$query"',
        );
        return titles;
      } else {
        debugPrint('❌ Online search failed: ${response.statusCode}');
        return [];
      }
    } catch (e) {
      debugPrint('❌ Online search error: $e');
      return [];
    }
  }

  @override
  void initState() {
    super.initState();
    debugPrint('📖 FullLyricsSearchScreen.initState() called');
    // Load recorded kirtans from Google Sheets (lightweight operation)
    _loadRecordedKirtanCodes();
    // Listen to search changes
    _searchController.addListener(_filterKirtans);
    if (widget.searchFocusNode != null) {
      _searchFocusNode = widget.searchFocusNode!;
    } else {
      _searchFocusNode = FocusNode();
      _ownsFocusNode = true;
    }
    // Check cache immediately first
    if (KirtanService.isCached()) {
      final cachedKirtans = KirtanService.getCachedKirtans();
      if (_isPartialCache(cachedKirtans)) {
        debugPrint(
          '⚠️ Partial cache detected (${cachedKirtans.length}). Refetching full dataset...',
        );
        KirtanService.clearCache();
      } else {
        debugPrint('✅ Cache found! Loading kirtans from cache immediately...');
        if (mounted) {
          setState(() {
            _allKirtans = cachedKirtans;
            _allKirtansByCode
              ..clear()
              ..addEntries(
                cachedKirtans.map(
                  (kirtan) =>
                      MapEntry(_normalizeKirtanCode(kirtan.kirtanCode), kirtan),
                ),
              );
            _dataLoaded = true;
            _madhoriOptions = {
              'All Madhuri',
              ...cachedKirtans
                  .where(
                    (k) =>
                        k.bookName == 'Prem Ras Madira' &&
                        k.madhuri_name != null &&
                        k.madhuri_name!.isNotEmpty &&
                        k.madhuri_name!.trim().endsWith('Madhuri'),
                  )
                  .map((k) => k.madhuri_name!)
                  .toSet(),
            };
          });
        }
        return; // Data loaded from cache, don't need to fetch
      }
    }
    // Defer heavy data loading until after first frame renders
    // This shows the search UI immediately, loads data in background
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _ensureDataLoaded();
    });
  }

  @override
  void dispose() {
    _debounceTimer?.cancel();
    _searchController.dispose();
    if (_ownsFocusNode) _searchFocusNode.dispose();
    super.dispose();
  }

  Future<void> _loadRecordedKirtanCodes() async {
    try {
      final url =
          'https://docs.google.com/spreadsheets/d/1AhYnAWwIUjUKtTsbDhpPDz20EpVHNLwVadD7S4sWA_0/export?format=csv&gid=649888389';
      final response = await http.get(Uri.parse(url));

      String csvBody = '';
      if (response.statusCode == 200) {
        csvBody = response.body;
      }

      if (csvBody.isNotEmpty) {
        final lines = csvBody.split(RegExp(r'\r?\n'));
        final recordedRows = <RecordedKirtanData>[];
        final recordedByCode = <String, RecordedKirtanData>{};
        for (int i = 1; i < lines.length; i++) {
          final line = lines[i].trim();
          if (line.isEmpty) continue;
          final fields = _parseCSVLine(line);
          if (fields.length < 10) continue;
          // Extract all fields from Google Sheets
          final editors = fields.isNotEmpty ? fields[0].trim() : '';
          final videoId = fields.length > 1 ? fields[1].trim() : '';
          final date = fields.length > 2 ? fields[2].trim() : '';
          final kirtanName = fields.length > 3 ? fields[3].trim() : '';
          final location = fields.length > 4 ? fields[4].trim() : '';
          final singerName = fields.length > 5 ? fields[5].trim() : '';
          final editorStatus = fields.length > 7 ? fields[7].trim() : '';
          final codeFromTitle = _extractCodeFromSheetTitle(kirtanName);
          final codeFromColumnJ =
              fields.length > 9 ? _normalizeKirtanCode(fields[9]) : '';
          final sankirtanCode =
              codeFromTitle.isNotEmpty ? codeFromTitle : codeFromColumnJ;
          final recordedData = RecordedKirtanData(
            sankirtanCode: sankirtanCode,
            editors: editors,
            videoId: videoId,
            date: date,
            kirtanName: kirtanName,
            displayKirtanTitle: _stripTrailingCodeFromTitle(
              kirtanName,
              codeFromTitle,
            ),
            location: location,
            singerName: singerName,
            editorStatus: editorStatus,
          );

          recordedRows.add(recordedData);
          if (sankirtanCode.isNotEmpty) {
            recordedByCode[sankirtanCode] = recordedData;
          }
        }

        if (!mounted) return;
        setState(() {
          _recordedSheetRows
            ..clear()
            ..addAll(recordedRows);
          _recordedKirtans
            ..clear()
            ..addAll(recordedByCode);
        });
        debugPrint(
          '✅ Loaded ${_recordedSheetRows.length} recorded kirtan rows',
        );
      }
    } catch (e) {
      debugPrint('⚠️ Error loading recorded kirtans: $e');
    }
  }

  String _normalizeKirtanCode(String value) {
    return value.trim().toLowerCase();
  }

  String _extractCodeFromSheetTitle(String title) {
    final match = RegExp(
      r'-\s*([A-Za-z0-9]+_[A-Za-z0-9_]+)\s*$',
    ).firstMatch(title.trim());
    if (match == null) {
      return '';
    }
    return _normalizeKirtanCode(match.group(1) ?? '');
  }

  String _stripTrailingCodeFromTitle(String title, String codeFromTitle) {
    final cleanTitle = title.trim();
    if (codeFromTitle.isEmpty) {
      return cleanTitle;
    }

    final lowercaseTitle = cleanTitle.toLowerCase();
    final suffix = '- $codeFromTitle';
    if (lowercaseTitle.endsWith(suffix)) {
      return cleanTitle.substring(0, cleanTitle.length - suffix.length).trim();
    }

    return cleanTitle;
  }

  String _cleanBackslashes(String text) {
    return text.replaceAll('\\', '');
  }

  String _parseCSVField(String field) {
    if (field.startsWith('"') && field.endsWith('"')) {
      return field.substring(1, field.length - 1).replaceAll('""', '"');
    }
    return field;
  }

  List<String> _parseCSVLine(String line) {
    final fields = <String>[];
    var current = StringBuffer();
    var inQuotes = false;

    for (int i = 0; i < line.length; i++) {
      final char = line[i];
      if (char == '"') {
        inQuotes = !inQuotes;
        current.write(char);
      } else if (char == ',' && !inQuotes) {
        fields.add(_parseCSVField(current.toString()));
        current.clear();
      } else {
        current.write(char);
      }
    }
    if (current.isNotEmpty) {
      fields.add(_parseCSVField(current.toString()));
    }
    return fields;
  }

  Future<void> _ensureDataLoaded() async {
    if (_dataLoaded) return;

    // Check if data is already cached from preload - avoid repeated API calls
    if (KirtanService.isCached()) {
      final cachedKirtans = KirtanService.getCachedKirtans();
      if (_isPartialCache(cachedKirtans)) {
        debugPrint(
          '⚠️ Partial cache detected in _ensureDataLoaded (${cachedKirtans.length}). Refetching...',
        );
        KirtanService.clearCache();
      } else if (mounted) {
        setState(() {
          _allKirtans = cachedKirtans;
          _allKirtansByCode
            ..clear()
            ..addEntries(
              cachedKirtans.map(
                (kirtan) =>
                    MapEntry(_normalizeKirtanCode(kirtan.kirtanCode), kirtan),
              ),
            );
          _dataLoaded = true;
          // Only show unique madhuri names for Prem Ras Madira, ending with 'Madhuri'
          _madhoriOptions = {
            'All Madhuri',
            ...cachedKirtans
                .where(
                  (k) =>
                      k.bookName == 'Prem Ras Madira' &&
                      k.madhuri_name != null &&
                      k.madhuri_name!.isNotEmpty &&
                      k.madhuri_name!.trim().endsWith('Madhuri'),
                )
                .map((k) => k.madhuri_name!)
                .toSet(),
          };
        });
        // After data is loaded, apply current search filters
        _filterKirtans();
      }
      debugPrint('✅ Loaded Kirtan data from cache (no API call)');
      return;
    }

    // Don't show full-screen loading - data loads in background
    // Results area will show loading spinner while fetching

    try {
      debugPrint('📚 Loading all Kirtan Lyrics from online API...');
      final kirtans = await KirtanService.fetchKirtanLyricsFromAPI();

      if (mounted) {
        setState(() {
          _allKirtans = kirtans;
          _allKirtansByCode
            ..clear()
            ..addEntries(
              kirtans.map(
                (kirtan) =>
                    MapEntry(_normalizeKirtanCode(kirtan.kirtanCode), kirtan),
              ),
            );
          _dataLoaded = true;
          // Only show unique madhuri names for Prem Ras Madira, ending with 'Madhuri'
          _madhoriOptions = {
            'All Madhuri',
            ...kirtans
                .where(
                  (k) =>
                      k.bookName == 'Prem Ras Madira' &&
                      k.madhuri_name != null &&
                      k.madhuri_name!.isNotEmpty &&
                      k.madhuri_name!.trim().endsWith('Madhuri'),
                )
                .map((k) => k.madhuri_name!)
                .toSet(),
          };
          // _bookOptions is now hardcoded above
        });
        // After data is loaded, apply current search filters
        _filterKirtans();
      }
    } catch (e) {
      debugPrint('❌ Error loading kirtans: $e');
    }
  }

  // Advanced search with fuzzy matching and madhuri search
  bool _matchesAdvancedSearch(KirtanLyricsAPI kirtan, String query) {
    final lowerQuery = query.toLowerCase().trim();

    // **PAGE NUMBER SEARCH**: "pg 47" or "page 47"
    if (lowerQuery.startsWith('pg ') || lowerQuery.startsWith('page ')) {
      final prefix = lowerQuery.startsWith('pg ') ? 'pg ' : 'page ';
      final numberStr = lowerQuery.substring(prefix.length).trim();
      if (int.tryParse(numberStr) != null) {
        final pageNum = int.parse(numberStr);
        return kirtan.pgNumber == pageNum;
      }
    }

    // **CODE PREFIX SEARCH**: "prm" searches for keertan_code like 'PRM%'
    if (lowerQuery == 'prm') {
      return kirtan.kirtanCode.toUpperCase().startsWith('PRM');
    }

    // **CODE PREFIX SEARCH**: "brm" searches for keertan_code like 'BRM%'
    if (lowerQuery == 'brm') {
      return kirtan.kirtanCode.toUpperCase().startsWith('BRM');
    }

    // 1. Check for direct exact match (faster path)
    if (kirtan.kirtanTitle.toLowerCase().contains(lowerQuery) ||
        kirtan.kirtanCode.toLowerCase().contains(lowerQuery) ||
        (kirtan.kirtanTitleTranslated?.toLowerCase().contains(lowerQuery) ??
            false) ||
        (kirtan.madhuri_name?.toLowerCase().contains(lowerQuery) ?? false) ||
        (kirtan.bookName?.toLowerCase().contains(lowerQuery) ?? false) ||
        kirtan.kirtanLyrics.toLowerCase().contains(lowerQuery) ||
        (kirtan.hindiLyrics?.toLowerCase().contains(lowerQuery) ?? false)) {
      return true;
    }

    // 2. Fuzzy search: "swamini hamari" should match "swamini radha rani hamari"
    final words = lowerQuery.split(RegExp(r'\s+'));
    if (words.length > 1) {
      final titleLower = kirtan.kirtanTitle.toLowerCase();
      final translatedLower = kirtan.kirtanTitleTranslated?.toLowerCase() ?? '';

      // Check if all words exist in the title (in order)
      bool allWordsMatch(String text) {
        int searchIndex = 0;
        for (final word in words) {
          final index = text.indexOf(word, searchIndex);
          if (index == -1) return false;
          searchIndex = index + word.length;
        }
        return true;
      }

      if (allWordsMatch(titleLower) || allWordsMatch(translatedLower)) {
        return true;
      }
    }

    // 3. Madhuri suffix search: "sadguru madhuri" should search madhuri_name field
    if (lowerQuery.endsWith('madhuri')) {
      if (kirtan.madhuri_name == null) return false;

      final madhariLower = kirtan.madhuri_name!.toLowerCase();

      // Extract the part before "madhuri" suffix
      final queryWithoutMadhuri =
          lowerQuery.replaceFirst(RegExp(r'\s*madhuri$'), '').trim();

      if (queryWithoutMadhuri.isEmpty) {
        // Just "madhuri" - match all kirtans with madhuri_name
        return madhariLower.isNotEmpty;
      }

      // Check if madhuri_name contains the prefix part of the query
      // e.g., "sadguru madhuri" -> check if madhuri_name contains "sadguru"
      return madhariLower.contains(queryWithoutMadhuri);
    }

    return false;
  }

  bool _containsDevanagari(String text) {
    return RegExp(r'[\u0900-\u097F]').hasMatch(text);
  }

  List<KirtanLyricsAPI> _getLocallyFilteredKirtans(String query) {
    return _allKirtans.where((kirtan) {
      final madhoriMatch =
          _selectedMadhoriFilter == 'All Madhuri' ||
          kirtan.madhuri_name == _selectedMadhoriFilter;

      final bookMatch =
          _selectedBookFilter == 'All Books' ||
          kirtan.bookName == _selectedBookFilter;

      bool recordedMatch = true;
      if (_recordedFilter == 'Recorded') {
        final code = kirtan.kirtanCode.trim().toLowerCase();
        recordedMatch = _recordedKirtans.containsKey(code);
      } else if (_recordedFilter == 'Unrecorded') {
        final code = kirtan.kirtanCode.trim().toLowerCase();
        recordedMatch = !_recordedKirtans.containsKey(code);
      }

      if (!madhoriMatch || !bookMatch || !recordedMatch) {
        return false;
      }

      return _matchesAdvancedSearch(kirtan, query);
    }).toList();
  }

  // Extract page number from "pg 145" or "pg145" prefix
  int? _extractPageNumber(String query) {
    final trimmed = query.trim().toLowerCase();

    // Check for "pg " prefix (with space)
    if (trimmed.startsWith('pg ')) {
      final numberStr =
          trimmed.substring(3).trim(); // Remove "pg " and get number
      if (int.tryParse(numberStr) != null) {
        return int.parse(numberStr);
      }
    }
    // Check for "pg" prefix (no space)
    else if (trimmed.startsWith('pg')) {
      final numberStr =
          trimmed.substring(2).trim(); // Remove "pg" and get number
      if (int.tryParse(numberStr) != null) {
        return int.parse(numberStr);
      }
    }

    return null;
  }

  void _filterKirtans() {
    final query = _searchController.text.toLowerCase();

    // Cancel any pending debounce timer
    _debounceTimer?.cancel();

    // If search box is empty, don't load anything
    if (query.isEmpty) {
      setState(() {
        _filteredKirtans = [];
      });
      return;
    }

    // Require minimum 3 characters for text search
    if (query.trim().length < 3) {
      setState(() {
        _filteredKirtans = [];
      });
      return;
    }

    // **ONLINE MODE**: Search MySQL database directly via API
    if (_onlineMode) {
      debugPrint('🔍 ONLINE MODE: Searching MySQL via API...');

      final useLocalHindiSearch =
          _selectedLanguage == 'hindi' || _containsDevanagari(query);

      if (useLocalHindiSearch) {
        debugPrint('🔍 HINDI SEARCH MODE: Searching cached dataset locally...');

        _debounceTimer = Timer(const Duration(milliseconds: 250), () async {
          if (!_dataLoaded) {
            await _ensureDataLoaded();
          }

          if (!mounted) return;

          setState(() {
            _filteredKirtans = _getLocallyFilteredKirtans(query);
          });
        });
        return;
      }

      // Debounce: wait 500ms before making API call (user might type more)
      _debounceTimer = Timer(const Duration(milliseconds: 500), () async {
        if (!mounted) return;

        try {
          final searchResults = await _searchOnlineKirtans(query);

          if (mounted) {
            setState(() {
              // Convert search results to KirtanLyricsAPI objects for display
              _filteredKirtans =
                  searchResults.map((result) {
                    final code =
                        result['keertan_code'] ?? result['kirtan_code'] ?? '';
                    final cachedKirtan =
                        _allKirtansByCode[code.toString().trim().toLowerCase()];

                    return KirtanLyricsAPI(
                      id: result['id'] ?? 0,
                      kirtanCode: code,
                      kirtanTitle:
                          result['keertan_title'] ??
                          result['kirtan_title'] ??
                          result['title'] ??
                          result['title_english'] ??
                          cachedKirtan?.kirtanTitle ??
                          '',
                      kirtanTitleTranslated:
                          result['hindi_keertan_title'] ??
                          result['kirtan_title_translated'] ??
                          result['title_hindi'] ??
                          cachedKirtan?.kirtanTitleTranslated,
                      kirtanLyrics: '',
                      englishLines: [],
                      hindiLines: [],
                      madhuri_name:
                          result['madhuri_name'] ??
                          result['madhuri'] ??
                          cachedKirtan?.madhuri_name,
                      bookName:
                          result['book_name'] ??
                          result['book'] ??
                          cachedKirtan?.bookName,
                      pgNumber:
                          result['page_number'] ??
                          result['pg_number'] ??
                          cachedKirtan?.pgNumber,
                    );
                  }).toList();

              debugPrint(
                '✅ Online search returned ${_filteredKirtans.length} results',
              );
            });
          }
        } catch (e) {
          debugPrint('❌ Online search failed: $e');
          if (mounted) {
            setState(() {
              _filteredKirtans = [];
            });
          }
        }
      });
      return;
    }

    // **OFFLINE MODE**: Use cached data (original behavior)
    debugPrint('🔍 OFFLINE MODE: Searching cached data...');

    // If data not loaded, start a debounce timer before loading
    if (!_dataLoaded && !_isLoading) {
      // Debounce: wait 500ms before fetching data (user might type more)
      _debounceTimer = Timer(const Duration(milliseconds: 500), () {
        if (mounted) {
          _ensureDataLoaded();
        }
      });
      return;
    }

    // Once data is loaded, apply filters immediately (no debounce needed)
    if (_dataLoaded) {
      setState(() {
        _filteredKirtans = _getLocallyFilteredKirtans(query);
      });
    }
  }

  void _setRecordedFilter(String filter) {
    setState(() {
      _recordedFilter = filter;
    });
    _filterKirtans();
  }

  void _applyMadhoriFilter(String madhuri) {
    setState(() {
      _selectedMadhoriFilter = madhuri;
    });
    _filterKirtans();
  }

  void _applyBookFilter(String book) {
    setState(() {
      _selectedBookFilter = book;
    });
    _filterKirtans();
  }

  void _setLanguage(String language) {
    setState(() {
      _selectedLanguage = language;
    });
    // Apply filter when language changes to update card displays
    _filterKirtans();
  }

  void _toggleViewMode() {
    setState(() {
      if (_viewMode == 'card') {
        _viewMode = 'table';
      } else if (_viewMode == 'table') {
        _viewMode = '3d';
      } else {
        _viewMode = 'card';
      }
    });
  }

  void _toggleOnlineMode() {
    setState(() {
      _onlineMode = !_onlineMode;
    });
    if (!_onlineMode) {
      // Load CSV data when going offline
      _loadOfflineCSVData();
    }
    _filterKirtans();
  }

  Future<void> _refreshData() async {
    // Clear cache and reload fresh data
    KirtanService.clearCache();
    setState(() {
      _dataLoaded = false;
      _allKirtans = [];
      _filteredKirtans = [];
    });
    _ensureDataLoaded();
  }

  Future<void> _loadOfflineCSVData() async {
    try {
      final csvContent = await rootBundle.loadString(
        'view_keertan_with_lyric.csv',
      );
      final lines = csvContent.split(RegExp(r'\r?\n'));
      final csvData = <Map<String, String>>[];

      if (lines.isNotEmpty) {
        final headers = _parseCSVLine(lines[0]);
        for (int i = 1; i < lines.length; i++) {
          final line = lines[i].trim();
          if (line.isEmpty) continue;
          final values = _parseCSVLine(line);
          if (values.length != headers.length) continue;

          final row = <String, String>{};
          for (int j = 0; j < headers.length; j++) {
            row[headers[j].trim()] = values[j].trim();
          }
          csvData.add(row);
        }
      }

      setState(() {
        _csvKirtanData = csvData;
      });
    } catch (e) {
      // Handle error - show snackbar
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error loading offline data: $e')),
        );
      }
    }
  }

  List<RecordedKirtanListItem> get _filteredRecordedItems {
    final query = _searchController.text.toLowerCase().trim();

    return _recordedSheetRows
        .where((recordedData) {
          final matchedKirtan =
              recordedData.sankirtanCode.isEmpty
                  ? null
                  : _allKirtansByCode[recordedData.sankirtanCode];

          final madhoriMatch =
              _selectedMadhoriFilter == 'All Madhuri' ||
              matchedKirtan?.madhuri_name == _selectedMadhoriFilter;

          final bookMatch =
              _selectedBookFilter == 'All Books' ||
              matchedKirtan?.bookName == _selectedBookFilter;

          if (!madhoriMatch || !bookMatch) {
            return false;
          }

          if (query.isEmpty) {
            return true;
          }

          final searchableValues = [
            recordedData.displayKirtanTitle,
            recordedData.kirtanName,
            recordedData.sankirtanCode,
            recordedData.singerName,
            recordedData.location,
            recordedData.editorStatus,
            recordedData.videoId,
            matchedKirtan?.kirtanTitle,
            matchedKirtan?.kirtanTitleTranslated,
            matchedKirtan?.bookName,
            matchedKirtan?.madhuri_name,
            matchedKirtan?.kirtanLyrics,
          ];

          return searchableValues.any(
            (value) => value != null && value.toLowerCase().contains(query),
          );
        })
        .map((recordedData) {
          final matchedKirtan =
              recordedData.sankirtanCode.isEmpty
                  ? null
                  : _allKirtansByCode[recordedData.sankirtanCode];
          return RecordedKirtanListItem(
            recordedData: recordedData,
            matchedKirtan: matchedKirtan,
          );
        })
        .toList();
  }

  Widget _buildRecordedResultCard(RecordedKirtanListItem item) {
    final recordedData = item.recordedData;
    final matchedKirtan = item.matchedKirtan;
    final hasLyrics = matchedKirtan != null;

    String getTitleDisplay() {
      if (!hasLyrics) {
        final title =
            recordedData.displayKirtanTitle.isNotEmpty
                ? recordedData.displayKirtanTitle
                : recordedData.kirtanName;
        return _cleanBackslashes(title);
      }

      if (_selectedLanguage == 'english') {
        return _cleanBackslashes(matchedKirtan.kirtanTitle);
      }

      final title =
          matchedKirtan.kirtanTitleTranslated?.isNotEmpty == true
              ? matchedKirtan.kirtanTitleTranslated!
              : matchedKirtan.kirtanTitle;
      return _cleanBackslashes(title);
    }

    String? getSecondaryTitleDisplay() {
      if (!hasLyrics) {
        return null;
      }

      final hindiTitle = matchedKirtan.kirtanTitleTranslated;
      if (hindiTitle == null || hindiTitle.trim().isEmpty) {
        return null;
      }

      final primaryTitle = getTitleDisplay();
      final cleanedHindiTitle = _cleanBackslashes(hindiTitle);
      if (cleanedHindiTitle == primaryTitle) {
        return null;
      }

      return cleanedHindiTitle;
    }

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: () {
          if (hasLyrics) {
            Navigator.of(context).push(
              MaterialPageRoute(
                builder:
                    (context) => SankirtanLyricsDetailScreen(
                      keertan_title_id: matchedKirtan.id,
                      kirtanCode: matchedKirtan.kirtanCode,
                      title: getTitleDisplay(),
                    ),
              ),
            );
          }
        },
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color:
                      hasLyrics
                          ? Colors.green.withOpacity(0.2)
                          : Colors.amber.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  hasLyrics ? 'Recorded + Lyrics' : 'Recorded Sheet Only',
                  style: TextStyle(
                    fontSize: 10,
                    color: hasLyrics ? Colors.green[800] : Colors.orange[800],
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                getTitleDisplay(),
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: hasLyrics ? Colors.deepOrange : Colors.blueGrey,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              if (getSecondaryTitleDisplay() != null) ...[
                const SizedBox(height: 4),
                Text(
                  getSecondaryTitleDisplay()!,
                  style: TextStyle(fontSize: 13, color: Colors.blueGrey[700]),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
              const SizedBox(height: 12),
              Text(
                hasLyrics
                    ? 'Tap to view full lyrics'
                    : 'Google Sheet title only. No matching lyrics row found.',
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey[500],
                  fontStyle: FontStyle.italic,
                ),
              ),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: (hasLyrics ? Colors.blue : Colors.orange).withOpacity(
                    0.05,
                  ),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (recordedData.sankirtanCode.isNotEmpty)
                      Text(
                        'Code: ${_cleanBackslashes(recordedData.sankirtanCode).toUpperCase()}',
                        style: TextStyle(
                          fontSize: 10,
                          color: Colors.blueGrey[700],
                        ),
                      ),
                    if (recordedData.singerName.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text(
                          'Singer: ${_cleanBackslashes(recordedData.singerName)}',
                          style: TextStyle(
                            fontSize: 10,
                            color: Colors.blueGrey[700],
                          ),
                        ),
                      ),
                    if (recordedData.location.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text(
                          'Location: ${_cleanBackslashes(recordedData.location)}',
                          style: TextStyle(
                            fontSize: 10,
                            color: Colors.blueGrey[700],
                          ),
                        ),
                      ),
                    if (recordedData.date.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text(
                          'Date: ${_cleanBackslashes(recordedData.date)}',
                          style: TextStyle(
                            fontSize: 10,
                            color: Colors.blueGrey[700],
                          ),
                        ),
                      ),
                    if (recordedData.editorStatus.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text(
                          'Status: ${_cleanBackslashes(recordedData.editorStatus)}',
                          style: TextStyle(
                            fontSize: 10,
                            color: Colors.blueGrey[700],
                          ),
                        ),
                      ),
                    if (hasLyrics &&
                        matchedKirtan.bookName != null &&
                        matchedKirtan.bookName!.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text(
                          'Book: ${_cleanBackslashes(matchedKirtan.bookName!)}',
                          style: TextStyle(
                            fontSize: 10,
                            color: Colors.blueGrey[700],
                          ),
                        ),
                      ),
                    if (hasLyrics &&
                        matchedKirtan.madhuri_name != null &&
                        matchedKirtan.madhuri_name!.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text(
                          'Madhuri: ${_cleanBackslashes(matchedKirtan.madhuri_name!)}',
                          style: TextStyle(
                            fontSize: 10,
                            color: Colors.blueGrey[700],
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLyricsCard(KirtanLyricsAPI kirtan) {
    String getTitleDisplay() {
      if (_selectedLanguage == 'english') {
        return _cleanBackslashes(kirtan.kirtanTitle);
      } else {
        final title = kirtan.kirtanTitleTranslated ?? kirtan.kirtanTitle;
        return _cleanBackslashes(title);
      }
    }

    String? getSecondaryTitleDisplay() {
      final hindiTitle = kirtan.kirtanTitleTranslated;
      if (hindiTitle == null || hindiTitle.trim().isEmpty) {
        return null;
      }

      final primaryTitle = getTitleDisplay();
      final cleanedHindiTitle = _cleanBackslashes(hindiTitle);
      if (cleanedHindiTitle == primaryTitle) {
        return null;
      }

      return cleanedHindiTitle;
    }

    // Get recorded kirtan data if available
    final recordedData =
        _recordedKirtans[kirtan.kirtanCode.trim().toLowerCase()];

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      child: InkWell(
        onTap: () {
          Navigator.of(context).push(
            MaterialPageRoute(
              builder:
                  (context) => SankirtanLyricsDetailScreen(
                    keertan_title_id: kirtan.id,
                    kirtanCode: kirtan.kirtanCode,
                    title: getTitleDisplay(),
                  ),
            ),
          );
        },
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Show recorded badge if applicable
              if (recordedData != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.green.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: const Text(
                      '🎬 Recorded',
                      style: TextStyle(
                        fontSize: 10,
                        color: Colors.green,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              Text(
                getTitleDisplay(),
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: Colors.deepOrange,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              if (getSecondaryTitleDisplay() != null) ...[
                const SizedBox(height: 4),
                Text(
                  getSecondaryTitleDisplay()!,
                  style: TextStyle(fontSize: 13, color: Colors.blueGrey[700]),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
              const SizedBox(height: 12),
              Text(
                'Tap to view • ${kirtan.kirtanCode} • Pg ${kirtan.pgNumber?.toString() ?? '-'}',
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey[500],
                  fontStyle: FontStyle.italic,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              // Display dynamic information from Google Sheets if recorded
              if (recordedData != null) ...[
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.blue.withOpacity(0.05),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (recordedData.singerName.isNotEmpty)
                        Text(
                          'Singer: ${_cleanBackslashes(recordedData.singerName)}',
                          style: TextStyle(
                            fontSize: 10,
                            color: Colors.blue[700],
                          ),
                        ),
                      if (recordedData.location.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Text(
                            'Location: ${_cleanBackslashes(recordedData.location)}',
                            style: TextStyle(
                              fontSize: 10,
                              color: Colors.blue[700],
                            ),
                          ),
                        ),
                      if (recordedData.date.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Text(
                            'Date: ${_cleanBackslashes(recordedData.date)}',
                            style: TextStyle(
                              fontSize: 10,
                              color: Colors.blue[700],
                            ),
                          ),
                        ),
                      if (recordedData.editorStatus.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Text(
                            'Status: ${_cleanBackslashes(recordedData.editorStatus)}',
                            style: TextStyle(
                              fontSize: 10,
                              color: Colors.blue[700],
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
              if (kirtan.madhuri_name != null &&
                  kirtan.madhuri_name!.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    'Madhuri: ${_cleanBackslashes(kirtan.madhuri_name!)}',
                    style: TextStyle(fontSize: 11, color: Colors.grey[600]),
                  ),
                ),
              if (kirtan.bookName != null && kirtan.bookName!.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(
                    'Book: ${_cleanBackslashes(kirtan.bookName!)}',
                    style: TextStyle(fontSize: 11, color: Colors.grey[600]),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildRecordedListView(List<RecordedKirtanListItem> items) {
    if (_viewMode == 'card') {
      return ListView.builder(
        itemCount: items.length,
        itemBuilder: (context, index) => _buildRecordedResultCard(items[index]),
      );
    } else if (_viewMode == 'table') {
      return SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: SingleChildScrollView(
          child: DataTable(
            columns: const [
              DataColumn(label: Text('')),
              DataColumn(
                label: Text(
                  'Kirtan Name',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
              DataColumn(
                label: Text(
                  'Code',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
              DataColumn(
                label: Text(
                  'Singer',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
              DataColumn(
                label: Text(
                  'Location',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
              DataColumn(
                label: Text(
                  'Status',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            ],
            rows:
                items.map((item) {
                  final recordedData = item.recordedData;
                  final code =
                      _cleanBackslashes(
                        recordedData.sankirtanCode,
                      ).toUpperCase();
                  final isSelected = _selectedRecordedKirtans.contains(code);
                  return DataRow(
                    selected: isSelected,
                    onSelectChanged: (selected) {
                      setState(() {
                        if (selected == true) {
                          _selectedRecordedKirtans.add(code);
                        } else {
                          _selectedRecordedKirtans.remove(code);
                        }
                      });
                    },
                    cells: [
                      DataCell(
                        Checkbox(
                          value: isSelected,
                          onChanged: (value) {
                            setState(() {
                              if (value == true) {
                                _selectedRecordedKirtans.add(code);
                              } else {
                                _selectedRecordedKirtans.remove(code);
                              }
                            });
                          },
                        ),
                      ),
                      DataCell(
                        Text(
                          _cleanBackslashes(recordedData.displayKirtanTitle),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      DataCell(Text(code)),
                      DataCell(
                        Text(_cleanBackslashes(recordedData.singerName)),
                      ),
                      DataCell(Text(_cleanBackslashes(recordedData.location))),
                      DataCell(
                        Text(_cleanBackslashes(recordedData.editorStatus)),
                      ),
                    ],
                  );
                }).toList(),
          ),
        ),
      );
    } else {
      // 3D View - GridView with enhanced cards
      return GridView.builder(
        padding: const EdgeInsets.all(12),
        gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
          maxCrossAxisExtent: 320,
          crossAxisSpacing: 16,
          mainAxisSpacing: 16,
          mainAxisExtent: 400,
        ),
        itemCount: items.length,
        itemBuilder: (context, index) {
          final item = items[index];
          final recordedData = item.recordedData;
          final code =
              _cleanBackslashes(recordedData.sankirtanCode).toUpperCase();
          final isSelected = _selectedRecordedKirtans.contains(code);

          return _build3DRecordedCard(item, isSelected);
        },
      );
    }
  }

  Widget _buildLyricsListView(List<KirtanLyricsAPI> items) {
    if (_viewMode == 'card') {
      return ListView.builder(
        itemCount: items.length,
        itemBuilder: (context, index) => _buildLyricsCard(items[index]),
      );
    } else if (_viewMode == 'table') {
      return SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: SingleChildScrollView(
          child: DataTable(
            columns: const [
              DataColumn(
                label: Text(
                  'Title',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
              DataColumn(
                label: Text(
                  'Code',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
              DataColumn(
                label: Text(
                  'Book',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
              DataColumn(
                label: Text(
                  'Madhuri',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            ],
            rows:
                items.map((kirtan) {
                  final code = kirtan.kirtanCode.toUpperCase();
                  return DataRow(
                    onSelectChanged: (_) {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder:
                              (context) => SankirtanLyricsDetailScreen(
                                keertan_title_id: kirtan.id,
                                kirtanCode: kirtan.kirtanCode,
                                title:
                                    _selectedLanguage == 'english'
                                        ? _cleanBackslashes(kirtan.kirtanTitle)
                                        : _cleanBackslashes(
                                          kirtan.kirtanTitleTranslated ??
                                              kirtan.kirtanTitle,
                                        ),
                              ),
                        ),
                      );
                    },
                    cells: [
                      DataCell(
                        Text(
                          _selectedLanguage == 'english'
                              ? kirtan.kirtanTitle
                              : (kirtan.kirtanTitleTranslated ??
                                  kirtan.kirtanTitle),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      DataCell(Text(code)),
                      DataCell(Text(kirtan.bookName ?? '-')),
                      DataCell(Text(kirtan.madhuri_name ?? '-')),
                    ],
                  );
                }).toList(),
          ),
        ),
      );
    } else {
      // 3D View
      return GridView.builder(
        padding: const EdgeInsets.all(12),
        gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
          maxCrossAxisExtent: 320,
          crossAxisSpacing: 16,
          mainAxisSpacing: 16,
          mainAxisExtent: 480,
        ),
        itemCount: items.length,
        itemBuilder: (context, index) {
          final kirtan = items[index];
          final code = kirtan.kirtanCode.toUpperCase();
          final isSelected = _selectedLyricsKirtans.contains(code);

          return _build3DLyricsCard(kirtan, isSelected);
        },
      );
    }
  }

  Widget _build3DRecordedCard(RecordedKirtanListItem item, bool isSelected) {
    final recordedData = item.recordedData;
    final code = _cleanBackslashes(recordedData.sankirtanCode).toUpperCase();
    final matchedKirtan = item.matchedKirtan;

    final Color cardColor =
        (item.recordedData.videoId.isNotEmpty)
            ? const Color(0xFFe3f0ff)
            : const Color(0xFFfff9e3);
    final Color titleColor =
        (item.recordedData.videoId.isNotEmpty)
            ? const Color(0xFF1565c0)
            : const Color(0xFFbfa100);

    return MouseRegion(
      onEnter: (_) {},
      child: GestureDetector(
        child: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [cardColor, cardColor.withOpacity(0.8)],
            ),
            border: Border.all(color: titleColor.withOpacity(0.5), width: 2),
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: titleColor.withOpacity(0.3),
                blurRadius: 20,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Stack(
            children: [
              Positioned(
                top: -50,
                right: -50,
                child: Container(
                  width: 200,
                  height: 200,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        titleColor.withOpacity(0.15),
                        Colors.transparent,
                      ],
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            _cleanBackslashes(recordedData.displayKirtanTitle),
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                              color: titleColor,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        Checkbox(
                          value: isSelected,
                          onChanged: (value) {
                            setState(() {
                              if (value == true) {
                                _selectedRecordedKirtans.add(code);
                              } else {
                                _selectedRecordedKirtans.remove(code);
                              }
                            });
                          },
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: titleColor.withOpacity(0.05),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Code: $code',
                            style: TextStyle(
                              fontSize: 11,
                              color: titleColor,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          if (recordedData.singerName.isNotEmpty)
                            Padding(
                              padding: const EdgeInsets.only(top: 4),
                              child: Text(
                                'Singer: ${_cleanBackslashes(recordedData.singerName)}',
                                style: TextStyle(
                                  fontSize: 10,
                                  color: Colors.blueGrey[700],
                                ),
                              ),
                            ),
                          if (recordedData.location.isNotEmpty)
                            Padding(
                              padding: const EdgeInsets.only(top: 4),
                              child: Text(
                                'Location: ${_cleanBackslashes(recordedData.location)}',
                                style: TextStyle(
                                  fontSize: 10,
                                  color: Colors.blueGrey[700],
                                ),
                              ),
                            ),
                          if (recordedData.date.isNotEmpty)
                            Padding(
                              padding: const EdgeInsets.only(top: 4),
                              child: Text(
                                'Date: ${_cleanBackslashes(recordedData.date)}',
                                style: TextStyle(
                                  fontSize: 10,
                                  color: Colors.blueGrey[700],
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _build3DLyricsCard(KirtanLyricsAPI kirtan, bool isSelected) {
    final code = kirtan.kirtanCode.toUpperCase();
    final titleText =
        _selectedLanguage == 'english'
            ? kirtan.kirtanTitle
            : (kirtan.kirtanTitleTranslated ?? kirtan.kirtanTitle);
    final lyricText =
        _selectedLanguage == 'english'
            ? kirtan.kirtanLyrics
            : (kirtan.hindiLyrics ?? kirtan.kirtanLyrics);

    final Color cardColor =
        (kirtan.madhuri_name?.isNotEmpty ?? false)
            ? const Color(0xFFe8f1ff)
            : const Color(0xFFfff4e6);
    final Color titleColor =
        (kirtan.madhuri_name?.isNotEmpty ?? false)
            ? const Color(0xFF0d47a1)
            : const Color(0xFFe65100);

    return MouseRegion(
      child: GestureDetector(
        child: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [cardColor, cardColor.withOpacity(0.85)],
            ),
            border: Border.all(color: titleColor.withOpacity(0.4), width: 2),
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: titleColor.withOpacity(0.25),
                blurRadius: 20,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Stack(
            children: [
              Positioned(
                top: -40,
                right: -40,
                child: Container(
                  width: 180,
                  height: 180,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        titleColor.withOpacity(0.12),
                        Colors.transparent,
                      ],
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            titleText,
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                              color: titleColor,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        Checkbox(
                          value: isSelected,
                          onChanged: (value) {
                            setState(() {
                              if (value == true) {
                                _selectedLyricsKirtans.add(code);
                              } else {
                                _selectedLyricsKirtans.remove(code);
                              }
                            });
                          },
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '${kirtan.madhuri_name?.isNotEmpty ?? false ? kirtan.madhuri_name! : titleText} ${kirtan.bookName?.isNotEmpty ?? false ? '(${kirtan.bookName})' : ''}, pg ${kirtan.pgNumber?.toString() ?? "-"}',
                      style: TextStyle(
                        fontSize: 12,
                        color: titleColor,
                        fontWeight: FontWeight.w500,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 10),
                    Expanded(
                      child: SingleChildScrollView(
                        child: Text(
                          lyricText,
                          style: TextStyle(
                            fontSize: 12,
                            color: titleColor.withOpacity(0.7),
                            height: 1.4,
                          ),
                          maxLines: 8,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  @override
  Widget build(BuildContext context) {
    final recordedItems = _filteredRecordedItems;
    final showingRecordedItems = _recordedFilter == 'Recorded';

    // Detect if desktop or mobile
    final isDesktop = MediaQuery.of(context).size.width > 800;

    return Scaffold(
      body: Column(
        children: [
          // Filter Bar - Desktop/Mobile Responsive Layout
          Container(
            color: Colors.blue,
            padding: const EdgeInsets.all(12),
            child:
                isDesktop ? _buildDesktopFilterBar() : _buildMobileFilterBar(),
          ),

          // Lyrics Results List
          Expanded(
            child:
                showingRecordedItems
                    ? recordedItems.isEmpty
                        ? Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.video_library_outlined,
                                size: 56,
                                color: Colors.grey[300],
                              ),
                              const SizedBox(height: 16),
                              Text(
                                _searchController.text.isEmpty
                                    ? 'No recorded kirtans found'
                                    : 'No recorded kirtans match this search',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 15,
                                  color: Colors.grey[600],
                                ),
                              ),
                            ],
                          ),
                        )
                        : _buildRecordedListView(recordedItems)
                    : _filteredKirtans.isEmpty
                    ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          if (!_dataLoaded)
                            Column(
                              children: [
                                const CircularProgressIndicator(),
                                const SizedBox(height: 16),
                                Text(
                                  'Loading 2300+ Kirtans...',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 15,
                                    color: Colors.grey[600],
                                  ),
                                ),
                              ],
                            )
                          else
                            Column(
                              children: [
                                Icon(
                                  Icons.search_off,
                                  size: 56,
                                  color: Colors.grey[300],
                                ),
                                const SizedBox(height: 16),
                                Text(
                                  _searchController.text.isEmpty
                                      ? 'Start searching for Kirtans'
                                      : 'No Kirtans found',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 15,
                                    color: Colors.grey[600],
                                  ),
                                ),
                              ],
                            ),
                        ],
                      ),
                    )
                    : _buildLyricsListView(_filteredKirtans),
          ),
        ],
      ),
    );
  }

  // Desktop filter bar - Two rows layout
  Widget _buildDesktopFilterBar() {
    return Column(
      children: [
        // Row 1: Search | Language Toggle | View Mode | Online/Offline
        Row(
          children: [
            // Search TextField (50% width)
            Expanded(
              flex: 5,
              child: TextField(
                controller: _searchController,
                focusNode: _searchFocusNode,
                style: const TextStyle(fontSize: 13),
                decoration: InputDecoration(
                  hintText:
                      'Search Keertan... (English/Hindi, pg 145, or madhuri)',
                  hintStyle: const TextStyle(color: Colors.grey, fontSize: 12),
                  prefixIcon: const Icon(
                    Icons.search,
                    color: Colors.deepOrange,
                  ),
                  suffixIcon:
                      _searchController.text.isNotEmpty
                          ? IconButton(
                            icon: const Icon(
                              Icons.clear,
                              color: Colors.deepOrange,
                            ),
                            onPressed: () {
                              _searchController.clear();
                              _filterKirtans();
                            },
                          )
                          : null,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(6),
                    borderSide: const BorderSide(color: Colors.white),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(6),
                    borderSide: const BorderSide(color: Colors.white),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(6),
                    borderSide: const BorderSide(color: Colors.white, width: 2),
                  ),
                  filled: true,
                  fillColor: Colors.white,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 8,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            // Language Toggle + Recorded/Unrecorded Buttons
            Expanded(
              flex: 2,
              child: Column(
                children: [
                  // Language Toggle Row
                  Row(
                    children: [
                      Expanded(
                        child: InkWell(
                          onTap: () => _setLanguage('english'),
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            decoration: BoxDecoration(
                              color:
                                  _selectedLanguage == 'english'
                                      ? Colors.white
                                      : Colors.white24,
                              borderRadius: const BorderRadius.only(
                                topLeft: Radius.circular(6),
                                bottomLeft: Radius.circular(6),
                              ),
                            ),
                            child: Text(
                              'Eng',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color:
                                    _selectedLanguage == 'english'
                                        ? Colors.deepOrange
                                        : Colors.white,
                                fontWeight: FontWeight.w600,
                                fontSize: 11,
                              ),
                            ),
                          ),
                        ),
                      ),
                      Expanded(
                        child: InkWell(
                          onTap: () => _setLanguage('hindi'),
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            decoration: BoxDecoration(
                              color:
                                  _selectedLanguage == 'hindi'
                                      ? Colors.white
                                      : Colors.white24,
                              borderRadius: const BorderRadius.only(
                                topRight: Radius.circular(6),
                                bottomRight: Radius.circular(6),
                              ),
                            ),
                            child: Text(
                              'हिं',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color:
                                    _selectedLanguage == 'hindi'
                                        ? Colors.deepOrange
                                        : Colors.white,
                                fontWeight: FontWeight.w600,
                                fontSize: 11,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  // Recorded/Unrecorded Buttons Row
                  Row(
                    children: [
                      Expanded(
                        child: InkWell(
                          onTap: () => _setRecordedFilter('Recorded'),
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            decoration: BoxDecoration(
                              color:
                                  _recordedFilter == 'Recorded'
                                      ? Colors.white
                                      : const Color(0xFFD32F2F),
                              borderRadius: const BorderRadius.only(
                                topLeft: Radius.circular(6),
                                bottomLeft: Radius.circular(6),
                              ),
                            ),
                            child: Text(
                              'Recorded',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color:
                                    _recordedFilter == 'Recorded'
                                        ? const Color(0xFFD32F2F)
                                        : Colors.white,
                                fontWeight: FontWeight.w600,
                                fontSize: 11,
                              ),
                            ),
                          ),
                        ),
                      ),
                      Expanded(
                        child: InkWell(
                          onTap: () => _setRecordedFilter('Unrecorded'),
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            decoration: BoxDecoration(
                              color:
                                  _recordedFilter == 'Unrecorded'
                                      ? Colors.white
                                      : const Color(0xFFD32F2F),
                              borderRadius: const BorderRadius.only(
                                topRight: Radius.circular(6),
                                bottomRight: Radius.circular(6),
                              ),
                            ),
                            child: Text(
                              'Unrecorded',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color:
                                    _recordedFilter == 'Unrecorded'
                                        ? const Color(0xFFD32F2F)
                                        : Colors.white,
                                fontWeight: FontWeight.w600,
                                fontSize: 11,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            // View Mode Toggle
            Tooltip(
              message:
                  _viewMode == 'card'
                      ? 'Switch to Table View'
                      : _viewMode == 'table'
                      ? 'Switch to 3D View'
                      : 'Switch to Card View',
              child: Container(
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.white24),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: IconButton(
                  icon: Icon(
                    _viewMode == 'card'
                        ? Icons.table_chart
                        : _viewMode == 'table'
                        ? Icons.dashboard_customize
                        : Icons.view_agenda,
                    color: Colors.white,
                    size: 20,
                  ),
                  onPressed: _toggleViewMode,
                ),
              ),
            ),
            const SizedBox(width: 8),
            // Online/Offline Toggle
            Tooltip(
              message:
                  _onlineMode
                      ? 'Switch to Offline Mode'
                      : 'Switch to Online Mode',
              child: Container(
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.white24),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: IconButton(
                  icon: Icon(
                    _onlineMode ? Icons.cloud_done : Icons.cloud_off,
                    color: Colors.white,
                    size: 20,
                  ),
                  onPressed: _toggleOnlineMode,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        // Row 2: Book Filter | Madhuri Filter | Recorded/Unrecorded Buttons
        Row(
          children: [
            // Book Filter
            Expanded(
              flex: 3,
              child: DropdownButton<String>(
                value: _selectedBookFilter,
                onChanged: (String? value) {
                  if (value != null) {
                    _applyBookFilter(value);
                  }
                },
                isExpanded: true,
                dropdownColor: Colors.deepOrange,
                style: const TextStyle(color: Colors.white, fontSize: 12),
                underline: Container(height: 1, color: Colors.white24),
                items:
                    _bookOptions
                        .toList()
                        .map<DropdownMenuItem<String>>(
                          (String value) => DropdownMenuItem<String>(
                            value: value,
                            child: Text(value),
                          ),
                        )
                        .toList(),
              ),
            ),
            const SizedBox(width: 8),
            // Madhuri Filter
            Expanded(
              flex: 3,
              child: DropdownButton<String>(
                value: _selectedMadhoriFilter,
                onChanged: (String? value) {
                  if (value != null) {
                    _applyMadhoriFilter(value);
                  }
                },
                isExpanded: true,
                dropdownColor: Colors.deepOrange,
                style: const TextStyle(color: Colors.white, fontSize: 12),
                underline: Container(height: 1, color: Colors.white24),
                items:
                    _madhoriOptions
                        .toList()
                        .map<DropdownMenuItem<String>>(
                          (String value) => DropdownMenuItem<String>(
                            value: value,
                            child: Text(value),
                          ),
                        )
                        .toList(),
              ),
            ),
            const SizedBox(width: 8),
            // Refresh Button (Mobile)
            SizedBox(
              width: 45,
              height: 45,
              child: Tooltip(
                message: 'Refresh Data',
                child: IconButton(
                  icon: const Icon(
                    Icons.refresh,
                    color: Colors.white,
                    size: 20,
                  ),
                  onPressed: _refreshData,
                  style: IconButton.styleFrom(
                    backgroundColor: Colors.deepOrange,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(6),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            // All Button
            Tooltip(
              message: 'Show All',
              child: Container(
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.white24),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: IconButton(
                  icon: const Icon(Icons.clear, color: Colors.white, size: 20),
                  onPressed: () => _setRecordedFilter('All'),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  // Mobile filter bar - Current layout (3 rows)
  Widget _buildMobileFilterBar() {
    return Column(
      children: [
        // Row 1: Search Box | Language Toggle
        Row(
          children: [
            // Search TextField (70% width)
            Expanded(
              flex: 7,
              child: TextField(
                controller: _searchController,
                focusNode: _searchFocusNode,
                style: const TextStyle(fontSize: 13),
                decoration: InputDecoration(
                  hintText: 'Search (English/Hindi, pg 145, or madhuri)',
                  hintStyle: const TextStyle(color: Colors.grey, fontSize: 12),
                  prefixIcon: const Icon(
                    Icons.search,
                    color: Colors.deepOrange,
                  ),
                  suffixIcon:
                      _searchController.text.isNotEmpty
                          ? IconButton(
                            icon: const Icon(
                              Icons.clear,
                              color: Colors.deepOrange,
                            ),
                            onPressed: () {
                              _searchController.clear();
                              _filterKirtans();
                            },
                          )
                          : null,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(6),
                    borderSide: const BorderSide(color: Colors.white),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(6),
                    borderSide: const BorderSide(color: Colors.white),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(6),
                    borderSide: const BorderSide(color: Colors.white, width: 2),
                  ),
                  filled: true,
                  fillColor: Colors.white,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 8,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            // Language Toggle (30% width)
            Expanded(
              flex: 3,
              child: Row(
                children: [
                  Expanded(
                    child: InkWell(
                      onTap: () => _setLanguage('english'),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        decoration: BoxDecoration(
                          color:
                              _selectedLanguage == 'english'
                                  ? Colors.white
                                  : Colors.white24,
                          borderRadius: const BorderRadius.only(
                            topLeft: Radius.circular(6),
                            bottomLeft: Radius.circular(6),
                          ),
                        ),
                        child: Text(
                          'Eng',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color:
                                _selectedLanguage == 'english'
                                    ? Colors.deepOrange
                                    : Colors.white,
                            fontWeight: FontWeight.w600,
                            fontSize: 11,
                          ),
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    child: InkWell(
                      onTap: () => _setLanguage('hindi'),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        decoration: BoxDecoration(
                          color:
                              _selectedLanguage == 'hindi'
                                  ? Colors.white
                                  : Colors.white24,
                          borderRadius: const BorderRadius.only(
                            topRight: Radius.circular(6),
                            bottomRight: Radius.circular(6),
                          ),
                        ),
                        child: Text(
                          'हिं',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color:
                                _selectedLanguage == 'hindi'
                                    ? Colors.deepOrange
                                    : Colors.white,
                            fontWeight: FontWeight.w600,
                            fontSize: 11,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        // Row 2: Recorded/Unrecorded Buttons
        Row(
          children: [
            Expanded(
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor:
                      _recordedFilter == 'Recorded'
                          ? Colors.white
                          : Colors.deepOrange,
                  foregroundColor:
                      _recordedFilter == 'Recorded'
                          ? Colors.deepOrange
                          : Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  textStyle: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(6),
                    side: const BorderSide(color: Colors.white),
                  ),
                ),
                onPressed: () => _setRecordedFilter('Recorded'),
                child: const Text('Recorded'),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor:
                      _recordedFilter == 'Unrecorded'
                          ? Colors.white
                          : Colors.deepOrange,
                  foregroundColor:
                      _recordedFilter == 'Unrecorded'
                          ? Colors.deepOrange
                          : Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  textStyle: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(6),
                    side: const BorderSide(color: Colors.white),
                  ),
                ),
                onPressed: () => _setRecordedFilter('Unrecorded'),
                child: const Text('Unrecorded'),
              ),
            ),
            const SizedBox(width: 8),
            IconButton(
              icon: const Icon(Icons.clear, color: Colors.white, size: 20),
              tooltip: 'Show All',
              onPressed: () => _setRecordedFilter('All'),
            ),
          ],
        ),
        const SizedBox(height: 10),
        // Row 3: Book Filter | Madhuri Filter | View Mode | Online/Offline
        Row(
          children: [
            // Book Filter (flex: 4)
            Expanded(
              flex: 4,
              child: DropdownButton<String>(
                value: _selectedBookFilter,
                onChanged: (String? value) {
                  if (value != null) {
                    _applyBookFilter(value);
                  }
                },
                isExpanded: true,
                dropdownColor: Colors.deepOrange,
                style: const TextStyle(color: Colors.white, fontSize: 12),
                underline: Container(height: 1, color: Colors.white24),
                items:
                    _bookOptions
                        .toList()
                        .map<DropdownMenuItem<String>>(
                          (String value) => DropdownMenuItem<String>(
                            value: value,
                            child: Text(value),
                          ),
                        )
                        .toList(),
              ),
            ),
            const SizedBox(width: 8),
            // Madhuri Filter (flex: 4)
            Expanded(
              flex: 4,
              child: DropdownButton<String>(
                value: _selectedMadhoriFilter,
                onChanged: (String? value) {
                  if (value != null) {
                    _applyMadhoriFilter(value);
                  }
                },
                isExpanded: true,
                dropdownColor: Colors.deepOrange,
                style: const TextStyle(color: Colors.white, fontSize: 12),
                underline: Container(height: 1, color: Colors.white24),
                items:
                    _madhoriOptions
                        .toList()
                        .map<DropdownMenuItem<String>>(
                          (String value) => DropdownMenuItem<String>(
                            value: value,
                            child: Text(value),
                          ),
                        )
                        .toList(),
              ),
            ),
            const SizedBox(width: 8),
            // View Mode Toggle
            IconButton(
              tooltip:
                  _viewMode == 'card'
                      ? 'Switch to Table View'
                      : _viewMode == 'table'
                      ? 'Switch to 3D View'
                      : 'Switch to Card View',
              icon: Icon(
                _viewMode == 'card'
                    ? Icons.table_chart
                    : _viewMode == 'table'
                    ? Icons.dashboard_customize
                    : Icons.view_agenda,
                color: Colors.white,
                size: 22,
              ),
              onPressed: _toggleViewMode,
            ),
            const SizedBox(width: 4),
            // Online/Offline Toggle
            IconButton(
              tooltip:
                  _onlineMode
                      ? 'Switch to Offline Mode'
                      : 'Switch to Online Mode',
              icon: Icon(
                _onlineMode ? Icons.cloud_done : Icons.cloud_off,
                color: Colors.white,
                size: 22,
              ),
              onPressed: _toggleOnlineMode,
            ),
            const SizedBox(width: 4),
            // Refresh Data Button (Desktop/Web)
            IconButton(
              tooltip: 'Refresh Data',
              icon: const Icon(Icons.refresh, color: Colors.white, size: 22),
              onPressed: _refreshData,
            ),
          ],
        ),
      ],
    );
  }
}
