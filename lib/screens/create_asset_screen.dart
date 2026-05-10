import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/asset_model.dart';
import '../services/user_service.dart';
import '../services/asset_service.dart';
import '../services/kirtan_service.dart';
import '../models/user_model.dart';
import '../models/task_model.dart';
import '../models/keertan_title_model.dart';
import '../services/task_service.dart';
import '../services/auth_service.dart';

class CreateAssetScreen extends StatefulWidget {
  final Asset? asset;
  final String? assetId;
  final bool fromAddTask;
  const CreateAssetScreen({
    super.key,
    this.asset,
    this.assetId,
    this.fromAddTask = false,
  });

  @override
  State<CreateAssetScreen> createState() => _CreateAssetScreenState();
}

class _CreateAssetScreenState extends State<CreateAssetScreen> {
  bool _loadingAssetId = false;
  late Future<List<KirtanTitle>> _kirtanTitlesFuture;
  List<KirtanTitle> _allKirtanTitles = [];
  List<KirtanTitle> _filteredKirtanTitles = [];
  late FocusNode _assetTypeFocusNode;
  late FocusNode _keyboardFocusNode;

  void _fillFormFromAsset(Asset asset) {
    _assetIdController.text = asset.assetId?.toString() ?? '';
    _assetNameController.text = asset.assetName ?? '';
    _kirtanNameController.text = asset.kirtanName ?? '';
    _kirtanCodeController.text = asset.kirtanCode ?? '';
    _remarksController.text = asset.remarks ?? '';
    _taskIdController.text = asset.taskId ?? '';
    _selectedAssetType =
        (asset.assetType != null && _assetTypeOptions.contains(asset.assetType))
        ? asset.assetType
        : null;
    _selectedAssetStatus =
        (asset.assetStatus != null &&
            _assetStatusOptions.contains(asset.assetStatus))
        ? asset.assetStatus
        : null;
    _selectedArtist =
        (asset.artist != null && _artistOptions.contains(asset.artist))
        ? asset.artist
        : null;
    _selectedLocation =
        (asset.locations != null && _locationOptions.contains(asset.locations))
        ? asset.locations
        : null;
    _selectedPriority =
        (asset.priority != null && _priorityOptions.contains(asset.priority))
        ? asset.priority
        : null;
    _selectedQCStatus =
        (asset.qcStatus != null && _qcStatusOptions.contains(asset.qcStatus))
        ? asset.qcStatus
        : null;
    _selectedPublishedStatus =
        (asset.publishedStatus != null &&
            _publishedStatusOptions.contains(asset.publishedStatus))
        ? asset.publishedStatus
        : null;
    _selectedPublishedPlatform =
        (asset.publishedPlatform != null &&
            _publishedPlatformOptions.contains(asset.publishedPlatform))
        ? asset.publishedPlatform
        : null;
    if (asset.date != null) _selectedDate = asset.date!;
    if (asset.editors != null && asset.editors!.isNotEmpty) {
      _editorsList = asset.editors!.split(',');
    }
  }

  Future<void> _initForm() async {
    if (widget.assetId != null) {
      setState(() => _loadingAssetId = true);
      try {
        final asset = await AssetService.fetchAssetById(widget.assetId!);
        if (asset != null) {
          _fillFormFromAsset(asset);
        }
      } catch (e) {
        // Optionally show error
      }
      setState(() => _loadingAssetId = false);
    } else if (widget.asset != null && widget.asset!.assetId != null) {
      _fillFormFromAsset(widget.asset!);
    } else {
      setState(() => _loadingAssetId = true);
      try {
        final nextId = await AssetService.getNextAssetId();
        if (nextId != null) {
          _assetIdController.text = nextId.toString();
        } else {
          _assetIdController.text = '';
        }
      } catch (e) {
        _assetIdController.text = '';
      }
      setState(() => _loadingAssetId = false);
    }
    _fetchUsers();
  }

