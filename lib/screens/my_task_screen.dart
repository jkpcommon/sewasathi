import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/task_model.dart';
import '../services/task_service.dart';
import '../services/auth_service.dart';
import '../services/team_service.dart';
import '../services/user_service.dart';
import '../services/whatsapp_service.dart';
import '../widgets/tasks_table_view.dart';
import '../widgets/modern_card_3d_view.dart';
import '../widgets/task_flat_card_view.dart';
import '../widgets/kanban_board_view.dart';
import '../widgets/quick_task_dialog.dart';
import '../utils/platform_utils.dart';
import 'task_master_screen.dart';

// Helper for responsive font sizes
double _taskTitleFontSize() => isMobile() ? 14 : 18;
double _searchFontSize() => isMobile() ? 13 : 16;
double _searchHintFontSize() => isMobile() ? 12 : 14;
double _taskIdFontSize() => isMobile() ? 10 : 12;
double _taskNameFontSize() => isMobile() ? 13 : 17;
double _priorityFontSize() => isMobile() ? 9 : 10;
double _projectFontSize() => isMobile() ? 12 : 15;
double _dateFontSize() => isMobile() ? 12 : 15;

class MyTaskScreen extends StatefulWidget {
  const MyTaskScreen({super.key});

  @override
  State<MyTaskScreen> createState() => _MyTaskScreenState();
}

class _MyTaskScreenState extends State<MyTaskScreen> {
  List<Task> _allTasks = [];
  List<Task> _filteredTasks = [];
  bool _isLoading = true;
  String? _error;
  String _viewMode =
      'table'; // 'table', 'modern', 'kanban', or 'flat' - will be set in initState based on platform
  int? _selectedTaskId; // Track selected task for row highlighting

  final TextEditingController _searchController = TextEditingController();
  String _filterMode = 'My Task'; // 'My Task', 'My Created', 'Team'
  String _selectedStatus = 'Not Completed'; // Single status filter
  final Set<String> _selectedAssignedUsers = {};
  String _selectedPriority = 'All';
  String _selectedDueDate = 'All';
  String _selectedTeam = 'All'; // Team filter
  bool _adminMode = false; // Admin mode toggle (for auth_level==1)
  Set<String> _teamMembers = {}; // Team members for current user's teams
  bool _teamMembersLoaded = false; // Cache flag to prevent redundant API calls

  // Sorting
  String _sortByColumn = 'taskId'; // default sort column
  bool _sortAscending = true; // true = ascending, false = descending

  // For Create Subtask Dialog
  List<String> _userNames = [];

  // All registered usernames (loaded from /api/users/usernames/all)
  List<String> _allUsernames = [];

  // For Create Quick Task Dialog
  bool _showMoreFields = false; // Track if additional fields are expanded
  final _quickProjectController = TextEditingController();
  final _quickUserController = TextEditingController();
  final _quickTaskNameController = TextEditingController();
  DateTime? _quickDateStart;
  DateTime? _quickDateEnd;
  final _quickAssetNameController = TextEditingController();
  final _quickAssetIdController = TextEditingController();
  String _quickPriority = 'Medium';
  final _quickRemarksController = TextEditingController();
  final _quickEffortHrsController = TextEditingController();

  // For multi-select users
  Set<String> _selectedUsers = {};
  final List<String> _filteredUsers = [];

  // Assigned users filter overlay
  final GlobalKey _assignedFilterKey = GlobalKey();
  OverlayEntry? _assignedOverlayEntry;

  @override
  void initState() {
    super.initState();
    // Set default view mode based on platform
    if (isDesktopOrWeb()) {
      _viewMode = 'table';
    } else {
      _viewMode = 'grid'; // compact list view on mobile by default
    }
    _loadViewPreference();
    _loadTasks();
    _loadAllUsernames();
    _loadTeamMembers(); // Pre-load team members to eliminate first-click delay
    HardwareKeyboard.instance.addHandler(_handleKeyEvent);
  }

  @override
  void dispose() {
    HardwareKeyboard.instance.removeHandler(_handleKeyEvent);
    _teamMembersLoaded = false; // Reset cache on dispose
    super.dispose();
  }

  bool _handleKeyEvent(KeyEvent event) {
    if (event is KeyDownEvent) {
      if (event.logicalKey == LogicalKeyboardKey.f2) {
        _showCreateQuickTaskDialog();
        return true;
      }
      if (event.logicalKey == LogicalKeyboardKey.f3 &&
          AuthService.currentUser?['auth_level'] == 1) {
        _toggleAdminMode();
        return true; // consumed
      }
      if (event.logicalKey == LogicalKeyboardKey.f11) {
        _toggleViewMode();
        return true; // consumed
      }
    }
    return false;
  }

  Future<void> _toggleAdminMode() async {
    final newMode = !_adminMode;
    setState(() {
      _adminMode = newMode;
      if (newMode) {
        _selectedStatus = 'Not Completed';
      }
    });
    if (newMode) {
      await _loadAllTasksAdmin();
    } else {
      _selectedStatus = 'Not Completed';
      await _loadTasks();
    }
  }

  Future<void> _loadAllUsernames() async {
    try {
      final data = await AuthService.getAllUsers();
      if (data['success'] == true && data['users'] is List) {
        final names =
            (data['users'] as List)
                .map((u) => u['username']?.toString() ?? '')
                .where((n) => n.isNotEmpty)
                .toList();
        names.sort();
        if (mounted) {
          setState(() => _allUsernames = names);
        }
      }
    } catch (e) {
      // fallback: task-derived list used
    }
  }

  Future<void> _loadViewPreference() async {
    final prefs = await SharedPreferences.getInstance();
    final savedViewMode = prefs.getString('my_task_view_mode');
    final savedSortColumn = prefs.getString('my_task_sort_column') ?? 'taskId';
    final savedSortAscending = prefs.getBool('my_task_sort_ascending') ?? true;

    if (mounted && savedViewMode != null) {
      setState(() {
        _viewMode = savedViewMode;
        _sortByColumn = savedSortColumn;
        _sortAscending = savedSortAscending;
      });
    }
  }

  Future<void> _toggleViewMode() async {
    // Cycle through views:
    // Desktop/Web: table -> modern -> kanban -> flat -> table (4 modes)
    // Mobile: grid -> modern -> flat -> grid (3 modes)
    late String newMode;
    if (isDesktopOrWeb()) {
      if (_viewMode == 'table') {
        newMode = 'modern';
      } else if (_viewMode == 'modern') {
        newMode = 'kanban';
      } else if (_viewMode == 'kanban') {
        newMode = 'flat';
      } else {
        newMode = 'table';
      }
    } else {
      if (_viewMode == 'grid') {
        newMode = 'modern';
      } else if (_viewMode == 'modern') {
        newMode = 'flat';
      } else {
        newMode = 'grid';
      }
    }

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('my_task_view_mode', newMode);

    if (mounted) {
      setState(() {
        _viewMode = newMode;
      });
    }
  }

