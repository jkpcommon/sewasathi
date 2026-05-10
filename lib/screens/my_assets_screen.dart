import 'create_asset_screen.dart' as create_asset;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'dart:io' show Platform;
import 'package:shared_preferences/shared_preferences.dart';
import '../models/asset_model.dart';
import '../services/asset_service.dart';
import '../services/auth_service.dart';
import '../widgets/assets_table_view.dart';
import '../utils/platform_utils.dart';

class MyAssetsScreen extends StatefulWidget {
  const MyAssetsScreen({super.key});

  @override
  State<MyAssetsScreen> createState() => _MyAssetsScreenState();
}

class _MyAssetsScreenState extends State<MyAssetsScreen> {
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();
  late FocusNode _keyboardFocusNode;
  String _searchQuery = '';
  String _viewMode =
      'grid'; // 'grid' or 'table' - will be set in initState based on platform

  List<Asset> _allAssets = [];
  List<Asset> _filteredAssets = [];
  String _selectedStatus = 'All';
  String _selectedType = 'All';
  String _selectedEditor = 'All';
  List<String> _allEditors = [];
  int? _selectedAssetId; // Track selected asset
  List tasks = []; // Ensure this is populated from your service if needed

  // Sorting
  String _sortByColumn = 'assetId'; // default sort column
  bool _sortAscending = true; // true = ascending, false = descending

