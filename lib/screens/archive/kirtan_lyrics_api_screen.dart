import 'package:flutter/material.dart';
import '../models/kirtan_lyrics_api_model.dart';
import '../services/kirtan_service.dart';
import 'admin_kirtan_sync_screen.dart';

class KirtanLyricsAPIScreen extends StatefulWidget {
  const KirtanLyricsAPIScreen({super.key});

  @override
  State<KirtanLyricsAPIScreen> createState() => _KirtanLyricsAPIScreenState();
}

class _KirtanLyricsAPIScreenState extends State<KirtanLyricsAPIScreen> {
  late Future<List<KirtanLyricsAPI>> _kirtansFuture;
  final TextEditingController _searchController = TextEditingController();
  List<KirtanLyricsAPI> _allKirtans = [];
  List<KirtanLyricsAPI> _filteredKirtans = [];
  bool _isSearching = false;

  @override
  void initState() {
    super.initState();
    _kirtansFuture = KirtanService.fetchKirtanLyricsFromAPI();
    _searchController.addListener(_filterKirtans);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _filterKirtans() {
    final query = _searchController.text.toLowerCase();

    if (query.isEmpty) {
      setState(() {
        _filteredKirtans = _allKirtans;
        _isSearching = false;
      });
      return;
    }

    setState(() {
      _isSearching = true;
      _filteredKirtans =
          _allKirtans.where((kirtan) {
            return kirtan.kirtanTitle.toLowerCase().contains(query) ||
                kirtan.kirtanCode.toLowerCase().contains(query) ||
                (kirtan.madhuri_name?.toLowerCase().contains(query) ?? false) ||
                (kirtan.kirtanTitleTranslated?.toLowerCase().contains(query) ??
                    false);
          }).toList();
    });
  }

  void _searchFromAPI() async {
    final query = _searchController.text;
    if (query.isEmpty) return;

    setState(() => _isSearching = true);
    final results = await KirtanService.searchKirtanLyricsAPI(query);

    setState(() {
      _filteredKirtans = results;
      _isSearching = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Kirtan Lyrics'),
        elevation: 0,
        backgroundColor: Colors.deepOrange,
        actions: [
          IconButton(
            icon: const Icon(Icons.sync),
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
          // Search Bar
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              children: [
                TextField(
                  controller: _searchController,
                  decoration: InputDecoration(
                    hintText: 'Search by title, code, or madhuri name...',
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon:
                        _searchController.text.isNotEmpty
                            ? IconButton(
                              icon: const Icon(Icons.clear),
                              onPressed: () {
                                _searchController.clear();
                                _filterKirtans();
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
              ],
            ),
          ),
          // Kirtans List
          Expanded(
            child: FutureBuilder<List<KirtanLyricsAPI>>(
              future: _kirtansFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (snapshot.hasError) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.error, size: 48, color: Colors.red),
                        const SizedBox(height: 16),
                        Text('Error: ${snapshot.error}'),
                        const SizedBox(height: 16),
                        ElevatedButton(
                          onPressed: () {
                            setState(() {
                              _kirtansFuture =
                                  KirtanService.fetchKirtanLyricsFromAPI();
                            });
                          },
                          child: const Text('Retry'),
                        ),
                      ],
                    ),
                  );
                }

                if (!snapshot.hasData || snapshot.data!.isEmpty) {
                  return const Center(child: Text('No Kirtan Lyrics found'));
                }

                _allKirtans = snapshot.data!;
                if (_searchController.text.isEmpty &&
                    _filteredKirtans.isEmpty) {
                  _filteredKirtans = _allKirtans;
                }

                return ListView.builder(
                  itemCount: _filteredKirtans.length,
                  itemBuilder: (context, index) {
                    final kirtan = _filteredKirtans[index];
                    return _buildKirtanCard(kirtan);
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildKirtanCard(KirtanLyricsAPI kirtan) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      child: ExpansionTile(
        onExpansionChanged: (expanded) async {
          if (expanded && kirtan.kirtanId > 0 && kirtan.kirtanLyrics.isEmpty) {
            // Fetch full lyrics when expanding if not already loaded
            final fullLyrics = await KirtanService.getKirtanLyricsById(
              kirtan.kirtanId,
            );
            if (fullLyrics != null && mounted) {
              setState(() {
                kirtan.kirtanLyrics = fullLyrics.kirtanLyrics;
              });
            }
          }
        },
        title: Text(
          kirtan.kirtanTitle,
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        ),
        subtitle: Text(
          'Code: ${kirtan.kirtanCode}${kirtan.madhuri_name != null ? ' • Madhuri: ${kirtan.madhuri_name}' : ''}',
          style: const TextStyle(fontSize: 12),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (kirtan.kirtanTitleTranslated != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'English Title:',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: Colors.deepOrange,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(kirtan.kirtanTitleTranslated!),
                      ],
                    ),
                  ),
                if (kirtan.kirtanLyrics.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Lyrics:',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: Colors.deepOrange,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          kirtan.kirtanLyrics,
                          style: const TextStyle(height: 1.5),
                        ),
                      ],
                    ),
                  ),
                Row(
                  children: [
                    if (kirtan.madhuri_name != null)
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Madhuri:',
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.grey,
                              ),
                            ),
                            Text(kirtan.madhuri_name!),
                          ],
                        ),
                      ),
                    if (kirtan.pgNumber != null)
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Page:',
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.grey,
                              ),
                            ),
                            Text('${kirtan.pgNumber}'),
                          ],
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
