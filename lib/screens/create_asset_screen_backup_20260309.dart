// Backup of CreateAssetScreen before autofill fix
// Saved on 2026-03-09

import 'package:flutter/material.dart';
import '../models/asset_model.dart';
import '../services/user_service.dart';
import '../services/asset_service.dart';
import '../models/user_model.dart';

class CreateAssetScreen extends StatefulWidget {
  final Asset? asset;
  final String? assetId;
  const CreateAssetScreen({super.key, this.asset, this.assetId});

  @override
  State<CreateAssetScreen> createState() => _CreateAssetScreenState();
}

class _CreateAssetScreenState extends State<CreateAssetScreen> {
  bool _loadingAssetId = false;

  Future<void> _initForm() async {
    // If assetId is provided, fetch asset from backend
    if (widget.assetId != null) {
      setState(() => _loadingAssetId = true);
      try {
        final asset = await AssetService.fetchAssetById(widget.assetId!);
        if (asset != null) {
          _assetIdController.text = asset.assetId?.toString() ?? '';
          _assetNameController.text = asset.assetName ?? '';
          _kirtanNameController.text = asset.kirtanName ?? '';
          _kirtanCodeController.text = asset.kirtanCode ?? '';
          _remarksController.text = asset.remarks ?? '';
          _taskIdController.text = asset.taskId ?? '';
          _selectedAssetType = asset.assetType;
          _selectedAssetStatus = asset.assetStatus;
          _selectedArtist = asset.artist;
          _selectedLocation = asset.locations;
          _selectedPriority = asset.priority;
          _selectedQCStatus = asset.qcStatus;
          _selectedPublishedStatus = asset.publishedStatus;
          _selectedPublishedPlatform = asset.publishedPlatform;
          if (asset.date != null) _selectedDate = asset.date!;
          // Editors list
          if (asset.editors != null && asset.editors!.isNotEmpty) {
            _editorsList = asset.editors!.split(',');
          }
        }
      } catch (e) {
        // Optionally show error
      }
      setState(() => _loadingAssetId = false);
    } else if (widget.asset != null && widget.asset!.assetId != null) {
      _assetIdController.text = widget.asset!.assetId.toString();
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
  void initState() {
    super.initState();
    _initForm();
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
  final List<String> _assetTypeOptions = ['Type1', 'Type2', 'Type3'];
  final List<String> _assetStatusOptions = ['New', 'In Progress', 'Completed'];
  final List<String> _artistOptions = ['Kripalunidhi', 'Spotify', 'Others'];
  final List<String> _locationOptions = ['Location1', 'Location2', 'Location3'];
  final List<String> _priorityOptions = ['High', 'Medium', 'Low'];
  final List<String> _qcStatusOptions = ['Pending', 'Approved', 'Rejected'];
  final List<String> _publishedStatusOptions = ['Draft', 'Published'];
  final List<String> _publishedPlatformOptions = ['YouTube', 'Spotify', 'Others'];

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

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.asset != null;
    String assetIdLabel = '';
    if (!isEdit && (widget.assetId != null && widget.assetId!.isNotEmpty)) {
      assetIdLabel = ' : ${widget.assetId}';
    } else if (!isEdit && _assetIdController.text.isNotEmpty) {
      assetIdLabel = ' : ${_assetIdController.text}';
    }
    return Scaffold(
      appBar: AppBar(
        title: Text(isEdit ? 'Edit Asset' : 'Create Asset$assetIdLabel'),
      ),
      body:
          _loadingUsers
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
                    _buildTextField(
                      'Kirtan Name',
                      _kirtanNameController,