  @override
  void didUpdateWidget(covariant CreateAssetScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.asset != oldWidget.asset && widget.asset != null) {
      _fillFormFromAsset(widget.asset!);
    }
  }

  @override
  void initState() {
    super.initState();
    _initForm();
    // Initialize keertan titles future
    _kirtanTitlesFuture = KirtanService.fetchKirtanTitles();
    // Add listener for search on kirtan name field
    _kirtanNameController.addListener(_filterKirtanTitles);
    // Initialize focus node for asset type field
    _assetTypeFocusNode = FocusNode();
    // Initialize keyboard focus node for shortcuts
    _keyboardFocusNode = FocusNode();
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

  @override
  void dispose() {
    _kirtanNameController.dispose();
    _kirtanCodeController.dispose();
    _assetTypeFocusNode.dispose();
    _keyboardFocusNode.dispose();
    super.dispose();
  }

  final _formKey = GlobalKey<FormState>();

  // Controllers
  final TextEditingController _assetIdController = TextEditingController();
  final TextEditingController _assetNameController = TextEditingController();
  final TextEditingController _kirtanNameController = TextEditingController();
  final TextEditingController _kirtanCodeController = TextEditingController();
  final TextEditingController _remarksController = TextEditingController();
  final TextEditingController _taskIdController = TextEditingController();

  // Dropdown values
  String? _selectedAssetType;
  String? _selectedAssetStatus;
  String? _selectedEditor;
  String? _selectedArtist;
  String? _selectedLocation;
  String? _selectedPriority;

  // Options for dropdowns
  final List<String> _assetTypeOptions = [
    'speech',
    'Kirtan',
    'General',
    'Images',
    'Audio',
    'AI',
  ];
  final List<String> _assetStatusOptions = [
    'In progress',
    'Completed',
    'Pending',
    'Not Started',
  ];
  final List<String> _artistOptions = [
    'Priyaswari',
    'Sudhaswari',
    'Rasaswari',
    'Suswari',
    'Madhuswari',
    'Parikari didi',
    'VSK didi',
    'Chhoti didi',
    'Majhli didi',
    'Shri Maharaj ji',
    'Chakori didi',
  ];
  final List<String> _locationOptions = [
    'Kirti Mandir',
    'Bhakti Mandir',
    'Prem Mandir',
    'Barsana',
    'Shyama Shyam Dham',
    'Mussoorie',
    'Bhakti Mahal',
    'Bhakti Bhawan',
    'Prem Bhawan',
    'Kusum Sarovar',
    'Prem sarovar',
    'Kripaludham',
    'Vrindavan',
    'Kathmandu Nepal',
  ];
  final List<String> _priorityOptions = ['High', 'Medium', 'Low'];
  final List<String> _qcStatusOptions = ['Pending', 'Approved', 'Rejected'];
  final List<String> _publishedStatusOptions = ['draft', 'ready', 'published'];
  final List<String> _publishedPlatformOptions = [
    'YouTube',
    'Spotify',
    'Kripalunidhi',
    'Others',
  ];

  DateTime _selectedDate = DateTime.now();
  String? _selectedQCStatus;
  String? _selectedPublishedStatus;
  String? _selectedPublishedPlatform;

  // User/editor lists
  List<UserModel> _allUsers = [];
  List<String> _editorsList = [];

  bool _loadingUsers = false;

  Future<void> _fetchUsers() async {
    setState(() => _loadingUsers = true);
    try {
      _allUsers = await UserService.fetchAllUsers();
    } catch (e) {
      _allUsers = [];
    }
    setState(() => _loadingUsers = false);
  }

  void _filterKirtanTitles() {
    final query = _kirtanNameController.text.toLowerCase();
    // If a kirtan is selected (code is filled), don't show dropdown
    if (_kirtanCodeController.text.isNotEmpty) {
      setState(() => _filteredKirtanTitles = []);
      return;
    }

    setState(() {
      if (query.isEmpty) {
        _filteredKirtanTitles = [];
      } else {
        _filteredKirtanTitles = _allKirtanTitles.where((title) {
          return title.kirtanTitle.toLowerCase().contains(query) ||
              title.kirtanCode.toLowerCase().contains(query);
        }).toList();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.asset != null;
    String assetIdLabel = '';
    if (!isEdit && (widget.assetId != null && widget.assetId!.isNotEmpty)) {
      assetIdLabel = ' : ${widget.assetId}';
    } else if (!isEdit && _assetIdController.text.isNotEmpty) {
      assetIdLabel = ' : ${_assetIdController.text}';
    }
    Widget scaffold = Scaffold(
      appBar: AppBar(
        title: Text(isEdit ? 'Edit Asset' : 'Create Asset$assetIdLabel'),
      ),
      body: _loadingUsers
          ? const Center(child: CircularProgressIndicator())
          : Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  _buildTextField(
                    'Asset ID (Auto)',
                    _assetIdController,
                    TextInputType.text,
                  ),
                  _buildTextField(
                    'Asset Name',
                    _assetNameController,
                    TextInputType.text,
                  ),
                  FutureBuilder<List<KirtanTitle>>(
                    future: _kirtanTitlesFuture,
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return const Padding(
                          padding: EdgeInsets.symmetric(vertical: 8),
                          child: SizedBox(
                            height: 60,
                            child: Center(child: CircularProgressIndicator()),
                          ),
                        );
                      }

                      if (snapshot.hasError) {
                        return const Padding(
                          padding: EdgeInsets.symmetric(vertical: 8),
                          child: Text(
                            'Error loading keertan titles',
                            style: TextStyle(color: Colors.red),
                          ),
                        );
                      }

                      if (snapshot.hasData && snapshot.data != null) {
                        _allKirtanTitles = snapshot.data!;
                      }

                      return _buildKirtanTitleSearchable();
                    },
                  ),
                  _buildTextField(
                    'Kirtan Code',
                    _kirtanCodeController,
                    TextInputType.text,
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: DropdownButtonFormField<String>(
                      focusNode: _assetTypeFocusNode,
                      initialValue:
                          (_selectedAssetType != null &&
                              _assetTypeOptions.contains(_selectedAssetType))
                          ? _selectedAssetType
                          : null,
                      decoration: InputDecoration(
                        labelText: 'Asset Type',
                        border: const OutlineInputBorder(),
                      ),
                      items: _assetTypeOptions
                          .map(
                            (opt) =>
                                DropdownMenuItem(value: opt, child: Text(opt)),
                          )
                          .toList(),
                      onChanged: (v) => setState(() => _selectedAssetType = v),
                    ),
                  ),
                  _buildDropdown(
                    'Asset Status',
                    _selectedAssetStatus,
                    _assetStatusOptions,
                    (v) => setState(() => _selectedAssetStatus = v),
                  ),
                  _buildEditorDropdown(),
                  _buildEditorsListBox(),
                  _buildDropdown(
                    'Artist',
                    _selectedArtist,
                    _artistOptions,
                    (v) => setState(() => _selectedArtist = v),
                  ),
                  _buildDropdown(
                    'Location',
                    _selectedLocation,
                    _locationOptions,
                    (v) => setState(() => _selectedLocation = v),
                  ),
                  _buildDatePicker(
                    'Date',
                    _selectedDate,
                    (picked) => setState(() => _selectedDate = picked),
                  ),
                  _buildDropdown(
                    'Priority',
                    _selectedPriority,
                    _priorityOptions,
                    (v) => setState(() => _selectedPriority = v),
                  ),
                  _buildDropdown(
                    'QC Status',
                    _selectedQCStatus,
                    _qcStatusOptions,
                    (v) => setState(() => _selectedQCStatus = v),
                  ),
                  _buildDropdown(
                    'Published Status',
                    _selectedPublishedStatus,
                    _publishedStatusOptions,
                    (v) => setState(() => _selectedPublishedStatus = v),
                  ),
                  _buildDropdown(
                    'Published Platform',
                    _selectedPublishedPlatform,
                    _publishedPlatformOptions,
                    (v) => setState(() => _selectedPublishedPlatform = v),
                  ),
                  _buildTextField(
                    'Kirtan Code',
                    _kirtanCodeController,
                    TextInputType.text,
                  ),
                  _buildTextField(
                    'Remarks',
                    _remarksController,
                    TextInputType.text,
                  ),
                  _buildTextField(
                    'Task ID',
                    _taskIdController,
                    TextInputType.text,
                  ),
                  const SizedBox(height: 24),
                  Row(
                    children: [
                      ElevatedButton(
                        onPressed: widget.fromAddTask && !isEdit
                            ? null
                            : () async {
                                if (!_formKey.currentState!.validate()) {
                                  return;
                                }
                                final assetId = _assetIdController.text.trim();
                                final assetName = _assetNameController.text
                                    .trim();
                                final kirtanName = _kirtanNameController.text
                                    .trim();
                                final kirtanCode = _kirtanCodeController.text
                                    .trim();
                                final remarks = _remarksController.text.trim();
                                final taskId = _taskIdController.text.trim();
                                final assetType = _selectedAssetType ?? '';
                                final assetStatus = _selectedAssetStatus ?? '';
                                final artist = _selectedArtist ?? '';
                                final locations = _selectedLocation ?? '';
                                final priority = _selectedPriority ?? 'Medium';
                                final qcStatus = _selectedQCStatus ?? '';
                                final publishedStatus =
                                    _selectedPublishedStatus ?? '';
                                final publishedPlatform =
                                    _selectedPublishedPlatform ?? '';
                                final date = _selectedDate;
                                // Editors logic
                                String editors;
                                if (_editorsList.isNotEmpty) {
                                  editors = _editorsList.join(',');
                                } else if (_selectedEditor != null &&
                                    _selectedEditor!.isNotEmpty) {
                                  editors = _selectedEditor!;
                                } else {
                                  editors = '';
                                }
                                final asset = Asset(
                                  assetId: assetId.isNotEmpty
                                      ? int.tryParse(assetId)
                                      : null,
                                  assetName: assetName,
                                  kirtanName: kirtanName,
                                  kirtanCode: kirtanCode,
                                  remarks: remarks,
                                  taskId: taskId,
                                  assetType: assetType,
                                  assetStatus: assetStatus,
                                  artist: artist,
                                  locations: locations,
                                  priority: priority,
                                  qcStatus: qcStatus,
                                  publishedStatus: publishedStatus,
                                  publishedPlatform: publishedPlatform,
                                  date: date,
                                  editors: editors,
                                );
                                try {
                                  if (isEdit && asset.assetId != null) {
                                    await AssetService.updateAsset(
                                      asset.assetId.toString(),
                                      asset,
                                    );
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text(
                                          'Asset updated successfully.',
                                        ),
                                      ),
                                    );
                                  } else {
                                    await AssetService.createAsset(asset);
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text(
                                          'Asset created successfully.',
                                        ),
                                      ),
                                    );
                                  }
                                  Navigator.of(
                                    context,
                                  ).pop(true); // Optionally close the form
                                } catch (e) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text('Failed to save asset: $e'),
                                    ),
                                  );
                                }
                              },
                        child: Text(isEdit ? 'Update Asset' : 'Create Asset'),
                      ),
                      const SizedBox(width: 12),
                      ElevatedButton(
                        onPressed: () async {
                          final assetId = _assetIdController.text.trim();
                          final assetName = _assetNameController.text.trim();
                          final assetType = _selectedAssetType ?? '';
                          final assetStatus = _selectedAssetStatus ?? '';
                          final priority = _selectedPriority ?? 'Medium';
                          final editors = _editorsList;
                          final now = DateTime.now();
                          final dateStart = now;
                          final dateEnd = now.add(const Duration(days: 3));
                          // Use username from AuthService (set at login)
                          final createdBy =
                              AuthService.currentUsername ?? 'self';
                          for (final editor in editors) {
                            final task = Task(
                              userName: editor,
                              role: 'owner',
                              taskName: assetName,
                              project: assetType,
                              assetId: assetId,
                              priority: priority,
                              dateStart: dateStart,
                              dateEnd: dateEnd,
                              statusProgress: assetStatus,
                              remarks: '',
                              createdBy: createdBy,
                              lastUpdate: now.toIso8601String(),
                              effortHrs: 8,
                              others: '',
                              createdAt: null,
                              updatedAt: null,
                            );
                            try {
                              await TaskService.createTask(task);
                            } catch (e) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    'Failed to create task for $editor: $e',
                                  ),
                                ),
                              );
                            }
                          }
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Tasks created for all editors.'),
                            ),
                          );
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.blueGrey,
                        ),
                        child: const Text('Create Task'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
    );

    return RawKeyboardListener(
      focusNode: _keyboardFocusNode,
      onKey: _handleKeyEvent,
      child: scaffold,
    );
  }

  Widget _buildTextField(
    String label,
    TextEditingController controller,
    TextInputType type,
  ) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: TextFormField(
        controller: controller,
        keyboardType: type,
        decoration: InputDecoration(
          labelText: label,
          border: const OutlineInputBorder(),
        ),
      ),
    );
  }

  Widget _buildDropdown(
    String label,
    String? value,
    List<String> options,
    ValueChanged<String?> onChanged,
  ) {
    // Ensure value is in options, else set to null
    final safeValue = (value != null && options.contains(value)) ? value : null;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: DropdownButtonFormField<String>(
        initialValue: safeValue,
        decoration: InputDecoration(
          labelText: label,
          border: const OutlineInputBorder(),
        ),
        items: options
            .map((opt) => DropdownMenuItem(value: opt, child: Text(opt)))
            .toList(),
        onChanged: onChanged,
      ),
    );
  }

  Widget _buildKirtanTitleSearchable() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        children: [
          // Single search/display field
          TextField(
            controller: _kirtanNameController,
            decoration: InputDecoration(
              labelText: 'Kirtan Name',
              hintText: _kirtanCodeController.text.isEmpty
                  ? 'Type to search...'
                  : 'Selected',
              border: const OutlineInputBorder(),
              prefixIcon: const Icon(Icons.search),
              suffixIcon: _kirtanNameController.text.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.clear),
                      onPressed: () {
                        setState(() {
                          _kirtanNameController.clear();
                          _kirtanCodeController.clear();
                          _filteredKirtanTitles = [];
                        });
                      },
                    )
                  : null,
            ),
            onChanged: (value) {
              _filterKirtanTitles();
            },
          ),
          // Dropdown results - only show when searching (code is empty)
          if (_kirtanCodeController.text.isEmpty &&
              _kirtanNameController.text.isNotEmpty &&
              _filteredKirtanTitles.isNotEmpty)
            Container(
              decoration: BoxDecoration(
                border: Border(
                  left: const BorderSide(color: Colors.grey),
                  right: const BorderSide(color: Colors.grey),
                  bottom: const BorderSide(color: Colors.grey),
                ),
              ),
              constraints: const BoxConstraints(maxHeight: 250),
              child: SingleChildScrollView(
                child: Column(
                  children: [
                    for (int idx = 0; idx < _filteredKirtanTitles.length; idx++)
                      InkWell(
                        onTap: () {
                          final title = _filteredKirtanTitles[idx];
                          setState(() {
                            _kirtanNameController.text = title.kirtanTitle;
                            _kirtanCodeController.text = title.kirtanCode;
                            _selectedAssetType = 'Kirtan';
                            _filteredKirtanTitles = [];
                          });
                          // Auto-focus to next field (Asset Type)
                          Future.delayed(const Duration(milliseconds: 100), () {
                            _assetTypeFocusNode.requestFocus();
                          });
                        },
                        child: Padding(
                          padding: const EdgeInsets.all(12.0),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${_filteredKirtanTitles[idx].kirtanTitle} (${_filteredKirtanTitles[idx].kirtanCode})',
                                style: const TextStyle(fontSize: 14),
                              ),
                              if (idx < _filteredKirtanTitles.length - 1)
                                const Divider(height: 8),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          if (_kirtanCodeController.text.isEmpty &&
              _kirtanNameController.text.isNotEmpty &&
              _filteredKirtanTitles.isEmpty)
            Container(
              decoration: BoxDecoration(
                border: Border(
                  left: const BorderSide(color: Colors.grey),
                  right: const BorderSide(color: Colors.grey),
                  bottom: const BorderSide(color: Colors.grey),
                ),
              ),
              padding: const EdgeInsets.all(12.0),
              child: const Text(
                'No keertan titles found',
                style: TextStyle(color: Colors.grey),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildDatePicker(
    String label,
    DateTime date,
    ValueChanged<DateTime> onDatePicked,
  ) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: InkWell(
        onTap: () async {
          final picked = await showDatePicker(
            context: context,
            initialDate: date,
            firstDate: DateTime(2000),
            lastDate: DateTime(2100),
          );
          if (picked != null) onDatePicked(picked);
        },
        child: InputDecorator(
          decoration: InputDecoration(
            labelText: label,
            border: const OutlineInputBorder(),
          ),
          child: Text(
            "${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}",
          ),
        ),
      ),
    );
  }

  Widget _buildEditorDropdown() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Expanded(
            child: DropdownButtonFormField<String>(
              initialValue: _selectedEditor,
              decoration: const InputDecoration(
                labelText: 'Editor',
                border: OutlineInputBorder(),
              ),
              items: _allUsers
                  .map(
                    (u) => DropdownMenuItem<String>(
                      value: u.username,
                      child: Text(u.username),
                    ),
                  )
                  .toList(),
              onChanged: (v) => setState(() => _selectedEditor = v),
            ),
          ),
          const SizedBox(width: 8),
          ElevatedButton(
            onPressed:
                _selectedEditor == null ||
                    _editorsList.contains(_selectedEditor)
                ? null
                : () => setState(() {
                    if (_selectedEditor != null &&
                        !_editorsList.contains(_selectedEditor)) {
                      _editorsList.add(_selectedEditor!);
                      _selectedEditor = null;
                    }
                  }),
            child: const Text('Add'),
          ),
        ],
      ),
    );
  }

  Widget _buildEditorsListBox() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Editors List'),
          Wrap(
            spacing: 8,
            children: _editorsList
                .map(
                  (e) => Chip(
                    label: Text(e),
                    onDeleted: () => setState(() => _editorsList.remove(e)),
                  ),
                )
                .toList(),
          ),
        ],
      ),
    );
  }

  void _handleKeyEvent(RawKeyEvent event) {
    if (event is RawKeyDownEvent) {
      if (event.logicalKey == LogicalKeyboardKey.escape) {
        Navigator.of(context).pop();
      }
    }
  }
}
