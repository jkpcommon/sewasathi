import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'dart:io' show Platform;
import 'package:shared_preferences/shared_preferences.dart';
import '../models/task_model.dart';
import '../services/auth_service.dart';
import '../services/task_service.dart';
import '../services/user_service.dart';
import '../services/team_service.dart';
import '../services/whatsapp_service.dart';
import '../widgets/tasks_table_view.dart';
import '../widgets/modern_card_3d_view.dart';
import '../utils/platform_utils.dart';
import 'task_master_screen.dart';

class MyTasksScreen extends StatefulWidget {
  const MyTasksScreen({super.key});

  @override
  State<MyTasksScreen> createState() => _MyTasksScreenState();
}

class _MyTasksScreenState extends State<MyTasksScreen> {
  List<Task> _allTasks = [];
  List<Task> _filteredTasks = [];
  bool _isLoading = true;
  String? _error;
  String _viewMode =
      'grid'; // 'grid' or 'table' - will be set in initState based on platform
  int? _selectedTaskId; // Track selected task for row highlighting

  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();
  late FocusNode _keyboardFocusNode;
  List<String> _selectedStatuses = ['All'];
  String _selectedUser = 'All';

  // For subtask dialog
  List<String> _userNames = [];
  String? _selectedSubtaskUser;
  final TextEditingController _subtaskNameController = TextEditingController();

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
    _loadUsers();
    _loadTasks();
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
    final savedViewMode = prefs.getString('tasks_view_mode');

