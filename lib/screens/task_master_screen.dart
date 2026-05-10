import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/task_model.dart';
import '../services/task_service.dart';
import '../models/user_model.dart';
import '../services/user_service.dart';
import '../services/auth_service.dart';
import '../services/team_service.dart';
import '../models/asset_model.dart';
import '../services/asset_service.dart';

class CreateTaskScreen extends StatefulWidget {
  final Task? task;
  final bool isQCTask;
  final String? teamFilter; // Optional: filter users by team name
  final Task? parentTask; // For subtask creation
  final bool isSubtask;
  const CreateTaskScreen({
    super.key,
    this.task,
    this.isQCTask = false,
    this.teamFilter,
    this.parentTask,
    this.isSubtask = false,
  });

  @override
  State<CreateTaskScreen> createState() => _CreateTaskScreenState();
}

class _CreateTaskScreenState extends State<CreateTaskScreen> {
  final _teamController = TextEditingController();
  final _assetNameController = TextEditingController();
  List<String> _assetIdOptions = [];
  List<String> _assetNameOptions = [];
  String? _selectedAssetId;
  String? _selectedAssetName;
  List<Asset> _allAssets = [];
  final _formKey = GlobalKey<FormState>();
  List<UserModel> _users = [];
  final List<UserModel> _filteredTeamMembers = [];
  UserModel? _selectedUser;
  String? _selectedRole;
  final List<String> _roleOptions = ['Owner', 'Support'];
  final _roleController = TextEditingController();
  final _userNameController = TextEditingController();

  final _taskNameController = TextEditingController();
  final _parentTaskIdController = TextEditingController(); // For subtasks
  // _projectController fully removed; use _teamController and _assetNameController
  List<String> _teamOptions = [];
  String? _selectedTeam;
  final _assetIdController = TextEditingController();
  final _remarksController = TextEditingController();
  final _createdByController = TextEditingController();
  final _lastUpdateController = TextEditingController();
  final _effortHrsController = TextEditingController();
  final _othersController = TextEditingController();
  
  // User search cycling
  String? _lastUserSearchChar;
  int _userSearchIndex = 0;

  // FocusNodes for keyboard navigation
  final _teamFocus = FocusNode();
  final _userFocus = FocusNode();
  final _assetNameFocus = FocusNode();
  final _roleFocus = FocusNode();
  final _taskNameFocus = FocusNode();
  final _priorityFocus = FocusNode();
  final _statusFocus = FocusNode();
  final _effortHrsFocus = FocusNode();
  final _dateStartFocus = FocusNode();
  final _dateEndFocus = FocusNode();
  final _remarksFocus = FocusNode();
  final _createButtonFocus = FocusNode();
  late FocusNode _keyboardFocusNode;

  String _priority = 'Medium';
  String _statusProgress = 'Not Started';
  DateTime? _dateStart;
  DateTime? _dateEnd;
  bool _isSaving = false;
  bool _isInitialized = false; // Flag to control autocomplete behavior during initialization
  List<UserModel> _sortedUsers = []; // Sorted list with team members first

  final List<String> _priorityOptions = ['Low', 'Medium', 'High', 'Critical'];
  final List<String> _statusOptions = [
    'Not Started',
    'In Progress',
    'Completed',
    'Blocked',
    'On Hold',
    'Cancelled',
    'Not Completed',
    'Daily',
  ];

