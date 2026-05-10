// Keertan Bilingual Search Screen
// Search and display full bilingual lyrics (English + Hindi)

import 'package:flutter/material.dart';
import '../models/keertan_model.dart';
import '../services/keertan_service.dart';
import 'keertan_lyrics_detail_screen.dart';

class KiritanBilingualSearchScreen extends StatefulWidget {
  const KiritanBilingualSearchScreen({super.key});

  @override
  State<KiritanBilingualSearchScreen> createState() =>
      _KiritanBilingualSearchScreenState();
}

class _KiritanBilingualSearchScreenState
    extends State<KiritanBilingualSearchScreen> {
  final TextEditingController _searchController = TextEditingController();
  List<KiritanSearchResult> _searchResults = [];
  bool _isSearching = false;
  bool _hasSearched = false;
  String _currentLanguage = 'both'; // 'en', 'hi', or 'both'

  void _performSearch(String query) {
    if (query.isEmpty) {
      setState(() {
        _searchResults = [];
        _hasSearched = false;
      });
      return;
    }

    setState(() {
      _isSearching = true;
      _hasSearched = true;
    });

    _searchKeertans(query);
  }

  Future<void> _searchKeertans(String query) async {
    try {
      final results = await KiritanService.searchKeertans(
        query,
        lang: _currentLanguage,
      );

      if (mounted) {
        setState(() {
          _searchResults = results;
          _isSearching = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isSearching = false);
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error: ${e.toString()}')));
      }
    }
  }

  String _cleanText(String text) {
    return text.replaceAll('\\', '');
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Search Keertans'),
        backgroundColor: Colors.deepPurple,
        elevation: 2,
      ),
      body: Column(
        children: [
          // Search Field with Language Toggle
          Container(
            padding: const EdgeInsets.all(16.0),
            color: Colors.grey[100],
            child: Column(
              children: [
                // Search TextField
                TextField(
                  controller: _searchController,
                  onChanged: _performSearch,
                  decoration: InputDecoration(
                    hintText:
                        _currentLanguage == 'en'
                            ? 'Search in English...'
                            : _currentLanguage == 'hi'
                            ? 'Hindi mein khojo...'
                            : 'Search in English or Hindi...',
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon:
                        _searchController.text.isNotEmpty
                            ? IconButton(
                              icon: const Icon(Icons.clear),
                              onPressed: () {
                                _searchController.clear();
                                _performSearch('');
                              },
                            )
                            : null,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                // Language Toggle Buttons
                Row(
                  children: [
                    _buildLanguageButton('English', 'en'),
                    const SizedBox(width: 8),
                    _buildLanguageButton('Hindi', 'hi'),
                    const SizedBox(width: 8),
                    _buildLanguageButton('Both', 'both'),
                  ],
                ),
              ],
            ),
          ),

          // Search Results
          Expanded(child: _buildSearchResults()),
        ],
      ),
    );
  }

  Widget _buildLanguageButton(String label, String langCode) {
    final isSelected = _currentLanguage == langCode;
    return Expanded(
      child: GestureDetector(
        onTap: () {
          setState(() => _currentLanguage = langCode);
          if (_searchController.text.isNotEmpty) {
            _performSearch(_searchController.text);
          }
        },
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: isSelected ? Colors.deepPurple : Colors.white,
            border: Border.all(
              color: isSelected ? Colors.deepPurple : Colors.grey[300]!,
            ),
            borderRadius: BorderRadius.circular(6),
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
              color: isSelected ? Colors.white : Colors.black,
              fontSize: 12,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSearchResults() {
    if (!_hasSearched) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.music_note, size: 64, color: Colors.grey[300]),
            const SizedBox(height: 16),
            Text(
              'Search for a keertan by title',
              style: TextStyle(fontSize: 16, color: Colors.grey[600]),
            ),
          ],
        ),
      );
    }

    if (_isSearching) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_searchResults.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.search_off, size: 64, color: Colors.grey[300]),
            const SizedBox(height: 16),
            Text(
              'No keertans found for "${_searchController.text}"',
              style: TextStyle(fontSize: 16, color: Colors.grey[600]),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      itemCount: _searchResults.length,
      itemBuilder: (context, index) {
        final keertan = _searchResults[index];
        return _buildKiritanCard(keertan);
      },
    );
  }

  Widget _buildKiritanCard(KiritanSearchResult keertan) {
    return GestureDetector(
      onTap: () => _openLyricsDetail(keertan),
      child: Card(
        margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        elevation: 2,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Title Row with Code
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Code Badge
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.blue.shade100,
                      borderRadius: BorderRadius.circular(4),
                      border: Border.all(color: Colors.blue.shade300),
                    ),
                    child: Text(
                      keertan.kirtanCode,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: Colors.blue.shade800,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  // Titles
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // English Title
                        Text(
                          _cleanText(keertan.englishTitle),
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 14,
                            color: Colors.black87,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        // Hindi Title (if available)
                        if (keertan.hindiTitle != null &&
                            keertan.hindiTitle!.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: Text(
                              _cleanText(keertan.hindiTitle!),
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.grey.shade700,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
              // Metadata Row
              if (keertan.pageNumber != null || keertan.kirtanNumber != null)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Row(
                    children: [
                      if (keertan.kirtanNumber != null)
                        Text(
                          'Keertan #${keertan.kirtanNumber}',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey[600],
                          ),
                        ),
                      if (keertan.pageNumber != null)
                        Padding(
                          padding: const EdgeInsets.only(left: 12),
                          child: Text(
                            'Pg ${keertan.pageNumber}',
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.grey[600],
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

  void _openLyricsDetail(KiritanSearchResult keertan) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder:
            (context) => KiritanLyricsDetailScreen(
              keertan_title_id: keertan.id,
              title: keertan.englishTitle,
              titleHindi: keertan.hindiTitle ?? '',
            ),
      ),
    );
  }
}