    if (mounted && savedViewMode != null) {
      setState(() {
        _viewMode = savedViewMode;
      });
    }
  }

  Future<void> _toggleViewMode() async {
    // Only allow toggle on desktop/web
    if (!isDesktopOrWeb()) return;

    // Cycle through: grid -> table -> card3d -> grid
    String newMode;
    if (_viewMode == 'grid') {
      newMode = 'table';
    } else if (_viewMode == 'table') {
      newMode = 'card3d';
    } else {
      newMode = 'grid';
    }

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('tasks_view_mode', newMode);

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
      final user = AuthService.currentUser;
      final username = user != null ? user['username'] : null;
      final personalTasks =
          username == null
              ? <Task>[]
              : tasks.where((t) => t.userName == username).toList();
      if (!mounted) return;
      setState(() {
        _allTasks = personalTasks;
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

  Future<void> _loadUsers() async {
    try {
      final users = await UserService.fetchAllUsers();
      if (mounted) {
        setState(() {
          _userNames = users.map((u) => u.username).toList();
        });
      }
    } catch (e) {
      debugPrint('Error loading users: $e');
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    _subtaskNameController.dispose();
    _searchFocusNode.dispose();
    _keyboardFocusNode.dispose();
    super.dispose();
  }

  void _applyFilters() {
    final query = _searchController.text.toLowerCase();
    setState(() {
      _filteredTasks =
          _allTasks.where((task) {
            final matchStatus =
                task.statusProgress == 'Daily' || // Daily tasks always show
                _selectedStatuses.contains('All') ||
                _selectedStatuses.contains(task.statusProgress) ||
                (_selectedStatuses.contains('Not Completed') &&
                    task.statusProgress != 'Completed');
            final matchUser =
                _selectedUser == 'All' || task.userName == _selectedUser;
            final matchSearch =
                task.taskName.toLowerCase().contains(query) ||
                task.taskId.toString().contains(query) ||
                (task.project?.toLowerCase() ?? '').contains(query);

            return matchStatus && matchUser && matchSearch;
          }).toList();
    });
  }

  void _handleKeyEvent(RawKeyEvent event) {
    if (event is RawKeyDownEvent) {
      if (event.isControlPressed &&
          event.logicalKey == LogicalKeyboardKey.keyT) {
        _openCreateTask();
      } else if (event.isShiftPressed &&
          event.logicalKey == LogicalKeyboardKey.keyT) {
        _openCreateSubtask();
      } else if (event.logicalKey == LogicalKeyboardKey.f4) {
        _toggleViewMode();
      } else if (event.logicalKey == LogicalKeyboardKey.f5) {
        _loadTasks();
      } else if (event.logicalKey == LogicalKeyboardKey.delete) {
        _deleteSelectedTask();
      } else if (event.logicalKey == LogicalKeyboardKey.f2) {
        _editSelectedTask();
      } else if (event.logicalKey == LogicalKeyboardKey.f3) {
        _searchFocusNode.requestFocus();
      } else if (event.logicalKey == LogicalKeyboardKey.arrowDown) {
        _selectNextTask();
      } else if (event.logicalKey == LogicalKeyboardKey.arrowUp) {
        _selectPreviousTask();
      }
    }
  }

  void _selectNextTask() {
    if (_filteredTasks.isEmpty) return;

    int nextIndex = 0;
    if (_selectedTaskId != null) {
      // Find the current selected task in the filtered list
      final currentIndex = _filteredTasks.indexWhere(
        (t) => t.taskId == _selectedTaskId,
      );
      if (currentIndex != -1 && currentIndex < _filteredTasks.length - 1) {
        nextIndex = currentIndex + 1;
      }
    }

    setState(() {
      _selectedTaskId = _filteredTasks[nextIndex].taskId;
    });
  }

  void _selectPreviousTask() {
    if (_filteredTasks.isEmpty) return;

    int prevIndex = 0;
    if (_selectedTaskId != null) {
      // Find the current selected task in the filtered list
      final currentIndex = _filteredTasks.indexWhere(
        (t) => t.taskId == _selectedTaskId,
      );
      if (currentIndex > 0) {
        prevIndex = currentIndex - 1;
      }
    }

    setState(() {
      _selectedTaskId = _filteredTasks[prevIndex].taskId;
    });
  }

  @override
  Widget build(BuildContext context) {
    Widget scaffold = Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
        elevation: 0,
        titleSpacing: 10,
        title: Row(
          children: [
            Expanded(
              flex: 0,
              child: Container(
                height: 40,
                width: 250,
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _searchController,
                        focusNode: _searchFocusNode,
                        onChanged: (value) => _applyFilters(),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                        ),
                        decoration: const InputDecoration(
                          hintText: "Search tasks...",
                          hintStyle: TextStyle(
                            color: Colors.white70,
                            fontSize: 14,
                          ),
                          prefixIcon: Icon(
                            Icons.search,
                            color: Colors.white70,
                            size: 20,
                          ),
                          border: InputBorder.none,
                          contentPadding: EdgeInsets.symmetric(vertical: 10),
                        ),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.refresh, color: Colors.white),
                      tooltip: 'Refresh',
                      onPressed: _loadTasks,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 12),
            if (isDesktopOrWeb())
              Tooltip(
                message:
                    _viewMode == 'grid'
                        ? 'Switch to Table View'
                        : _viewMode == 'table'
                        ? 'Switch to 3D Card View'
                        : 'Switch to Grid View',
                child: IconButton(
                  icon: Icon(
                    _viewMode == 'grid'
                        ? Icons.table_chart
                        : _viewMode == 'table'
                        ? Icons.dashboard_customize
                        : Icons.view_agenda,
                    color: Colors.white,
                  ),
                  onPressed: _toggleViewMode,
                ),
              ),
            IconButton(
              onPressed: _openCreateTask,
              icon: const Icon(Icons.add_box, size: 30),
            ),
          ],
        ),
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
                                onShare: _shareTaskOnWhatsApp,
                                onRemarksChanged: _updateTaskRemarks,
                                selectedTaskId: _selectedTaskId,
                                onTaskSelected: (taskId) {
                                  setState(() {
                                    _selectedTaskId = taskId;
                                  });
                                  // Request focus to enable arrow key navigation
                                  _keyboardFocusNode.requestFocus();
                                },
                                onCreateSubtask: (task) {
                                  print(
                                    'DEBUG: Create Subtask clicked for task: ${task.taskId}',
                                  );
                                  try {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder:
                                            (c) => CreateTaskScreen(
                                              parentTask: task,
                                              isSubtask: true,
                                            ),
                                      ),
                                    ).then((v) {
                                      // Check if widget is still in tree before using context
                                      if (!mounted) return;
                                      if (v == true) {
                                        _loadTasks();
                                      }
                                    });
                                    print(
                                      'DEBUG: Create Subtask navigation pushed successfully',
                                    );
                                  } catch (e) {
                                    print(
                                      'ERROR in Create Subtask navigation: $e',
                                    );
                                    // Check mounted status before showing SnackBar
                                    if (mounted) {
                                      ScaffoldMessenger.of(
                                        context,
                                      ).showSnackBar(
                                        SnackBar(
                                          content: Text('Navigation error: $e'),
                                        ),
                                      );
                                    }
                                  }
                                },
                              )
                              : ModernCard3DView(
                                tasks: _filteredTasks,
                                onEdit: _openEditTask,
                                onDelete:
                                    (id) =>
                                        _deleteTaskImmediately(int.parse(id)),
                                onQC: _openCreateQCTask,
                                onShare: _shareTaskOnWhatsApp,
                                onCreateSubtask: (task) {
                                  print(
                                    'DEBUG: Create Subtask clicked for task: ${task.taskId}',
                                  );
                                  try {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder:
                                            (c) => CreateTaskScreen(
                                              parentTask: task,
                                              isSubtask: true,
                                            ),
                                      ),
                                    ).then((v) {
                                      // Check if widget is still in tree before using context
                                      if (!mounted) return;
                                      if (v == true) {
                                        _loadTasks();
                                      }
                                    });
                                    print(
                                      'DEBUG: Create Subtask navigation pushed successfully',
                                    );
                                  } catch (e) {
                                    print(
                                      'ERROR in Create Subtask navigation: $e',
                                    );
                                    // Check mounted status before showing SnackBar
                                    if (mounted) {
                                      ScaffoldMessenger.of(
                                        context,
                                      ).showSnackBar(
                                        SnackBar(
                                          content: Text('Navigation error: $e'),
                                        ),
                                      );
                                    }
                                  }
                                },
                              ),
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

  Widget _buildTaskCard(Task task) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final isSelected = _selectedTaskId == task.taskId;

    Color cardColor = Colors.white;
    Color textColor = Colors.black87;
    Color badgeColor = Colors.blue.shade50;
    const Color navyBorder = Color(0xFF1A237E);

    // Set card color strictly by date, but override with selection color if selected
    if (isSelected) {
      cardColor = Colors.blue.shade300.withOpacity(0.7);
      textColor = Colors.black87;
    } else if (task.dateStart != null) {
      final startDate = DateTime(
        task.dateStart!.year,
        task.dateStart!.month,
        task.dateStart!.day,
      );
      final endDate =
          task.dateEnd != null
              ? DateTime(
                task.dateEnd!.year,
                task.dateEnd!.month,
                task.dateEnd!.day,
              )
              : null;
      if (today.isBefore(startDate)) {
        cardColor = Colors.blue[50]!; // not started
      } else if (endDate != null && (today.isAfter(endDate))) {
        cardColor = Colors.grey[200]!; // finished
      } else {
        cardColor = Colors.yellow[100]!; // started and not finished
      }
    }

    return GestureDetector(
      onTap: () {
        setState(() => _selectedTaskId = isSelected ? null : task.taskId);
        // Request focus to enable arrow key navigation
        _keyboardFocusNode.requestFocus();
      },
      onDoubleTap: () => _openEditTask(task),
      onLongPress: () {
        print('DEBUG: Long press on task: ${task.taskId}');
        try {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder:
                  (c) => CreateTaskScreen(parentTask: task, isSubtask: true),
            ),
          ).then((v) {
            if (!mounted) return;
            if (v == true) {
              _loadTasks();
            }
          });
        } catch (e) {
          print('ERROR in Create Subtask (long press): $e');
        }
      },
      onSecondaryTapDown:
          (details) => _showTaskContextMenu(context, task, details),
      behavior: HitTestBehavior.translucent,
      child: Stack(
        children: [
          Card(
            margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
            elevation: isSelected ? 8 : 0,
            color: isSelected ? Colors.blue[100] : cardColor,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
              side: BorderSide(
                color: isSelected ? Colors.blue[700]! : navyBorder,
                width: isSelected ? 3 : 0.5,
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(8, 3, 4, 2),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Row 1: ID, Name, Priority
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 1,
                        ),
                        decoration: BoxDecoration(
                          color: badgeColor,
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          "#${task.taskId}",
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.normal,
                            color:
                                textColor == Colors.white
                                    ? Colors.white
                                    : Colors.blue,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          task.taskName,
                          style: TextStyle(
                            fontWeight: FontWeight.normal,
                            fontSize: 15,
                            color: textColor,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      Text(
                        task.priority.toUpperCase(),
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.normal,
                          color:
                              textColor == Colors.white
                                  ? Colors.white
                                  : _getPriorityColor(task.priority),
                        ),
                      ),
                    ],
                  ),
                  const Divider(height: 4, thickness: 0.5),

                  // Row 2: Project Info
                  Text(
                    "Proj: ${task.project ?? '-'}",
                    style: TextStyle(
                      fontSize: 13,
                      color: textColor,
                      fontWeight: FontWeight.normal,
                    ),
                  ),

                  // Row 3: Status, User, and Actions (Edit/Delete) on ONE HORIZONTAL LINE
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          "Start: ${task.dateStart != null ? '${task.dateStart!.year}-${task.dateStart!.month.toString().padLeft(2, '0')}-${task.dateStart!.day.toString().padLeft(2, '0')}' : '-'} (${task.userName})",
                          style: TextStyle(
                            fontSize: 13,
                            color: textColor,
                            fontWeight: FontWeight.normal,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      // Icons side-by-side on the same line
                      Tooltip(
                        message: 'Create Subtask',
                        child: IconButton(
                          icon: Icon(
                            Icons.add_task,
                            color:
                                textColor == Colors.white
                                    ? Colors.white
                                    : Colors.blue,
                            size: 20,
                          ),
                          onPressed: () {
                            print(
                              '✅ ICON BUTTON PRESSED for task: ${task.taskName}',
                            );
                            try {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder:
                                      (c) => CreateTaskScreen(
                                        parentTask: task,
                                        isSubtask: true,
                                      ),
                                ),
                              ).then((v) {
                                if (!mounted) return;
                                if (v == true) {
                                  _loadTasks();
                                }
                              });
                            } catch (e) {
                              print('ERROR in Create Subtask (icon): $e');
                            }
                          },
                          constraints: const BoxConstraints(),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                        ),
                      ),
                      Tooltip(
                        message: 'Delete',
                        child: IconButton(
                          icon: Icon(
                            Icons.delete,
                            color:
                                textColor == Colors.white
                                    ? Colors.white70
                                    : Colors.red,
                            size: 20,
                          ),
                          onPressed:
                              () => _deleteTaskImmediately(task.taskId ?? 0),
                          constraints: const BoxConstraints(),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          // Selection checkmark indicator
          if (isSelected)
            Positioned(
              top: 8,
              right: 8,
              child: Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: Colors.blue[700],
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.check, color: Colors.white, size: 16),
              ),
            ),
        ],
      ),
    );
  }

  // --- Helper Methods ---

  Widget _buildFilterBar() {
    return Container(
      height: 44,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      color: Colors.grey[100],
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: [
          _multiSelectFilterChip(
            'Status',
            _selectedStatuses,
            _getStatusOptions(),
            (v) => setState(() => _selectedStatuses = v),
          ),
          const SizedBox(width: 8),
          _filterChip(
            'User',
            _selectedUser,
            _getUserOptions(),
            (v) => setState(() => _selectedUser = v!),
          ),
        ],
      ),
    );
  }

  Widget _multiSelectFilterChip(
    String label,
    List<String> selected,
    List<String> opts,
    ValueChanged<List<String>> onSel,
  ) {
    return PopupMenuButton<String>(
      onSelected: (v) {
        List<String> newSelected = List.from(selected);
        if (v == 'All') {
          newSelected = ['All'];
        } else if (v == 'Not Completed') {
          if (newSelected.contains('Not Completed')) {
            newSelected.remove('Not Completed');
          } else {
            newSelected.remove('All');
            newSelected.add('Not Completed');
          }
        } else {
          if (newSelected.contains(v)) {
            newSelected.remove(v);
          } else {
            newSelected.remove('All');
            newSelected.remove('Not Completed');
            newSelected.add(v);
          }
        }
        if (newSelected.isEmpty) newSelected = ['All'];
        onSel(newSelected);
        _applyFilters();
      },
      itemBuilder:
          (ctx) =>
              opts
                  .map(
                    (o) => CheckedPopupMenuItem(
                      value: o,
                      checked: selected.contains(o),
                      child: Text(o),
                    ),
                  )
                  .toList(),
      child: Chip(
        label: Text(
          "$label: ${selected.join(', ')}",
          style: const TextStyle(fontSize: 11),
        ),
        backgroundColor:
            selected.contains('All') ? Colors.white : Colors.blue[50],
        visualDensity: VisualDensity.compact,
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
      itemBuilder:
          (ctx) =>
              opts.map((o) => PopupMenuItem(value: o, child: Text(o))).toList(),
      child: Chip(
        label: Text("$label: $current", style: const TextStyle(fontSize: 11)),
        backgroundColor: current == 'All' ? Colors.white : Colors.blue[50],
        visualDensity: VisualDensity.compact,
      ),
    );
  }

  List<String> _getStatusOptions() => [
    'All',
    'Not Completed',
    ..._allTasks.map((t) => t.statusProgress).toSet(),
  ];
  List<String> _getUserOptions() => [
    'All',
    ..._allTasks.map((t) => t.userName).toSet(),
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

  void _showTaskContextMenu(
    BuildContext context,
    Task task,
    TapDownDetails details,
  ) {
    print('DEBUG: Context menu requested for task: ${task.taskId}');
    final RenderBox overlay =
        Overlay.of(context).context.findRenderObject() as RenderBox;

    showMenu<String>(
      context: context,
      position: RelativeRect.fromRect(
        details.globalPosition & const Size(40, 40),
        Offset.zero & overlay.size,
      ),
      items: [
        PopupMenuItem<String>(
          value: 'create_subtask',
          child: Row(
            children: [
              Icon(Icons.add_task, color: Colors.blue, size: 18),
              const SizedBox(width: 12),
              const Text('Create Subtask'),
            ],
          ),
        ),
      ],
    ).then((selectedOption) {
      if (selectedOption == 'create_subtask') {
        print(
          'DEBUG: Create Subtask selected from context menu for task: ${task.taskId}',
        );
        try {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder:
                  (c) => CreateTaskScreen(parentTask: task, isSubtask: true),
            ),
          ).then((v) {
            if (!mounted) return;
            if (v == true) {
              _loadTasks();
            }
          });
        } catch (e) {
          print('ERROR in Create Subtask (context menu): $e');
        }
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
    print('DEBUG: Opening edit task screen for task: ${task.taskId}');
    try {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (c) => CreateTaskScreen(task: task)),
      ).then((v) {
        if (!mounted) return;
        if (v == true) {
          _loadTasks();
        }
      });
    } catch (e) {
      print('ERROR in Edit Task: $e');
    }
  }

  void _openCreateTask() {
    print('DEBUG: Opening create task screen');
    try {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (c) => const CreateTaskScreen()),
      ).then((v) {
        if (!mounted) return;
        if (v == true) {
          _loadTasks();
        }
      });
    } catch (e) {
      print('ERROR in Create Task: $e');
    }
  }

  void _openCreateSubtask() {
    if (_selectedTaskId != null) {
      final task = _allTasks.firstWhere((t) => t.taskId == _selectedTaskId);
      print('DEBUG: Opening create subtask for task: ${task.taskId}');
      try {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (c) => CreateTaskScreen(parentTask: task, isSubtask: true),
          ),
        ).then((v) {
          if (!mounted) return;
          if (v == true) {
            _loadTasks();
          }
        });
      } catch (e) {
        print('ERROR in Create Subtask: $e');
      }
    }
  }

  void _editSelectedTask() {
    if (_selectedTaskId != null) {
      final task = _allTasks.firstWhere((t) => t.taskId == _selectedTaskId);
      print('DEBUG: Editing task: ${task.taskId}');
      try {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (c) => CreateTaskScreen(task: task)),
        ).then((v) {
          if (!mounted) return;
          if (v == true) {
            _loadTasks();
          }
        });
      } catch (e) {
        print('ERROR in Edit Task: $e');
      }
    }
  }

  void _deleteSelectedTask() {
    if (_selectedTaskId != null) {
      _deleteTaskImmediately(_selectedTaskId!);
    }
  }

  Future<void> _deleteTaskImmediately(int id) async {
    setState(() => _allTasks.removeWhere((t) => t.taskId == id));
    _applyFilters();
    await TaskService.deleteTask(id);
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

  Future<void> _shareTaskOnWhatsApp(Task task) async {
    try {
      // Fetch current user's phone number from database
      final phoneNumber = await UserService.getCurrentUserPhone();

      if (phoneNumber == null || phoneNumber.isEmpty) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'Phone number not found. Please update your profile with a valid WhatsApp number (format: +91-9825582222 or +919825582222)',
              ),
              backgroundColor: Colors.orange,
              duration: Duration(seconds: 4),
            ),
          );
        }
        return;
      }

      await WhatsAppService.shareTaskOnWhatsApp(
        task: task,
        phoneNumber: phoneNumber,
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to share: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }
}
