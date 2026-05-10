import 'dart:async';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:io';
import '../models/kirtan_model.dart';
import '../services/kirtan_service.dart';

class AdvancedKirtanSearchScreen extends StatefulWidget {
  final Widget? extraButton;
  const AdvancedKirtanSearchScreen({super.key, this.extraButton});

  @override
  State<AdvancedKirtanSearchScreen> createState() =>
      _AdvancedKirtanSearchScreenState();
}

class _AdvancedKirtanSearchScreenState
    extends State<AdvancedKirtanSearchScreen> {
  // Sets for dropdown options
  final Set<String> _editorStatusSet = {};
  final Set<String> _singerSet = {};
  final Set<String> _editorsSet = {};
  final Set<String> _kirtanNameSet = {};
  final Set<String> _videoIdSet = {};

  // Recorded Kirtan Filters
  String _recordedEditorStatus = '';
  String _recordedSinger = '';
  String _recordedSearch = '';

  // Search & Filter State
  late TextEditingController _searchController;
  late TextEditingController _pageNumberController;
  late TextEditingController _kirtanNumberController;
  String _unrecordedSearch = '';
  Timer? _debounce;

  // Data Lists
  List<KirtanRecord> _allKirtans = [];
  List<KirtanRecord> _filteredKirtans = [];
  List<Map<String, String>> _recordedKirtans = [];
  List<KirtanRecord> _unrecordedKirtans = [];

  // UI State
  bool _isLoading = true;
  bool _showAdvancedFilters = false;
  bool _showingRecorded = false;
  bool _showingUnrecorded = false;
  String _selectedBook = '';
  String _selectedMadhuri = '';

  static const List<String> BOOKS = [
    'Prem Ras Madira',
    'Braj Ras Madhuri Vol 1',
    'Braj Ras Madhuri Vol 2',
    'Braj Ras Madhuri Vol 3',
    'Bhakti Shatak',
    'Yugal Shatak',
    'Yugal Madhuri',
    'Yugal Ras',
    'Radha Govind Geet',
    'Shyama Shyam Geet',
  ];

  static const List<String> MADHURI_NAMES = [
    'Aarti Madhuri',
    'Sadguru Madhuri',
    'Siddhant Madhuri',
    'Dainya Madhuri',
    'Virah Madhuri',
    'Mahasakhi Madhuri',
    'Hori Madhuri',
    'Milan Madhuri',
    'Prakirna Madhuri',
    'Rasiya Madhuri',
    'Nikunj Madhuri',
    'Shri Radha Madhuri',
    'Shri Krishna Madhuri',
    'Shri Krishna Baal Leela Madhuri',
    'Shri Radha Baal Leela Madhuri',
    'Leela Madhuri',
    'Prem Madhuri',
    'Dham Madhuri',
    'Murli Madhuri',
  ];

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController();
    _pageNumberController = TextEditingController();
    _kirtanNumberController = TextEditingController();
    _loadKirtans();
  }

  String _cleanBackslashes(String text) {
    return text.replaceAll('\\', '');
  }

  @override
  void dispose() {
    _searchController.dispose();
    _pageNumberController.dispose();
    _kirtanNumberController.dispose();
    _debounce?.cancel();
    super.dispose();
  }

  // --- Data Loading Logic ---

  Future<void> _loadKirtans() async {
    setState(() => _isLoading = true);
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
                  keertanTitleTranslated: title.kirtanTitle,
                  kirtanNumber: '',
                  pageNumber: '',
                  lineText: '',
                  bookName: '',
                  madhuri: '',
                ),
              )
              .toList();

      if (!mounted) return;
      setState(() {
        _allKirtans = kirtans;
        _filteredKirtans = kirtans;
        _showingRecorded = false;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
    }
  }

  Future<void> _loadRecordedKirtans() async {
    setState(() {
      _isLoading = true;
      _showingRecorded = true;
    });

    try {
      final url =
          'https://docs.google.com/spreadsheets/d/1AhYnAWwIUjUKtTsbDhpPDz20EpVHNLwVadD7S4sWA_0/export?format=csv&gid=649888389';
      final response = await http.get(Uri.parse(url));

      String csvBody = '';
      if (response.statusCode == 200) {
        csvBody = response.body;
      } else {
        final file = File(r'E:\Software Development\KN_Manager\videos.csv');
        if (await file.exists()) {
          csvBody = await file.readAsString();
        }
      }

      if (csvBody.isNotEmpty) {
        final lines = csvBody.split(RegExp(r'\r?\n'));
        final List<Map<String, String>> records = [];

        for (int i = 1; i < lines.length; i++) {
          final line = lines[i].trim();
          if (line.isEmpty) continue;
          final fields = _parseCSVLine(line);
          if (fields.length < 10) continue;

          final record = {
            'editors': fields[0],
            'videoId': fields[1],
            'date': fields[2],
            'kirtanName': fields[3],
            'location': fields[4],
            'singerName': fields[5],
            'editorStatus': fields[7],
            'sankirtanCode': fields[9],
          };
          records.add(record);
          _editorsSet.add(record['editors']!);
          _videoIdSet.add(record['videoId']!);
          _kirtanNameSet.add(record['kirtanName']!);
          _singerSet.add(record['singerName']!);
          _editorStatusSet.add(record['editorStatus']!);
        }

        setState(() {
          _recordedKirtans = records;
          _isLoading = false;
          _cleanSets();
        });
      }
    } catch (e) {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _loadUnrecordedKirtans() async {
    setState(() {
      _isLoading = true;
      _showingUnrecorded = true;
      _showingRecorded = false;
    });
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
                  keertanTitleTranslated: title.kirtanTitle,
                  kirtanNumber: '',
                  pageNumber: '',
                  lineText: '',
                  bookName: '',
                  madhuri: '',
                ),
              )
              .toList();
      final url =
          'https://docs.google.com/spreadsheets/d/1AhYnAWwIUjUKtTsbDhpPDz20EpVHNLwVadD7S4sWA_0/export?format=csv&gid=649888389';
      final response = await http.get(Uri.parse(url));
      String csvBody = '';
      if (response.statusCode == 200) {
        csvBody = response.body;
      } else {
        final file = File(r'E:\Software Development\KN_Manager\videos.csv');
        if (await file.exists()) {
          csvBody = await file.readAsString();
        }
      }
      Set<String> recordedCodes = {};
      if (csvBody.isNotEmpty) {
        final lines = csvBody.split(RegExp(r'\r?\n'));
        for (int i = 1; i < lines.length; i++) {
          final line = lines[i].trim();
          if (line.isEmpty) continue;
          final fields = _parseCSVLine(line);
          if (fields.length < 10) continue;
          // Extract value from Field J (formula result), trim and lowercase
          final code = fields[9].trim().toLowerCase();
          if (code.isNotEmpty) recordedCodes.add(code);
        }
      }
      final unrecorded =
          kirtans.where((k) {
            final code = (k.keertanCode ?? '').trim().toLowerCase();
            return !recordedCodes.contains(code) && code.isNotEmpty;
          }).toList();
      setState(() {
        _unrecordedKirtans = unrecorded;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
    }
  }

  void _cleanSets() {
    _editorsSet.removeWhere((e) => e.isEmpty);
    _videoIdSet.removeWhere((e) => e.isEmpty);
    _kirtanNameSet.removeWhere((e) => e.isEmpty);
    _singerSet.removeWhere((e) => e.isEmpty);
    _editorStatusSet.removeWhere((e) => e.isEmpty);
  }

  // --- Filtering Logic ---

  void _applyFilters() {
    setState(() {
      _filteredKirtans =
          _allKirtans.where((kirtan) {
            return kirtan.matchesAdvancedFilters(
              searchQuery: _searchController.text,
              bookName: _selectedBook,
              pageNumber: _pageNumberController.text,
              madhuri: _selectedMadhuri,
              kirtanNumber: _kirtanNumberController.text,
            );
          }).toList();
    });
  }

  void _onFilterChanged() {
    if (_debounce?.isActive ?? false) _debounce!.cancel();
    _debounce = Timer(const Duration(milliseconds: 300), () {
      if (mounted) _applyFilters();
    });
  }

  void _clearFilters() {
    setState(() {
      _searchController.clear();
      _pageNumberController.clear();
      _kirtanNumberController.clear();
      _selectedBook = '';
      _selectedMadhuri = '';
      _filteredKirtans = _allKirtans;
    });
  }

  List<Map<String, String>> get _filteredRecordedKirtans {
    return _recordedKirtans.where((r) {
      bool match(String? val, String filter) =>
          filter.isEmpty ||
          (val?.toLowerCase().contains(filter.toLowerCase()) ?? false);

      // Main search box: match any field
      bool mainSearchMatch =
          _recordedSearch.isEmpty ||
          [
            r['kirtanName'],
            r['videoId'],
            r['location'],
            r['editors'],
            r['date'],
            r['singerName'],
            r['editorStatus'],
            r['sankirtanCode'],
          ].any(
            (val) =>
                val != null &&
                val.toLowerCase().contains(_recordedSearch.toLowerCase()),
          );

      return mainSearchMatch &&
          match(r['editorStatus'], _recordedEditorStatus) &&
          match(r['singerName'], _recordedSinger);
    }).toList();
  }

  // --- UI Build Methods ---

  @override
  Widget build(BuildContext context) {
    int currentCount =
        _showingRecorded
            ? _filteredRecordedKirtans.length
            : _showingUnrecorded
            ? _unrecordedKirtans.length
            : _filteredKirtans.length;
    int totalCount =
        _showingRecorded
            ? _recordedKirtans.length
            : _showingUnrecorded
            ? _unrecordedKirtans.length
            : _allKirtans.length;

    return Scaffold(
      backgroundColor: Colors.white,
      body:
          _isLoading
              ? const Center(child: CircularProgressIndicator())
              : Column(
                children: [
                  _buildTopBar(currentCount, totalCount),
                  if (!_showingRecorded && !_showingUnrecorded)
                    _buildFilterPanel(),
                  Expanded(
                    child:
                        _showingRecorded
                            ? (_recordedKirtans.isEmpty
                                ? _buildEmptyState()
                                : _buildRecordedList())
                            : _showingUnrecorded
                            ? (_unrecordedKirtans.isEmpty
                                ? _buildEmptyState()
                                : _buildUnrecordedList())
                            : (_filteredKirtans.isEmpty
                                ? _buildEmptyState()
                                : _buildKirtanList()),
                  ),
                ],
              ),
    );
  }

  Widget _buildTopBar(int current, int total) {
    return Padding(
      padding: const EdgeInsets.all(8.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              ElevatedButton.icon(
                icon: Icon(
                  _showingRecorded ? Icons.search : Icons.video_library,
                ),
                label: Text(
                  _showingRecorded ? 'Back to Search' : 'Recorded Kirtan',
                ),
                onPressed:
                    _showingRecorded ? _loadKirtans : _loadRecordedKirtans,
                style: ElevatedButton.styleFrom(
                  backgroundColor:
                      _showingRecorded ? Colors.blueGrey : Colors.blue,
                  foregroundColor: Colors.white,
                ),
              ),
              const SizedBox(width: 8),
              ElevatedButton.icon(
                icon: const Icon(Icons.library_music),
                label: const Text('Unrecorded Kirtan'),
                onPressed:
                    _showingUnrecorded ? _loadKirtans : _loadUnrecordedKirtans,
                style: ElevatedButton.styleFrom(
                  backgroundColor:
                      _showingUnrecorded ? Colors.blueGrey : Colors.deepPurple,
                  foregroundColor: Colors.white,
                ),
              ),
            ],
          ),
          Text(
            '${_showingRecorded
                ? "Videos"
                : _showingUnrecorded
                ? "Unrecorded"
                : "Results"}: $current / $total',
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 13,
              color: Colors.blueGrey,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildKirtanList() {
    return ListView.builder(
      padding: const EdgeInsets.symmetric(vertical: 4),
      itemCount: _filteredKirtans.length,
      itemBuilder:
          (context, index) => _buildKirtanCard(_filteredKirtans[index]),
    );
  }

  Widget _buildRecordedList() {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          child: Column(
            children: [
              TextField(
                decoration: const InputDecoration(
                  labelText: 'Search recorded kirtans',
                  border: OutlineInputBorder(),
                  isDense: true,
                  contentPadding: EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 10,
                  ),
                ),
                onChanged: (val) => setState(() => _recordedSearch = val),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: _buildEditableDropdown(
                      'Singer',
                      _recordedSinger,
                      _singerSet,
                      (val) => setState(() => _recordedSinger = val),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _buildEditableDropdown(
                      'Editor Status',
                      _recordedEditorStatus,
                      _editorStatusSet,
                      (val) => setState(() => _recordedEditorStatus = val),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.symmetric(vertical: 4),
            itemCount: _filteredRecordedKirtans.length,
            itemBuilder:
                (context, index) =>
                    _buildRecordedKirtanCard(_filteredRecordedKirtans[index]),
          ),
        ),
      ],
    );
  }

  Widget _buildEditableDropdown(
    String label,
    String value,
    Set<String> options,
    ValueChanged<String> onChanged,
  ) {
    return Autocomplete<String>(
      optionsBuilder: (TextEditingValue textEditingValue) {
        if (textEditingValue.text == '') return options;
        return options.where(
          (String option) => option.toLowerCase().contains(
            textEditingValue.text.toLowerCase(),
          ),
        );
      },
      onSelected: onChanged,
      fieldViewBuilder: (context, controller, focusNode, onFieldSubmitted) {
        if (controller.text != value) {
          controller.text = value;
        }
        return TextField(
          controller: controller,
          focusNode: focusNode,
          onChanged: onChanged,
          decoration: InputDecoration(
            labelText: label,
            border: const OutlineInputBorder(),
            isDense: true,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 8,
              vertical: 10,
            ),
          ),
        );
      },
    );
  }

  // --- Sub-widgets and Helpers ---

  Widget _buildRecordedKirtanCard(Map<String, String> r) {
    String kirtanName = r['kirtanName'] ?? '';
    List<String> words = kirtanName.split(' ');
    String displayTitle =
        words.length > 8 ? '${words.sublist(0, 8).join(' ')}...' : kirtanName;

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: BorderSide(color: Colors.grey.shade200),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${_cleanBackslashes(r['videoId'] ?? '')} - ${_cleanBackslashes(displayTitle)}',
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                color: Colors.indigo,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Date: ${_cleanBackslashes(r['date'] ?? '')} | Singer: ${_cleanBackslashes(r['singerName'] ?? '')}',
              style: const TextStyle(fontSize: 12),
            ),
            Text(
              'Loc: ${_cleanBackslashes(r['location'] ?? '')} | Status: ${_cleanBackslashes(r['editorStatus'] ?? '')}',
              style: const TextStyle(fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildKirtanCard(KirtanRecord kirtan) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: BorderSide(color: Colors.grey.shade200),
      ),
      child: ListTile(
        onTap: () {
          // Navigation to lyrics detail removed - use FullLyricsSearchScreen instead
        },
        title: Text(
          _cleanBackslashes(kirtan.kirtanName),
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.bold,
            color: Color(0xFF1565C0),
          ),
        ),
        subtitle: Row(
          children: [
            _infoBadge(
              Icons.menu_book,
              _cleanBackslashes(kirtan.bookName),
              Colors.cyan.shade800,
            ),
            const SizedBox(width: 5),
            _infoBadge(
              Icons.tag,
              'K: ${kirtan.kirtanNumber}',
              Colors.orange.shade800,
            ),
          ],
        ),
      ),
    );
  }

  Widget _infoBadge(IconData icon, String text, Color color) {
    final cleanedText = _cleanBackslashes(text);
    if (cleanedText.isEmpty || cleanedText == "null") {
      return const SizedBox.shrink();
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Row(
        children: [
          Icon(icon, size: 10, color: color),
          const SizedBox(width: 3),
          Text(
            cleanedText,
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterPanel() {
    return Container(
      color: Colors.blue.shade50,
      padding: const EdgeInsets.all(12),
      child: Column(
        children: [
          if (_showAdvancedFilters) ...[
            Row(
              children: [
                Expanded(
                  child: _buildInput(
                    _kirtanNumberController,
                    'Kirtan #',
                    Icons.tag,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _buildInput(
                    _pageNumberController,
                    'Page #',
                    Icons.format_list_numbered,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            _buildDropdown('Book Name', Icons.book, BOOKS, _selectedBook, (
              val,
            ) {
              setState(() => _selectedBook = val ?? '');
              _applyFilters();
            }),
            const SizedBox(height: 8),
          ],
          TextField(
            controller: _searchController,
            onChanged: (_) => _onFilterChanged(),
            decoration: InputDecoration(
              hintText: 'Search title or code...',
              prefixIcon: const Icon(Icons.search, color: Colors.blue),
              suffixIcon: IconButton(
                icon: Icon(
                  _showAdvancedFilters ? Icons.expand_less : Icons.expand_more,
                  color: Colors.blue,
                ),
                onPressed:
                    () => setState(
                      () => _showAdvancedFilters = !_showAdvancedFilters,
                    ),
              ),
              border: const OutlineInputBorder(),
              filled: true,
              fillColor: Colors.white,
              isDense: true,
            ),
          ),
          if (_showAdvancedFilters) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: _buildDropdown(
                    'Madhuri',
                    Icons.person,
                    MADHURI_NAMES,
                    _selectedMadhuri,
                    (val) {
                      setState(() => _selectedMadhuri = val ?? '');
                      _applyFilters();
                    },
                  ),
                ),
                const SizedBox(width: 8),
                TextButton.icon(
                  onPressed: _clearFilters,
                  icon: const Icon(Icons.refresh, color: Colors.orange),
                  label: const Text(
                    'Clear',
                    style: TextStyle(color: Colors.orange),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildInput(
    TextEditingController controller,
    String label,
    IconData icon,
  ) {
    return TextField(
      controller: controller,
      onChanged: (_) => _onFilterChanged(),
      keyboardType: TextInputType.number,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, size: 18, color: Colors.blue),
        border: const OutlineInputBorder(),
        filled: true,
        fillColor: Colors.white,
        isDense: true,
      ),
    );
  }

  Widget _buildDropdown(
    String label,
    IconData icon,
    List<String> items,
    String currentVal,
    Function(String?) onChanged,
  ) {
    return DropdownButtonFormField<String>(
      initialValue: currentVal.isEmpty ? null : currentVal,
      isExpanded: true,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, size: 18, color: Colors.blue),
        border: const OutlineInputBorder(),
        filled: true,
        fillColor: Colors.white,
        isDense: true,
      ),
      items: [
        const DropdownMenuItem(value: '', child: Text('All')),
        ...items.map(
          (e) => DropdownMenuItem(
            value: e,
            child: Text(e, overflow: TextOverflow.ellipsis),
          ),
        ),
      ],
      onChanged: onChanged,
    );
  }

  List<String> _parseCSVLine(String line) {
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

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.search_off, size: 50, color: Colors.grey.shade300),
          const SizedBox(height: 10),
          Text(
            'No matches found',
            style: TextStyle(color: Colors.grey.shade600),
          ),
        ],
      ),
    );
  }

  Widget _buildUnrecordedList() {
    // Build set of recorded kirtan names for exclusion
    final Set<String> recordedNames =
        _recordedKirtans
            .map((r) => (r['kirtanName'] ?? '').toLowerCase())
            .toSet();
    final filtered =
        _unrecordedKirtans.where((k) {
          if (_unrecordedSearch.isEmpty) {
            // Exclude if name is present in recorded
            return !recordedNames.contains(k.kirtanName.toLowerCase());
          }
          final query = _unrecordedSearch.toLowerCase();
          final nameMatch = k.kirtanName.toLowerCase().contains(query);
          final codeMatch = k.sankirtanCode.toLowerCase().contains(query);
          // Exclude if name is present in recorded
          return (nameMatch || codeMatch) &&
              !recordedNames.contains(k.kirtanName.toLowerCase());
        }).toList();
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          child: TextField(
            decoration: const InputDecoration(
              labelText: 'Search unrecorded kirtans',
              border: OutlineInputBorder(),
              isDense: true,
              contentPadding: EdgeInsets.symmetric(horizontal: 8, vertical: 10),
            ),
            onChanged: (val) => setState(() => _unrecordedSearch = val),
          ),
        ),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.symmetric(vertical: 4),
            itemCount: filtered.length,
            itemBuilder: (context, index) => _buildKirtanCard(filtered[index]),
          ),
        ),
      ],
    );
  }
}
