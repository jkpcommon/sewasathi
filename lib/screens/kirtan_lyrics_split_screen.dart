import 'package:flutter/material.dart';
import '../models/kirtan_lyrics_api_model.dart';
import '../services/kirtan_service.dart';

class KirtanLyricsSplitScreen extends StatefulWidget {
  const KirtanLyricsSplitScreen({super.key});

  @override
  State<KirtanLyricsSplitScreen> createState() =>
      _KirtanLyricsSplitScreenState();
}

class _KirtanLyricsSplitScreenState extends State<KirtanLyricsSplitScreen> {
  // Kirtan Search
  late TextEditingController _searchController;
  List<KirtanLyricsAPI> _allKirtansAPI = [];
  List<KirtanLyricsAPI> _filteredKirtansAPI = [];
  bool _isLoadingKirtans = true;
  final bool _useAPI = true; // Toggle between API and CSV

  // Selected kirtan
  KirtanLyricsAPI? _selectedKirtanAPI;
  bool _loadingFullLyrics = false;
  String? _fullLyricsError;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController();
    _loadKirtans();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadKirtans() async {
    try {
      final kirtans = await KirtanService.fetchKirtanLyricsFromAPI();
      setState(() {
        _allKirtansAPI = kirtans;
        _filteredKirtansAPI = kirtans;
        _isLoadingKirtans = false;
      });
    } catch (e) {
      print('Error loading kirtans from API: $e');
      setState(() {
        _isLoadingKirtans = false;
      });
    }
  }

  void _filterKirtans(String query) {
    setState(() {
      if (query.isEmpty) {
        _filteredKirtansAPI = _allKirtansAPI;
      } else {
        final lowerQuery = query.toLowerCase();
        _filteredKirtansAPI =
            _allKirtansAPI
                .where(
                  (kirtan) =>
                      kirtan.kirtanTitle.toLowerCase().contains(lowerQuery) ||
                      (kirtan.kirtanTitleTranslated?.toLowerCase().contains(
                            lowerQuery,
                          ) ??
                          false) ||
                      (kirtan.madhuri_name?.toLowerCase().contains(
                            lowerQuery,
                          ) ??
                          false),
                )
                .toList();
      }
    });
  }

  Future<void> _fetchFullLyrics() async {
    if (_selectedKirtanAPI == null || _selectedKirtanAPI!.kiertanId <= 0) {
      return;
    }

    setState(() {
      _loadingFullLyrics = true;
      _fullLyricsError = null;
    });

    try {
      // Fetch full lyrics from local API using kirtanId
      final fullLyricsData = await KirtanService.getKirtanLyricsById(
        _selectedKirtanAPI!.kiertanId,
      );

      if (fullLyricsData != null) {
        setState(() {
          _selectedKirtanAPI!.kirtanLyrics = fullLyricsData.kirtanLyrics ?? '';
          _loadingFullLyrics = false;
        });
      } else {
        setState(() {
          _fullLyricsError = 'No lyrics found in database';
          _loadingFullLyrics = false;
        });
      }
    } catch (e) {
      setState(() {
        _fullLyricsError = 'Error: ${e.toString()}';
        _loadingFullLyrics = false;
      });
    }
  }

