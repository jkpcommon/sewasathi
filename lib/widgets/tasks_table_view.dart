import 'package:flutter/material.dart';
import '../models/task_model.dart';
import '../services/task_service.dart';
import '../utils/platform_utils.dart';
import '../services/auth_service.dart';

class TasksTableView extends StatefulWidget {
  final List<Task> tasks;
  final VoidCallback onRefresh;
  final Function(Task) onEdit;
  final Function(String) onDelete;
  final String? sortByColumn;
  final bool? sortAscending;
  final Function(String)? onSortColumnChanged;
  final Function(Task)? onShare;
  final Function(Task, String)? onStatusChange;
  final int? selectedTaskId;
  final Function(int?)? onTaskSelected;
  final Function(Task)? onCreateSubtask;
  final Function(Task, String)? onRemarksChanged;

  const TasksTableView({
    super.key,
    required this.tasks,
    required this.onRefresh,
    required this.onEdit,
    required this.onDelete,
    this.sortByColumn,
    this.sortAscending,
    this.onSortColumnChanged,
    this.onShare,
    this.onStatusChange,
    this.selectedTaskId,
    this.onTaskSelected,
    this.onCreateSubtask,
    this.onRemarksChanged,
  });

  @override
  State<TasksTableView> createState() => _TasksTableViewState();
}

class _TasksTableViewState extends State<TasksTableView> {
  static const int _taskNameWrapThreshold = 52;
  static const double _projectColumnWidth = 154;

  // Track which main tasks are expanded
  final Set<int> _expandedTaskIds = {};

  // Scroll controllers for managing scrollbars
  late ScrollController _verticalScrollController;
  late ScrollController _horizontalScrollController;

  // Task Name column resizing
  double _taskNameColumnWidth = 348;
  bool _isResizingTaskNameColumn = false;
  int? _editingTaskNameTaskId;
  final TextEditingController _taskNameEditController =
      TextEditingController();
  final FocusNode _taskNameEditFocusNode = FocusNode();

  @override
  void initState() {
    super.initState();
    _verticalScrollController = ScrollController();
    _horizontalScrollController = ScrollController();
  }

  @override
  void dispose() {
    _verticalScrollController.dispose();
    _horizontalScrollController.dispose();
    _taskNameEditController.dispose();
    _taskNameEditFocusNode.dispose();
    super.dispose();
  }