  Future<void> _loadTasks() async {
    if (!mounted) return;
    setState(() => _isLoading = true);
    try {
      final tasks = await TaskService.fetchMyTasks();
      if (!mounted) return;
      setState(() {
        _allTasks = tasks;
        _applyFilters();
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _error = e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  Future<void> _loadAllTasksAdmin() async {
    if (!mounted) return;
    setState(() => _isLoading = true);
    try {
      final tasks = await TaskService.fetchAllTasks();
      if (!mounted) return;
      setState(() {
        _allTasks = tasks;
        _applyFilters();
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _error = e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  /// Load team members for the logged-in user's teams where they are a team lead
  /// Supports multiple teams: if user is team lead in multiple teams,
  /// collects members from ALL those teams
  Future<void> _loadTeamMembers() async {
    try {
      final loggedInUser =
          AuthService.currentUser != null
              ? AuthService.currentUser!['username']
              : null;
      if (loggedInUser == null) {
        setState(() => _teamMembers = {});
        return;
      }

      // Fetch all teams
      final allTeams = await TeamService.fetchAllTeams();
      final Set<String> members = {};
      final List<String> teamsWhereUserIsLead = [];

      // Find teams where the logged-in user is a team lead
      // Supports MULTIPLE teams - collects members from all teams where user is lead
      for (final team in allTeams) {
        // Fetch full team data with members
        try {
          final teamWithMembers = await TeamService.fetchTeamWithMembers(
            team.teamId ?? 0,
          );
          if (teamWithMembers != null && teamWithMembers.members != null) {
            // Check if any member is the logged-in user and they are a team lead
            final isTeamLead = teamWithMembers.members!.any(
              (member) =>
                  (member.username ?? '').toLowerCase() ==
                      loggedInUser.toLowerCase() &&
                  (member.role ?? '').toLowerCase() == 'team lead',
            );

            // If user is a team lead in this team, add all members from this team
            if (isTeamLead) {
              teamsWhereUserIsLead.add(team.teamName ?? 'Unknown');
              for (final member in teamWithMembers.members!) {
                if (member.username != null && member.username!.isNotEmpty) {
                  members.add(member.username!);
                }
              }
            }
          }
        } catch (e) {
          debugPrint('Error loading team members for team: $e');
          continue;
        }
      }

      // Debug logging
      if (teamsWhereUserIsLead.isNotEmpty) {
        debugPrint(
          'DEBUG: $loggedInUser is team lead in ${teamsWhereUserIsLead.length} team(s): ${teamsWhereUserIsLead.join(", ")}',
        );
        debugPrint('DEBUG: Total team members to show: ${members.length}');
        debugPrint('DEBUG: Team members: ${members.join(", ")}');
      }

      if (mounted) {
        setState(() {
          _teamMembers = members;
          _teamMembersLoaded =
              true; // Mark as loaded to prevent redundant calls
        });
      }
    } catch (e) {
      debugPrint('Error loading team members: $e');
      if (mounted) {
        setState(() {
          _teamMembers = {};
          _teamMembersLoaded = true; // Mark as attempted to prevent retry loop
        });
      }
    }
  }

  void _applyFilters() {
    final query = _searchController.text.toLowerCase();
    final loggedInUser =
        AuthService.currentUser != null
            ? AuthService.currentUser!['username']
            : null;

    setState(() {
      _filteredTasks =
          _allTasks.where((task) {
            // Filter by mode: My Task, My Created, Team
            bool matchMode = true;
            if (_filterMode == 'My Task') {
              matchMode = loggedInUser != null && task.userName == loggedInUser;
            } else if (_filterMode == 'My Created') {
              matchMode =
                  loggedInUser != null &&
                  (task.createdBy ?? '') == loggedInUser;
            } else if (_filterMode == 'Team') {
              // Show tasks assigned to team members (if user is a team lead)
              // For admin: show all tasks
              if (_adminMode) {
                matchMode = true;
              } else if (_teamMembers.isNotEmpty) {
                // Show tasks assigned to team members
                matchMode = _teamMembers.contains(task.userName);
              } else {
                // User is not a team lead or has no team
                matchMode = false;
              }
            }

            // Admin mode: show all tasks if admin mode is ON
            if (_adminMode) {
              matchMode = true;
            }

            final matchStatus =
                _selectedStatus == 'All' ||
                task.statusProgress == _selectedStatus ||
                (_selectedStatus == 'Not Completed' &&
                    task.statusProgress != 'Completed');

            final matchUser =
                _selectedAssignedUsers.isEmpty ||
                _selectedAssignedUsers.contains(task.userName);

            final matchPriority =
                _selectedPriority == 'All' ||
                (task.priority ?? '').toLowerCase() ==
                    _selectedPriority.toLowerCase();

            final now = DateTime.now();
            final todayDate = DateTime(now.year, now.month, now.day);
            final matchDueDate =
                _selectedDueDate == 'All' ||
                (_selectedDueDate == 'Today' &&
                    task.dateEnd != null &&
                    DateTime(
                          task.dateEnd!.year,
                          task.dateEnd!.month,
                          task.dateEnd!.day,
                        ) ==
                        todayDate) ||
                (_selectedDueDate == 'Next 7 days' &&
                    task.dateEnd != null &&
                    !DateTime(
                      task.dateEnd!.year,
                      task.dateEnd!.month,
                      task.dateEnd!.day,
                    ).isBefore(todayDate) &&
                    !DateTime(
                      task.dateEnd!.year,
                      task.dateEnd!.month,
                      task.dateEnd!.day,
                    ).isAfter(todayDate.add(const Duration(days: 7)))) ||
                (_selectedDueDate == 'Past 7 days' &&
                    task.dateEnd != null &&
                    DateTime(
                      task.dateEnd!.year,
                      task.dateEnd!.month,
                      task.dateEnd!.day,
                    ).isBefore(todayDate) &&
                    !DateTime(
                      task.dateEnd!.year,
                      task.dateEnd!.month,
                      task.dateEnd!.day,
                    ).isBefore(todayDate.subtract(const Duration(days: 7))));

            final matchTeam =
                _selectedTeam == 'All' || (task.project ?? '') == _selectedTeam;

            final matchSearch =
                task.taskName.toLowerCase().contains(query) ||
                task.taskId.toString().contains(query) ||
                (task.project?.toLowerCase() ?? '').contains(query);

            return matchMode &&
                matchStatus &&
                matchUser &&
                matchPriority &&
                matchDueDate &&
                matchTeam &&
                matchSearch;
          }).toList();
      _sortTasks();
    });
  }

  void _sortTasks() {
    final loggedInUser =
        AuthService.currentUser != null
            ? AuthService.currentUser!['username']
            : null;

    // Separate tasks into "my tasks" and "other tasks"
    final myTasks = <Task>[];
    final otherTasks = <Task>[];

    for (final task in _filteredTasks) {
      if (loggedInUser != null && task.userName == loggedInUser) {
        myTasks.add(task);
      } else {
        otherTasks.add(task);
      }
    }

    // Sort each group by the selected column
    void sortGroup(List<Task> tasks) {
      tasks.sort((a, b) {
        int comparison = 0;

        switch (_sortByColumn) {
          case 'taskId':
            comparison = (a.taskId ?? 0).compareTo(b.taskId ?? 0);
            break;
          case 'taskName':
            comparison = a.taskName.compareTo(b.taskName);
            break;
          case 'project':
            comparison = (a.project ?? '').compareTo(b.project ?? '');
            break;
          case 'assetId':
            final assetIdA = int.tryParse(a.assetId?.toString() ?? '0') ?? 0;
            final assetIdB = int.tryParse(b.assetId?.toString() ?? '0') ?? 0;
            comparison = assetIdA.compareTo(assetIdB);
            break;
          case 'status':
            comparison = (a.statusProgress ?? '').compareTo(
              b.statusProgress ?? '',
            );
            break;
          case 'dateStart':
            comparison = (a.dateStart ?? DateTime.fromMillisecondsSinceEpoch(0))
                .compareTo(
                  b.dateStart ?? DateTime.fromMillisecondsSinceEpoch(0),
                );
            break;
          case 'dateEnd':
            comparison = (a.dateEnd ?? DateTime.fromMillisecondsSinceEpoch(0))
                .compareTo(b.dateEnd ?? DateTime.fromMillisecondsSinceEpoch(0));
            break;
          case 'actualStartDate':
            comparison = (a.actualStartDate ??
                    DateTime.fromMillisecondsSinceEpoch(0))
                .compareTo(
                  b.actualStartDate ?? DateTime.fromMillisecondsSinceEpoch(0),
                );
            break;
          case 'actualEndDate':
            comparison = (a.actualEndDate ??
                    DateTime.fromMillisecondsSinceEpoch(0))
                .compareTo(
                  b.actualEndDate ?? DateTime.fromMillisecondsSinceEpoch(0),
                );
            break;
          case 'priority':
            comparison = (a.priority ?? '').compareTo(b.priority ?? '');
            break;
          case 'userName':
            comparison = (a.userName ?? '').compareTo(b.userName ?? '');
            break;
          case 'effortHrs':
            final effortA = a.effortHrs ?? 0.0;
            final effortB = b.effortHrs ?? 0.0;
            comparison = effortA.compareTo(effortB);
            break;
          case 'createdBy':
            comparison = (a.createdBy ?? '').compareTo(b.createdBy ?? '');
            break;
          default:
            comparison = 0;
        }

        return _sortAscending ? comparison : -comparison;
      });
    }

    sortGroup(myTasks);
    sortGroup(otherTasks);

    // Combine: "my tasks" first, then "other tasks"
    _filteredTasks = [...myTasks, ...otherTasks];
  }

  void _setSortColumn(String column) async {
    final newAscending = _sortByColumn == column ? !_sortAscending : true;

    setState(() {
      _sortByColumn = column;
      _sortAscending = newAscending;
      _sortTasks();
    });

    // Save preference
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('my_task_sort_column', column);
    await prefs.setBool('my_task_sort_ascending', newAscending);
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

  @override
  Widget build(BuildContext context) {
    final loggedInUser =
        AuthService.currentUser != null
            ? AuthService.currentUser!['username']
            : null;
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
        elevation: 0,
        titleSpacing: 0,
        leading: null,
        title: Row(
          children: [
            // Create Button - Top Left
            Padding(
              padding: const EdgeInsets.only(left: 8.0),
              child: ElevatedButton.icon(
                onPressed: () => _showCreateQuickTaskDialog(),
                icon: const Icon(Icons.add, size: 20),
                label: const Text('Create'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFFFC107),
                  foregroundColor: Colors.black87,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 10,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(6),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            const Text(
              'My Task',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 20),
            ),
          ],
        ),
        actions: [
          // Create Quick Task Button
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8.0),
            child: ElevatedButton.icon(
              onPressed: () => _showCreateQuickTaskDialog(),
              icon: const Icon(Icons.add, size: 18),
              label: const Text('Create'),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFFFC107),
                foregroundColor: Colors.black87,
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(6),
                ),
              ),
            ),
          ),
          // Search Bar
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Container(
                height: 40,
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: TextField(
                  controller: _searchController,
                  onChanged: (value) => _applyFilters(),
                  style: const TextStyle(color: Colors.white),
                  decoration: const InputDecoration(
                    hintText: "Search tasks...",
                    hintStyle: TextStyle(color: Colors.white70),
                    prefixIcon: Icon(Icons.search, color: Colors.white70),
                    border: InputBorder.none,
                    contentPadding: EdgeInsets.symmetric(vertical: 10),
                  ),
                ),
              ),
            ),
          ),
          IconButton(icon: const Icon(Icons.refresh), onPressed: _loadTasks),
          // View Mode Toggle
          Tooltip(
            message:
                isDesktopOrWeb()
                    ? (_viewMode == 'grid'
                        ? 'Switch to Table View (F11)'
                        : _viewMode == 'table'
                        ? 'Switch to 3D Card View (F11)'
                        : 'Switch to List View (F11)')
                    : (_viewMode == 'grid'
                        ? 'Switch to 3D Card View (F11)'
                        : _viewMode == 'modern'
                        ? 'Switch to Flat Card View (F11)'
                        : 'Switch to List View (F11)'),
            child: IconButton(
              icon: Icon(
                isDesktopOrWeb()
                    ? (_viewMode == 'grid'
                        ? Icons.table_chart
                        : _viewMode == 'table'
                        ? Icons.dashboard_customize
                        : Icons.view_agenda)
                    : (_viewMode == 'grid'
                        ? Icons.dashboard_customize
                        : _viewMode == 'modern'
                        ? Icons.view_stream
                        : Icons.view_agenda),
                color: Colors.white,
              ),
              onPressed: _toggleViewMode,
            ),
          ),
          // Admin Mode Toggle
          if (AuthService.currentUser?['auth_level'] == 1)
            IconButton(
              icon: Icon(
                _adminMode
                    ? Icons.admin_panel_settings
                    : Icons.admin_panel_settings_outlined,
                color: _adminMode ? Colors.yellow : Colors.white,
              ),
              tooltip: 'Admin Mode (F3): ${_adminMode ? 'ON' : 'OFF'}',
              onPressed: _toggleAdminMode,
            ),
          const SizedBox(width: 8),
        ],
      ),
      body: Column(
        children: [
          _buildFilterBar(),
          Expanded(
            child:
                _isLoading
                    ? const Center(child: CircularProgressIndicator())
                    : _error != null
                    ? Center(child: Text(_error!))
                    : RefreshIndicator(
                      onRefresh: _loadTasks,
                      child:
                          _viewMode == 'grid'
                              ? ListView.builder(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 4,
                                ),
                                itemCount: _filteredTasks.length,
                                itemBuilder:
                                    (context, index) =>
                                        _buildTaskCard(_filteredTasks[index]),
                              )
                              : _viewMode == 'table'
                              ? TasksTableView(
                                tasks: _filteredTasks,
                                onRefresh: _loadTasks,
                                onEdit: _openEditTask,
                                onDelete:
                                    (id) =>
                                        _deleteTaskImmediately(int.parse(id)),
                                sortByColumn: _sortByColumn,
                                sortAscending: _sortAscending,
                                onSortColumnChanged: _setSortColumn,
                                onShare: _shareTaskOnWhatsApp,
                                onStatusChange: _updateTaskStatus,
                                onRemarksChanged: _updateTaskRemarks,
                                onCreateSubtask: _openCreateSubtask,
                                selectedTaskId: _selectedTaskId,
                                onTaskSelected: (taskId) {
                                  setState(() {
                                    _selectedTaskId = taskId;
                                  });
                                },
                              )
                              : _viewMode == 'modern'
                              ? ModernCard3DView(
                                tasks: _filteredTasks,
                                onEdit: _openEditTask,
                                onDelete:
                                    (id) =>
                                        _deleteTaskImmediately(int.parse(id)),
                                onShare: _shareTaskOnWhatsApp,
                                onStatusChange: _updateTaskStatus,
                                onCreateSubtask: _openCreateSubtask,
                              )
                              : _viewMode == 'kanban'
                              ? KanbanBoardView(
                                tasks: _filteredTasks,
                                onEdit: _openEditTask,
                                onDelete:
                                    (id) =>
                                        _deleteTaskImmediately(int.parse(id)),
                                onShare: _shareTaskOnWhatsApp,
                                onStatusChange: _updateTaskStatus,
                                onCreateSubtask: _openCreateSubtask,
                              )
                              : TaskFlatCardView(
                                tasks: _filteredTasks,
                                onEdit: _openEditTask,
                                onDelete:
                                    (id) =>
                                        _deleteTaskImmediately(int.parse(id)),
                                onShare: _shareTaskOnWhatsApp,
                                onStatusChange: _updateTaskStatus,
                                onCreateSubtask: _openCreateSubtask,
                              ),
                    ),
          ),
        ],
      ),
    );
  }