  void _selectKirtan(KirtanLyricsAPI kirtan) {
    setState(() {
      _selectedKirtanAPI = kirtan;
    });
    // Auto-fetch full lyrics when kirtan is selected
    _fetchFullLyrics();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('📚 Kirtan Search & Display Lyrics'),
        backgroundColor: Colors.blue,
        centerTitle: true,
        elevation: 2,
      ),
      body: Row(
        children: [
          // Left side - Kirtan Search
          Expanded(flex: 1, child: _buildSearchPanel()),
          // Divider
          VerticalDivider(width: 1, color: Colors.grey.shade300),
          // Right side - Lyrics Detail
          Expanded(flex: 1, child: _buildLyricsPanel()),
        ],
      ),
    );
  }

  Widget _buildSearchPanel() {
    return Column(
      children: [
        // Search input
        Padding(
          padding: const EdgeInsets.all(12),
          child: TextField(
            controller: _searchController,
            onChanged: _filterKirtans,
            decoration: InputDecoration(
              hintText: 'Search kirtan by name, book...',
              prefixIcon: const Icon(Icons.search),
              suffixIcon:
                  _searchController.text.isNotEmpty
                      ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchController.clear();
                          _filterKirtans('');
                        },
                      )
                      : null,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
              ),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 8,
              ),
            ),
          ),
        ),
        // Results count
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Align(
            alignment: Alignment.centerLeft,
            child: Text(
              'Results: ${_filteredKirtansAPI.length} / ${_allKirtansAPI.length}',
              style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
            ),
          ),
        ),
        const SizedBox(height: 8),
        // Kirtan list
        Expanded(
          child:
              _isLoadingKirtans
                  ? const Center(child: CircularProgressIndicator())
                  : _filteredKirtansAPI.isEmpty
                  ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.music_note, size: 48, color: Colors.grey),
                        const SizedBox(height: 16),
                        const Text('No kirtans found'),
                      ],
                    ),
                  )
                  : ListView.builder(
                    itemCount: _filteredKirtansAPI.length,
                    itemBuilder: (context, index) {
                      final kirtan = _filteredKirtansAPI[index];
                      final isSelected =
                          _selectedKirtanAPI?.kirtanCode == kirtan.kirtanCode;
                      return Card(
                        margin: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        elevation: isSelected ? 2 : 0,
                        color: isSelected ? Colors.blue.shade50 : Colors.white,
                        child: ListTile(
                          onTap: () => _selectKirtan(kirtan),
                          selected: isSelected,
                          selectedTileColor: Colors.blue.shade100,
                          title: Text(
                            kirtan.kirtanTitle,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight:
                                  isSelected
                                      ? FontWeight.bold
                                      : FontWeight.normal,
                              color: isSelected ? Colors.blue : Colors.black,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (kirtan.madhuri_name != null &&
                                  kirtan.madhuri_name!.isNotEmpty)
                                Text(
                                  '🎵 ${kirtan.madhuri_name}',
                                  style: const TextStyle(fontSize: 11),
                                ),
                              if (kirtan.kirtanTitleTranslated != null &&
                                  kirtan.kirtanTitleTranslated!.isNotEmpty)
                                Text(
                                  '${kirtan.kirtanTitleTranslated}',
                                  style: const TextStyle(
                                    fontSize: 10,
                                    fontStyle: FontStyle.italic,
                                  ),
                                ),
                            ],
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                        ),
                      );
                    },
                  ),
        ),
      ],
    );
  }

  Widget _buildLyricsPanel() {
    if (_selectedKirtanAPI == null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.arrow_back, size: 48, color: Colors.grey),
            const SizedBox(height: 16),
            const Text('👈 Select a kirtan from the list'),
          ],
        ),
      );
    }

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Kirtan info card
          Container(
            padding: const EdgeInsets.all(12),
            margin: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.blue.shade50,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: Colors.blue.shade200),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _selectedKirtanAPI!.kirtanTitle,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: Colors.blue,
                  ),
                ),
                if (_selectedKirtanAPI!.kirtanTitleTranslated != null &&
                    _selectedKirtanAPI!.kirtanTitleTranslated!.isNotEmpty)
                  Text(
                    _selectedKirtanAPI!.kirtanTitleTranslated!,
                    style: const TextStyle(fontSize: 12, color: Colors.purple),
                  ),
                const SizedBox(height: 8),
                if (_selectedKirtanAPI!.madhuri_name != null &&
                    _selectedKirtanAPI!.madhuri_name!.isNotEmpty)
                  Text(
                    'Madhuri: ${_selectedKirtanAPI!.madhuri_name!}',
                    style: const TextStyle(fontSize: 11),
                  ),
                if (_selectedKirtanAPI!.pgNumber != null)
                  Text(
                    'Kirtan Code: ${_selectedKirtanAPI!.kirtanCode}',
                    style: const TextStyle(fontSize: 11),
                  ),
                if (_selectedKirtanAPI!.padNumber != null)
                  Text(
                    'Pad: ${_selectedKirtanAPI!.padNumber}',
                    style: const TextStyle(fontSize: 11),
                  ),
              ],
            ),
          ),
          // Lyrics Display Section
          if (_loadingFullLyrics)
            Padding(
              padding: const EdgeInsets.all(12),
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.blue.shade50,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.blue.shade200),
                ),
                child: Column(
                  children: const [
                    CircularProgressIndicator(),
                    SizedBox(height: 12),
                    Text('Fetching full lyrics...'),
                  ],
                ),
              ),
            )
          else if (_fullLyricsError != null)
            Padding(
              padding: const EdgeInsets.all(12),
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.amber.shade50,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.amber.shade300),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.info_outline, color: Colors.amber.shade700),
                        const SizedBox(width: 8),
                        const Expanded(
                          child: Text(
                            'No lyrics available',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: Colors.orange,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _fullLyricsError!,
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.orange.shade700,
                      ),
                    ),
                  ],
                ),
              ),
            )
          else if (_selectedKirtanAPI != null &&
              (_selectedKirtanAPI!.kirtanLyrics ?? '').isNotEmpty)
            Padding(
              padding: const EdgeInsets.all(12),
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.green.shade50,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.green.shade300, width: 2),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Title
                    Text(
                      _selectedKirtanAPI!.kirtanTitle,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: Colors.green,
                      ),
                    ),
                    const SizedBox(height: 12),
                    // Lyrics Text
                    SelectableText(
                      _selectedKirtanAPI!.kirtanLyrics ?? 'No lyrics',
                      style: const TextStyle(
                        fontSize: 13,
                        height: 1.8,
                        color: Colors.black87,
                      ),
                    ),
                  ],
                ),
              ),
            )
          else
            Padding(
              padding: const EdgeInsets.all(12),
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.grey.shade100,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Center(
                  child: Text('Select a kirtan to fetch lyrics automatically'),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
