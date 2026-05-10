import 'package:flutter/material.dart';
import '../models/lyrics_model.dart';
import '../services/kirtan_service.dart';

class LyricsDetailScreen extends StatefulWidget {
  const LyricsDetailScreen({super.key});

  @override
  State<LyricsDetailScreen> createState() => _LyricsDetailScreenState();
}

class _LyricsDetailScreenState extends State<LyricsDetailScreen> {
  final TextEditingController _searchController = TextEditingController();
  List<LyricsRecord> _allLyrics = [];
  List<LyricsRecord> _filteredLyrics = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadAllLyrics();
    _searchController.addListener(_filterLyrics);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadAllLyrics() async {
    try {
      // Assuming KirtanService has a method to get all lyrics
      _allLyrics = await KirtanService.getAllLyrics();
      _filteredLyrics = _allLyrics;
    } catch (e) {
      // Handle error
      print('Error loading lyrics: $e');
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  void _filterLyrics() {
    final query = _searchController.text.toLowerCase();
    setState(() {
      _filteredLyrics = _allLyrics.where((lyric) {
        return lyric.keertan_title.toLowerCase().contains(query) ||
               lyric.hindi_keertan_title.toLowerCase().contains(query) ||
               lyric.line_text.toLowerCase().contains(query);
      }).toList();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Lyrics Search'),
        backgroundColor: Colors.orange.shade800,
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Search keertans...',
                prefixIcon: const Icon(Icons.search),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8.0),
                ),
              ),
            ),
          ),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : ListView.builder(
                    itemCount: _filteredLyrics.length,
                    itemBuilder: (context, index) {
                      final lyric = _filteredLyrics[index];
                      return ListTile(
                        title: Text(lyric.keertan_title),
                        subtitle: Text(lyric.hindi_keertan_title),
                        onTap: () {
                          // Simple display of lyrics
                          showDialog(
                            context: context,
                            builder: (context) => AlertDialog(
                              title: Text(lyric.keertan_title),
                              content: SingleChildScrollView(
                                child: Text(lyric.line_text),
                              ),
                              actions: [
                                TextButton(
                                  onPressed: () => Navigator.of(context).pop(),
                                  child: const Text('Close'),
                                ),
                              ],
                            ),
                          );
                        },
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
