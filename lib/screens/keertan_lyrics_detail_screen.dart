// Keertan Lyrics Detail Screen - Bilingual Display
// Shows full lyrics with English/Hindi toggle, dark/light mode, and font size control
// Uses the new bilingual API structure

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/keertan_model.dart';
import '../services/keertan_service.dart';

class KiritanLyricsDetailScreen extends StatefulWidget {
  final int keertan_title_id;
  final String title;
  final String titleHindi;

  const KiritanLyricsDetailScreen({
    super.key,
    required this.keertan_title_id,
    required this.title,
    required this.titleHindi,
  });

  @override
  State<KiritanLyricsDetailScreen> createState() =>
      _KiritanLyricsDetailScreenState();
}

class _KiritanLyricsDetailScreenState extends State<KiritanLyricsDetailScreen> {
  bool isEnglish = false; // false = Hindi, true = English
  bool isLoading = true;
  bool isDarkMode = true; // false = white bg, true = blue bg
  bool isLargeFont = false;
  KiritanLyricsDisplay? lyricsData;
  String? errorMessage;

  String _cleanText(String text) {
    return text.replaceAll('\\', '');
  }

  void _copyLyricsToClipboard() async {
    if (lyricsData == null || lyricsData!.lyrics.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('No lyrics to copy')));
      return;
    }

    StringBuffer buffer = StringBuffer();
    buffer.writeln(
      isEnglish
          ? _cleanText(lyricsData!.title)
          : _cleanText(lyricsData!.titleHindi),
    );
    buffer.writeln('');

    for (var line in lyricsData!.lyrics) {
      final lineText =
          isEnglish
              ? _cleanText(line.lineText)
              : _cleanText(line.hindiLineText);
      final lineMeaning =
          isEnglish
              ? _cleanText(line.lineMeaning)
              : _cleanText(line.hindiLineMeaning);

      buffer.writeln(lineText);

      if (lineMeaning.isNotEmpty &&
          lineMeaning != '\\N' &&
          lineMeaning != 'N' &&
          lineMeaning.trim().isNotEmpty) {
        buffer.writeln(lineMeaning);
      }
      buffer.writeln('');
    }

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

      final data = await KiritanService.getKiritanLyrics(
        widget.keertan_title_id,
      );

      if (mounted) {
        setState(() {
          lyricsData = data;
          isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          errorMessage = e.toString().replaceAll('Exception: ', '');
          isLoading = false;
        });
      }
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
              fontSize: 16,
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
                  mainAxisSize: MainAxisSize.min,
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
                                    ? (isDarkMode ? Colors.black : Colors.white)
                                    : (isDarkMode
                                        ? const Color(0xFFFFFF00)
                                        : Colors.black),
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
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
                                    ? (isDarkMode ? Colors.black : Colors.white)
                                    : (isDarkMode
                                        ? const Color(0xFFFFFF00)
                                        : Colors.black),
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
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
            // Copy Button
            Padding(
              padding: const EdgeInsets.all(12.0),
              child: GestureDetector(
                onTap: _copyLyricsToClipboard,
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
                      Text(
                        errorMessage!,
                        style: TextStyle(color: Colors.red[700]),
                      ),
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
    if (lyricsData == null || lyricsData!.lyrics.isEmpty) {
      return Center(
        child: Text('No lyrics available', style: TextStyle(color: textColor)),
      );
    }

    final lyricsContainerBg =
        isDarkMode ? const Color(0xFF1E3A8A) : Colors.white;
    final lyricsBorderColor =
        isDarkMode ? const Color(0xFFFFFF00) : Colors.grey[400]!;
    final fontScale = isLargeFont ? 1.8 : 1.0;

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 800),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Metadata Header
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: Colors.grey[200],
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Book: ${_cleanText(lyricsData!.book)}',
                      style: TextStyle(fontSize: 12, color: Colors.grey[700]),
                    ),
                    if (lyricsData!.pageNumber != null)
                      Text(
                        'Page ${lyricsData!.pageNumber}',
                        style: TextStyle(fontSize: 12, color: Colors.grey[700]),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // Lyrics Content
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
                        ...lyricsData!.lyrics.map((line) {
                          final englishText = _cleanText(line.lineText);
                          final englishMeaning = _cleanText(line.lineMeaning);
                          final hindiText = _cleanText(line.hindiLineText);
                          final hindiMeaning = _cleanText(
                            line.hindiLineMeaning,
                          );

                          final hasEnglishMeaning =
                              englishMeaning.isNotEmpty &&
                              englishMeaning != '\\N' &&
                              englishMeaning != 'N' &&
                              englishMeaning.trim().isNotEmpty;

                          final hasHindiMeaning =
                              hindiMeaning.isNotEmpty &&
                              hindiMeaning != '\\N' &&
                              hindiMeaning != 'N' &&
                              hindiMeaning.trim().isNotEmpty;

                          if (isEnglish) {
                            // Show ENGLISH only
                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  englishText,
                                  style: TextStyle(
                                    fontSize: 17 * fontScale,
                                    fontWeight: FontWeight.bold,
                                    color: textColor,
                                    height: 1.6,
                                  ),
                                ),
                                if (hasEnglishMeaning)
                                  Text(
                                    englishMeaning,
                                    style: TextStyle(
                                      fontSize: 14 * fontScale,
                                      fontWeight: FontWeight.normal,
                                      color:
                                          isDarkMode
                                              ? const Color(0xFFB3E5FC)
                                              : Colors.grey[700],
                                      height: 1.6,
                                    ),
                                  ),
                                const SizedBox(height: 16),
                              ],
                            );
                          } else {
                            // Show HINDI only
                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  hindiText,
                                  style: TextStyle(
                                    fontSize: 17 * fontScale,
                                    fontWeight: FontWeight.bold,
                                    color: textColor,
                                    height: 1.6,
                                  ),
                                ),
                                if (hasHindiMeaning)
                                  Text(
                                    hindiMeaning,
                                    style: TextStyle(
                                      fontSize: 14 * fontScale,
                                      fontWeight: FontWeight.normal,
                                      color:
                                          isDarkMode
                                              ? const Color(0xFFB3E5FC)
                                              : Colors.grey[700],
                                      height: 1.6,
                                    ),
                                  ),
                                const SizedBox(height: 16),
                              ],
                            );
                          }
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
