import 'dart:io';
import 'package:flutter/services.dart';
import '../services/kirtan_service.dart';
import '../models/lyrics_model.dart';
import 'package:flutter/material.dart';

class RecordedKirtanScreen extends StatefulWidget {
  const RecordedKirtanScreen({super.key});

  @override
  State<RecordedKirtanScreen> createState() => _RecordedKirtanScreenState();
}


  List<Map<String, String>> _records = [];
  Map<String, LyricsRecord> _lyricsByCode = {};
  bool _loading = true;
  String? _error;

  @override

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() { _loading = true; });
    try {
      // Load CSV records
      final file = File('assets/videos.csv');
      final lines = await file.readAsLines();
      if (lines.isEmpty) throw Exception('CSV is empty');
      final List<Map<String, String>> records = [];
      for (int i = 1; i < lines.length; i++) {
        final fields = _parseCSVLine(lines[i]);
        if (fields.length < 10) continue;
        records.add({
          'editors': fields[0],
          'videoId': fields[1],
          'date': fields[2],
          'kirtanName': fields[3],
          'location': fields[4],
          'singerName': fields[5],
          'editorStatus': fields[7],
          'sankirtanCode': fields[9],
        });
      }
      // Load keertan_lyrics (API-based - lyrics will be loaded on-demand)
      final Map<String, LyricsRecord> lyricsByCode = {};
      // Note: Lyrics are now loaded on-demand via API to avoid loading all lyrics at once
      setState(() {
        _records = records;
        _lyricsByCode = lyricsByCode;
        _loading = false;
      });
    } catch (e) {
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  Future<void> _loadCSV() async {
    try {
      final file = File('assets/videos.csv');
      final lines = await file.readAsLines();
      if (lines.isEmpty) throw Exception('CSV is empty');
      final List<Map<String, String>> records = [];
      for (int i = 1; i < lines.length; i++) {
        final fields = _parseCSVLine(lines[i]);
        if (fields.length < 10) continue;
        records.add({
          'editors': fields[0],
          'videoId': fields[1],
          'date': fields[2],
          'kirtanName': fields[3],
          'location': fields[4],
          'singerName': fields[5],
          'editorStatus': fields[7],
          'sankirtanCode': fields[9],
        });
      }
      setState(() {
        _records = records;
        _loading = false;
      });
    } catch (e) {
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  List<String> _parseCSVLine(String line) {
    final fields = <String>[];
    var current = StringBuffer();
    bool inQuotes = false;
    for (int i = 0; i < line.length; i++) {
      final char = line[i];
      if (char == '"') {
        if (inQuotes && i + 1 < line.length && line[i + 1] == '"') {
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

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return Scaffold(
        appBar: AppBar(title: const Text('Recorded Kirtan')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }
    if (_error != null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Recorded Kirtan')),
        body: Center(child: Text('Error: \\$_error')),
      );
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Recorded Kirtan')),
      body: ListView.builder(
        itemCount: _records.length,
        itemBuilder: (context, i) {
          final r = _records[i];
          final code = r['sankirtanCode'] ?? '';
          final lyrics = _lyricsByCode[code];
          return Card(
            margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${r['videoId']}, ${r['kirtanName']}, ${r['date']}',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 2),
                  Text('${r['location']}, ${r['singerName']}, ${r['sankirtanCode']}'),
                  const SizedBox(height: 2),
                  Text('${r['editors']}, ${r['editorStatus']}'),
                  if (lyrics != null) ...[
                    const Divider(),
                    Text('Keertan Title: ${lyrics.keertan_title}'),
                    Text('Keertan Title (Translated): ${lyrics.keertan_title_translated}'),
                    Text('Keertan Number: ${lyrics.keertan_number}'),
                    Text('Page Number: ${lyrics.page_number}'),
                    const SizedBox(height: 2),
                    Text('Lyrics:'),
                    Text(lyrics.line_text),
                  ],
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