  @override
  void initState() {
    super.initState();
    // Initialize keyboard focus node for shortcuts
    _keyboardFocusNode = FocusNode();
    // Set default view mode based on platform
    if (isDesktopOrWeb()) {
      _viewMode = 'table';
    } else {
      _viewMode = 'grid';
    }
    _loadViewPreference();
    _loadAssets();
    // Request focus after initial frame and after data might load
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _keyboardFocusNode.requestFocus();
      }
    });
    // Also request focus after a small delay to ensure it sticks
    Future.delayed(const Duration(milliseconds: 100)).then((_) {
      if (mounted) {
        _keyboardFocusNode.requestFocus();
      }
    });
  }

  Future<void> _loadViewPreference() async {
    // Only load preference on desktop/web
    if (!isDesktopOrWeb()) return;

    final prefs = await SharedPreferences.getInstance();
    final savedViewMode = prefs.getString('assets_view_mode');
    final savedSortColumn = prefs.getString('assets_sort_column') ?? 'assetId';
    final savedSortAscending = prefs.getBool('assets_sort_ascending') ?? true;

    if (mounted && savedViewMode != null) {
      setState(() {
        _viewMode = savedViewMode;
        _sortByColumn = savedSortColumn;
        _sortAscending = savedSortAscending;
      });
    }
  }

  Future<void> _toggleViewMode() async {
    // Only allow toggle on desktop/web
    if (!isDesktopOrWeb()) return;

    final newMode = _viewMode == 'grid' ? 'table' : 'grid';
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('assets_view_mode', newMode);

    if (mounted) {
      setState(() {
        _viewMode = newMode;
      });
    }
  }

  @override
  void dispose() {
    _searchController.dispose(); // This is the ONLY place to dispose
    _searchFocusNode.dispose();
    _keyboardFocusNode.dispose();
    super.dispose();
  }

  Future<void> _loadAssets() async {
    try {
      final assets = await AssetService.fetchMyAssets();
      final editorsSet = <String>{};
      for (final asset in assets) {
        if (asset.editors != null && asset.editors!.trim().isNotEmpty) {
          asset.editors!
              .split(',')
              .map((e) => e.trim())
              .where((e) => e.isNotEmpty)
              .forEach(editorsSet.add);
        }
      }
      if (!mounted) return;
      setState(() {
        _allAssets = assets;
        _allEditors = ['All', ...editorsSet.toList()..sort()];
        _applyFilters();
      });
    } catch (e) {
      debugPrint("Error loading assets: $e");
    }
  }

  void _applyFilters() {
    setState(() {
      _filteredAssets = _allAssets.where((asset) {
        final matchStatus =
            _selectedStatus == 'All' || asset.assetStatus == _selectedStatus;
        final matchType =
            _selectedType == 'All' || asset.assetType == _selectedType;
        final matchEditor =
            _selectedEditor == 'All' ||
            (asset.editors != null &&
                asset.editors!
                    .split(',')
                    .map((e) => e.trim())
                    .contains(_selectedEditor));

        final query = _searchQuery.trim().toLowerCase();
        final matchSearch =
            query.isEmpty ||
            (asset.assetId?.toString().contains(query) ?? false) ||
            (asset.assetName?.toLowerCase().contains(query) ?? false) ||
            (asset.kirtanName?.toLowerCase().contains(query) ?? false);

        return matchStatus && matchType && matchEditor && matchSearch;
      }).toList();

      // Apply sorting
      _sortAssets();
    });
    // REMOVED: _searchController.dispose() from here.
  }

  void _sortAssets() {
    _filteredAssets.sort((a, b) {
      int comparison = 0;

      switch (_sortByColumn) {
        case 'assetId':
          // Sort numerically for Asset ID
          final idA = int.tryParse(a.assetId?.toString() ?? '0') ?? 0;
          final idB = int.tryParse(b.assetId?.toString() ?? '0') ?? 0;
          comparison = idA.compareTo(idB);
          break;
        case 'assetName':
          comparison = (a.assetName ?? '').compareTo(b.assetName ?? '');
          break;
        case 'owners':
          comparison = (a.editors ?? '').compareTo(b.editors ?? '');
          break;
        case 'status':
          comparison = (a.assetStatus ?? '').compareTo(b.assetStatus ?? '');
          break;
        case 'kirtanName':
          comparison = (a.kirtanName ?? '').compareTo(b.kirtanName ?? '');
          break;
        case 'kirtanCode':
          comparison = (a.kirtanCode ?? '').compareTo(b.kirtanCode ?? '');
          break;
        case 'artist':
          comparison = (a.artist ?? '').compareTo(b.artist ?? '');
          break;
        case 'locations':
          comparison = (a.locations ?? '').compareTo(b.locations ?? '');
          break;
        case 'priority':
          comparison = (a.priority ?? '').compareTo(b.priority ?? '');
          break;
        case 'qcStatus':
          comparison = (a.qcStatus ?? '').compareTo(b.qcStatus ?? '');
          break;
        case 'date':
          final dateA = a.date?.toString() ?? '';
          final dateB = b.date?.toString() ?? '';
          comparison = dateA.compareTo(dateB);
          break;
        case 'assetType':
          comparison = (a.assetType ?? '').compareTo(b.assetType ?? '');
          break;
        case 'taskId':
          // Sort numerically for Task ID
          final taskIdA = int.tryParse(a.taskId?.toString() ?? '0') ?? 0;
          final taskIdB = int.tryParse(b.taskId?.toString() ?? '0') ?? 0;
          comparison = taskIdA.compareTo(taskIdB);
          break;
        case 'createdAt':
          final createdA = a.createdAt?.toString() ?? '';
          final createdB = b.createdAt?.toString() ?? '';
          comparison = createdA.compareTo(createdB);
          break;
        case 'updatedAt':
          final updatedA = a.updatedAt?.toString() ?? '';
          final updatedB = b.updatedAt?.toString() ?? '';
          comparison = updatedA.compareTo(updatedB);
          break;
        case 'publishedStatus':
          comparison = (a.publishedStatus ?? '').compareTo(
            b.publishedStatus ?? '',
          );
          break;
        default:
          comparison = 0;
      }

      return _sortAscending ? comparison : -comparison;
    });
  }

  void _setSortColumn(String column) async {
    final newAscending = _sortByColumn == column ? !_sortAscending : true;

    setState(() {
      _sortByColumn = column;
      _sortAscending = newAscending;
      _sortAssets();
    });

    // Save preference
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('assets_sort_column', column);
    await prefs.setBool('assets_sort_ascending', newAscending);
  }

  Widget _buildSortableHeader(String label, String columnKey) {
    final isActive = _sortByColumn == columnKey;
    return GestureDetector(
      onTap: () => _setSortColumn(columnKey),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: TextStyle(
                fontWeight: isActive ? FontWeight.bold : FontWeight.normal,
                color: isActive ? Colors.blue : Colors.grey[700],
              ),
            ),
            const SizedBox(width: 4),
            Icon(
              isActive
                  ? (_sortAscending ? Icons.arrow_upward : Icons.arrow_downward)
                  : Icons.unfold_more,
              size: 16,
              color: isActive ? Colors.blue : Colors.grey,
            ),
          ],
        ),
      ),
    );
  }

  void _handleKeyEvent(RawKeyEvent event) {
    if (event is RawKeyDownEvent) {
      if (event.isControlPressed &&
          event.logicalKey == LogicalKeyboardKey.keyA) {
        _openCreateAsset();
      } else if (event.logicalKey == LogicalKeyboardKey.f4) {
        _toggleViewMode();
      } else if (event.logicalKey == LogicalKeyboardKey.f5) {
        _loadAssets();
      } else if (event.logicalKey == LogicalKeyboardKey.delete) {
        _deleteSelectedAsset();
      } else if (event.logicalKey == LogicalKeyboardKey.f2) {
        _editSelectedAsset();
      } else if (event.logicalKey == LogicalKeyboardKey.f3) {
        _searchFocusNode.requestFocus();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    Widget scaffold = Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            const Text('My Assets'),
            const SizedBox(width: 16),
            Expanded(
              child: SizedBox(
                height: 38,
                child: TextField(
                  controller: _searchController,
                  focusNode: _searchFocusNode,
                  decoration: InputDecoration(
                    hintText: 'Search assets...',
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: _searchQuery.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear),
                            onPressed: () {
                              _searchController.clear();
                              setState(() {
                                _searchQuery = '';
                                _applyFilters();
                              });
                            },
                          )
                        : null,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                      vertical: 0,
                      horizontal: 12,
                    ),
                  ),
                  onChanged: (value) {
                    _searchQuery = value;
                    _applyFilters();
                  },
                ),
              ),
            ),
          ],
        ),
        actions: [
          if (isDesktopOrWeb())
            Tooltip(
              message: _viewMode == 'grid'
                  ? 'Switch to Table View'
                  : 'Switch to Grid View',
              child: IconButton(
                icon: Icon(
                  _viewMode == 'grid' ? Icons.table_chart : Icons.view_agenda,
                ),
                onPressed: _toggleViewMode,
              ),
            ),
          IconButton(
            onPressed: _openCreateAsset,
            icon: const Icon(Icons.add_box),
          ),
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh',
            onPressed: _loadAssets,
          ),
        ],
      ),
      body: Column(
        children: [
          _buildFilterBar(),
          Expanded(
            child: _filteredAssets.isEmpty
                ? const Center(child: Text('No assets found.'))
                : _viewMode == 'grid'
                ? ListView.builder(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    itemCount: _filteredAssets.length,
                    itemBuilder: (context, index) =>
                        _buildAssetCard(_filteredAssets[index]),
                  )
                : AssetsTableView(
                    assets: _filteredAssets,
                    onRefresh: _loadAssets,
                    onEdit: _openEditAsset,
                    onAddTask: (asset) {
                      final hasTask = tasks.any(
                        (task) =>
                            task.assetId != null &&
                            asset.assetId != null &&
                            task.assetId.toString() == asset.assetId.toString(),
                      );
                      if (hasTask) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                              'Task is already created for this asset.',
                            ),
                            backgroundColor: Colors.orange,
                          ),
                        );
                      } else {
                        _openEditAsset(asset, fromAddTask: true);
                      }
                    },
                    onDelete: _handleDelete,
                    sortByColumn: _sortByColumn,
                    sortAscending: _sortAscending,
                    onSortColumnChanged: _setSortColumn,
                  ),
          ),
        ],
      ),
    );

    // Wrap with keyboard listener for desktop and web shortcuts
    if (kIsWeb ||
        (!kIsWeb &&
            (Platform.isWindows || Platform.isMacOS || Platform.isLinux))) {
      return RawKeyboardListener(
        focusNode: _keyboardFocusNode,
        onKey: _handleKeyEvent,
        child: scaffold,
      );
    } else {
      return scaffold;
    }
  }

  // ... [Keep your _buildAssetCard and _buildFilterBar logic as is] ...

  Widget _buildAssetCard(Asset asset) {
    const Color navyBorder = Color(0xFF1A237E);
    const Color screenBgColor = Color(0xFFF0F2F8);
    final hasTask = tasks.any(
      (task) =>
          task.assetId != null &&
          asset.assetId != null &&
          task.assetId.toString() == asset.assetId.toString(),
    );

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
      elevation: 0,
      color: screenBgColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(6),
        side: const BorderSide(color: navyBorder, width: 0.5),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(8, 3, 4, 2),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 3,
                    vertical: 0,
                  ),
                  decoration: BoxDecoration(
                    border: Border.all(color: navyBorder, width: 0.5),
                    borderRadius: BorderRadius.circular(2),
                    color: Colors.white,
                  ),
                  child: Text(
                    "#${asset.assetId}",
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: navyBorder,
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    asset.kirtanName ?? '',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            const Divider(height: 4, thickness: 0.5, color: Colors.black12),
            Text(
              "Date: ${asset.date != null ? '${asset.date!.year}-${asset.date!.month.toString().padLeft(2, '0')}-${asset.date!.day.toString().padLeft(2, '0')}' : '-'}",
              style: const TextStyle(fontSize: 13, color: Colors.black87),
            ),
            Row(
              children: [
                Expanded(
                  child: Text(
                    "Editors: ${asset.editors ?? '-'} (${asset.assetStatus ?? ''})",
                    style: const TextStyle(fontSize: 13, color: Colors.black87),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.edit, color: Colors.blue, size: 20),
                  onPressed: () => _openEditAsset(asset),
                  constraints: const BoxConstraints(),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 4,
                    vertical: 0,
                  ),
                ),
                IconButton(
                  icon: const Icon(
                    Icons.add_task,
                    color: Colors.green,
                    size: 20,
                  ),
                  onPressed: () {
                    if (hasTask) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'Task is already created for this asset.',
                          ),
                          backgroundColor: Colors.orange,
                        ),
                      );
                    } else {
                      _openEditAsset(asset, fromAddTask: true);
                    }
                  },
                  constraints: const BoxConstraints(),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 4,
                    vertical: 0,
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.delete, color: Colors.red, size: 20),
                  onPressed: () => _handleDelete(asset.assetId.toString()),
                  constraints: const BoxConstraints(),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 4,
                    vertical: 0,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // Filter Bar and Helpers
  Widget _buildFilterBar() {
    final loggedInUser = AuthService.currentUser?['username'];
    final isMyAssets = _selectedEditor == loggedInUser && loggedInUser != null;

    return Container(
      height: 40,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      color: Colors.grey[100],
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: [
          // Toggle button at the beginning
          Row(
            children: [
              Switch(
                value: isMyAssets,
                onChanged: (val) {
                  setState(() {
                    _selectedEditor = (val && loggedInUser != null)
                        ? loggedInUser
                        : 'All';
                    _applyFilters();
                  });
                },
                activeThumbColor: Colors.blue,
              ),
              SizedBox(width: isMyAssets ? 4 : 2),
              Text(
                isMyAssets ? 'My Assets' : 'All Assets',
                style: const TextStyle(fontSize: 11),
              ),
            ],
          ),
          const SizedBox(width: 12),
          _filterChip(
            'Status',
            _selectedStatus,
            _getStatusOptions(),
            (v) => _selectedStatus = v!,
          ),
          const SizedBox(width: 8),
          _filterChip(
            'Type',
            _selectedType,
            _getTypeOptions(),
            (v) => _selectedType = v!,
          ),
          const SizedBox(width: 8),
          _filterChip(
            'Editors',
            _selectedEditor,
            _allEditors,
            (v) => _selectedEditor = v!,
          ),
        ],
      ),
    );
  }

  Widget _filterChip(
    String label,
    String current,
    List<String> opts,
    ValueChanged<String?> onSel,
  ) {
    return PopupMenuButton<String>(
      onSelected: (v) {
        onSel(v);
        _applyFilters();
      },
      itemBuilder: (ctx) =>
          opts.map((o) => PopupMenuItem(value: o, child: Text(o))).toList(),
      child: Chip(
        label: Text("$label: $current", style: const TextStyle(fontSize: 11)),
        visualDensity: VisualDensity.compact,
      ),
    );
  }

  List<String> _getStatusOptions() => [
    'All',
    ..._allAssets.map((a) => a.assetStatus ?? 'N/A').toSet(),
  ];
  List<String> _getTypeOptions() => [
    'All',
    ..._allAssets.map((a) => a.assetType ?? 'N/A').toSet(),
  ];

  void _openCreateAsset() {
    try {
      print('DEBUG: _openCreateAsset clicked');
      Navigator.push(
        context,
        MaterialPageRoute(builder: (c) => create_asset.CreateAssetScreen()),
      ).then((_) => _loadAssets());
      print('DEBUG: Navigation pushed successfully');
    } catch (e) {
      print('ERROR in _openCreateAsset: $e');
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Navigation error: $e')));
    }
  }

  Future<void> _handleDelete(String id) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Asset'),
        content: const Text('Are you sure you want to delete this asset?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await AssetService.deleteAsset(id);
      _loadAssets();
    }
  }

  void _openEditAsset(Asset asset, {bool fromAddTask = false}) {
    print('DEBUG: Opening edit asset screen for asset: ${asset.assetId}');
    try {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (c) => create_asset.CreateAssetScreen(
            asset: asset,
            fromAddTask: fromAddTask,
          ),
        ),
      ).then((_) => _loadAssets());
    } catch (e) {
      print('ERROR in Edit Asset: $e');
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Navigation error: $e')));
    }
  }

  void _editSelectedAsset() {
    if (_selectedAssetId != null) {
      final asset = _allAssets.firstWhere((a) => a.assetId == _selectedAssetId);
      print('DEBUG: Editing asset: ${asset.assetId}');
      try {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (c) => create_asset.CreateAssetScreen(asset: asset),
          ),
        ).then((_) => _loadAssets());
      } catch (e) {
        print('ERROR in Edit Asset: $e');
      }
    }
  }

  void _deleteSelectedAsset() {
    if (_selectedAssetId != null) {
      _handleDelete(_selectedAssetId.toString());
    }
  }
}
