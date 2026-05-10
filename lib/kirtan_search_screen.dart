import 'package:flutter/services.dart';
import '../models/kirtan_model.dart';
import '../models/lyrics_model.dart';

class KirtanService {
  /// Robustly split CSV content into lines, handling different line endings
  static List<String> _splitIntoLines(String content) {
    return content.split(RegExp(r'\r?\n'));
  }

  /// LOADER 1: From videos.csv (Used for video/editor status info)
  static Future<List<KirtanRecord>> loadKirtansFromCSV() async {
    try {
      final csvContent = await rootBundle.loadString('assets/videos.csv');
      final lines = _splitIntoLines(csvContent);
      if (lines.isEmpty) return [];

      final kirtans = <KirtanRecord>[];

      for (int i = 1; i < lines.length; i++) {
        final line = lines[i].trim();
        if (line.isEmpty) continue;

        try {
          final fields = _parseCSVLine(line);
          if (fields.length >= 10) {
            kirtans.add(
              KirtanRecord(
                kirtanName: fields[3].trim(),
                keertanTitleTranslated: '',
                sankirtanCode: fields[9].trim(),
                keertanCode: fields.length > 1 ? fields[1].trim() : '',
              ),
            );
          }
        } catch (e) {
          continue;
        }
      }
      return kirtans;
    } catch (e) {
      print('Error loading videos CSV: $e');
      return [];
    }
  }

  /// LOADER 2: From lyrics_data_cleaned.csv (Used for the Main Search Screen)
  /// This version includes the Hindi title (field[3]) and Metadata
  static Future<List<KirtanRecord>> loadKirtansFromLyricsCSV() async {
    try {
      final csvContent = await rootBundle.loadString(
        'assets/lyrics_data_cleaned.csv',
      );
      final lines = _splitIntoLines(csvContent);
      if (lines.isEmpty) return [];

      final kirtanMap = <String, KirtanRecord>{};

      for (int i = 1; i < lines.length; i++) {
        final line = lines[i].trim();
        if (line.isEmpty) continue;

        try {
          final fields = _parseCSVLine(line);
          if (fields.length >= 4) {
            final keertanCode = fields[1].trim();
            if (keertanCode.isEmpty) continue;

            // Mapping all fields correctly for the Advanced Search Screen
            kirtanMap.putIfAbsent(
              keertanCode,
              () => KirtanRecord(
                kirtanName: fields[2].trim(),
                keertanTitleTranslated: fields[3].trim(), // Hindi Title
                sankirtanCode: keertanCode,
                keertanCode: keertanCode,
                kirtanNumber: _safeGet(fields, 4),
                pageNumber: _safeGet(fields, 5),
                lineText: _safeGet(fields, 7),
                bookName: _safeGet(fields, 11),
                madhuri: _safeGet(fields, 12),
              ),
            );
          }
        } catch (e) {
          continue;
        }
      }
      return kirtanMap.values.toList();
    } catch (e) {
      print('Error loading lyrics CSV: $e');
      return [];
    }
  }

  /// LOADER 3: Full Detailed Lyrics (Used for the Lyrics Detail Screen)
  static Future<List<LyricsRecord>> loadLyricsFromCSV() async {
    try {
      final csvContent = await rootBundle.loadString(
        'assets/lyrics_data_cleaned.csv',
      );
      final lines = _splitIntoLines(csvContent);
      if (lines.isEmpty) return [];

      final List<LyricsRecord> allLyrics = [];

      for (int i = 1; i < lines.length; i++) {
        final line = lines[i].trim();
        if (line.isEmpty) continue;

        try {
          final fields = _parseCSVLine(line);
          if (fields.length >= 11) {
            allLyrics.add(
              LyricsRecord(
                keertan_id: fields[0].trim(),
                keertan_code: fields[1].trim(),
                keertan_title: fields[2].trim(),
                keertan_title_translated: fields[3].trim(),
                keertan_number: fields[4].trim(),
                page_number: fields[5].trim(),
                line_text: fields[7].trim(),
                line_text_translated: fields[8].trim(),
                line_meaning: fields[9].trim(),
                line_meaning_translated: fields[10].trim(),
              ),
            );
          }
        } catch (e) {
          continue;
        }
      }
      return allLyrics;
    } catch (e) {
      print('Error loading lyrics CSV: $e');
      return [];
    }
  }

  static Future<List<LyricsRecord>> getLyricsForKirtan(
    String sankirtanCode,
  ) async {
    if (sankirtanCode.isEmpty) return [];
    final allLyrics = await loadLyricsFromCSV();
    return allLyrics
        .where((lyric) => lyric.keertan_code == sankirtanCode)
        .toList();
  }

  /// PARSER: Handles complex CSV logic like quotes and commas
  static List<String> _parseCSVLine(String line) {
    final fields = <String>[];
    var currentField = StringBuffer();
    bool inQuotes = false;

    for (int i = 0; i < line.length; i++) {
      final char = line[i];
      if (char == '"') {
        if (inQuotes && i + 1 < line.length && line[i + 1] == '"') {
          currentField.write('"');
          i++;
        } else {
          inQuotes = !inQuotes;
        }
      } else if (char == ',' && !inQuotes) {
        fields.add(currentField.toString());
        currentField.clear();
      } else {
        currentField.write(char);
      }
    }
    fields.add(currentField.toString());
    return fields;
  }

  static String _safeGet(List<String> list, int index) {
    return (index >= 0 && index < list.length) ? list[index].trim() : '';
  }
}
