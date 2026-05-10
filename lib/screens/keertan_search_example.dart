import 'package:flutter/material.dart';
import '../services/lyrics_service.dart';

/// Example: Search Keertan Lyrics
///
/// Usage:
/// 1. User types: "Tum mere the mere ho mere rahoge"
/// 2. App searches keertans matching that text
/// 3. Shows results with preview lines
/// 4. User taps result → Full lyrics displayed
class KeertalyricsSearchScreen extends StatefulWidget {
  const KeertalyricsSearchScreen({super.key});

  @override
  State<KeertalyricsSearchScreen> createState() =>
      _KeertalyricsSearchScreenState();
}

class _KeertalyricsSearchScreenState extends State<KeertalyricsSearchScreen> {
  final TextEditingController _searchController = TextEditingController();
  List<LyricsData> _searchResults = [];
  bool _isSearching = false;
  bool _showFullLyrics = false;
  LyricsData? _selectedKeertan;

  @override
  void initState() {
    super.initState();
    _searchController.addListener(_onSearchChanged);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged() {
    if (_searchController.text.isEmpty) {
      setState(() {
        _searchResults = [];
        _showFullLyrics = false;
      });
      return;
    }

    _performSearch(_searchController.text);
  }

  Future<void> _performSearch(String query) async {
    setState(() {
      _isSearching = true;
    });

    try {
      final results = await LyricsService.searchKeertalyrics(query);
      setState(() {
        _searchResults = results;
        _isSearching = false;
        _showFullLyrics = false;
      });
    } catch (e) {
      debugPrint('Search error: $e');
      setState(() {
        _isSearching = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Search failed. Please try again.')),
      );
    }
  }

  Future<void> _fetchFullLyrics(LyricsData result) async {
    if (result.titleId == null) return;

    setState(() {
      _isSearching = true;
    });

    try {
      final fullLyrics = await LyricsService.fetchKeertalyricsByTitleId(
        result.titleId!,
      );

      if (fullLyrics != null) {
        setState(() {
          _selectedKeertan = fullLyrics;
          _showFullLyrics = true;
          _isSearching = false;
        });
      }
    } catch (e) {
      debugPrint('Fetch error: $e');
      setState(() {
        _isSearching = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Failed to fetch full lyrics.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Search Keertans'), elevation: 0),
      body:
          _showFullLyrics && _selectedKeertan != null
              ? _buildFullLyricsView()
              : _buildSearchView(),
    );
  }

  Widget _buildSearchView() {
    return Column(
      children: [
        // Search Box
        Padding(
          padding: const EdgeInsets.all(16),
          child: TextField(
            controller: _searchController,
            decoration: InputDecoration(
              hintText: 'Search keertan lyrics...',
              hintStyle: TextStyle(color: Colors.grey[500]),
              prefixIcon: const Icon(Icons.search),
              suffixIcon:
                  _searchController.text.isNotEmpty
                      ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchController.clear();
                        },
                      )
                      : null,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: Colors.blue, width: 2),
              ),
            ),
          ),
        ),

        // Results
        Expanded(
          child:
              _isSearching
                  ? const Center(child: CircularProgressIndicator())
                  : _searchResults.isEmpty && _searchController.text.isNotEmpty
                  ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.search_off,
                          size: 64,
                          color: Colors.grey[400],
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'No results found for "${_searchController.text}"',
                          style: TextStyle(
                            color: Colors.grey[600],
                            fontSize: 16,
                          ),
                        ),
                      ],
                    ),
                  )
                  : _searchResults.isEmpty
                  ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.music_note,
                          size: 64,
                          color: Colors.grey[400],
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'Start searching for keertans',
                          style: TextStyle(
                            color: Colors.grey[600],
                            fontSize: 16,
                          ),
                        ),
                      ],
                    ),
                  )
                  : ListView.builder(
                    itemCount: _searchResults.length,
                    itemBuilder: (context, index) {
                      final result = _searchResults[index];
                      return _buildSearchResultTile(result);
                    },
                  ),
        ),
      ],
    );
  }

  Widget _buildSearchResultTile(LyricsData result) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      child: ListTile(
        contentPadding: const EdgeInsets.all(12),
        leading: CircleAvatar(
          backgroundColor: Colors.blue.shade100,
          child: Icon(Icons.music_note, color: Colors.blue.shade700),
        ),
        title: Text(
          result.title ?? 'Unknown Keertan',
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 4),
            Text(
              'Code: ${result.code ?? 'N/A'}',
              style: TextStyle(color: Colors.grey[600], fontSize: 12),
            ),
            const SizedBox(height: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.amber.shade50,
                borderRadius: BorderRadius.circular(4),
              ),
              child: Text(
                'Preview (${result.previewLanguage ?? 'unknown'}): ${result.previewText ?? 'N/A'}',
                style: const TextStyle(
                  fontSize: 12,
                  fontStyle: FontStyle.italic,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        trailing: const Icon(Icons.arrow_forward_ios, size: 16),
        onTap: () => _fetchFullLyrics(result),
      ),
    );
  }

  Widget _buildFullLyricsView() {
    final meta = _selectedKeertan?.rawData['meta'] as Map<String, dynamic>?;
    final lyrics = _selectedKeertan?.rawData['lyrics'] as List?;

    return Column(
      children: [
        // Header
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.blue.shade50,
            borderRadius: const BorderRadius.only(
              bottomLeft: Radius.circular(16),
              bottomRight: Radius.circular(16),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.arrow_back),
                    onPressed: () {
                      setState(() {
                        _showFullLyrics = false;
                        _selectedKeertan = null;
                      });
                    },
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _selectedKeertan?.title ?? 'Unknown',
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 4),
                        if (meta != null)
                          Text(
                            'Code: ${meta['keertan_code'] ?? 'N/A'}',
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.grey[700],
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
              if (meta != null) ...[
                const SizedBox(height: 12),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _metaTag('Book: ${meta['book_name'] ?? 'N/A'}'),
                      const SizedBox(width: 8),
                      _metaTag('Madhuri: ${meta['madhuri_name'] ?? 'N/A'}'),
                      const SizedBox(width: 8),
                      _metaTag('Lines: ${meta['total_lines'] ?? 0}'),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),

        // Lyrics Content
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (lyrics != null && lyrics.isNotEmpty)
                  ...lyrics.map((lyricLine) {
                    final line = lyricLine as Map<String, dynamic>;
                    return _buildLyricLineWidget(line);
                  })
                else
                  const Center(child: Text('No lyrics available')),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildLyricLineWidget(Map<String, dynamic> line) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // English Lyrics
          if (line['line_text'] != null)
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.blue.shade50,
                borderRadius: BorderRadius.circular(8),
                border: Border.left(color: Colors.blue.shade400, width: 4),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'English:',
                    style: TextStyle(
                      fontSize: 11,
                      color: Colors.grey[700],
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    line['line_text'] ?? '',
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  if (line['line_meaning'] != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Text(
                        'Meaning: ${line['line_meaning']}',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey[600],
                          fontStyle: FontStyle.italic,
                        ),
                      ),
                    ),
                ],
              ),
            ),

          // Hindi Translation
          if (line['hindi_line_text'] != null &&
              line['hindi_line_text'].isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.orange.shade50,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.left(color: Colors.orange.shade400, width: 4),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Hindi:',
                      style: TextStyle(
                        fontSize: 11,
                        color: Colors.grey[700],
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      line['hindi_line_text'] ?? '',
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    if (line['hindi_line_meaning'] != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Text(
                          'अर्थ: ${line['hindi_line_meaning']}',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey[600],
                            fontStyle: FontStyle.italic,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _metaTag(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.blue.shade200),
      ),
      child: Text(text, style: const TextStyle(fontSize: 12)),
    );
  }
}
