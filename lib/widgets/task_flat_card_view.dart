import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/task_model.dart';
import '../services/auth_service.dart';
import 'remarks_dialog.dart';

class TaskFlatCardView extends StatefulWidget {
  final List<Task> tasks;
  final Function(Task) onEdit;
  final Function(String) onDelete;
  final Function(Task) onShare;
  final Function(Task)? onCreateSubtask;
  final Function(Task)? onCreateQuickTask;
  final Function(Task, String)? onStatusChange;
  final String? currentUsername;
  final Function(Task)? onShowDetails;

  const TaskFlatCardView({
    super.key,
    required this.tasks,
    required this.onEdit,
    required this.onDelete,
    required this.onShare,
    this.onCreateSubtask,
    this.onCreateQuickTask,
    this.onStatusChange,
    this.currentUsername,
    this.onShowDetails,
  });

  @override
  State<TaskFlatCardView> createState() => _TaskFlatCardViewState();
}

class _TaskFlatCardViewState extends State<TaskFlatCardView> {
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

  Color _getCardBg(Task task) {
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

  Color _getCardBorder(Task task) {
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

  String _formatDate(DateTime? date) {
    if (date == null) return '-';
    return '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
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

  void _showRemarksDialog(BuildContext context, Task task) {
    showDialog(
      context: context,
      builder:
          (context) => RemarksDialog(
            remarks: task.remarks ?? 'No remarks',
            taskName: task.taskName,
            taskId: task.taskId ?? 0,
          ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (widget.tasks.isEmpty) {
      return const Center(
        child: Text('No tasks available', style: TextStyle(fontSize: 16)),
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      itemCount: widget.tasks.length,
      itemBuilder: (context, index) => _buildCard(context, index),
    );
  }

  Widget _buildCard(BuildContext context, int index) {
    final task = widget.tasks[index];
    final statusColor = _getStatusColor(task.statusProgress);
    final priorityColor = _getPriorityColor(task.priority);
    final bg = _getCardBg(task);
    final border = _getCardBorder(task);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: border, width: 1.5),
        boxShadow: [
          BoxShadow(
            color: priorityColor.withOpacity(0.15),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: GestureDetector(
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
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Parent Task ID indicator (if subtask)
              if (task.parentTaskId != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.blue.withOpacity(0.12),
                      border: Border.all(
                        color: Colors.blue.withOpacity(0.4),
                        width: 0.8,
                      ),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      'Subtask of: #${task.parentTaskId}',
                      style: TextStyle(
                        fontSize: 9,
                        color: Colors.blue.shade600,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ),
              // Row 1: #ID | Task Name | Priority | Assigned to
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: priorityColor.withOpacity(0.15),
                      border: Border.all(color: priorityColor, width: 1.5),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      '#${task.taskId}',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                        color: priorityColor,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      task.taskName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                        color: Colors.black87,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: priorityColor.withOpacity(0.25),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      task.priority,
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 12,
                        color: priorityColor.withOpacity(0.9),
                      ),
                    ),
                  ),
                  if (task.userName.isNotEmpty) const SizedBox(width: 10),
                  if (task.userName.isNotEmpty)
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'Assigned to',
                          style: const TextStyle(
                            fontSize: 8,
                            color: Colors.black45,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        Text(
                          task.userName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                            color: Colors.black87,
                          ),
                        ),
                      ],
                    ),
                ],
              ),
              const SizedBox(height: 6),

              // Row 2: Project, creator, due date, status and actions
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Flexible(
                          child: RichText(
                            text: TextSpan(
                              style: const TextStyle(
                                fontSize: 12,
                                color: Colors.black54,
                              ),
                              children: [
                                const TextSpan(text: 'Project: '),
                                TextSpan(
                                  text: task.project ?? '-',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: Colors.black87,
                                  ),
                                ),
                                if ((task.createdBy ?? '').isNotEmpty) ...[
                                  const TextSpan(text: '  |  By: '),
                                  TextSpan(
                                    text: task.createdBy ?? '-',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color: Colors.black87,
                                    ),
                                  ),
                                ],
                                if (task.dateEnd != null) ...[
                                  const TextSpan(text: '  |  Due: '),
                                  TextSpan(
                                    text: _formatDate(task.dateEnd),
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color: Colors.black87,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                            overflow: TextOverflow.ellipsis,
                            maxLines: 1,
                          ),
                        ),
                        const SizedBox(width: 8),
                        GestureDetector(
                          onTapDown:
                              (details) => _showStatusMenu(
                                context,
                                task,
                                details.globalPosition,
                              ),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.72),
                              border: Border.all(
                                color: statusColor.withOpacity(0.45),
                                width: 1,
                              ),
                              borderRadius: BorderRadius.circular(18),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  width: 7,
                                  height: 7,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: statusColor,
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  task.statusProgress,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.black87,
                                  ),
                                ),
                                const SizedBox(width: 2),
                                Icon(
                                  Icons.arrow_drop_down,
                                  size: 16,
                                  color: statusColor.withOpacity(0.7),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  _actionBtn(
                    Icons.share,
                    Colors.green,
                    () => widget.onShare(task),
                  ),
                  const SizedBox(width: 4),
                  _actionBtn(
                    Icons.delete_outline,
                    _canDeleteTask(task) ? Colors.red : Colors.grey,
                    _canDeleteTask(task)
                        ? () => widget.onDelete(task.taskId.toString())
                        : () => _showDeleteDeniedSnackBar(),
                  ),
                  const SizedBox(width: 4),
                  _actionBtn(
                    Icons.edit_note,
                    Colors.orange,
                    () => widget.onEdit?.call(task),
                  ),
                ],
              ),
              // Remarks (if available)
              if (task.remarks != null && task.remarks!.isNotEmpty) ...[
                const SizedBox(height: 6),
                GestureDetector(
                  onTap: () => _showRemarksDialog(context, task),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.amber.shade50,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: Colors.amber.shade300,
                        width: 1,
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.sticky_note_2,
                          size: 16,
                          color: Colors.amber.shade700,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            task.remarks!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.amber.shade900,
                              fontStyle: FontStyle.italic,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Icon(
                          Icons.open_in_new,
                          size: 16,
                          color: Colors.amber.shade600,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _actionBtn(IconData icon, Color color, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(7),
        decoration: BoxDecoration(
          color: color.withOpacity(0.15),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(icon, size: 18, color: color),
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

  void _showDeleteDeniedSnackBar() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Only creator or admin can delete tasks'),
        duration: Duration(seconds: 2),
        backgroundColor: Colors.red,
      ),
    );
  }
}
