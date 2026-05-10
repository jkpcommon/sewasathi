import 'package:flutter/material.dart';
import '../models/kirtan_lyrics_api_model.dart';
import '../services/kirtan_service.dart';

class FullLyricsDetailScreen extends StatefulWidget {
  final String kirtanCode;
  final String kirtanTitle;

  const FullLyricsDetailScreen({
    super.key,
    required this.kirtanCode,
    required this.kirtanTitle,
  });

  @override
  State<FullLyricsDetailScreen> createState() => _FullLyricsDetailScreenState();
}

class _FullLyricsDetailScreenState extends State<FullLyricsDetailScreen> {
  int _selectedMode = 0; // 0: Hindi, 1: English, 2: Both
  late Future<KirtanLyricsAPI?> _lyricsFuture;
  bool _showLineNumbers = true;
  double _fontSize = 16.0;

  // Helper method to check if meaning is valid (not '\N' or empty)
  bool _isValidMeaning(String? meaning) {
    if (meaning == null || meaning.isEmpty) return false;
    if (meaning == '\\N' || meaning == 'N') return false;
    if (meaning.trim().isEmpty) return false;
    return true;
  }

  @override
  void initState() {
    super.initState();
    _lyricsFuture = _loadLyrics();
  } 

  Future<KirtanLyricsAPI?> _loadLyrics() async {
    try {
      return await KirtanService.getKirtanLyricsById(
        int.parse(widget.kirtanCode),
      );
    } catch (e) {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.kirtanTitle),
        backgroundColor: Colors.orange.shade800,
        actions: [
          IconButton(
            icon: Icon(
              _showLineNumbers
                  ? Icons.format_list_numbered
                  : Icons.format_list_bulleted,
            ),
            onPressed:
                () => setState(() => _showLineNumbers = !_showLineNumbers),
            tooltip: 'Toggle line numbers',
          ),
          PopupMenuButton<double>(
            icon: const Icon(Icons.text_fields),
            onSelected: (size) => setState(() => _fontSize = size),
            itemBuilder:
                (context) => [
                  PopupMenuItem(value: 14.0, child: Text('Small')),
                  PopupMenuItem(value: 16.0, child: Text('Medium')),
                  PopupMenuItem(value: 18.0, child: Text('Large')),
                  PopupMenuItem(value: 20.0, child: Text('Extra Large')),
                ],
          ),
        ],
      ),
      body: FutureBuilder<KirtanLyricsAPI?>(
        future: _lyricsFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError || !snapshot.hasData) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.error_outline, size: 64, color: Colors.grey),
                  Container(height: 16),
                  Text(
                    'Failed to load lyrics',
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  Container(height: 8),
                  Text(
                    snapshot.error?.toString() ?? 'Unknown error',
                    style: Theme.of(context).textTheme.bodyMedium,
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            );
          }

          final kirtan = snapshot.data!;
          final lines = _getFilteredLines(kirtan);

          return Column(
            children: [
              // Mode Selector
              Container(
                color: Colors.orange.shade100,
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    _buildModeButton(0, 'हिंदी', 'Hindi'),
                    _buildModeButton(1, 'English', 'English'),
                    _buildModeButton(2, 'Both', 'Both'),
                  ],
                ),
              ),

              // Lyrics Display
              Expanded(
                child: Container(
                  color: Colors.grey.shade50,
                  child: ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: lines.length,
                    itemBuilder: (context, index) {
                      final line = lines[index];
                      return _buildLyricLine(line, index + 1);
                    },
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildModeButton(int mode, String label, String englishLabel) {
    final isSelected = _selectedMode == mode;
    return GestureDetector(
      onTap: () => setState(() => _selectedMode = mode),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
        decoration: BoxDecoration(
          color: isSelected ? Colors.orange.shade800 : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: Colors.orange.shade800, width: 2),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isSelected ? Colors.white : Colors.orange.shade800,
            fontWeight: FontWeight.bold,
            fontSize: 14,
          ),
        ),
      ),
    );
  }

  List<LyricLine> _getFilteredLines(KirtanLyricsAPI kirtan) {
    if (_selectedMode == 0) {
      // Hindi only - already sorted by id from API
      return kirtan.hindiLines;
    } else if (_selectedMode == 1) {
      // English only - already sorted by id from API
      return kirtan.englishLines;
    } else {
      // Both - combine by line number
      final combined = <LyricLine>[];
      final englishMap = {
        for (var line in kirtan.englishLines) line.lineNumber: line,
      };
      final hindiMap = {
        for (var line in kirtan.hindiLines) line.lineNumber: line,
      };

      final allLineNumbers =
          {...englishMap.keys, ...hindiMap.keys}.toList()..sort();

      for (final lineNum in allLineNumbers) {
        final engLine = englishMap[lineNum];
        final hindiLine = hindiMap[lineNum];

        // Create combined line
        combined.add(
          LyricLine(
            lineNumber: lineNum,
            lineText: engLine?.lineText,
            lineMeaning: engLine?.lineMeaning,
            hindiLineText: hindiLine?.hindiLineText,
            hindiLineMeaning: hindiLine?.hindiLineMeaning,
          ),
        );
      }

      return combined;
    }
  }

  Widget _buildLyricLine(LyricLine line, int displayNumber) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Line Number
          if (_showLineNumbers)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.orange.shade200,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                '$displayNumber',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
            ),

          Container(height: 8),

          // Hindi Text (Mode 0 or 2)
          if (_selectedMode == 0 || _selectedMode == 2) ...[
            if (line.hindiLineText?.isNotEmpty == true) ...[
              Text(
                line.hindiLineText!,
                style: TextStyle(
                  fontSize: _fontSize,
                  fontWeight: FontWeight.w600,
                  color:
                      _selectedMode == 2 ? Colors.blue.shade800 : Colors.black,
                  height: 1.5,
                ),
              ),
            ],
            if (_isValidMeaning(line.hindiLineMeaning)) ...[
              Container(height: 4),
              Text(
                line.hindiLineMeaning!,
                style: TextStyle(
                  fontSize: _fontSize - 2,
                  color:
                      _selectedMode == 2
                          ? Colors.blue.shade600
                          : Colors.grey.shade700,
                  fontStyle: FontStyle.italic,
                  height: 1.4,
                ),
              ),
            ],
          ],

          // Separator for Both mode
          if (_selectedMode == 2 &&
              (line.hindiLineText?.isNotEmpty == true ||
                  line.lineText?.isNotEmpty == true)) ...[
            Container(height: 12),
            Divider(color: Colors.grey.shade300, thickness: 1),
            Container(height: 8),
          ],

          // English Text (Mode 1 or 2)
          if (_selectedMode == 1 || _selectedMode == 2) ...[
            if (line.lineText?.isNotEmpty == true) ...[
              Text(
                _selectedMode == 2
                    ? 'English: ${line.lineText}'
                    : line.lineText!,
                style: TextStyle(
                  fontSize: _fontSize,
                  fontWeight: FontWeight.w500,
                  color:
                      _selectedMode == 2 ? Colors.green.shade800 : Colors.black,
                  height: 1.5,
                ),
              ),
            ],
            if (_isValidMeaning(line.lineMeaning)) ...[
              Container(height: 4),
              Text(
                line.lineMeaning!,
                style: TextStyle(
                  fontSize: _fontSize - 2,
                  color:
                      _selectedMode == 2
                          ? Colors.green.shade600
                          : Colors.grey.shade700,
                  fontStyle: FontStyle.italic,
                  height: 1.4,
                ),
              ),
            ],
          ],
        ],
      ),
    );
  }
}
