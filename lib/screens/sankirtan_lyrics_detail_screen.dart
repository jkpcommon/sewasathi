import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

class SankirtanLyricsDetailScreen extends StatefulWidget {
  static const String API_BASE_URL = 'http://apiknmam.kripalunidhi.org/api';

  final int keertan_title_id;
  final String? kirtanCode;
  final String title;

  const SankirtanLyricsDetailScreen({
    super.key,
    required this.keertan_title_id,
    this.kirtanCode,
    required this.title,
  });

  @override
  State<SankirtanLyricsDetailScreen> createState() =>
      _SankirtanLyricsDetailScreenState();
}

class _SankirtanLyricsDetailScreenState
    extends State<SankirtanLyricsDetailScreen> {
  bool isEnglish = false; // false = Hindi, true = English
  bool isLoading = true;
  bool isDarkMode =
      true; // false = white bg + black text, true = blue bg + yellow text
  bool isLargeFont = false;
  Map<String, dynamic>? lyricsData;
  String? errorMessage;

  // Helper function to remove backslashes from text
  String _cleanText(String text) {
    return text.replaceAll('\\', '');
  }

  void _copyLyricsToClipboard() async {
    if (lyricsData == null || lyricsData!['lyrics'] == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('No lyrics to copy')));
      return;
    }

    final meta = lyricsData!['meta'];
    final lyrics = List<Map<String, dynamic>>.from(lyricsData!['lyrics']);
    // Already sorted by id from API - no need to sort here

    StringBuffer buffer = StringBuffer();
    buffer.writeln(isEnglish ? meta['title'] : meta['title_hindi']);
    buffer.writeln('');

    for (var line in lyrics) {
      final lineText =
          isEnglish ? line['line_text'] ?? '' : line['hindi_line_text'] ?? '';
      final lineMeaning =
          isEnglish
              ? line['line_meaning'] ?? ''
              : line['hindi_line_meaning'] ?? '';

      buffer.writeln(_cleanText(lineText));

      // Only include meaning if it's valid (not '\N', not just 'N', and not empty)
      if (lineMeaning.isNotEmpty &&
          lineMeaning != '\\N' &&
          lineMeaning != 'N' &&
          lineMeaning.trim().isNotEmpty) {
        buffer.writeln(_cleanText(lineMeaning));
      }
      buffer.writeln('');
    }

    // Copy to clipboard
    await Clipboard.setData(ClipboardData(text: buffer.toString()));

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Lyrics copied to clipboard!'),
          duration: const Duration(seconds: 2),
          backgroundColor: isDarkMode ? Colors.green[700] : Colors.green[400],
        ),
      );
    }
  }

  int _parseLineNumber(dynamic value) {
    if (value == null) {
      return 1 << 30;
    }

    return int.tryParse(value.toString().trim()) ?? (1 << 30);
  }

  List<Map<String, dynamic>> _prepareLyricsList(List<dynamic> rawLyrics) {
    final preparedLyrics = <Map<String, dynamic>>[];
    final seenKeys = <String>{};

    for (final item in rawLyrics) {
      if (item is! Map) {
        continue;
      }

      final line = Map<String, dynamic>.from(item as Map);
      final dedupeKey = [
        line['line_number']?.toString().trim() ?? '',
        line['line_text']?.toString().trim() ?? '',
        line['hindi_line_text']?.toString().trim() ?? '',
        line['line_meaning']?.toString().trim() ?? '',
        line['hindi_line_meaning']?.toString().trim() ?? '',
      ].join('||');

      if (seenKeys.add(dedupeKey)) {
        preparedLyrics.add(line);
      }
    }

    preparedLyrics.sort((a, b) {
      final lineNumberCompare = _parseLineNumber(
        a['line_number'],
      ).compareTo(_parseLineNumber(b['line_number']));
      if (lineNumberCompare != 0) {
        return lineNumberCompare;
      }

      return (a['line_text'] ?? '').toString().compareTo(
        (b['line_text'] ?? '').toString(),
      );
    });

    return preparedLyrics;
  }

  Map<String, dynamic>? _normalizeLyricsPayload(dynamic data) {
    if (data is Map<String, dynamic> && data['success'] == true) {
      final normalizedData = Map<String, dynamic>.from(data);
      final rawLyrics = normalizedData['lyrics'];

      if (rawLyrics is List) {
        normalizedData['lyrics'] = _prepareLyricsList(rawLyrics);
      }

      return normalizedData;
    }

    if (data is List && data.isNotEmpty) {
      final lines = data.cast<Map<String, dynamic>>();
      final firstLine = lines.first;

      return {
        'success': true,
        'meta': {
          'keertan_code': firstLine['keertan_code'] ?? widget.kirtanCode ?? '',
          'title': firstLine['title'] ?? widget.title,
          'title_hindi': firstLine['hindi_keertan_title'] ?? '',
          'book_name': firstLine['book_name'] ?? '',
          'madhuri_name': firstLine['madhuri_name'] ?? '',
          'page_number': firstLine['page_number'],
        },
        'lyrics': _prepareLyricsList(
          lines
              .map(
                (line) => {
                  'line_number': line['line_number'],
                  'line_text': line['line_text'] ?? '',
                  'line_meaning': line['line_meaning'] ?? '',
                  'hindi_line_text': line['hindi_line_text'] ?? '',
                  'hindi_line_meaning': line['hindi_line_meaning'] ?? '',
                },
              )
              .toList(),
        ),
      };
    }

    return null;
  }

  @override
  void initState() {
    super.initState();
    _fetchLyrics();
  }

  Future<void> _fetchLyrics() async {
    try {
      setState(() {
        isLoading = true;
        errorMessage = null;
      });

      final candidateUrls = <String>[
        '${SankirtanLyricsDetailScreen.API_BASE_URL}/keertan-lyrics/${widget.keertan_title_id}/display',
        if (widget.kirtanCode != null && widget.kirtanCode!.trim().isNotEmpty)
          '${SankirtanLyricsDetailScreen.API_BASE_URL}/keertan-lyrics/${widget.kirtanCode}/display',
      ];

      String? lastError;

      for (final apiUrl in candidateUrls) {
        final response = await http
            .get(Uri.parse(apiUrl), headers: {'Accept': 'application/json'})
            .timeout(const Duration(seconds: 15));

        if (response.statusCode != 200) {
          lastError = 'Failed to load lyrics (${response.statusCode})';
          continue;
        }

        final decoded = jsonDecode(response.body);
        final normalizedPayload = _normalizeLyricsPayload(decoded);

        if (normalizedPayload != null) {
          setState(() {
            lyricsData = normalizedPayload;
            isLoading = false;
          });
          return;
        }

        if (decoded is Map<String, dynamic>) {
          lastError = decoded['error'] ?? 'Unknown error occurred';
        }
      }

      setState(() {
        errorMessage = lastError ?? 'Unknown error occurred';
        isLoading = false;
      });
    } catch (e) {
      setState(() {
        errorMessage = 'Error: $e';
        isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final textColor = isDarkMode ? const Color(0xFFFFD700) : Colors.black;
    final appBarBg = isDarkMode ? const Color(0xFF1E3A8A) : Colors.grey[100];

    return RawKeyboardListener(
      focusNode: FocusNode(),
      autofocus: true,
      onKey: (event) {
        if (event is RawKeyDownEvent &&
            event.logicalKey == LogicalKeyboardKey.escape) {
          Navigator.pop(context);
        }
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            widget.title,
            style: TextStyle(
              color: isDarkMode ? const Color(0xFFFFFF00) : Colors.black,
            ),
          ),
          centerTitle: true,
          backgroundColor: appBarBg,
          elevation: 1,
          leading: IconButton(
            icon: Icon(
              Icons.arrow_back,
              color: isDarkMode ? const Color(0xFFFFFF00) : Colors.black,
            ),
            onPressed: () => Navigator.pop(context),
          ),
          actions: [
            // Language Toggle
            Padding(
              padding: const EdgeInsets.all(12.0),
              child: Container(
                decoration: BoxDecoration(
                  color: isDarkMode ? Colors.blue[900] : Colors.grey[300],
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  children: [
                    GestureDetector(
                      onTap: () => setState(() => isEnglish = true),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color:
                              isEnglish
                                  ? (isDarkMode
                                      ? Colors.amber[700]
                                      : Colors.blue)
                                  : Colors.transparent,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          'EN',
                          style: TextStyle(
                            color:
                                isEnglish
                                    ? (isDarkMode
                                        ? Colors.blue[900]
                                        : Colors.white)
                                    : (isDarkMode
                                        ? const Color(0xFFFFFF00)
                                        : Colors.black),
                            fontWeight: isEnglish ? FontWeight.bold : null,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ),
                    GestureDetector(
                      onTap: () => setState(() => isEnglish = false),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color:
                              !isEnglish
                                  ? (isDarkMode
                                      ? Colors.amber[700]
                                      : Colors.blue)
                                  : Colors.transparent,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          'HI',
                          style: TextStyle(
                            color:
                                !isEnglish
                                    ? (isDarkMode
                                        ? Colors.blue[900]
                                        : Colors.white)
                                    : (isDarkMode
                                        ? const Color(0xFFFFFF00)
                                        : Colors.black),
                            fontWeight: !isEnglish ? FontWeight.bold : null,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            // Font Size Toggle
            Padding(
              padding: const EdgeInsets.all(12.0),
              child: GestureDetector(
                onTap: () => setState(() => isLargeFont = !isLargeFont),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color:
                        isLargeFont
                            ? (isDarkMode ? Colors.orange[600] : Colors.blue)
                            : (isDarkMode
                                ? Colors.blue[900]
                                : Colors.grey[300]),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Icon(
                    Icons.format_size,
                    color:
                        isLargeFont
                            ? Colors.white
                            : (isDarkMode
                                ? const Color(0xFFFFFF00)
                                : Colors.black),
                    size: 20,
                  ),
                ),
              ),
            ),
            // Copy to Clipboard Button
            Padding(
              padding: const EdgeInsets.all(12.0),
              child: GestureDetector(
                onTap: () => _copyLyricsToClipboard(),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: isDarkMode ? Colors.green[700] : Colors.green[400],
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Icon(
                    Icons.content_copy,
                    color: isDarkMode ? const Color(0xFFFFFF00) : Colors.white,
                    size: 20,
                  ),
                ),
              ),
            ),
            // Theme Toggle
            Padding(
              padding: const EdgeInsets.all(12.0),
              child: GestureDetector(
                onTap: () => setState(() => isDarkMode = !isDarkMode),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: isDarkMode ? const Color(0xFFFFFF00) : Colors.orange,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Icon(
                    isDarkMode ? Icons.brightness_7 : Icons.brightness_4,
                    color: isDarkMode ? Colors.blue[900] : Colors.black,
                    size: 20,
                  ),
                ),
              ),
            ),
          ],
        ),
        backgroundColor: Colors.white,
        body:
            isLoading
                ? const Center(child: CircularProgressIndicator())
                : errorMessage != null
                ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(errorMessage!, style: TextStyle(color: textColor)),
                      const SizedBox(height: 16),
                      ElevatedButton(
                        onPressed: _fetchLyrics,
                        child: const Text('Retry'),
                      ),
                    ],
                  ),
                )
                : _buildLyricsView(textColor),
      ),
    );
  }

  Widget _buildLyricsView(Color textColor) {
    if (lyricsData == null || lyricsData!['lyrics'] == null) {
      return Center(
        child: Text('No lyrics available', style: TextStyle(color: textColor)),
      );
    }

    final meta = lyricsData!['meta'];
    final lyrics = List<Map<String, dynamic>>.from(lyricsData!['lyrics']);

    // Already sorted by id from API - no need to sort here

    // Lyrics container colors
    final lyricsContainerBg =
        isDarkMode ? const Color(0xFF1E3A8A) : Colors.white;
    final lyricsBorderColor =
        isDarkMode ? const Color(0xFFFFFF00) : Colors.grey[400]!;
    final fontScale = isLargeFont ? 2.0 : 1.0;

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: 800),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Simple Metadata Header - Madhuri and Page Number only
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: Colors.grey[200],
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '${_cleanText(meta['madhuri'] ?? 'Unknown')} • Page ${meta['page_number'] ?? 'N/A'}',
                      style: TextStyle(fontSize: 12, color: Colors.grey[700]),
                    ),
                    Text(
                      'Book: ${_cleanText((meta['book'] ?? meta['book_name'] ?? '').toString().isNotEmpty ? (meta['book'] ?? meta['book_name']) : 'Unknown')}',
                      style: TextStyle(fontSize: 12, color: Colors.grey[700]),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // Lyrics Content with Border - Changes color with theme
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: lyricsContainerBg,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: lyricsBorderColor, width: 2),
                ),
                child: SelectableRegion(
                  focusNode: FocusNode(),
                  selectionControls: materialTextSelectionControls,
                  child: Theme(
                    data: Theme.of(context).copyWith(
                      textSelectionTheme: const TextSelectionThemeData(
                        selectionColor: Color(0x663D9EFF),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ...lyrics.map((line) {
                          final lineText =
                              isEnglish
                                  ? _cleanText(line['line_text'] ?? '')
                                  : _cleanText(line['hindi_line_text'] ?? '');
                          final lineMeaning =
                              isEnglish
                                  ? _cleanText(line['line_meaning'] ?? '')
                                  : _cleanText(
                                    line['hindi_line_meaning'] ?? '',
                                  );

                          // Check if meaning is valid (not '\N', not just 'N', and not empty)
                          final hasMeaning =
                              lineMeaning.isNotEmpty &&
                              lineMeaning != '\\N' &&
                              lineMeaning != 'N' &&
                              lineMeaning.trim().isNotEmpty;

                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // Bold line text - increased to 17px
                              Text(
                                lineText,
                                style: TextStyle(
                                  fontSize: 17 * fontScale,
                                  fontWeight: FontWeight.bold,
                                  color: textColor,
                                  height: 1.6,
                                ),
                              ),
                              // Normal meaning text (only if valid meaning exists)
                              if (hasMeaning)
                                Text(
                                  lineMeaning,
                                  style: TextStyle(
                                    fontSize: 16 * fontScale,
                                    fontWeight: FontWeight.normal,
                                    color:
                                        isDarkMode
                                            ? const Color(0xFFB3E5FC)
                                            : Colors.grey[800],
                                    height: 1.6,
                                  ),
                                ),
                              // Gap between lines
                              const SizedBox(height: 16),
                            ],
                          );
                        }),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
