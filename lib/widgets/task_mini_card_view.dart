import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/task_model.dart';

class TaskMiniCardView extends StatefulWidget {
  final List<Task> tasks;
  final Function(Task) onEdit;
  final Function(String) onDelete;
  final Function(Task)? onQC;
  final Function(Task)? onShare;
  final Function(Task)? onCreateSubtask;
  final Function(Task)? onCreateQuickTask;
  final Function(Task, String)? onStatusChange;
  final String? currentUsername;
  final Function(Task)? onShowDetails;

  const TaskMiniCardView({
    super.key,
    required this.tasks,
    required this.onEdit,
    required this.onDelete,
    this.onQC,
    this.onShare,
    this.onCreateSubtask,
    this.onCreateQuickTask,
    this.onStatusChange,
    this.currentUsername,
    this.onShowDetails,
  });

  @override
  State<TaskMiniCardView> createState() => _TaskMiniCardViewState();
}

class _TaskMiniCardViewState extends State<TaskMiniCardView> {
  Color _getPriorityColor(String priority) {
    switch (priority.toLowerCase()) {
      case 'critical':
        return Colors.red;
      case 'high':
        return Colors.deepOrange;
      case 'medium':
        return Colors.amber[700]!;
      case 'low':
      default:
        return Colors.teal;
    }
  }

