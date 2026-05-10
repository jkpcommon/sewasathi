class KirtanLyricsAPI {
  final int id;
  final String kirtanCode;
  final String kirtanTitle;
  final String? kirtanTitleTranslated;
  final int? kirtanId;
  final String kirtanLyrics;
  final String? hindiLyrics;
  final List<LyricLine> englishLines;
  final List<LyricLine> hindiLines;
  final String? madhuri_name;
  final String? bookName;
  final int? pgNumber;
  final int? padNumber;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  KirtanLyricsAPI({
    required this.id,
    required this.kirtanCode,
    required this.kirtanTitle,
    this.kirtanTitleTranslated,
    this.kirtanId,
    required this.kirtanLyrics,
    this.hindiLyrics,
    required this.englishLines,
    required this.hindiLines,
    this.madhuri_name,
    this.bookName,
    this.pgNumber,
    this.padNumber,
    this.createdAt,
    this.updatedAt,
  });

  /// Factory constructor to create from JSON
  /// Handles both new format (with english_lines/hindi_lines arrays)
  /// and old format (with kirtan_lyrics/hindi_lyrics strings)
  factory KirtanLyricsAPI.fromJson(Map<String, dynamic> json) {
    // Parse english_lines (new format) or fallback to parsing kirtan_lyrics string (old format)
    List<LyricLine> engLines = [];
    if (json['english_lines'] is List &&
        (json['english_lines'] as List).isNotEmpty) {
      // New format: use direct line objects
      engLines =
          (json['english_lines'] as List).map((line) {
            return LyricLine(
              lineNumber: line['line_number'] ?? 0,
              lineText: (line['line_text'] ?? '').toString().trim(),
              lineMeaning: (line['line_meaning'] ?? '').toString().trim(),
            );
          }).toList();
    } else if ((json['kirtan_lyrics'] ?? '').toString().isNotEmpty) {
      // Old format fallback: parse from concatenated string
      engLines = _parseOldFormatLyrics(
        json['kirtan_lyrics'] ?? '',
        isHindi: false,
      );
    }

    // Parse hindi_lines (new format) or fallback to parsing hindi_lyrics string (old format)
    List<LyricLine> hindiLines = [];
    if (json['hindi_lines'] is List &&
        (json['hindi_lines'] as List).isNotEmpty) {
      // New format: use direct line objects
      hindiLines =
          (json['hindi_lines'] as List).map((line) {
            return LyricLine(
              lineNumber: line['line_number'] ?? 0,
              hindiLineText: (line['hindi_line_text'] ?? '').toString().trim(),
              hindiLineMeaning:
                  (line['hindi_line_meaning'] ?? '').toString().trim(),
            );
          }).toList();
    } else if ((json['hindi_lyrics'] ?? '').toString().isNotEmpty) {
      // Old format fallback: parse from concatenated string
      hindiLines = _parseOldFormatLyrics(
        json['hindi_lyrics'] ?? '',
        isHindi: true,
      );
    }

    return KirtanLyricsAPI(
      id: json['id'] ?? 0,
      kirtanCode: json['kirtan_code'] ?? '',
      kirtanTitle: json['kirtan_title'] ?? '',
      kirtanTitleTranslated: json['kirtan_title_translated'],
      kirtanId: json['kirtan_id'],
      kirtanLyrics: json['kirtan_lyrics'] ?? '',
      hindiLyrics: json['hindi_lyrics'],
      englishLines: engLines,
      hindiLines: hindiLines,
      madhuri_name: json['madhuri_name'],
      bookName: json['book_name'],
      pgNumber: json['pg_number'],
      padNumber: json['pad_number'],
      createdAt:
          json['created_at'] != null
              ? DateTime.parse(json['created_at'])
              : null,
      updatedAt:
          json['updated_at'] != null
              ? DateTime.parse(json['updated_at'])
              : null,
    );
  }

  /// Parse old format concatenated lyrics string into LyricLine objects
  /// Format: "line_text\n(line_meaning)\n\nnext_line_text\n(next_line_meaning)"
  /// Parses as English format using lineText/lineMeaning properties
  static List<LyricLine> _parseOldFormatLyrics(
    String lyrics, {
    bool isHindi = false,
  }) {
    List<LyricLine> lines = [];
    if (lyrics.isEmpty) return lines;

    // Split by double newline to get individual line blocks
    List<String> blocks = lyrics.split('\n\n');
    int parsedCount = 0;

    for (int blockIndex = 0; blockIndex < blocks.length; blockIndex++) {
      String block = blocks[blockIndex];
      if (block.trim().isEmpty) continue;
      if (blockIndex == 0) continue; // skip title
      parsedCount++;
      List<String> parts = block.split('\n');
      if (parts.isEmpty) continue;
      String text = parts[0].trim();
      String meaning = '';
      if (parts.length > 1) {
        meaning = parts[1].trim();
        if (meaning.startsWith('(') && meaning.endsWith(')')) {
          meaning = meaning.substring(1, meaning.length - 1).trim();
        }
      }
      text = text.replaceAll(r'\\', '').replaceAll('\\N', '');
      meaning = meaning.replaceAll(r'\\', '');
      if (text.isNotEmpty) {
        lines.add(
          isHindi
              ? LyricLine(
                lineNumber: blockIndex,
                hindiLineText: text,
                hindiLineMeaning: meaning,
              )
              : LyricLine(
                lineNumber: blockIndex,
                lineText: text,
                lineMeaning: meaning,
              ),
        );
      }
    }
    return lines;
  }

  /// Convert to JSON
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'kirtan_code': kirtanCode,
      'kirtan_title': kirtanTitle,
      'kirtan_title_translated': kirtanTitleTranslated,
      'kirtan_id': kirtanId,
      'kirtan_lyrics': kirtanLyrics,
      'madhuri_name': madhuri_name,
      'pg_number': pgNumber,
      'pad_number': padNumber,
      'english_lines': englishLines.map((line) => line.toJson()).toList(),
      'hindi_lines': hindiLines.map((line) => line.toJson()).toList(),
      'created_at': createdAt?.toIso8601String(),
      'updated_at': updatedAt?.toIso8601String(),
    };
  }

  @override
  String toString() {
    return 'KirtanLyricsAPI(id: $id, code: $kirtanCode, title: $kirtanTitle, madhuri: $madhuri_name)';
  }
}

/// Represents a single lyric line with its meaning
class LyricLine {
  final int lineNumber;
  final String? lineText; // English column: line_text
  final String? lineMeaning; // English column: line_meaning
  final String? hindiLineText; // Hindi column: hindi_line_text
  final String? hindiLineMeaning; // Hindi column: hindi_line_meaning

  LyricLine({
    required this.lineNumber,
    this.lineText,
    this.lineMeaning,
    this.hindiLineText,
    this.hindiLineMeaning,
  });

  Map<String, dynamic> toJson() {
    return {
      'line_number': lineNumber,
      'line_text': lineText,
      'line_meaning': lineMeaning,
      'hindi_line_text': hindiLineText,
      'hindi_line_meaning': hindiLineMeaning,
    };
  }

  @override
  String toString() => 'LyricLine(#$lineNumber: ${lineText ?? hindiLineText})';
}
