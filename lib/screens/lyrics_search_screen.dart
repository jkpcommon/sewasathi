import 'package:flutter/material.dart';
import '../models/kirtan_model.dart';
import '../services/kirtan_service.dart';
import 'full_lyrics_detail_screen.dart';
import 'admin_kirtan_sync_screen.dart';

class LyricsSearchScreen extends StatefulWidget {
  const LyricsSearchScreen({super.key});

  @override
  State<LyricsSearchScreen> createState() => _LyricsSearchScreenState();
}

class _LyricsSearchScreenState extends State<LyricsSearchScreen> {
  final TextEditingController _searchController = TextEditingController();
  List<KirtanRecord> _allKirtans = [];
  List<KirtanRecord> _searchResults = [];
  bool _isLoadingKirtans = true;
  String _currentQuery = '';

  @override
  void initState() {
    super.initState();
    _loadKirtans();
  }

  Future<void> _loadKirtans() async {
    try {
      final titles = await KirtanService.fetchKirtanTitles();
      // Convert KirtanTitle to KirtanRecord for compatibility
      final kirtans =
          titles
              .map(
                (title) => KirtanRecord(
                  sankirtanCode: title.kirtanCode,
                  keertanCode: title.kirtanCode,
                  kirtanName: title.kirtanTitle,
                  keertanTitleTranslated:
                      title.kirtanTitle, // Using same title for now
                  kirtanNumber: '',
                  pageNumber: '',
                  lineText: '',
                  bookName: '',
                  madhuri: '',
                ),
              )
              .toList();

      setState(() {
        _allKirtans = kirtans;
        _searchResults = [];
        _isLoadingKirtans = false;
      });
    } catch (e) {
      setState(() => _isLoadingKirtans = false);
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error loading kirtans: $e')));
      }
    }
  }

  void _searchKirtans(String query) {
    setState(() => _currentQuery = query.toLowerCase());

    if (query.isEmpty) {
      setState(() => _searchResults = []);
      return;
    }

    final results =
        _allKirtans
            .where(
              (kirtan) =>
                  kirtan.kirtanName.toLowerCase().contains(_currentQuery) ||
                  kirtan.keertanTitleTranslated.toLowerCase().contains(
                    _currentQuery,
                  ) ||
                  kirtan.keertanCode.toLowerCase().contains(_currentQuery),
            )
            .toList();

    setState(() => _searchResults = results);
  }

  String _cleanBackslashes(String text) {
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
        title: const Text('Search Lyrics'),
        backgroundColor: Colors.deepPurple,
        actions: [
          IconButton(
            icon: const Icon(Icons.sync, color: Colors.white),
            tooltip: 'Sync Kirtans',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const AdminKirtanSyncScreen(),
                ),
              );
            },
          ),
        ],
      ),
      body: Column(
        children: [
          // Search Field
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: TextField(
              controller: _searchController,
              onChanged: _searchKirtans,
              decoration: InputDecoration(
                hintText: 'Search by title or artist...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon:
                    _searchController.text.isNotEmpty
                        ? IconButton(
                          icon: const Icon(Icons.clear),
                          onPressed: () {
                            _searchController.clear();
                            _searchKirtans('');
                          },
                        )
                        : null,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            ),
          ),
          // Results Count
          if (_currentQuery.isNotEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0),
              child: Text(
                'Found ${_searchResults.length} result${_searchResults.length != 1 ? 's' : ''}',
                style: const TextStyle(color: Colors.grey),
              ),
            ),
          // Search Results List
          Expanded(
            child:
                _isLoadingKirtans
                    ? const Center(child: CircularProgressIndicator())
                    : _currentQuery.isEmpty
                    ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.music_note,
                            size: 64,
                            color: Colors.grey[300],
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'Search for a kirtan by title or artist',
                            style: TextStyle(
                              fontSize: 16,
                              color: Colors.grey[600],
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
                            Icons.search_off,
                            size: 64,
                            color: Colors.grey[300],
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'No lyrics found for "$_currentQuery"',
                            style: TextStyle(
                              fontSize: 16,
                              color: Colors.grey[600],
                            ),
                          ),
                        ],
                      ),
                    )
                    : ListView.builder(
                      itemCount: _searchResults.length,
                      itemBuilder: (context, index) {
                        final kirtan = _searchResults[index];
                        return _buildKirtanCard(kirtan);
                      },
                    ),
          ),
        ],
      ),
    );
  }

  Widget _buildKirtanCard(KirtanRecord kirtan) {
    return GestureDetector(
      onTap: () => _showLyricsDetail(kirtan),
      child: Card(
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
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
                      kirtan.keertanCode,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: Colors.blue.shade800,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  // Title
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _cleanBackslashes(kirtan.kirtanName),
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 14,
                            color: Colors.black87,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        if (kirtan.keertanTitleTranslated.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: Text(
                              _cleanBackslashes(kirtan.keertanTitleTranslated),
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
              const SizedBox(height: 8),
              // Details Row: Artist and Duration
              Row(
                children: [
                  if (kirtan.madhuri.isNotEmpty)
                    Expanded(
                      child: Row(
                        children: [
                          Icon(
                            Icons.person,
                            size: 14,
                            color: Colors.grey.shade600,
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              _cleanBackslashes(kirtan.madhuri),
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
                  if (kirtan.pageNumber.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(left: 8),
                      child: Row(
                        children: [
                          Icon(
                            Icons.description,
                            size: 14,
                            color: Colors.grey.shade600,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            'Pg ${kirtan.pageNumber}',
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.grey.shade700,
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _showLyricsDetail(KirtanRecord kirtan) async {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder:
            (context) => FullLyricsDetailScreen(
              kirtanCode: kirtan.keertanCode,
              kirtanTitle: kirtan.kirtanName,
            ),
      ),
    );
  }

