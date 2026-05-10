import 'package:flutter/material.dart';
import '../models/task_model.dart';
import '../utils/platform_utils.dart';

class ModernCard3DView extends StatefulWidget {
  final List<Task> tasks;
  final Function(Task) onEdit;
  final Function(String) onDelete;
  final Function(Task) onShare;
  final Function(Task)? onCreateSubtask;
  final Function(Task)? onCreateQuickTask;
  final Function(Task, String)? onStatusChange;
  final String? currentUsername;
  final Function(Task)? onShowDetails;
  final int? authLevel;

  const ModernCard3DView({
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
    this.authLevel,
  });

  @override
  State<ModernCard3DView> createState() => _ModernCard3DViewState();
}

class _ModernCard3DViewState extends State<ModernCard3DView> {
  late List<int> _hoveredIndices;

  @override
  void initState() {
    super.initState();
    _hoveredIndices = List<int>.filled(widget.tasks.length, 0);
  }

  @override
  void didUpdateWidget(covariant ModernCard3DView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_hoveredIndices.length != widget.tasks.length) {
      _hoveredIndices = List<int>.filled(widget.tasks.length, 0);
    }
  }

  Color _getPriorityColor(String priority) {
    switch (priority.toLowerCase()) {
      case 'critical':
        return Colors.red;
      case 'high':
        return Colors.deepOrange;
      case 'medium':
        return Colors.amber;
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

  Map<String, Color> _getCardColors(Task task) {
    if (widget.currentUsername != null) {
      if (task.userName == widget.currentUsername) {
        return {
          'bg': const Color(0xFFe8f0fe),
          'bright': const Color(0xFFaac4f7),
        };
      }
      if (task.createdBy == widget.currentUsername) {
        return {
          'bg': const Color(0xFFFFF9C4),
          'bright': const Color(0xFFFBD835),
        };
      }
    }
    return {'bg': const Color(0xFFfff3e0), 'bright': const Color(0xFFf7c97a)};
  }

  String _formatDate(DateTime? date) {
    if (date == null) return '-';
    return '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
  }

  bool _canDeleteTask(Task task) {
    if (widget.currentUsername == null) return false;

    // Creator can always delete
    if (task.createdBy == widget.currentUsername) return true;

    // Admin (auth_level = 1) can delete any task
    if (widget.authLevel == 1) return true;

    return false;
  }

  void _showDeleteConfirmation(BuildContext context, Task task) {
    showDialog(
      context: context,
      builder:
          (BuildContext dialogContext) => AlertDialog(
            title: const Text('Delete Task'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Task: ${task.taskName}'),
                const SizedBox(height: 8),
                const Text(
                  'Are you sure you want to delete this task? This action cannot be undone.',
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(),
                child: const Text('Cancel'),
              ),
              TextButton(
                onPressed: () {
                  Navigator.of(dialogContext).pop();
                  widget.onDelete(task.taskId.toString());
                },
                style: TextButton.styleFrom(foregroundColor: Colors.red),
                child: const Text('Delete'),
              ),
            ],
          ),
    );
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
      items: [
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
      ],
    ).then((selectedOption) {
      if (selectedOption == 'create_subtask') {
        widget.onCreateSubtask?.call(task);
      } else if (selectedOption == 'create_quick_task') {
        widget.onCreateQuickTask?.call(task);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    if (widget.tasks.isEmpty) {
      return const Center(
        child: Text('No tasks available', style: TextStyle(fontSize: 16)),
      );
    }

    final bool mobile = isMobile();
    return GridView.builder(
      padding: EdgeInsets.all(mobile ? 10 : 16),
      gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
        maxCrossAxisExtent: 350,
        crossAxisSpacing: mobile ? 10 : 20,
        mainAxisSpacing: mobile ? 10 : 20,
        mainAxisExtent: mobile ? 310 : 420,
      ),
      itemCount: widget.tasks.length,
      itemBuilder: (context, index) => _buildModernCard(context, index),
    );
  }

  Widget _buildModernCard(BuildContext context, int index) {
    final task = widget.tasks[index];
    final statusColor = _getStatusColor(task.statusProgress);
    final priorityColor = _getPriorityColor(task.priority);

    final cardColors = _getCardColors(task);
    final darkBg = cardColors['bg']!;
    final brightForeground = cardColors['bright']!;

    return MouseRegion(
      onEnter: (_) {
        setState(() => _hoveredIndices[index] = 1);
      },
      onExit: (_) {
        setState(() => _hoveredIndices[index] = 0);
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        transform:
            Matrix4.identity()
              ..setEntry(3, 2, 0.001)
              ..rotateX(_hoveredIndices[index] * 0.02)
              ..rotateY(_hoveredIndices[index] * -0.02),
        child: GestureDetector(
          onTap: () => widget.onEdit(task),
          onDoubleTap: () => widget.onEdit(task),
          onLongPressStart:
              (details) => _showTaskContextMenuAtOffset(
                context,
                task,
                details.globalPosition,
              ),
          onSecondaryTapDown:
              (details) => _showTaskContextMenu(context, task, details),
          behavior: HitTestBehavior.translucent,
          child: Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [darkBg, darkBg.withOpacity(0.8)],
              ),
              border: Border.all(
                color: priorityColor.withOpacity(0.5),
                width: 2,
              ),
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: priorityColor.withOpacity(0.3),
                  blurRadius: 15,
                  spreadRadius: 2,
                  offset: const Offset(4, 4),
                ),
              ],
            ),
            child: Stack(
              children: [
                // Background decorative element
                Positioned(
                  top: -30,
                  right: -30,
                  child: Container(
                    width: 100,
                    height: 100,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: brightForeground.withOpacity(0.3),
                    ),
                  ),
                ),
                // Main content
                Padding(
                  padding: EdgeInsets.all(isMobile() ? 12 : 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Header: ID and Priority Badge
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Container(
                            padding: EdgeInsets.symmetric(
                              horizontal: isMobile() ? 8 : 12,
                              vertical: isMobile() ? 4 : 6,
                            ),
                            decoration: BoxDecoration(
                              color: priorityColor.withOpacity(0.2),
                              border: Border.all(
                                color: priorityColor,
                                width: 1.5,
                              ),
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
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: priorityColor.withOpacity(0.3),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              task.priority,
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                                fontSize: 14,
                                color: Colors.black,
                              ),
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: isMobile() ? 6 : 12),

                      // Parent Task ID (if subtask)
                      if (task.parentTaskId != null)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 4),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.blue.withOpacity(0.15),
                              border: Border.all(
                                color: Colors.blue.withOpacity(0.5),
                                width: 1,
                              ),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              'Subtask of: #${task.parentTaskId}',
                              style: TextStyle(
                                fontSize: 10,
                                color: Colors.blue.shade700,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),

                      // Task Name
                      Text(
                        task.taskName,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 20,
                          color: Colors.black,
                        ),
                      ),
                      SizedBox(height: isMobile() ? 4 : 8),

                      // Project and Username
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Project',
                                  style: TextStyle(
                                    fontSize: 10,
                                    color: Colors.grey[600],
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                                Text(
                                  task.project ?? '-',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (task.userName.isNotEmpty)
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text(
                                  'Assigned to',
                                  style: TextStyle(
                                    fontSize: 10,
                                    color: Colors.grey[600],
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                                Text(
                                  task.userName,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                        ],
                      ),
                      SizedBox(height: isMobile() ? 6 : 12),

                      // Status Badge - Clickable
                      GestureDetector(
                        onTapDown: (details) {
                          if (widget.onStatusChange != null) {
                            final statusOptions = [
                              'Not Started',
                              'In Progress',
                              'Completed',
                              'Blocked',
                              'On Hold',
                              'Cancelled',
                            ];
                            final RenderBox overlay =
                                Overlay.of(context).context.findRenderObject()
                                    as RenderBox;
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
                                            st == task.statusProgress
                                                ? Icons.check
                                                : null,
                                            color:
                                                st == task.statusProgress
                                                    ? Colors.blue
                                                    : null,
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
                                  selectedStatus != task.statusProgress) {
                                widget.onStatusChange!(task, selectedStatus);
                              }
                            });
                          }
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                statusColor.withOpacity(0.2),
                                statusColor.withOpacity(0.1),
                              ],
                            ),
                            border: Border.all(
                              color: statusColor.withOpacity(0.6),
                              width: 1,
                            ),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 8,
                                height: 8,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: statusColor,
                                ),
                              ),
                              const SizedBox(width: 6),
                              Text(
                                task.statusProgress,
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.black,
                                ),
                              ),
                              const SizedBox(width: 4),
                              Icon(
                                Icons.arrow_drop_down,
                                size: 16,
                                color: statusColor.withOpacity(0.6),
                              ),
                            ],
                          ),
                        ),
                      ),
                      SizedBox(height: isMobile() ? 6 : 12),

                      // Start/End Dates
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Start Date',
                                style: TextStyle(
                                  fontSize: 13,
                                  color: Colors.black,
                                ),
                              ),
                              Text(
                                _formatDate(task.dateStart ?? task.createdAt),
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.black,
                                ),
                              ),
                            ],
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'End Date',
                                style: TextStyle(
                                  fontSize: 13,
                                  color: Colors.black,
                                ),
                              ),
                              Row(
                                children: [
                                  Text(
                                    _formatDate(task.updatedAt ?? task.dateEnd),
                                    style: const TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w600,
                                      color: Colors.black,
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  IconButton(
                                    icon: const Icon(Icons.add_task, size: 18),
                                    tooltip: 'Create Subtask',
                                    onPressed:
                                        () =>
                                            widget.onCreateSubtask?.call(task),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ],
                      ),
                      const Spacer(),

                      // Created by (bottom left)
                      if (task.createdBy != null && task.createdBy!.isNotEmpty)
                        Text(
                          'By: ${task.createdBy}',
                          style: TextStyle(
                            fontSize: 10,
                            color: Colors.grey[700],
                          ),
                        ),
                      SizedBox(height: isMobile() ? 6 : 12),

                      // Action buttons
                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          Tooltip(
                            message: 'Share',
                            child: Container(
                              decoration: BoxDecoration(
                                color: Colors.green.withOpacity(0.2),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: IconButton(
                                icon: const Icon(Icons.share, size: 18),
                                color: Colors.green,
                                onPressed: () => widget.onShare(task),
                                constraints: const BoxConstraints(),
                                padding: const EdgeInsets.all(6),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          if (task.taskId != null)
                            Tooltip(
                              message:
                                  _canDeleteTask(task)
                                      ? 'Delete'
                                      : 'Only creator or admin can delete',
                              child: Container(
                                decoration: BoxDecoration(
                                  color:
                                      _canDeleteTask(task)
                                          ? Colors.red.withOpacity(0.2)
                                          : Colors.grey.withOpacity(0.2),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: IconButton(
                                  icon: const Icon(Icons.delete_outline, size: 18),
                                  color:
                                      _canDeleteTask(task)
                                          ? Colors.red
                                          : Colors.grey,
                                  onPressed:
                                      _canDeleteTask(task)
                                          ? () => _showDeleteConfirmation(
                                            context,
                                            task,
                                          )
                                          : null,
                                  constraints: const BoxConstraints(),
                                  padding: const EdgeInsets.all(6),
                                ),
                              ),
                            ),
                          const SizedBox(width: 8),
                          Tooltip(
                            message: 'Edit',
                            child: Container(
                              decoration: BoxDecoration(
                                color: Colors.orange.withOpacity(0.2),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: IconButton(
                                icon: const Icon(Icons.edit_note, size: 18),
                                color: Colors.orange,
                                onPressed:
                                    () => widget.onEdit(task),
                                constraints: const BoxConstraints(),
                                padding: const EdgeInsets.all(6),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