  Widget _buildTaskCard(Task task) {
    final loggedInUser =
        AuthService.currentUser != null
            ? AuthService.currentUser!['username']
            : null;
    final isMyTask = loggedInUser != null && task.userName == loggedInUser;
    final cardColor =
      isMyTask ? const Color(0xFFFFF0B3) : const Color(0xFFFFF8D6);
    final badgeColor =
      isMyTask ? const Color(0xFFFFE082) : const Color(0xFFFFECB3);
    final textColor = Colors.black87;
    const Color navyBorder = Color(0xFF1A237E);

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
      elevation: 0,
      color: cardColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
        side: const BorderSide(color: navyBorder, width: 0.5),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(10, 4, 6, 4),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
              decoration: BoxDecoration(
                color: badgeColor,
                borderRadius: BorderRadius.circular(4),
              ),
              child: Text(
                '#${task.taskId}',
                style: TextStyle(
                  fontSize: _taskIdFontSize(),
                  fontWeight: FontWeight.bold,
                  color:
                      textColor == Colors.white ? Colors.white : Colors.blue,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                '${task.project ?? '-'}  •  ${task.taskName}',
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: _projectFontSize(),
                  color: textColor,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            IconButton(
              icon: Icon(
                Icons.edit,
                color: textColor == Colors.white ? Colors.white : Colors.blue,
                size: 16,
              ),
              onPressed: () => _openEditTask(task),
              constraints: const BoxConstraints(minWidth: 24, minHeight: 24),
              padding: EdgeInsets.zero,
              splashRadius: 16,
            ),
            IconButton(
              icon: Icon(
                Icons.delete,
                color: textColor == Colors.white ? Colors.white70 : Colors.red,
                size: 16,
              ),
              onPressed:
                  _canDeleteTask(task)
                      ? () => _deleteTaskImmediately(task.taskId ?? 0)
                      : null,
              constraints: const BoxConstraints(minWidth: 24, minHeight: 24),
              padding: EdgeInsets.zero,
              splashRadius: 16,
            ),
          ],
        ),
      ),
    );
  }

  // --- Helper Methods ---

  Widget _buildFilterBar() {
    final totalUsers = _getUserOptions().length - 1; // Exclude 'All'

    if (isMobile()) {
      return Container(
        padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
        color: Colors.grey[100],
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _buildPillButton('My Task', _filterMode == 'My Task', () {
                    setState(() {
                      _filterMode = 'My Task';
                      _applyFilters();
                    });
                  }),
                  const SizedBox(width: 4),
                  _buildPillButton('My Created', _filterMode == 'My Created', () {
                    setState(() {
                      _filterMode = 'My Created';
                      _applyFilters();
                    });
                  }),
                  const SizedBox(width: 4),
                  _build3DTeamButton(_filterMode == 'Team', () async {
                    if (mounted) {
                      setState(() {
                        _filterMode = 'Team';
                        _applyFilters();
                      });
                    }
                  }),
                  const SizedBox(width: 8),
                  _buildDropdownFilter(
                    'Due: $_selectedDueDate',
                    ['All', 'Today', 'Next 7 days', 'Past 7 days'],
                    _selectedDueDate,
                    (value) {
                      setState(() {
                        _selectedDueDate = value ?? 'All';
                        _applyFilters();
                      });
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _buildDropdownFilter(
                    'Status: $_selectedStatus',
                    ['All', 'Not Completed', 'In Progress', 'Completed'],
                    _selectedStatus,
                    (value) {
                      setState(() {
                        _selectedStatus = value ?? 'All';
                        _applyFilters();
                      });
                    },
                  ),
                  const SizedBox(width: 8),
                  _buildAssignedUsersFilter(totalUsers: totalUsers),
                  const SizedBox(width: 8),
                  _buildDropdownFilter(
                    'Project: $_selectedTeam',
                    _getTeamOptions(),
                    _selectedTeam,
                    (value) {
                      setState(() {
                        _selectedTeam = value ?? 'All';
                        _applyFilters();
                      });
                    },
                  ),
                  const SizedBox(width: 8),
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.red,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Material(
                      color: Colors.transparent,
                      child: InkWell(
                        onTap: () async {
                          final wasAdmin = _adminMode;
                          setState(() {
                            _filterMode = 'My Task';
                            _selectedStatus = 'Not Completed';
                            _selectedAssignedUsers.clear();
                            _selectedPriority = 'All';
                            _selectedDueDate = 'All';
                            _selectedTeam = 'All';
                            _searchController.clear();
                            _adminMode = false;
                            _applyFilters();
                          });
                          if (wasAdmin) {
                            await _loadTasks();
                          }
                        },
                        borderRadius: BorderRadius.circular(20),
                        child: const Padding(
                          padding: EdgeInsets.all(6),
                          child: Icon(
                            Icons.clear,
                            color: Colors.white,
                            size: 16,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      height: 50,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      color: Colors.grey[100],
      child: Row(
        children: [
          // Pill toggle buttons: My Task | My Created | Team
          Row(
            children: [
              _buildPillButton('My Task', _filterMode == 'My Task', () {
                setState(() {
                  _filterMode = 'My Task';
                  _applyFilters();
                });
              }),
              const SizedBox(width: 4),
              _buildPillButton('My Created', _filterMode == 'My Created', () {
                setState(() {
                  _filterMode = 'My Created';
                  _applyFilters();
                });
              }),
              const SizedBox(width: 4),
              _build3DTeamButton(_filterMode == 'Team', () async {
                if (mounted) {
                  setState(() {
                    _filterMode = 'Team';
                    _applyFilters();
                  });
                }
              }),
            ],
          ),
          const SizedBox(width: 12),
          // Dropdown filters
          Expanded(
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                _buildDropdownFilter(
                  'Status: $_selectedStatus',
                  ['All', 'Not Completed', 'In Progress', 'Completed'],
                  _selectedStatus,
                  (value) {
                    setState(() {
                      _selectedStatus = value ?? 'All';
                      _applyFilters();
                    });
                  },
                ),
                const SizedBox(width: 8),
                _buildAssignedUsersFilter(totalUsers: totalUsers),
                const SizedBox(width: 8),
                _buildDropdownFilter(
                  'Due: $_selectedDueDate',
                  ['All', 'Today', 'Next 7 days', 'Past 7 days'],
                  _selectedDueDate,
                  (value) {
                    setState(() {
                      _selectedDueDate = value ?? 'All';
                      _applyFilters();
                    });
                  },
                ),
                const SizedBox(width: 8),
                _buildDropdownFilter(
                  'Project: $_selectedTeam',
                  _getTeamOptions(),
                  _selectedTeam,
                  (value) {
                    setState(() {
                      _selectedTeam = value ?? 'All';
                      _applyFilters();
                    });
                  },
                ),
                const SizedBox(width: 8),
                // Clear button
                Container(
                  decoration: BoxDecoration(
                    color: Colors.red,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onTap: () async {
                        final wasAdmin = _adminMode;
                        setState(() {
                          _filterMode = 'My Task';
                          _selectedStatus = 'Not Completed';
                          _selectedAssignedUsers.clear();
                          _selectedPriority = 'All';
                          _selectedDueDate = 'All';
                          _selectedTeam = 'All';
                          _searchController.clear();
                          _adminMode = false;
                          _applyFilters();
                        });
                        // Reload normal tasks if we were in admin mode
                        if (wasAdmin) {
                          await _loadTasks();
                        }
                      },
                      borderRadius: BorderRadius.circular(20),
                      child: const Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              '×',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            SizedBox(width: 4),
                            Text(
                              'Clear',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          // Admin (All Task) button — only for auth_level == 1
          if (AuthService.currentUser?['auth_level'] == 1) ...[
            const SizedBox(width: 8),
            GestureDetector(
              onTap: _toggleAdminMode,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: _adminMode ? const Color(0xFF1565C0) : Colors.white,
                  border: Border.all(
                    color:
                        _adminMode
                            ? const Color(0xFF1565C0)
                            : Colors.blue.shade300,
                    width: 1.5,
                  ),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      _adminMode
                          ? Icons.admin_panel_settings
                          : Icons.admin_panel_settings_outlined,
                      size: 14,
                      color: _adminMode ? Colors.white : Colors.blue.shade700,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      'Admin (All Task)',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: _adminMode ? Colors.white : Colors.blue.shade700,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildPillButton(String label, bool isActive, VoidCallback onTap) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          decoration: BoxDecoration(
            color: isActive ? Colors.blue : Colors.white,
            border: Border.all(
              color: isActive ? Colors.blue : Colors.grey[300]!,
              width: 1,
            ),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: isActive ? Colors.white : Colors.grey[700],
            ),
          ),
        ),
      ),
    );
  }

  Widget _build3DTeamButton(bool isActive, VoidCallback onTap) {
    return ElevatedButton(
      onPressed: onTap,
      style: ElevatedButton.styleFrom(
        backgroundColor: isActive ? Colors.blue : Colors.grey[300],
        foregroundColor: isActive ? Colors.white : Colors.black,
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      ),
      child: const Text('Team'),
    );
  }

  Widget _buildDropdownFilter(
    String label,
    List<String> options,
    String current,
    ValueChanged<String?> onSelected,
  ) {
    return PopupMenuButton<String>(
      onSelected: onSelected,
      itemBuilder:
          (context) =>
              options
                  .map(
                    (option) => PopupMenuItem(
                      value: option,
                      child: Row(
                        children: [
                          if (option == current)
                            const Icon(
                              Icons.check,
                              color: Colors.blue,
                              size: 18,
                            ),
                          if (option == current) const SizedBox(width: 8),
                          Text(option),
                        ],
                      ),
                    ),
                  )
                  .toList(),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border.all(color: Colors.grey[300]!, width: 1),
          borderRadius: BorderRadius.circular(6),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
            ),
            const SizedBox(width: 4),
            const Icon(Icons.arrow_drop_down, size: 18),
          ],
        ),
      ),
    );
  }

  Widget _buildAssignedUsersFilter({required int totalUsers}) {
    final selectedCount = _selectedAssignedUsers.length;
    final label =
        selectedCount == 0
            ? 'Assigned: All'
            : 'Assigned: $selectedCount/$totalUsers';

    return KeyedSubtree(
      key: _assignedFilterKey,
      child: InkWell(
        onTap: _showAssignedFilterDropdown,
        borderRadius: BorderRadius.circular(6),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: selectedCount > 0 ? Colors.blue.shade50 : Colors.white,
            border: Border.all(
              color:
                  selectedCount > 0 ? Colors.blue.shade300 : Colors.grey[300]!,
              width: 1,
            ),
            borderRadius: BorderRadius.circular(6),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color:
                      selectedCount > 0 ? Colors.blue.shade700 : Colors.black87,
                ),
              ),
              const SizedBox(width: 4),
              const Icon(Icons.arrow_drop_down, size: 18),
            ],
          ),
        ),
      ),
    );
  }

  void _closeAssignedOverlay() {
    _assignedOverlayEntry?.remove();
    _assignedOverlayEntry = null;
  }

  void _showAssignedFilterDropdown() {
    // Toggle: close if already open
    if (_assignedOverlayEntry != null) {
      _closeAssignedOverlay();
      return;
    }

    final renderBox =
        _assignedFilterKey.currentContext?.findRenderObject() as RenderBox?;
    if (renderBox == null) return;

    final offset = renderBox.localToGlobal(Offset.zero);
    final size = renderBox.size;

    final allUsers =
        _getUserOptions().where((u) => u != 'All').toList()..sort();
    final draftSelection = Set<String>.from(_selectedAssignedUsers);
    final searchCtrl = TextEditingController();
    String search = '';

    late OverlayEntry entry;

    void close() {
      entry.remove();
      _assignedOverlayEntry = null;
      searchCtrl.dispose();
    }

    entry = OverlayEntry(
      builder: (ctx) {
        return Stack(
          children: [
            // Transparent barrier — tap outside to close
            Positioned.fill(
              child: GestureDetector(
                onTap: close,
                behavior: HitTestBehavior.translucent,
              ),
            ),
            // Popup anchored below the filter button
            Positioned(
              left: offset.dx,
              top: offset.dy + size.height + 4,
              child: Material(
                elevation: 6,
                borderRadius: BorderRadius.circular(10),
                clipBehavior: Clip.antiAlias,
                child: StatefulBuilder(
                  builder: (ctx2, setPopState) {
                    final filtered =
                        search.isEmpty
                            ? allUsers
                            : allUsers
                                .where(
                                  (u) => u.toLowerCase().contains(
                                    search.toLowerCase(),
                                  ),
                                )
                                .toList();

                    return SizedBox(
                      width: 270,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          // ── Header ───────────────────────────────────
                          Container(
                            color: Colors.blue,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 8,
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    '${draftSelection.length} selected',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                                TextButton(
                                  onPressed:
                                      () => setPopState(
                                        () =>
                                            draftSelection
                                              ..clear()
                                              ..addAll(allUsers),
                                      ),
                                  style: TextButton.styleFrom(
                                    foregroundColor: Colors.white,
                                    padding: EdgeInsets.zero,
                                    minimumSize: const Size(30, 24),
                                    tapTargetSize:
                                        MaterialTapTargetSize.shrinkWrap,
                                  ),
                                  child: const Text('All'),
                                ),
                                const SizedBox(width: 8),
                                TextButton(
                                  onPressed:
                                      () => setPopState(
                                        () => draftSelection.clear(),
                                      ),
                                  style: TextButton.styleFrom(
                                    foregroundColor: Colors.white,
                                    padding: EdgeInsets.zero,
                                    minimumSize: const Size(36, 24),
                                    tapTargetSize:
                                        MaterialTapTargetSize.shrinkWrap,
                                  ),
                                  child: const Text('None'),
                                ),
                                const SizedBox(width: 4),
                                GestureDetector(
                                  onTap: close,
                                  child: const Icon(
                                    Icons.close,
                                    color: Colors.white,
                                    size: 18,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          // ── Search ───────────────────────────────────
                          Padding(
                            padding: const EdgeInsets.all(8),
                            child: TextField(
                              controller: searchCtrl,
                              autofocus: true,
                              onChanged: (v) => setPopState(() => search = v),
                              decoration: InputDecoration(
                                hintText: 'Search user...',
                                prefixIcon: const Icon(Icons.search),
                                isDense: true,
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(6),
                                ),
                              ),
                            ),
                          ),
                          // ── Checkbox list ─────────────────────────────
                          ConstrainedBox(
                            constraints: const BoxConstraints(maxHeight: 260),
                            child: SingleChildScrollView(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children:
                                    filtered.map((user) {
                                      return CheckboxListTile(
                                        value: draftSelection.contains(user),
                                        dense: true,
                                        controlAffinity:
                                            ListTileControlAffinity.leading,
                                        contentPadding:
                                            const EdgeInsets.symmetric(
                                              horizontal: 8,
                                            ),
                                        title: Text(
                                          user,
                                          style: const TextStyle(fontSize: 14),
                                        ),
                                        onChanged:
                                            (v) => setPopState(() {
                                              if (v ?? false) {
                                                draftSelection.add(user);
                                              } else {
                                                draftSelection.remove(user);
                                              }
                                            }),
                                      );
                                    }).toList(),
                              ),
                            ),
                          ),
                          // ── Footer ────────────────────────────────────
                          Padding(
                            padding: const EdgeInsets.fromLTRB(8, 4, 8, 8),
                            child: Row(
                              children: [
                                TextButton(
                                  onPressed: close,
                                  child: const Text('Cancel'),
                                ),
                                const Spacer(),
                                ElevatedButton(
                                  onPressed: () {
                                    setState(() {
                                      _selectedAssignedUsers
                                        ..clear()
                                        ..addAll(draftSelection);
                                    });
                                    _applyFilters();
                                    close();
                                  },
                                  child: const Text('Apply'),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ),
          ],
        );
      },
    );

    _assignedOverlayEntry = entry;
    Overlay.of(context).insert(entry);
  }

  Widget _multiSelectFilterChip(
    String label,
    List<String> selected,
    List<String> opts,
    ValueChanged<List<String>> onSel,
  ) {
    // This method is no longer used - kept for reference
    return const SizedBox.shrink();
  }

  Widget _filterChip(
    String label,
    String current,
    List<String> opts,
    ValueChanged<String?> onSel,
  ) {
    // This method is no longer used - kept for reference
    return const SizedBox.shrink();
  }

  void _showUserSelectionDialog(
    List<String> users,
    String currentUser,
    ValueChanged<String?> onSel,
  ) {
    // This method is no longer used - kept for reference
  }

  List<String> _getStatusOptions() => [
    'All',
    'Not Completed',
    'Not Started',
    'In Progress',
    'Completed',
    'Blocked',
    'On Hold',
    'Cancelled',
  ];

  List<String> _getUserOptions() {
    if (_allUsernames.isNotEmpty) {
      return ['All', ..._allUsernames];
    }
    // Fallback: derive from loaded tasks
    return [
      'All',
      ..._allTasks.map((t) => t.userName).whereType<String>().toSet().toList()
        ..sort(),
    ];
  }

  List<String> _getCreatedByOptions() => [
    'All',
    ..._allTasks
        .map((t) => t.createdBy ?? '')
        .where((v) => v.isNotEmpty)
        .toSet(),
  ];
  List<String> _getPriorityOptions() => [
    'All',
    'Low',
    'Medium',
    'High',
    'Critical',
  ];

  List<String> _getDueDateOptions() => [
    'All',
    'Today',
    'Next 7 days',
    'Past 7 days',
  ];

  List<String> _getTeamOptions() => [
    'All',
    ..._allTasks
        .map((t) => t.project ?? '')
        .where((v) => v.isNotEmpty)
        .toSet()
        .toList()
      ..sort(),
  ];

  Color _getPriorityColor(String p) {
    switch (p.toLowerCase()) {
      case 'high':
        return Colors.red;
      case 'medium':
        return Colors.orange[900]!;
      default:
        return Colors.green[700]!;
    }
  }

  // Status options for cycling
  final List<String> _statusOptions = [
    'Not Started',
    'In Progress',
    'Completed',
    'Blocked',
    'On Hold',
    'Cancelled',
    'Not Completed',
  ];

  /// Update task status and sync with backend
  Future<void> _updateTaskStatus(Task task, String newStatus) async {
    try {
      // Validate task ID
      if (task.id == null) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Error: Invalid task ID'),
              backgroundColor: Colors.red,
              duration: Duration(seconds: 2),
            ),
          );
        }
        return;
      }

      // Update local state immediately for UI responsiveness
      final index = _allTasks.indexWhere((t) => t.taskId == task.taskId);
      if (index != -1) {
        final now = DateTime.now();
        // If only updatedAt is changed, keep other fields as is
        final updatedTask = task.copyWith(
          statusProgress: newStatus.isEmpty ? task.statusProgress : newStatus,
          createdAt: task.createdAt ?? now,
          updatedAt: task.updatedAt,
        );
        setState(() {
          _allTasks[index] = updatedTask;
          _applyFilters();
        });

        // Update backend
        await TaskService.updateTask(task.id!, updatedTask);

        if (mounted) {
          ScaffoldMessenger.of(context).hideCurrentSnackBar();
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                newStatus.isEmpty
                    ? 'Actual End updated ✓'
                    : 'Status updated to: $newStatus ✓',
              ),
              backgroundColor: Colors.green,
              duration: const Duration(seconds: 2),
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        final errorMsg = e.toString();
        // Check if it's actually a success message
        if (errorMsg.contains('successfully') || errorMsg.contains('Success')) {
          ScaffoldMessenger.of(context).hideCurrentSnackBar();
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: const Text('Status updated successfully ✓'),
              backgroundColor: Colors.green,
              duration: const Duration(seconds: 2),
            ),
          );
        } else {
          ScaffoldMessenger.of(context).hideCurrentSnackBar();
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Error updating status: $e'),
              backgroundColor: Colors.red,
              duration: const Duration(seconds: 3),
            ),
          );
        }
      }
    }
  }

  /// Show status menu for user to select new status
  void _showStatusMenu(Task task, Offset position) {
    final RenderBox overlay =
        Overlay.of(context).context.findRenderObject() as RenderBox;
    showMenu<String>(
      context: context,
      position: RelativeRect.fromRect(
        position & const Size(40, 40),
        Offset.zero & overlay.size,
      ),
      items:
          _statusOptions.map((status) {
            return PopupMenuItem<String>(
              value: status,
              child: Row(
                children: [
                  Icon(
                    status == task.statusProgress ? Icons.check : null,
                    color: status == task.statusProgress ? Colors.blue : null,
                    size: 16,
                  ),
                  const SizedBox(width: 8),
                  Text(status),
                ],
              ),
            );
          }).toList(),
    ).then((selectedStatus) {
      if (selectedStatus != null && selectedStatus != task.statusProgress) {
        _updateTaskStatus(task, selectedStatus);
      }
    });
  }

  Future<void> _updateTaskRemarks(Task task, String newRemarks) async {
    if (task.id == null) return;
    final index = _allTasks.indexWhere((t) => t.taskId == task.taskId);
    if (index == -1) return;
    final updatedTask = task.copyWith(remarks: newRemarks);
    setState(() {
      _allTasks[index] = updatedTask;
      _applyFilters();
    });
    try {
      await TaskService.updateTask(task.id!, updatedTask);
      if (mounted) {
        ScaffoldMessenger.of(context).hideCurrentSnackBar();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Remarks updated ✓'),
            backgroundColor: Colors.green,
            duration: Duration(seconds: 2),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        final msg = e.toString();
        if (msg.contains('successfully') || msg.contains('Success')) {
          ScaffoldMessenger.of(context).hideCurrentSnackBar();
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Remarks updated ✓'),
              backgroundColor: Colors.green,
              duration: Duration(seconds: 2),
            ),
          );
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Error saving remarks: $e'),
              backgroundColor: Colors.red,
              duration: const Duration(seconds: 3),
            ),
          );
        }
      }
    }
  }

  void _openEditTask(Task task) {
    print('DEBUG: Opening quick task dialog for editing task: ${task.taskId}');
    try {
      _showCreateQuickTaskDialog(editingTask: task);
    } catch (e) {
      print('ERROR in Edit Task: $e');
    }
  }

  void _openCreateSubtask(Task task) {
    print('DEBUG: Create Subtask clicked for task: ${task.taskId}');

    // Show dialog to create subtask
    _showCreateSubtaskDialog(task);
  }

  Future<void> _showCreateSubtaskDialog(Task parentTask) async {
    // Create temporary text controllers for this dialog
    final TextEditingController taskNameController = TextEditingController(
      text: parentTask.taskName,
    );
    final TextEditingController remarksController = TextEditingController();
    String? selectedUserName = _userNames.isNotEmpty ? _userNames[0] : null;
    String selectedPriority = 'Medium';
    final List<String> priorityOptions = ['Low', 'Medium', 'High', 'Critical'];

    // Load user names if not already loaded
    if (_userNames.isEmpty) {
      try {
        final users = await UserService.fetchAllUsers();
        _userNames = users.map((u) => u.username).toList();
        if (_userNames.isNotEmpty) {
          selectedUserName = _userNames[0];
        }
      } catch (e) {
        print('ERROR loading users: $e');
      }
    }

    if (!mounted) return;

    showDialog(
      context: context,
      builder: (BuildContext dialogContext) {
        return StatefulBuilder(
          builder: (BuildContext context, StateSetter setState) {
            return AlertDialog(
              title: const Text('Create Subtask'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Parent Task (non-editable)
                    Container(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: TextField(
                        enabled: false,
                        controller: TextEditingController(
                          text: 'Parent Task ID: ${parentTask.taskId}',
                        ),
                        decoration: InputDecoration(
                          labelText: 'Parent Task',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),

                    // User name dropdown
                    Container(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: DropdownButtonFormField<String>(
                        initialValue: selectedUserName,
                        decoration: InputDecoration(
                          labelText: 'Assign To',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        items:
                            _userNames.map((String userName) {
                              return DropdownMenuItem<String>(
                                value: userName,
                                child: Text(userName),
                              );
                            }).toList(),
                        onChanged: (String? newValue) {
                          setState(() {
                            selectedUserName = newValue;
                          });
                        },
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Priority dropdown
                    Container(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: DropdownButtonFormField<String>(
                        initialValue: selectedPriority,
                        decoration: InputDecoration(
                          labelText: 'Priority',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        items:
                            priorityOptions.map((String priority) {
                              return DropdownMenuItem<String>(
                                value: priority,
                                child: Text(priority),
                              );
                            }).toList(),
                        onChanged: (String? newValue) {
                          setState(() {
                            selectedPriority = newValue ?? 'Medium';
                          });
                        },
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Task name text box
                    Container(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: TextField(
                        controller: taskNameController,
                        decoration: InputDecoration(
                          labelText: 'Subtask Name',
                          hintText: 'Enter subtask name',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        maxLines: 3,
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Remarks text box
                    Container(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: TextField(
                        controller: remarksController,
                        decoration: InputDecoration(
                          labelText: 'Remarks',
                          hintText: 'Enter remarks (optional)',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        maxLines: 2,
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () {
                    // Clean up and close
                    taskNameController.dispose();
                    remarksController.dispose();
                    Navigator.of(context).pop();
                  },
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  onPressed: () async {
                    // Validate inputs
                    if (taskNameController.text.trim().isEmpty) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Please enter a subtask name'),
                          backgroundColor: Colors.orange,
                        ),
                      );
                      return;
                    }

                    if (selectedUserName == null) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Please select a user'),
                          backgroundColor: Colors.orange,
                        ),
                      );
                      return;
                    }

                    try {
                      // Create subtask
                      final today = DateTime.now();
                      final newSubtask = Task(
                        id: null,
                        userName: selectedUserName ?? '',
                        role: 'Team Member',
                        taskName: taskNameController.text.trim(),
                        project: parentTask.project,
                        assetId: parentTask.assetId,
                        priority: selectedPriority,
                        dateStart: today,
                        dateEnd: today.add(const Duration(days: 3)),
                        statusProgress: 'Not Started',
                        remarks: remarksController.text.trim(),
                        createdBy:
                            AuthService.currentUser?['username']?.toString() ??
                            '',
                        lastUpdate: DateTime.now().toString(),
                        effortHrs: null,
                        others:
                            parentTask.taskId
                                .toString(), // Store parent task ID in 'others' field
                        createdAt: null,
                        updatedAt: null,
                      );

                      // Call API to create subtask
                      await TaskService.createTask(newSubtask);

                      if (!mounted) {
                        taskNameController.dispose();
                        remarksController.dispose();
                        return;
                      }

                      // Close dialog
                      Navigator.of(context).pop();

                      // Reload tasks
                      await _loadTasks();

                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Subtask created successfully!'),
                          backgroundColor: Colors.green,
                        ),
                      );
                    } catch (e) {
                      print('ERROR creating subtask: $e');
                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('Error creating subtask: $e'),
                            backgroundColor: Colors.red,
                          ),
                        );
                      }
                    } finally {
                      taskNameController.dispose();
                      remarksController.dispose();
                    }
                  },
                  child: const Text('Create Subtask'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Future<void> _showCreateQuickTaskDialog({Task? editingTask}) async {
    // If editing a task, prefill fields
    if (editingTask != null) {
      _quickProjectController.text = editingTask.project ?? '';
      _selectedUsers = {editingTask.userName};
      _quickTaskNameController.text = editingTask.taskName ?? '';
      _quickAssetNameController.text = editingTask.assetName ?? '';
      _quickAssetIdController.text = editingTask.assetId ?? '';
      _quickRemarksController.text = editingTask.remarks ?? '';
      _quickEffortHrsController.text = editingTask.effortHrs?.toString() ?? '';
      _quickDateStart = editingTask.dateStart ?? DateTime.now();
      _quickDateEnd =
          editingTask.dateEnd ?? DateTime.now().add(const Duration(days: 3));
      _quickPriority = editingTask.priority ?? 'Medium';
      _showMoreFields = true;
    } else {
      _quickProjectController.clear();
      _selectedUsers.clear();
      _quickTaskNameController.clear();
      _quickAssetNameController.clear();
      _quickAssetIdController.clear();
      _quickRemarksController.clear();
      _quickEffortHrsController.clear();
      _quickDateStart = DateTime.now();
      _quickDateEnd = DateTime.now().add(const Duration(days: 3));
      _quickPriority = 'Medium';
      _showMoreFields = false;

      // Pre-fill default team and logged-in user
      final loggedInUsername =
          AuthService.currentUser?['username']?.toString() ?? '';
      if (loggedInUsername.isNotEmpty) {
        _selectedUsers = {loggedInUsername};
        try {
          final defaults = await TeamService.fetchQuickTaskTeamDefaults(
            userName: loggedInUsername,
          );
          if (defaults.defaultTeamName != null &&
              defaults.defaultTeamName!.isNotEmpty) {
            _quickProjectController.text = defaults.defaultTeamName!;
          }
        } catch (e) {
          print('Error loading default team: $e');
        }
      }
    }

    // Load teams
    List<String> allTeams = [];
    try {
      final teams = await TeamService.fetchAllTeams();
      for (var team in teams) {
        allTeams.add(team.teamName ?? '');
      }
    } catch (e) {
      print('Error loading teams: $e');
    }

    // Load users
    List<String> allUsers = [];
    try {
      final users = await UserService.fetchAllUsers();
      for (var user in users) {
        allUsers.add(user.username ?? '');
      }
    } catch (e) {
      print('Error loading users: $e');
    }

    if (!mounted) return;

    showDialog(
      context: context,
      builder:
          (BuildContext context) => QuickTaskDialogWidget(
            editingTask: editingTask,
            allTeams: allTeams,
            allUsers: allUsers,
            projectController: _quickProjectController,
            selectedUsers: _selectedUsers,
            taskNameController: _quickTaskNameController,
            assetIdController: _quickAssetIdController,
            remarksController: _quickRemarksController,
            effortHrsController: _quickEffortHrsController,
            dateStart: _quickDateStart,
            dateEnd: _quickDateEnd,
            priority: _quickPriority,
            showMoreFields: _showMoreFields,
            onTaskCreated: _loadTasks,
          ),
    );
  }

  void _openCreateTask() {
    print('DEBUG: Opening create quick task dialog');
    _showCreateQuickTaskDialog();
  }

  Future<void> _openCreateQCTask(Task task) async {
    print('DEBUG: Opening QC task creation for task: ${task.taskId}');
    try {
      // Get the Team Lead of QC_Team
      final teamLeadUsername = await TeamService.getTeamLeadUsername('QC_Team');
      final loggedInUser =
          AuthService.currentUser?['username']?.toString() ?? '';

      final today = DateTime.now();
      final qcTask = Task(
        id: null,
        userName: teamLeadUsername ?? task.userName,
        role: 'Team Lead',
        taskName: 'QC Task for: ${task.taskName}',
        project: 'QC_Team',
        assetId: task.taskName,
        priority: task.priority,
        dateStart: today,
        dateEnd: today.add(const Duration(days: 1)),
        statusProgress: 'In Progress',
        remarks: '',
        createdBy: loggedInUser,
        lastUpdate: DateTime.now().toString(),
        effortHrs: null,
        others: null,
        createdAt: null,
        updatedAt: null,
      );

      if (!mounted) {
        print('DEBUG: Widget unmounted, skipping QC task navigation');
        return;
      }
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (c) => CreateTaskScreen(task: qcTask, isQCTask: true),
        ),
      ).then((v) {
        if (!mounted) return;
        if (v == true) {
          _loadTasks();
        }
      });
    } catch (e) {
      print('ERROR in QC Task: $e');
    }
  }

  bool _canDeleteTask(Task task) {
    final loggedInUser = AuthService.currentUser?['username'];
    final authLevel = AuthService.currentUser?['auth_level'] as int?;
    final createdBy = task.createdBy;

    // Admin (auth_level == 1) can delete any task
    if (authLevel == 1) return true;

    // User can delete tasks they created
    if (loggedInUser != null &&
        createdBy != null &&
        loggedInUser == createdBy) {
      return true;
    }

    return false;
  }

  Future<void> _deleteTaskImmediately(int id) async {
    final task = _allTasks.firstWhere(
      (t) => t.taskId == id,
      orElse:
          () => Task(
            userName: '',
            taskName: '',
            priority: 'Low',
            statusProgress: 'Not Started',
          ),
    );

    // Check permission before deleting
    if (!_canDeleteTask(task)) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'You can only delete tasks you created or as an admin',
            ),
            backgroundColor: Colors.red,
            duration: Duration(seconds: 3),
          ),
        );
      }
      return;
    }

    setState(() => _allTasks.removeWhere((t) => t.taskId == id));
    _applyFilters();
    await TaskService.deleteTask(id);
  }

  Future<void> _shareTaskOnWhatsApp(Task task) async {
    try {
      // Fetch current user's phone number from database
      final phoneNumber = await UserService.getCurrentUserPhone();

      if (phoneNumber == null || phoneNumber.isEmpty) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'Phone number not found. Update profile with: +91-9825582222',
              ),
              backgroundColor: Colors.orange,
              duration: Duration(seconds: 4),
            ),
          );
        }
        return;
      }

      print('[Share] Phone: $phoneNumber');

      await WhatsAppService.shareTaskOnWhatsApp(
        task: task,
        phoneNumber: phoneNumber,
      );

      // Show success message
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Opening WhatsApp...'),
            backgroundColor: Colors.green,
            duration: Duration(seconds: 2),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('$e'),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 5),
          ),
        );
      }
    }
  }
}