  Color _getStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'completed':
        return Colors.green;
      case 'in progress':
        return Colors.blue;
      case 'blocked':
        return Colors.red;
      case 'on hold':
        return Colors.orange;
      case 'cancelled':
        return Colors.grey;
      case 'not started':
      default:
        return Colors.blueGrey;
    }
  }

  Color _getRowBg(Task task) {
    if (widget.currentUsername != null) {
      // Blue for tasks assigned to current user
      if (task.userName == widget.currentUsername) {
        return const Color(0xFFe8f0fe);
      }
      // Yellow for tasks created by current user
      if (task.createdBy == widget.currentUsername) {
        return const Color(0xFFFFF9C4);
      }
    }
    // Default color for other tasks
    return const Color(0xFFfff3e0);
  }

  Color _getRowBorder(Task task) {
    if (widget.currentUsername != null) {
      // Blue border for tasks assigned to current user
      if (task.userName == widget.currentUsername) {
        return const Color(0xFFaac4f7);
      }
      // Yellow border for tasks created by current user
      if (task.createdBy == widget.currentUsername) {
        return const Color(0xFFFBD835);
      }
    }
    // Default border color for other tasks
    return const Color(0xFFf7c97a);
  }

  void _showStatusMenu(BuildContext context, Task task, Offset globalPos) {
    if (widget.onStatusChange == null) return;
    final statusOptions = [
      'Not Started',
      'In Progress',
      'Completed',
      'Blocked',
      'On Hold',
      'Cancelled',
    ];
    final RenderBox overlay =
        Overlay.of(context).context.findRenderObject() as RenderBox;
    showMenu<String>(
      context: context,
      position: RelativeRect.fromRect(
        globalPos & const Size(40, 40),
        Offset.zero & overlay.size,
      ),
      items:
          statusOptions.map((st) {
            return PopupMenuItem<String>(
              value: st,
              child: Row(
                children: [
                  Icon(
                    st == task.statusProgress ? Icons.check : null,
                    color: st == task.statusProgress ? Colors.blue : null,
                    size: 16,
                  ),
                  const SizedBox(width: 8),
                  Text(st),
                ],
              ),
            );
          }).toList(),
    ).then((selected) {
      if (selected != null && selected != task.statusProgress) {
        widget.onStatusChange!(task, selected);
      }
    });
  }

  void _showTaskContextMenu(
    BuildContext context,
    Task task,
    TapDownDetails details,
  ) {
    _showTaskContextMenuAtOffset(context, task, details.globalPosition);
  }

  void _showTaskContextMenuAtOffset(
    BuildContext context,
    Task task,
    Offset globalPos,
  ) {
    final RenderBox overlay =
        Overlay.of(context).context.findRenderObject() as RenderBox;

    showMenu<String>(
      context: context,
      position: RelativeRect.fromRect(
        globalPos & const Size(40, 40),
        Offset.zero & overlay.size,
      ),
      items: _contextMenuItems(),
    ).then((selectedOption) {
      if (selectedOption == 'show_details') {
        widget.onShowDetails?.call(task);
      } else if (selectedOption == 'create_subtask') {
        widget.onCreateSubtask?.call(task);
      } else if (selectedOption == 'create_quick_task') {
        widget.onCreateQuickTask?.call(task);
      }
    });
  }

  List<PopupMenuEntry<String>> _contextMenuItems() => [
    PopupMenuItem<String>(
      value: 'show_details',
      child: Row(
        children: [
          const Icon(Icons.info_outline, color: Colors.purple, size: 18),
          const SizedBox(width: 12),
          const Text('Show Details'),
        ],
      ),
    ),
    PopupMenuItem<String>(
      value: 'create_subtask',
      child: Row(
        children: [
          const Icon(Icons.add_task, color: Colors.blue, size: 18),
          const SizedBox(width: 12),
          const Text('Create Subtask'),
        ],
      ),
    ),
    PopupMenuItem<String>(
      value: 'create_quick_task',
      child: Row(
        children: [
          Icon(Icons.flash_on, color: Colors.orange.shade700, size: 18),
          const SizedBox(width: 12),
          const Text('Create Quick Task'),
        ],
      ),
    ),
  ];

  @override
  Widget build(BuildContext context) {
    if (widget.tasks.isEmpty) {
      return const Center(
        child: Text('No tasks available', style: TextStyle(fontSize: 16)),
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      itemCount: widget.tasks.length,
      itemBuilder: (context, index) => _buildMiniRow(context, index),
    );
  }

  Widget _buildMiniRow(BuildContext context, int index) {
    final task = widget.tasks[index];
    final priorityColor = _getPriorityColor(task.priority);
    final statusColor = _getStatusColor(task.statusProgress);
    final bg = _getRowBg(task);
    final border = _getRowBorder(task);

    return GestureDetector(
      onDoubleTap: () => widget.onEdit(task),
      onLongPress: () {
        HapticFeedback.mediumImpact();
        _showTaskContextMenuAtOffset(context, task, const Offset(0, 0));
      },
      onLongPressStart:
          (details) => _showTaskContextMenuAtOffset(
            context,
            task,
            details.globalPosition,
          ),
      onSecondaryTapDown:
          (details) => _showTaskContextMenu(context, task, details),
      child: Container(
        margin: const EdgeInsets.only(bottom: 6),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: border, width: 1),
          boxShadow: [
            BoxShadow(
              color: priorityColor.withOpacity(0.08),
              blurRadius: 4,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            // Parent Task ID indicator (if subtask)
            if (task.parentTaskId != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 2),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 5,
                    vertical: 1,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.blue.withOpacity(0.12),
                    border: Border.all(
                      color: Colors.blue.withOpacity(0.4),
                      width: 0.6,
                    ),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    'Sub: #${task.parentTaskId}',
                    style: TextStyle(
                      fontSize: 8,
                      color: Colors.blue.shade600,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                // Task ID
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: priorityColor.withOpacity(0.15),
                    border: Border.all(color: priorityColor, width: 0.8),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    '#${task.taskId}',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 10,
                      color: priorityColor,
                    ),
                  ),
                ),
                const SizedBox(width: 6),

                // Task Name (truncated)
                Expanded(
                  flex: 3,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        task.taskName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 12,
                          color: Colors.black87,
                        ),
                      ),
                      // Project and Username (2nd line)
                      if (task.project != null && task.project!.isNotEmpty)
                        Text(
                          'Prj: ${task.project}${task.userName.isNotEmpty ? ' • ${task.userName}' : ''}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 10,
                            color: Colors.black54,
                          ),
                        )
                      else if (task.userName.isNotEmpty)
                        Text(
                          task.userName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 10,
                            color: Colors.black54,
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: 6),

                // Priority Badge
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: priorityColor.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    task.priority.substring(0, 1).toUpperCase(),
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 10,
                      color: priorityColor,
                    ),
                  ),
                ),
                const SizedBox(width: 4),

                // Status indicator (tap to change)
                GestureDetector(
                  onTapDown:
                      (details) => _showStatusMenu(
                        context,
                        task,
                        details.globalPosition,
                      ),
                  child: Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: statusColor,
                    ),
                  ),
                ),
                const SizedBox(width: 6),

                // Quick action buttons
                SizedBox(
                  width: 50,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Complete button
                      GestureDetector(
                        onTap: () {
                          if (task.statusProgress != 'Completed') {
                            widget.onStatusChange?.call(task, 'Completed');
                          }
                        },
                        child: Tooltip(
                          message: 'Mark Complete',
                          child: Icon(
                            task.statusProgress == 'Completed'
                                ? Icons.check_circle
                                : Icons.check_circle_outline,
                            size: 16,
                            color:
                                task.statusProgress == 'Completed'
                                    ? Colors.green
                                    : Colors.grey,
                          ),
                        ),
                      ),
                      const SizedBox(width: 4),
                      // Delete button
                      GestureDetector(
                        onTap: () {
                          showDialog(
                            context: context,
                            builder:
                                (ctx) => AlertDialog(
                                  title: const Text('Delete Task'),
                                  content: Text('Delete "${task.taskName}"?'),
                                  actions: [
                                    TextButton(
                                      onPressed: () => Navigator.pop(ctx),
                                      child: const Text('Cancel'),
                                    ),
                                    TextButton(
                                      onPressed: () {
                                        Navigator.pop(ctx);
                                        widget.onDelete(task.taskId.toString());
                                      },
                                      child: const Text(
                                        'Delete',
                                        style: TextStyle(color: Colors.red),
                                      ),
                                    ),
                                  ],
                                ),
                          );
                        },
                        child: const Tooltip(
                          message: 'Delete',
                          child: Icon(
                            Icons.delete_outline,
                            size: 16,
                            color: Colors.red,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
