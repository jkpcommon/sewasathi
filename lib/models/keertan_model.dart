// Keertan Bilingual Model
// Models for bilingual keertan search and display

class KiritanSearchResult {
  final int id;
  final String kirtanCode;
  final String englishTitle;
  final String? hindiTitle;
  final int? pageNumber;
  final int? kirtanNumber;

  KiritanSearchResult({
    required this.id,
    required this.kirtanCode,
    required this.englishTitle,
    this.hindiTitle,
    this.pageNumber,
    this.kirtanNumber,
  });

  factory KiritanSearchResult.fromJson(Map<String, dynamic> json) {
    return KiritanSearchResult(
      id: json['id'] ?? 0,
      kirtanCode: json['keertan_code'] ?? '',
      englishTitle: json['english_title'] ?? '',
      hindiTitle: json['hindi_title'],
      pageNumber: json['page_number'],
      kirtanNumber:
          json['keertan_number'] != null
              ? int.tryParse(json['keertan_number'].toString())
              : null,
    );
  }
}

class KiritanLyricLine {
  final String lineNumber;
  final String lineText;
  final String lineMeaning;
  final String hindiLineText;
  final String hindiLineMeaning;

  KiritanLyricLine({
    required this.lineNumber,
    required this.lineText,
    required this.lineMeaning,
    required this.hindiLineText,
    required this.hindiLineMeaning,
  });

  factory KiritanLyricLine.fromJson(Map<String, dynamic> json) {
    return KiritanLyricLine(
      lineNumber: json['line_number']?.toString() ?? '',
      lineText: json['line_text'] ?? '',
      lineMeaning: json['line_meaning'] ?? '',
      hindiLineText: json['hindi_line_text'] ?? '',
      hindiLineMeaning: json['hindi_line_meaning'] ?? '',
    );
  }
}

class KiritanLyricsDisplay {
  final bool success;
  final Map<String, dynamic> meta;
  final List<KiritanLyricLine> lyrics;
  final int totalLines;

  KiritanLyricsDisplay({
    required this.success,
    required this.meta,
    required this.lyrics,
    required this.totalLines,
  });

  factory KiritanLyricsDisplay.fromJson(Map<String, dynamic> json) {
    var lyricsJson = json['lyrics'] as List? ?? [];
    return KiritanLyricsDisplay(
      success: json['success'] ?? false,
      meta: json['meta'] ?? {},
      lyrics:
          lyricsJson
              .map(
                (lyric) =>
                    KiritanLyricLine.fromJson(lyric as Map<String, dynamic>),
              )
              .toList(),
      totalLines: json['total_lines'] ?? 0,
    );
  }

  String get title => meta['title'] ?? '';
  String get titleHindi => meta['title_hindi'] ?? '';
  String get code => meta['code'] ?? '';
  String get book => meta['book'] ?? 'Unknown';
  String get madhuri => meta['madhuri'] ?? 'Unknown';
  int? get pageNumber => meta['page_number'];
}
