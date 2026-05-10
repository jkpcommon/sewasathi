import 'package:flutter/services.dart';
import '../models/video_model.dart';

class VideoService {
  static Future<List<VideoRecord>> loadVideosFromCSV() async {
    try {
      final csvContent = await rootBundle.loadString('assets/videos.csv');
      final lines = csvContent.split('\n');

      if (lines.isEmpty) return [];

      final videos = <VideoRecord>[];
      final Set<String> seenLinks = {}; // To avoid duplicates

      // Skip the first header row
      for (int i = 1; i < lines.length; i++) {
        final line = lines[i].trim();
        if (line.isEmpty) continue;

        try {
          final fields = _parseCSVLine(line);
          if (fields.length >= 6) {
            // Look for YouTube link in the entire row
            String youtubeLink = '';
            for (final field in fields) {
              if (field.contains('youtu')) {
                youtubeLink = field.trim();
                break;
              }
            }

            final videoTitle = fields[3].trim(); // Column 4: Kirtan Name
            final singerName = fields[5].trim(); // Column 6: Singer Name

            if (videoTitle.isNotEmpty && youtubeLink.isNotEmpty) {
              // Create unique key to avoid duplicate videos
              final key = '$videoTitle|$singerName|$youtubeLink';
              if (!seenLinks.contains(key)) {
                videos.add(
                  VideoRecord(
                    videoTitle: videoTitle,
                    singerName: singerName,
                    youtubeLink: youtubeLink,
                  ),
                );
                seenLinks.add(key);
              }
            }
          }
        } catch (e) {
          // Skip rows with parsing errors
          continue;
        }
      }

      return videos;
    } catch (e) {
      print('Error loading videos CSV: $e');
      return [];
    }
  }

  /// Parse CSV line handling quoted fields
  static List<String> _parseCSVLine(String line) {
    final fields = <String>[];
    var currentField = StringBuffer();
    bool inQuotes = false;

    for (int i = 0; i < line.length; i++) {
      final char = line[i];

      if (char == '"') {
        inQuotes = !inQuotes;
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
}