  void _startTaskNameInlineEdit(Task task) {
    if (task.taskId == null) {
      return;
    }

    setState(() {
      _editingTaskNameTaskId = task.taskId;
      _taskNameEditController.text = task.taskName;
      _taskNameEditController.selection = TextSelection(
        baseOffset: 0,
        extentOffset: _taskNameEditController.text.length,
      );
    });

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _taskNameEditFocusNode.requestFocus();
      }
    });
  }

  void _cancelTaskNameInlineEdit() {
    if (!mounted) {
      return;
    }

    setState(() {
      _editingTaskNameTaskId = null;
      _taskNameEditController.clear();
    });
  }

  Future<void> _saveTaskNameInlineEdit(Task task) async {
    final trimmedTaskName = _taskNameEditController.text.trim();
    if (task.taskId == null) {
      _cancelTaskNameInlineEdit();
      return;
    }

    if (trimmedTaskName.isEmpty) {
      _taskNameEditController.text = task.taskName;
      _taskNameEditController.selection = TextSelection(
        baseOffset: 0,
        extentOffset: _taskNameEditController.text.length,
      );
      return;
    }

    if (trimmedTaskName == task.taskName) {
      _cancelTaskNameInlineEdit();
      return;
    }

    try {
      await TaskService.updateTask(
        task.taskId!,
        task.copyWith(taskName: trimmedTaskName, updatedAt: DateTime.now()),
      );

      if (!mounted) {
        return;
      }

      _cancelTaskNameInlineEdit();
      widget.onRefresh();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Task name updated successfully'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (error) {
      if (!mounted) {
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to update task name: $error'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    // Build hierarchical task display
    final displayTasks = _buildHierarchicalTaskList(widget.tasks);

    return Scrollbar(
      controller: _verticalScrollController,
      thumbVisibility: true,
      child: SingleChildScrollView(
        controller: _verticalScrollController,
        scrollDirection: Axis.vertical,
        child: Scrollbar(
          controller: _horizontalScrollController,
          thumbVisibility: true,
          child: SingleChildScrollView(
            controller: _horizontalScrollController,
            scrollDirection: Axis.horizontal,
            child: SizedBox(
              width:
                  MediaQuery.of(context).size.width > 1200
                      ? null
                      : MediaQuery.of(context).size.width * 2.5,
              child: DataTable(
                showCheckboxColumn: false,
                headingRowColor: WidgetStatePropertyAll(
                  Colors.blue.withOpacity(0.1),
                ),
                dataRowMinHeight: 22,
                dataRowMaxHeight: 40,
                horizontalMargin: 10,
                columnSpacing: 12,
                columns: [
                  DataColumn(label: _buildColumnHeader('Task ID')),
                  DataColumn(
                    label: SizedBox(
                      width: _projectColumnWidth,
                      child: _buildColumnHeader('Project'),
                    ),
                  ),
                  DataColumn(
                    label: SizedBox(
                      width: _taskNameColumnWidth,
                      child: _buildColumnHeader('Task Name'),
                    ),
                  ),
                  DataColumn(label: _buildColumnHeader('Start Date')),
                  DataColumn(label: _buildColumnHeader('Due Date')),
                  DataColumn(label: _buildColumnHeader('Priority')),
                  DataColumn(label: _buildColumnHeader('Status')),
                  DataColumn(label: _buildColumnHeader('Actions')),
                  DataColumn(label: _buildColumnHeader('Assigned to')),
                  DataColumn(label: _buildColumnHeader('Actual Start')),
                  DataColumn(label: _buildColumnHeader('Actual End')),
                  DataColumn(label: _buildColumnHeader('Created By')),
                  DataColumn(label: _buildColumnHeader('Remarks')),
                  DataColumn(label: _buildColumnHeader('Asset ID')),
                  DataColumn(label: _buildColumnHeader('Effort (Hrs)')),
                ],
                rows:
                    displayTasks.asMap().entries.map((entry) {
                      final taskInfo = entry.value;
                      return _buildDataRow(
                        entry.key,
                        taskInfo['task'],
                        context,
                        isSubtask: taskInfo['isSubtask'] ?? false,
                        hasSubtasks: taskInfo['hasSubtasks'] ?? false,
                      );
                    }).toList(),
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Build list of tasks with hierarchy info for display
  /// Returns list of maps: {'task': Task, 'isSubtask': bool, 'hasSubtasks': bool}
  List<Map<String, dynamic>> _buildHierarchicalTaskList(List<Task> allTasks) {
    final List<Map<String, dynamic>> displayList = [];

    // Group tasks by parent (main tasks vs subtasks)
    final mainTasks = <int, Task>{};
    final subtasksByParent = <int, List<Task>>{};

    for (final task in allTasks) {
      if (task.others == null || task.others!.isEmpty) {
        // Main task
        if (task.taskId != null) {
          mainTasks[task.taskId!] = task;
        }
      } else {
        // Subtask - parse parent ID
        try {
          final parentId = int.parse(task.others!);
          subtasksByParent.putIfAbsent(parentId, () => []).add(task);
        } catch (e) {
          // Invalid parent ID, treat as main task
          if (task.taskId != null) {
            mainTasks[task.taskId!] = task;
          }
        }
      }
    }

    // Build display list: main task followed by its subtasks (if expanded)
    for (final mainTask in allTasks) {
      if (mainTask.others == null || mainTask.others!.isEmpty) {
        final hasSubtasks =
            (mainTask.taskId != null) &&
            subtasksByParent.containsKey(mainTask.taskId!) &&
            subtasksByParent[mainTask.taskId!]!.isNotEmpty;

        // Add main task
        displayList.add({
          'task': mainTask,
          'isSubtask': false,
          'hasSubtasks': hasSubtasks,
        });

        // Add subtasks if expanded
        if (hasSubtasks &&
            mainTask.taskId != null &&
            _expandedTaskIds.contains(mainTask.taskId!)) {
          final subtasks = subtasksByParent[mainTask.taskId!]!;
          for (final subtask in subtasks) {
            displayList.add({
              'task': subtask,
              'isSubtask': true,
              'hasSubtasks': false,
            });
          }
        }
      }
    }

    return displayList;
  }

  Widget _buildColumnHeader(String text) {
    // Convert column names to camelCase keys for sorting
    final columnKey = _textToCamelCase(text);
    final isSorted = widget.sortByColumn == columnKey;
    final sortIcon =
        isSorted
            ? (widget.sortAscending ?? true)
                ? '▲'
                : '▼'
            : '⇅';

    return Tooltip(
      message: text,
      child: GestureDetector(
        onTap:
            widget.onSortColumnChanged != null
                ? () => widget.onSortColumnChanged!(columnKey)
                : null,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: Text(
                text,
                style: TextStyle(
                  fontWeight: isSorted ? FontWeight.bold : FontWeight.w600,
                  fontSize: 14,
                  color: isSorted ? Colors.blueAccent : Colors.blue,
                ),
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (widget.onSortColumnChanged != null)
              Padding(
                padding: const EdgeInsets.only(left: 4),
                child: Text(
                  sortIcon,
                  style: TextStyle(
                    fontSize: 12,
                    color: isSorted ? Colors.blueAccent : Colors.grey,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  String _textToCamelCase(String text) {
    final words = text.split(' ');
    if (words.isEmpty) return '';
    final firstWord = words[0].toLowerCase();
    final restWords = words
        .sublist(1)
        .map((word) => word[0].toUpperCase() + word.substring(1).toLowerCase());
    return firstWord + restWords.join();
  }

  void _showTaskContextMenu(
    BuildContext context,
    Task task,
    TapDownDetails details,
  ) {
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
        widget.onCreateSubtask?.call(task);
      }
    });
  }

  void _showTaskNameContextMenu(
    BuildContext context,
    Task task,
    TapDownDetails details,
  ) {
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
          value: 'edit_task_name',
          child: Row(
            children: const [
              Icon(Icons.edit, color: Colors.blue, size: 18),
              SizedBox(width: 12),
              Text('Edit Task Name'),
            ],
          ),
        ),
        PopupMenuItem<String>(
          value: 'create_subtask',
          child: Row(
            children: const [
              Icon(Icons.add_task, color: Colors.blue, size: 18),
              SizedBox(width: 12),
              Text('Create Subtask'),
            ],
          ),
        ),
      ],
    ).then((selectedOption) {
      if (selectedOption == 'edit_task_name') {
        _startTaskNameInlineEdit(task);
      } else if (selectedOption == 'create_subtask') {
        widget.onCreateSubtask?.call(task);
      }
    });
  }

  DataRow _buildDataRow(
    int index,
    Task task,
    BuildContext context, {
    bool isSubtask = false,
    bool hasSubtasks = false,
  }) {
    final isSelected = widget.selectedTaskId == task.taskId;
    final loggedInUser =
        AuthService.currentUser != null
            ? AuthService.currentUser!['username']
            : null;
    final isMyTask = loggedInUser != null && task.userName == loggedInUser;

    // Determine background color based on selection and user ownership
    final backgroundColor =
        isSelected
            ? Colors.blue.shade200.withOpacity(0.9)
            : (isMyTask
                ? (index.isEven
                    ? Colors.green[50]!
                    : Colors.green[50]!.withOpacity(0.8))
                : (index.isEven ? Colors.white : const Color(0xFFF5F5F5)));

    // Slightly darker background for subtasks
    final finalBackgroundColor =
        isSubtask ? backgroundColor.withOpacity(0.7) : backgroundColor;
    final isEditingTaskName = _editingTaskNameTaskId == task.taskId;

    return DataRow(
      color: WidgetStatePropertyAll(finalBackgroundColor),
      cells: [
        // Task ID with Expand/Collapse button for main tasks with subtasks
        DataCell(
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Expand/Collapse button or spacer
              if (hasSubtasks)
                SizedBox(
                  width: 24,
                  height: 24,
                  child: IconButton(
                    icon: Icon(
                      (task.taskId != null &&
                              _expandedTaskIds.contains(task.taskId!))
                          ? Icons.expand_less
                          : Icons.add,
                      size: 16,
                      color: Colors.blue,
                    ),
                    onPressed: () {
                      setState(() {
                        if (task.taskId != null) {
                          if (_expandedTaskIds.contains(task.taskId!)) {
                            _expandedTaskIds.remove(task.taskId!);
                          } else {
                            _expandedTaskIds.add(task.taskId!);
                          }
                        }
                      });
                    },
                    constraints: const BoxConstraints(),
                    padding: const EdgeInsets.all(2),
                    tooltip:
                        (task.taskId != null &&
                                _expandedTaskIds.contains(task.taskId!))
                            ? 'Collapse'
                            : 'Expand Subtasks',
                  ),
                )
              else
                const SizedBox(width: 24), // Spacer for alignment
              // Task ID with indentation for subtasks
              Expanded(
                child: GestureDetector(
                  onTap:
                      () => widget.onTaskSelected?.call(
                        isSelected ? null : task.taskId,
                      ),
                  behavior: HitTestBehavior.translucent,
                  child: Padding(
                    padding: EdgeInsets.only(left: isSubtask ? 16 : 0),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (isSubtask)
                          Padding(
                            padding: const EdgeInsets.only(right: 4),
                            child: Icon(
                              Icons.subdirectory_arrow_right,
                              size: 14,
                              color: Colors.grey.shade600,
                            ),
                          ),
                        Text(
                          '#${task.taskId}',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight:
                                isSubtask ? FontWeight.normal : FontWeight.w600,
                            color:
                                isSubtask ? Colors.grey.shade700 : Colors.black,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        // Project - Clickable to select, Double-click to edit
        DataCell(
          SizedBox(
            width: _projectColumnWidth,
            child: GestureDetector(
              onTap:
                  () => widget.onTaskSelected?.call(
                    isSelected ? null : task.taskId,
                  ),
              onDoubleTap: () => widget.onEdit(task),
              onSecondaryTapDown:
                  (details) => _showTaskContextMenu(context, task, details),
              behavior: HitTestBehavior.translucent,
              child: _buildCellContent(
                task.project ?? '-',
                isSubtask: isSubtask,
              ),
            ),
          ),
        ),
        // Task Name - Double-click to edit, Long-press for subtask, Click to select, Right-click for menu
        DataCell(
          ConstrainedBox(
            constraints: BoxConstraints(maxWidth: _taskNameColumnWidth),
            child: Stack(
              children: [
                GestureDetector(
                  onTap:
                      () => widget.onTaskSelected?.call(
                        isSelected ? null : task.taskId,
                      ),
                  onDoubleTap: () => widget.onEdit(task),
                  onLongPress: () => widget.onCreateSubtask?.call(task),
                  onSecondaryTapDown:
                      (details) =>
                          _showTaskNameContextMenu(context, task, details),
                  behavior: HitTestBehavior.translucent,
                  child: Padding(
                    padding: EdgeInsets.only(left: isSubtask ? 12 : 0),
                    child:
                        isEditingTaskName
                            ? _buildTaskNameEditCell(task, isSubtask: isSubtask)
                            : _buildTaskNameCell(
                              task.taskName,
                              isSubtask: isSubtask,
                            ),
                  ),
                ),
                // Resize handle on the right edge of Task Name column
                Positioned(
                  right: 0,
                  top: 0,
                  bottom: 0,
                  child: MouseRegion(
                    cursor: SystemMouseCursors.resizeColumn,
                    child: GestureDetector(
                      onHorizontalDragStart: (details) {
                        setState(() => _isResizingTaskNameColumn = true);
                      },
                      onHorizontalDragUpdate: (details) {
                        if (_isResizingTaskNameColumn) {
                          setState(() {
                            _taskNameColumnWidth = (_taskNameColumnWidth +
                                    details.delta.dx)
                                .clamp(100.0, 800.0);
                          });
                        }
                      },
                      onHorizontalDragEnd: (details) {
                        setState(() => _isResizingTaskNameColumn = false);
                      },
                      child: Container(
                        width: 4,
                        color:
                            _isResizingTaskNameColumn
                                ? Colors.blue.shade400
                                : Colors.transparent,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        // Start Date - Clickable to select, Double-click to edit
        DataCell(
          GestureDetector(
            onTap:
                () => widget.onTaskSelected?.call(
                  isSelected ? null : task.taskId,
                ),
            onDoubleTap: () => widget.onEdit(task),
            onSecondaryTapDown:
                (details) => _showTaskContextMenu(context, task, details),
            behavior: HitTestBehavior.translucent,
            child: _buildCellContent(
              formatDate(task.dateStart),
              isSubtask: isSubtask,
            ),
          ),
        ),
        // Due Date - Clickable to select, Double-click to edit
        DataCell(
          GestureDetector(
            onTap:
                () => widget.onTaskSelected?.call(
                  isSelected ? null : task.taskId,
                ),
            onDoubleTap: () => widget.onEdit(task),
            onSecondaryTapDown:
                (details) => _showTaskContextMenu(context, task, details),
            behavior: HitTestBehavior.translucent,
            child: _buildCellContent(
              formatDate(task.dateEnd),
              isSubtask: isSubtask,
            ),
          ),
        ),
        // Priority - Clickable to select, Double-click to edit
        DataCell(
          GestureDetector(
            onTap:
                () => widget.onTaskSelected?.call(
                  isSelected ? null : task.taskId,
                ),
            onDoubleTap: () => widget.onEdit(task),
            onSecondaryTapDown:
                (details) => _showTaskContextMenu(context, task, details),
            behavior: HitTestBehavior.translucent,
            child: _buildPriorityBadge(task.priority),
          ),
        ),
        // Status - Clickable to select, Double-click to edit
        DataCell(
          GestureDetector(
            onTap:
                () => widget.onTaskSelected?.call(
                  isSelected ? null : task.taskId,
                ),
            onDoubleTap: () => widget.onEdit(task),
            onSecondaryTapDown:
                (details) => _showTaskContextMenu(context, task, details),
            behavior: HitTestBehavior.translucent,
            child: _buildStatusBadge(task.statusProgress, task, context),
          ),
        ),
        // Actions (Play/Stop buttons - NOT clickable for selection)
        DataCell(
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Play button (start task)
              if (task.statusProgress.toLowerCase() != 'completed' &&
                  task.statusProgress.toLowerCase() != 'in progress')
                Tooltip(
                  message: 'Start Task',
                  child: IconButton(
                    icon: const Icon(
                      Icons.play_arrow,
                      color: Colors.green,
                      size: 16,
                    ),
                    onPressed: () async {
                      if (widget.onStatusChange != null) {
                        final updatedTask = task.copyWith(
                          statusProgress: 'In Progress',
                          actualStartDate: DateTime.now(),
                        );
                        widget.onStatusChange!(updatedTask, 'In Progress');
                      }
                    },
                    constraints: const BoxConstraints(),
                    padding: const EdgeInsets.all(4),
                  ),
                ),
              // Stop button (complete task)
              if (task.statusProgress.toLowerCase() == 'in progress')
                Tooltip(
                  message: 'Complete Task',
                  child: IconButton(
                    icon: const Icon(
                      Icons.stop_circle,
                      color: Colors.red,
                      size: 16,
                    ),
                    onPressed: () async {
                      if (widget.onStatusChange != null) {
                        final updatedTask = task.copyWith(
                          statusProgress: 'Completed',
                          actualEndDate: DateTime.now(),
                        );
                        widget.onStatusChange!(updatedTask, 'Completed');
                      }
                    },
                    constraints: const BoxConstraints(),
                    padding: const EdgeInsets.all(4),
                  ),
                ),
              const SizedBox(
                width: 4,
              ), // Spacer between lifecycle and action buttons
              // Create Subtask button
              Tooltip(
                message: 'Create Subtask',
                child: IconButton(
                  icon: const Icon(
                    Icons.add_task,
                    color: Colors.blue,
                    size: 16,
                  ),
                  onPressed: () => widget.onCreateSubtask?.call(task),
                  constraints: const BoxConstraints(),
                  padding: const EdgeInsets.all(4),
                ),
              ),
              // Delete button
              Tooltip(
                message:
                    _canDeleteTask(task)
                        ? 'Delete'
                        : 'Only creator or admin can delete',
                child: IconButton(
                  icon: Icon(
                    Icons.delete,
                    color: _canDeleteTask(task) ? Colors.red : Colors.grey,
                    size: 16,
                  ),
                  onPressed:
                      _canDeleteTask(task)
                          ? () => widget.onDelete(task.taskId.toString())
                          : null,
                  constraints: const BoxConstraints(),
                  padding: const EdgeInsets.all(4),
                ),
              ),
              const SizedBox(
                width: 4,
              ), // Spacer between edit actions and additional actions
              // Share button (at the end)
              if (widget.onShare != null)
                Tooltip(
                  message: 'Share on WhatsApp',
                  child: IconButton(
                    icon: const Icon(
                      Icons.share,
                      color: Colors.green,
                      size: 16,
                    ),
                    onPressed: () => widget.onShare!(task),
                    constraints: const BoxConstraints(),
                    padding: const EdgeInsets.all(4),
                  ),
                ),
            ],
          ),
        ),
        // Assigned to - Clickable to select, Double-click to edit
        DataCell(
          GestureDetector(
            onTap:
                () => widget.onTaskSelected?.call(
                  isSelected ? null : task.taskId,
                ),
            onDoubleTap: () => widget.onEdit(task),
            behavior: HitTestBehavior.translucent,
            child: _buildCellContent(task.userName, isSubtask: isSubtask),
          ),
        ),
        // Actual Start - Clickable to select, Double-click to edit
        DataCell(
          GestureDetector(
            onTap:
                () => widget.onTaskSelected?.call(
                  isSelected ? null : task.taskId,
                ),
            onDoubleTap: () => widget.onEdit(task),
            behavior: HitTestBehavior.translucent,
            child: _buildCellContent(
              formatDate(task.actualStartDate),
              isSubtask: isSubtask,
            ),
          ),
        ),
        // Actual End - Clickable to select, Double-click to edit
        DataCell(
          GestureDetector(
            onTap:
                () => widget.onTaskSelected?.call(
                  isSelected ? null : task.taskId,
                ),
            onDoubleTap: () => widget.onEdit(task),
            behavior: HitTestBehavior.translucent,
            child: _buildCellContent(
              formatDate(task.actualEndDate),
              isSubtask: isSubtask,
            ),
          ),
        ),
        // Created By - Clickable to select, Double-click to edit
        DataCell(
          GestureDetector(
            onTap:
                () => widget.onTaskSelected?.call(
                  isSelected ? null : task.taskId,
                ),
            onDoubleTap: () => widget.onEdit(task),
            behavior: HitTestBehavior.translucent,
            child: _buildCellContent(
              task.createdBy ?? '-',
              isSubtask: isSubtask,
            ),
          ),
        ),
        // Remarks - inline editable (selection on row background), Double-click to edit
        DataCell(
          GestureDetector(
            onTap:
                () => widget.onTaskSelected?.call(
                  isSelected ? null : task.taskId,
                ),
            onDoubleTap: () => widget.onEdit(task),
            behavior: HitTestBehavior.translucent,
            child: _InlineRemarksCell(
              task: task,
              onRemarksChanged: widget.onRemarksChanged,
            ),
          ),
        ),
        // Asset ID - Clickable to select, Double-click to edit
        DataCell(
          GestureDetector(
            onTap:
                () => widget.onTaskSelected?.call(
                  isSelected ? null : task.taskId,
                ),
            onDoubleTap: () => widget.onEdit(task),
            behavior: HitTestBehavior.translucent,
            child: _buildCellContent(task.assetId ?? '-', isSubtask: isSubtask),
          ),
        ),
        // Effort (Hrs) - Clickable to select, Double-click to edit
        DataCell(
          GestureDetector(
            onTap:
                () => widget.onTaskSelected?.call(
                  isSelected ? null : task.taskId,
                ),
            onDoubleTap: () => widget.onEdit(task),
            behavior: HitTestBehavior.translucent,
            child: _buildCellContent(
              task.effortHrs?.toString() ?? '-',
              isSubtask: isSubtask,
            ),
          ),
        ),
      ],
    );
  }

  String _truncateText(String text, int maxLength) {
    if (text.length > maxLength) {
      return '${text.substring(0, maxLength)}...';
    }
    return text;
  }

  Widget _buildCellContent(String text, {bool isSubtask = false}) {
    return Tooltip(
      message: text,
      child: Text(
        text,
        style: TextStyle(
          fontSize: 13,
          color: isSubtask ? Colors.grey.shade700 : Colors.black,
          fontWeight: isSubtask ? FontWeight.normal : FontWeight.w500,
        ),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
    );
  }

  Widget _buildTaskNameCell(String taskName, {bool isSubtask = false}) {
    final shouldWrap = taskName.trim().length > _taskNameWrapThreshold;

    return Tooltip(
      message: taskName,
      child: Text(
        taskName,
        style: TextStyle(
          fontSize: 13,
          color: isSubtask ? Colors.grey.shade700 : Colors.black,
          fontWeight: isSubtask ? FontWeight.normal : FontWeight.w500,
        ),
        maxLines: shouldWrap ? 2 : 1,
        overflow: TextOverflow.ellipsis,
      ),
    );
  }

  Widget _buildTaskNameEditCell(Task task, {bool isSubtask = false}) {
    return SizedBox(
      height: 32,
      child: TextField(
        controller: _taskNameEditController,
        focusNode: _taskNameEditFocusNode,
        autofocus: true,
        style: TextStyle(
          fontSize: 13,
          color: isSubtask ? Colors.grey.shade700 : Colors.black,
          fontWeight: isSubtask ? FontWeight.normal : FontWeight.w500,
        ),
        decoration: const InputDecoration(
          isDense: true,
          contentPadding: EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          border: OutlineInputBorder(),
        ),
        maxLines: 2,
        minLines: 1,
        textInputAction: TextInputAction.done,
        onSubmitted: (_) => _saveTaskNameInlineEdit(task),
        onEditingComplete: () => _saveTaskNameInlineEdit(task),
        onTapOutside: (_) => _saveTaskNameInlineEdit(task),
      ),
    );
  }

  Widget _buildStatusBadge(String status, Task task, BuildContext context) {
    Color bgColor = Colors.grey.shade200;
    Color textColor = Colors.grey.shade800;

    if (status.toLowerCase().contains('completed')) {
      bgColor = Colors.green.shade100;
      textColor = Colors.green.shade900;
    } else if (status.toLowerCase().contains('in progress')) {
      bgColor = Colors.blue.shade100;
      textColor = Colors.blue.shade900;
    } else if (status.toLowerCase().contains('not started')) {
      bgColor = Colors.orange.shade100;
      textColor = Colors.orange.shade900;
    } else if (status.toLowerCase().contains('cancelled')) {
      bgColor = Colors.red.shade100;
      textColor = Colors.red.shade900;
    }

    final statusOptions = [
      'Not Started',
      'In Progress',
      'Completed',
      'Blocked',
      'On Hold',
      'Cancelled',
    ];

    return GestureDetector(
      onTapDown: (details) {
        final RenderBox overlay =
            Overlay.of(context).context.findRenderObject() as RenderBox;
        showMenu<String>(
          context: context,
          position: RelativeRect.fromRect(
            details.globalPosition & const Size(40, 40),
            Offset.zero & overlay.size,
          ),
          items:
              statusOptions.map((st) {
                return PopupMenuItem<String>(
                  value: st,
                  child: Row(
                    children: [
                      Icon(
                        st == status ? Icons.check : null,
                        color: st == status ? Colors.blue : null,
                        size: 16,
                      ),
                      const SizedBox(width: 8),
                      Text(st),
                    ],
                  ),
                );
              }).toList(),
        ).then((selectedStatus) {
          if (selectedStatus != null &&
              selectedStatus != status &&
              widget.onStatusChange != null) {
            widget.onStatusChange!(task, selectedStatus);
          }
        });
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: bgColor,
          border: Border.all(color: textColor.withOpacity(0.3), width: 1),
          borderRadius: BorderRadius.circular(4),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              status,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: textColor,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(width: 4),
            Icon(
              Icons.arrow_drop_down,
              size: 14,
              color: textColor.withOpacity(0.5),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPriorityBadge(String priority) {
    Color bgColor = Colors.grey.shade200;
    Color textColor = Colors.grey.shade800;

    if (priority.toLowerCase().contains('high')) {
      bgColor = Colors.red.shade100;
      textColor = Colors.red.shade900;
    } else if (priority.toLowerCase().contains('medium')) {
      bgColor = Colors.orange.shade100;
      textColor = Colors.orange.shade900;
    } else if (priority.toLowerCase().contains('low')) {
      bgColor = Colors.green.shade100;
      textColor = Colors.green.shade900;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        priority,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: textColor,
        ),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
    );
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
}

// ---------------------------------------------------------------------------
// Inline editable remarks cell — auto-saves on focus loss
// ---------------------------------------------------------------------------
class _InlineRemarksCell extends StatefulWidget {
  final Task task;
  final Function(Task, String)? onRemarksChanged;

  const _InlineRemarksCell({required this.task, this.onRemarksChanged});

  @override
  State<_InlineRemarksCell> createState() => _InlineRemarksCellState();
}

class _InlineRemarksCellState extends State<_InlineRemarksCell> {
  late TextEditingController _controller;
  late FocusNode _focusNode;
  late String _savedText;
  bool _isEditing = false;

  @override
  void initState() {
    super.initState();
    _savedText = widget.task.remarks ?? '';
    _controller = TextEditingController(text: _savedText);
    _focusNode = FocusNode();
    _focusNode.addListener(_onFocusChange);
  }

  @override
  void didUpdateWidget(_InlineRemarksCell oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Sync if the task remarks changed from outside (e.g. refresh)
    if (oldWidget.task.taskId != widget.task.taskId) {
      _savedText = widget.task.remarks ?? '';
      _controller.text = _savedText;
    }
  }

  void _onFocusChange() {
    if (!_focusNode.hasFocus) {
      setState(() => _isEditing = false);
      final newText = _controller.text.trim();
      if (newText != _savedText) {
        _savedText = newText;
        widget.onRemarksChanged?.call(widget.task, newText);
      }
    } else {
      setState(() => _isEditing = true);
    }
  }

  @override
  void dispose() {
    _focusNode.removeListener(_onFocusChange);
    _focusNode.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: _savedText.isEmpty ? 'No remarks' : _savedText,
      showDuration: const Duration(seconds: 5),
      child: SizedBox(
        width: 160,
        child: TextField(
          controller: _controller,
          focusNode: _focusNode,
          minLines: 1,
          maxLines: 1,
          style: const TextStyle(fontSize: 12),
          decoration: InputDecoration(
            hintText: 'Add remarks…',
            hintStyle: TextStyle(fontSize: 12, color: Colors.grey.shade400),
            isDense: true,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 6,
              vertical: 4,
            ),
            border: _isEditing ? const OutlineInputBorder() : InputBorder.none,
            enabledBorder: InputBorder.none,
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(4),
              borderSide: BorderSide(color: Colors.blue.shade400, width: 1.5),
            ),
          ),
          onSubmitted: (_) => _focusNode.unfocus(),
        ),
      ),
    );
  }
}