  @override
  void initState() {
    super.initState();
    // Initialize keyboard focus node for shortcuts
    _keyboardFocusNode = FocusNode();
    // When editing a task, always load ALL users so the assigned user is available
    if (widget.task != null) {
      // Set critical fields SYNCHRONOUSLY so Autocomplete initialValue is correct at first build.
      // (Autocomplete only reads initialValue once - before async loads finish.)
      _selectedTeam = widget.task!.project;
      _teamController.text = widget.task!.project ?? '';
      _userNameController.text = widget.task!.userName ?? '';
      _selectedRole = widget.task!.role;
      _roleController.text = widget.task!.role ?? '';
      _selectedAssetId = widget.task!.assetId ?? '';
      _assetIdController.text = widget.task!.assetId ?? '';
      // Async chain: loads dropdown options + resolves proper asset name
      _loadUsers()
          .then((_) => _loadTeams())
          .then((_) => _loadAssets())
          .then((_) => _setDefaults());
    } else if (widget.isQCTask) {
      // For QC task creation, load QC_Team members
      _loadTeamMembers('QC_Team')
          .then((_) => _loadTeams())
          .then((_) => _loadAssets())
          .then((_) => _setDefaults());
    } else if (widget.teamFilter != null) {
      // For team-filtered task creation, load specific team members
      _loadTeamMembers(widget.teamFilter!)
          .then((_) => _loadTeams())
          .then((_) => _loadAssets())
          .then((_) => _setDefaults());
    } else {
      // For regular task creation, load all users
      _loadUsers()
          .then((_) => _loadTeams())
          .then((_) => _loadAssets())
          .then((_) => _setDefaults());
    }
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

  Future<void> _loadAssets() async {
    try {
      final assets = await AssetService.fetchAssets();
      setState(() {
        _allAssets = assets;
        _assetIdOptions =
            assets
                .map((a) => a.assetId?.toString() ?? '')
                .where((id) => id.isNotEmpty)
                .toSet()
                .toList();
        _assetNameOptions =
            assets
                .map((a) => a.assetName ?? '')
                .where((n) => n.isNotEmpty)
                .toSet()
                .toList();
      });
    } catch (e) {
      debugPrint("Error loading assets: $e");
    }
  }

  Future<void> _loadTeams() async {
    try {
      final teams = await TeamService.fetchAllTeams();
      setState(() {
        _teamOptions =
            teams
                .map((t) => t.teamName ?? '')
                .where((n) => n.isNotEmpty)
                .toSet()
                .toList();
      });
    } catch (e) {
      debugPrint("Error loading teams: $e");
    }
  }

  void _setDefaults() {
    final userMap = AuthService.currentUser;
    String? loggedInUsername =
        userMap != null ? userMap['username']?.toString() : null;

    setState(() {
      // Handle subtask creation
      if (widget.isSubtask && widget.parentTask != null) {
        _parentTaskIdController.text = widget.parentTask!.taskId.toString();
        _taskNameController.text = '';
        _selectedTeam = widget.parentTask!.project;
        _teamController.text = widget.parentTask!.project ?? '';
        _selectedAssetId = widget.parentTask!.assetId ?? '';
        _assetIdController.text = widget.parentTask!.assetId ?? '';
        _priority = widget.parentTask!.priority;
        _dateStart = DateTime.now();
        _dateEnd = DateTime.now().add(const Duration(days: 3));
        _statusProgress = 'Not Started';
        _remarksController.text = '';
        _createdByController.text = loggedInUsername ?? '';
        _lastUpdateController.text = DateTime.now().toString().split(' ')[0];
        _effortHrsController.text = '';
        _othersController.text = '';
        _selectedUser = null;
        _selectedRole = null;

        // Load team members for the selected team
        if (_selectedTeam?.isNotEmpty ?? false) {
          _loadTeamMembers(_selectedTeam!);
        }
        return;
      }

      if (widget.task != null && !widget.isQCTask && widget.teamFilter == null) {
        // Only load user from task if it's a regular edit (not QC or team-filtered task creation)
        _taskNameController.text = widget.task!.taskName;

        // Ensure task's project is in the dropdown options
        final taskProject = widget.task!.project ?? '';
        if (taskProject.isNotEmpty && !_teamOptions.contains(taskProject)) {
          _teamOptions.add(taskProject);
        }

        _selectedTeam = taskProject;
        _teamController.text = taskProject;
        _selectedAssetId = widget.task!.assetId ?? '';
        _assetIdController.text = widget.task!.assetId ?? '';
        
        // Find and load asset name from asset ID
        if ((_selectedAssetId ?? '').isNotEmpty) {
          try {
            final asset = _allAssets.firstWhere(
              (a) => a.assetId.toString() == _selectedAssetId,
            );
            _selectedAssetName = asset.assetName ?? '';
            _assetNameController.text = _selectedAssetName ?? '';
          } catch (_) {
            _selectedAssetName = '';
            _assetNameController.text = '';
          }
        } else {
          _selectedAssetName = '';
          _assetNameController.text = '';
        }
        
        _priority = widget.task!.priority;
        _dateStart = widget.task!.dateStart;
        _dateEnd = widget.task!.dateEnd;
        _statusProgress = widget.task!.statusProgress;
        _remarksController.text = widget.task!.remarks ?? '';
        _createdByController.text = widget.task!.createdBy ?? loggedInUsername ?? '';
        _lastUpdateController.text = widget.task!.lastUpdate ?? '';
        _effortHrsController.text = widget.task!.effortHrs?.toString() ?? '';
        _othersController.text = widget.task!.others ?? '';

        // Load team members for the selected team
        if (taskProject.isNotEmpty) {
          _loadTeamMembers(taskProject);
        }

        // Extract user info directly from task data (no need to search database)
        _userNameController.text = widget.task!.userName ?? '';
        _selectedRole = widget.task!.role;
        _roleController.text = _selectedRole ?? '';
        
        // Find the user object from loaded users for full details
        try {
          _selectedUser = _users.firstWhere(
            (u) => u.username == widget.task!.userName,
          );
        } catch (_) {
          // User not found in list, but username is still set in controller
        }
      } else {
        final today = DateTime.now();
        _createdByController.text = loggedInUsername ?? '';
        _lastUpdateController.text = today.toString().split(' ')[0];
        _roleController.text = 'Owner'; // Default role for new tasks
        _selectedRole = 'Owner';
        _selectedTeam = null;
        _selectedAssetId = null;
        _selectedAssetName = null;
        _dateStart = today;
        _dateEnd = today.add(const Duration(days: 3));
        
        // For new task creation, set defaults to index 0 (first item in lists)
        // This ensures the dropdowns display the first option automatically
        
        // Set team to first available option (index 0)
        if (_teamOptions.isNotEmpty) {
          _selectedTeam = _teamOptions[0];
          _teamController.text = _teamOptions[0];
        }
        
        // Set user to first available option (index 0)
        if (_sortedUsers.isNotEmpty) {
          _selectedUser = _sortedUsers[0];
          _userNameController.text = _sortedUsers[0].username;
          // Keep role as Owner - don't override with user's role for new tasks
        }

        // For QC tasks, automatically set Project to QC_Team (overrides index 0)
        if (widget.isQCTask) {
          _selectedTeam = 'QC_Team';
          _teamController.text = 'QC_Team';
        }

        // For team-filtered tasks, set the team (overrides index 0)
        if (widget.teamFilter != null) {
          _selectedTeam = widget.teamFilter;
          _teamController.text = widget.teamFilter!;
        }
      }
      
      // Finally, mark initialization as complete to enable autocomplete
      _isInitialized = true;
    });
  }

  Future<void> _loadUsers() async {
    try {
      final users = await UserService.fetchAllUsers();
      setState(() {
        _users = users;
        _sortedUsers = users;
      });
    } catch (e) {
      debugPrint("Error loading users: $e");
    }
  }

  /// Sort users by team membership - team members first, then others
  List<UserModel> _sortUsersByTeamPriority(
    List<UserModel> users,
    String teamName,
    Set<String> teamMemberNames,
  ) {
    if (teamMemberNames.isEmpty) {
      return users;
    }

    final teamMembers =
        users.where((user) => teamMemberNames.contains(user.username)).toList();
    final otherUsers =
        users
            .where((user) => !teamMemberNames.contains(user.username))
            .toList();

    return [...teamMembers, ...otherUsers];
  }

  Future<void> _loadTeamMembers(String teamName) async {
    try {
      // Fetch all teams data
      final teams = await TeamService.fetchAllTeams();
      if (!mounted) return;

      // Get all users
      final allUsers = await UserService.fetchAllUsers();
      if (!mounted) return;

      // Find all team member names for the selected team
      final teamMemberNames = <String>{};
      for (final team in teams) {
        if ((team.teamName ?? '').toLowerCase() == teamName.toLowerCase()) {
          // Team model has teamMember which is a comma-separated string of members
          if (team.teamMember != null && team.teamMember!.isNotEmpty) {
            final members =
                team.teamMember!.split(',').map((m) => m.trim()).toList();
            teamMemberNames.addAll(members);
          }
        }
      }

      setState(() {
        // Load ALL users, but sort with team members first
        _users = allUsers;
        _sortedUsers = _sortUsersByTeamPriority(
          allUsers,
          teamName,
          teamMemberNames,
        );
        debugPrint(
          'Loaded ${teamMemberNames.length} team members for $teamName, total users: ${allUsers.length}',
        );
      });
    } catch (e) {
      debugPrint("Error loading team members for $teamName: $e");
      // Fallback to loading all users
      if (mounted) await _loadUsers();
    }
  }

  void _handleKeyEvent(RawKeyEvent event) {
    if (event is RawKeyDownEvent) {
      if (event.logicalKey == LogicalKeyboardKey.escape) {
        Navigator.of(context).pop();
      } else if (event.logicalKey == LogicalKeyboardKey.enter) {
        if (_createButtonFocus.hasFocus) {
          _saveTask();
        } else {
          // Move to next focus
          _moveToNextFocus();
        }
      }
    }
  }

  void _moveToNextFocus() {
    if (_teamFocus.hasFocus) {
      _userFocus.requestFocus();
    } else if (_userFocus.hasFocus) {
      _taskNameFocus.requestFocus();
    } else if (_taskNameFocus.hasFocus) {
      _assetNameFocus.requestFocus();
    } else if (_assetNameFocus.hasFocus) {
      _roleFocus.requestFocus();
    } else if (_roleFocus.hasFocus) {
      _priorityFocus.requestFocus();
    } else if (_priorityFocus.hasFocus) {
      _statusFocus.requestFocus();
    } else if (_statusFocus.hasFocus) {
      _effortHrsFocus.requestFocus();
    } else if (_effortHrsFocus.hasFocus) {
      _dateStartFocus.requestFocus();
    } else if (_dateStartFocus.hasFocus) {
      _dateEndFocus.requestFocus();
    } else if (_dateEndFocus.hasFocus) {
      _remarksFocus.requestFocus();
    } else if (_remarksFocus.hasFocus) {
      _createButtonFocus.requestFocus();
    }
  }

  @override
  Widget build(BuildContext context) {
    Widget scaffold = Scaffold(
      appBar: AppBar(
        title: Text(
          widget.teamFilter != null
              ? 'Create Task for ${widget.teamFilter}'
              : (widget.isQCTask
                  ? 'Create Task for QC'
                  : (widget.task == null ? 'New Task' : 'Edit Task')),
        ),
        backgroundColor: Colors.blue,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              // Project (Team) field - Editable dropdown/typeahead
              Autocomplete<String>(
                initialValue: TextEditingValue(text: _teamController.text),
                optionsBuilder: (TextEditingValue textEditingValue) {
                  // During initialization, don't show suggestions - let defaults be set
                  if (!_isInitialized) {
                    return [];
                  }
                  // After initialization, enable autocomplete search
                  if (textEditingValue.text.isEmpty) {
                    return _teamOptions;
                  }
                  return _teamOptions.where((String option) {
                    return option
                        .toLowerCase()
                        .contains(textEditingValue.text.toLowerCase());
                  }).toList();
                },
                onSelected: (String selection) {
                  setState(() {
                    _selectedTeam = selection;
                    _teamController.text = selection;
                    // Load team members when team is selected
                    if (selection.isNotEmpty) {
                      _loadTeamMembers(selection);
                    }
                  });
                },
                fieldViewBuilder: (
                  BuildContext context,
                  TextEditingController textEditingController,
                  FocusNode focusNode,
                  VoidCallback onFieldSubmitted,
                ) {
                  // Sync controller text with our stored value on first build
                  if (textEditingController.text.isEmpty && _teamController.text.isNotEmpty) {
                    textEditingController.text = _teamController.text;
                  }
                  return TextFormField(
                    controller: textEditingController,
                    focusNode: focusNode,
                    decoration: const InputDecoration(
                      labelText: 'Project (Team) *',
                      border: OutlineInputBorder(),
                      helperText: 'Type to search teams or enter custom team name',
                    ),
                    validator: (value) =>
                        value == null || value.isEmpty ? 'Select a team' : null,
                    onChanged: (value) {
                      _selectedTeam = value;
                      _teamController.text = value;
                    },
                  );
                },
              ),
              const SizedBox(height: 12),
              // Username field - Autocomplete with cycling through first letter matches
              Autocomplete<String>(
                initialValue: TextEditingValue(text: _userNameController.text),
                optionsBuilder: (TextEditingValue textEditingValue) {
                  // During initialization, don't show suggestions - let defaults be set
                  if (!_isInitialized) {
                    return [];
                  }
                  // After initialization, enable autocomplete search
                  if (textEditingValue.text.isEmpty) {
                    return _sortedUsers.map((u) => u.username).toList();
                  }
                  return _sortedUsers
                      .where((user) {
                        return user.username
                            .toLowerCase()
                            .contains(textEditingValue.text.toLowerCase());
                      })
                      .map((u) => u.username)
                      .toList();
                },
                onSelected: (String selection) {
                  setState(() {
                    try {
                      final selectedUser = _sortedUsers.firstWhere(
                        (u) => u.username == selection,
                      );
                      _selectedUser = selectedUser;
                      _selectedRole = selectedUser.role;
                      _roleController.text = selectedUser.role ?? '';
                      _lastUserSearchChar = null;
                      _userSearchIndex = 0;
                    } catch (_) {}
                  });
                },
                fieldViewBuilder: (
                  BuildContext context,
                  TextEditingController textEditingController,
                  FocusNode focusNode,
                  VoidCallback onFieldSubmitted,
                ) {
                  // Sync controller text with our stored value on first build
                  if (textEditingController.text.isEmpty && _userNameController.text.isNotEmpty) {
                    textEditingController.text = _userNameController.text;
                  }
                  return TextFormField(
                    controller: textEditingController,
                    focusNode: focusNode,
                    decoration: InputDecoration(
                      labelText: widget.teamFilter != null
                          ? '${widget.teamFilter} Owned By *'
                          : (widget.isQCTask ? 'QC Owned By *' : 'User Name *'),
                      border: const OutlineInputBorder(),
                      helperText:
                          'Type to search user or repeat first letter to cycle through matches',
                    ),
                    validator: (value) =>
                        value == null || value.isEmpty ? 'Select a user' : null,
                    onChanged: (value) {
                      _userNameController.text = value;
                      
                      if (value.isEmpty) {
                        _lastUserSearchChar = null;
                        _userSearchIndex = 0;
                        return;
                      }

                      final currentChar = value.toLowerCase();
                      
                      // If same single character is typed, cycle through matches
                      if (value.length == 1) {
                        if (_lastUserSearchChar == currentChar) {
                          _userSearchIndex++;
                        } else {
                          _lastUserSearchChar = currentChar;
                          _userSearchIndex = 0;
                        }

                        final matches = _sortedUsers
                            .where((user) =>
                                user.username.toLowerCase().startsWith(currentChar))
                            .toList();

                        if (matches.isNotEmpty) {
                          final index = _userSearchIndex % matches.length;
                          final selectedUser = matches[index];

                          setState(() {
                            _selectedUser = selectedUser;
                            _selectedRole = selectedUser.role;
                            _roleController.text = selectedUser.role ?? '';
                          });
                          
                          // Update the text field to show the full username
                          textEditingController.text = selectedUser.username;
                          textEditingController.selection = TextSelection.fromPosition(
                            TextPosition(offset: selectedUser.username.length),
                          );
                        }
                      } else {
                        // For multi-character input, try to find exact match or first match
                        _lastUserSearchChar = null;
                        _userSearchIndex = 0;
                        
                        try {
                          final selectedUser = _sortedUsers.firstWhere(
                            (u) => u.username
                                .toLowerCase()
                                .contains(value.toLowerCase()),
                          );
                          setState(() {
                            _selectedUser = selectedUser;
                            _selectedRole = selectedUser.role;
                            _roleController.text = selectedUser.role ?? '';
                          });
                        } catch (_) {}
                      }
                    },
                  );
                },
              ),
              const SizedBox(height: 12),
              // Task Name field
              _buildTextField(
                'Task Name *',
                _taskNameController,
                TextInputType.text,
                required: true,
                focusNode: _taskNameFocus,
                onSubmitted: () => _assetNameFocus.requestFocus(),
              ),
              const SizedBox(height: 12),
              // Show Parent Task ID field only for subtasks
              if (widget.isSubtask)
                _buildTextField(
                  'Parent Task ID',
                  _parentTaskIdController,
                  TextInputType.number,
                  readOnly: true,
                ),
              Row(
                children: [
                  Expanded(
                    child: _buildDropdown(
                      'Priority',
                      _priorityOptions,
                      _priority,
                      (v) => setState(() => _priority = v!),
                      focusNode: _priorityFocus,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _buildDropdown(
                      'Status',
                      _statusOptions,
                      _statusProgress,
                      (v) => setState(() => _statusProgress = v!),
                      focusNode: _statusFocus,
                    ),
                  ),
                ],
              ),
              _buildDatePicker('Date Start', _dateStart, () => _pickDate(true)),
              _buildDatePicker('Date End', _dateEnd, () => _pickDate(false)),
              _buildTextField(
                'Remarks',
                _remarksController,
                TextInputType.text,
                focusNode: _remarksFocus,
                onSubmitted: () => _createButtonFocus.requestFocus(),
              ),
              const SizedBox(height: 12),
              // Asset Name - Editable dropdown/typeahead field (moved after Remarks)
              Autocomplete<String>(
                initialValue: TextEditingValue(text: _assetNameController.text),
                optionsBuilder: (TextEditingValue textEditingValue) {
                  if (textEditingValue.text.isEmpty) {
                    return _assetNameOptions;
                  }
                  return _assetNameOptions.where((String option) {
                    return option
                        .toLowerCase()
                        .contains(textEditingValue.text.toLowerCase());
                  }).toList();
                },
                onSelected: (String selection) {
                  setState(() {
                    _selectedAssetName = selection;
                    _assetNameController.text = selection;
                    // Auto-fill asset ID from the same row
                    final asset = _allAssets.firstWhere(
                      (a) => a.assetName == selection,
                      orElse: () => Asset(),
                    );
                    if (asset.assetId != null) {
                      _selectedAssetId = asset.assetId?.toString();
                      _assetIdController.text = asset.assetId?.toString() ?? '';
                    }
                  });
                },
                fieldViewBuilder: (
                  BuildContext context,
                  TextEditingController textEditingController,
                  FocusNode focusNode,
                  VoidCallback onFieldSubmitted,
                ) {
                  return TextFormField(
                    controller: textEditingController,
                    focusNode: focusNode,
                    decoration: const InputDecoration(
                      labelText: 'Asset Name (Optional)',
                      border: OutlineInputBorder(),
                      helperText: 'Type to search assets or enter custom name',
                    ),
                    onChanged: (value) {
                      _selectedAssetName = value;
                      _assetNameController.text = value;
                    },
                  );
                },
              ),
              const SizedBox(height: 12),
              // Asset ID (optional - auto-filled from Asset Name) (moved after Asset Name)
              TextFormField(
                controller: _assetIdController,
                decoration: const InputDecoration(
                  labelText: 'Asset ID (Optional)',
                  border: OutlineInputBorder(),
                  helperText: 'Auto-filled when Asset Name is selected, or enter manually',
                ),
              ),
              const SizedBox(height: 12),
              _buildTextField(
                'Effort (hrs)',
                _effortHrsController,
                TextInputType.number,
                focusNode: _effortHrsFocus,
                onSubmitted: () => _dateStartFocus.requestFocus(),
              ),
              const SizedBox(height: 12),
              // Role dropdown (moved to end after Effort)
              DropdownButtonFormField<String>(
                focusNode: _roleFocus,
                initialValue:
                    _roleOptions.contains(_roleController.text) &&
                            _roleController.text.isNotEmpty
                        ? _roleController.text
                        : null,
                items:
                    _roleOptions
                        .map(
                          (role) =>
                              DropdownMenuItem(value: role, child: Text(role)),
                        )
                        .toList(),
                onChanged: (val) {
                  setState(() {
                    _roleController.text = val ?? '';
                    _selectedRole = val;
                  });
                },
                decoration: const InputDecoration(
                  labelText: 'Role',
                  border: OutlineInputBorder(),
                ),
              ),
              _buildTextField(
                'Parent Task',
                _parentTaskIdController,
                TextInputType.text,
                readOnly: true,
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  focusNode: _createButtonFocus,
                  onPressed:
                      _isSaving
                          ? null
                          : (widget.task == null ? _saveTask : _updateTask),
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.all(15),
                  ),
                  child:
                      _isSaving
                          ? const CircularProgressIndicator()
                          : Text(
                            widget.isSubtask
                                ? 'Create Subtask'
                                : (widget.isQCTask
                                    ? 'Sent For QC'
                                    : (widget.task != null
                                        ? 'Update Task'
                                        : 'Create Task')),
                          ),
                ),
              ),
            ],
          ),
        ),
      ),
    );

    // Wrap with keyboard listener for form navigation
    return RawKeyboardListener(
      focusNode: _keyboardFocusNode,
      onKey: _handleKeyEvent,
      child: scaffold,
    );
  }

  // --- Helper Methods ---
  Widget _buildTextField(
    String label,
    TextEditingController ctrl,
    TextInputType type, {
    bool required = false,
    bool readOnly = false,
    FocusNode? focusNode,
    VoidCallback? onSubmitted,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: TextFormField(
        controller: ctrl,
        focusNode: focusNode,
        keyboardType: type,
        readOnly: readOnly,
        onFieldSubmitted: onSubmitted != null ? (_) => onSubmitted() : null,
        decoration: InputDecoration(
          labelText: label,
          border: const OutlineInputBorder(),
        ),
        validator:
            required ? (v) => v == null || v.isEmpty ? 'Required' : null : null,
      ),
    );
  }

  Widget _buildDropdown(
    String label,
    List<String> opts,
    String val,
    ValueChanged<String?> onChanged, {
    bool required = false,
    FocusNode? focusNode,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: DropdownButtonFormField<String>(
        focusNode: focusNode,
        initialValue: opts.contains(val) ? val : null,
        items:
            opts
                .map((e) => DropdownMenuItem(value: e, child: Text(e)))
                .toList(),
        onChanged: onChanged,
        decoration: InputDecoration(
          labelText: label,
          border: const OutlineInputBorder(),
        ),
        validator:
            required ? (v) => v == null || v.isEmpty ? 'Required' : null : null,
      ),
    );
  }

  Widget _buildDatePicker(String label, DateTime? date, VoidCallback onTap) {
    return ListTile(
      title: Text(label),
      subtitle: Text(
        date == null ? 'Not Set' : "${date.year}-${date.month}-${date.day}",
      ),
      trailing: const Icon(Icons.calendar_today),
      onTap: onTap,
    );
  }

  Future<void> _pickDate(bool isStart) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked != null) {
      setState(() => isStart ? _dateStart = picked : _dateEnd = picked);
    }
  }

  Future<void> _saveTask() async => _processTask(isUpdate: false);
  Future<void> _updateTask() async => _processTask(isUpdate: true);

  Future<void> _processTask({required bool isUpdate}) async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSaving = true);

    final task = Task(
      id: isUpdate ? widget.task!.id : null,
      userName: _selectedUser?.username ?? '',
      taskName: _taskNameController.text.trim(),
      project:
          _teamController.text.isNotEmpty
              ? _teamController.text
              : _selectedTeam ?? '',
      assetId:
          _assetIdController.text.isNotEmpty
              ? _assetIdController.text
              : _selectedAssetId ?? '',
      priority: _priority,
      statusProgress: _statusProgress,
      dateStart: _dateStart,
      dateEnd: _dateEnd,
      createdBy: isUpdate ? widget.task!.createdBy : _createdByController.text,
      role: _roleController.text.isNotEmpty ? _roleController.text : null,
      effortHrs:
          _effortHrsController.text.isNotEmpty
              ? double.tryParse(_effortHrsController.text)
              : null,
      others: _othersController.text,
    );

    try {
      if (isUpdate) {
        await TaskService.updateTask(task.id!, task);
      } else {
        await TaskService.createTask(task);
      }
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    } finally {
      setState(() => _isSaving = false);
    }
  }

  @override
  @override
  void dispose() {
    // Dispose controllers
    _teamController.dispose();
    _assetNameController.dispose();
    _assetIdController.dispose();
    _roleController.dispose();
    _userNameController.dispose();
    _taskNameController.dispose();
    _parentTaskIdController.dispose();
    _remarksController.dispose();
    _createdByController.dispose();
    _lastUpdateController.dispose();
    _effortHrsController.dispose();
    _othersController.dispose();
    // Dispose focus nodes
    _teamFocus.dispose();
    _userFocus.dispose();
    _assetNameFocus.dispose();
    _roleFocus.dispose();
    _taskNameFocus.dispose();
    _priorityFocus.dispose();
    _statusFocus.dispose();
    _effortHrsFocus.dispose();
    _dateStartFocus.dispose();
    _dateEndFocus.dispose();
    _remarksFocus.dispose();
    _createButtonFocus.dispose();
    _keyboardFocusNode.dispose();
    super.dispose();
  }
}
