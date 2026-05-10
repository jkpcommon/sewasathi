import 'package:flutter/material.dart';
import '../models/task_model.dart';
import '../services/auth_service.dart';
import '../services/task_service.dart';

class KanbanBoardView extends StatefulWidget {
  final List<Task> tasks;
  final Function(Task) onEdit;
  final Function(String) onDelete;
  final Function(Task) onShare;
  final Function(Task, String) onStatusChange;
  final Function(Task) onCreateSubtask;

  const KanbanBoardView({
    required this.tasks,
    required this.onEdit,
    required this.onDelete,
    required this.onShare,
    required this.onStatusChange,
    required this.onCreateSubtask,
  });

  @override
  State<KanbanBoardView> createState() => _KanbanBoardViewState();
}

class _KanbanBoardViewState extends State<KanbanBoardView> {
  late Map<String, List<Task>> columnTasks;
  final List<String> statusColumns = [
    'Not Started',
    'In Progress',
    'On Hold',
    'Completed',
    'Cancelled'
  ];

  @override
  void initState() {
    super.initState();
    _groupTasksByStatus();
  }

  @override
  void didUpdateWidget(KanbanBoardView oldWidget) {
    super.didUpdateWidget(oldWidget);
    _groupTasksByStatus();
  }

  void _groupTasksByStatus() {
    columnTasks = {};
    for (final status in statusColumns) {
      columnTasks[status] = widget.tasks
          .where((task) => task.statusProgress == status)
          .toList();
    }
  }

  bool _canDeleteTask(Task task) {
    final loggedInUser = AuthService.currentUser?['username'];
    final authLevel = AuthService.currentUser?['auth_level'] as int?;
    final createdBy = task.createdBy;

    if (authLevel == 1) return true; // Admin
    if (loggedInUser != null &&
        createdBy != null &&
        loggedInUser == createdBy) {
      return true; // Creator
    }
    return false;
  }

  Color _getPriorityColor(String priority) {
    switch (priority.toLowerCase()) {
      case 'high':
        return Colors.red;
      case 'medium':
        return Colors.orange;
      case 'low':
        return Colors.green;
      default:
        return Colors.grey;
    }
  }

  Widget _buildTaskCard(Task task) {
    final priorityColor = _getPriorityColor(task.priority ?? 'Low');
    final canDelete = _canDeleteTask(task);

    return Card(
      elevation: 2,
      margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
        side: BorderSide(color: priorityColor, width: 2),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Task ID and Priority
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.blue.shade100,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    '#${task.taskId}',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 11,
                      color: Colors.blue,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: priorityColor.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(4),
                    border: Border.all(color: priorityColor, width: 1),
                  ),
                  child: Text(
                    task.priority?.toUpperCase() ?? 'LOW',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 10,
                      color: priorityColor,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),

            // Task Name
            Text(
              task.taskName,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 13,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 6),

            // Project and Assigned To
            Text(
              '${task.project ?? '-'} • ${task.userName ?? '-'}',
              style: TextStyle(
                fontSize: 11,
                color: Colors.grey[600],
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 6),

            // Due Date
            if (task.dateEnd != null)
              Text(
                'Due: ${task.dateEnd!.year}-${task.dateEnd!.month.toString().padLeft(2, '0')}-${task.dateEnd!.day.toString().padLeft(2, '0')}',
                style: TextStyle(
                  fontSize: 10,
                  color: Colors.grey[500],
                ),
              ),
            const SizedBox(height: 8),

            // Action Buttons
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                Tooltip(
                  message: 'Share on WhatsApp',
                  child: IconButton(
                    icon: Icon(
                      Icons.share,
                      color: Colors.green[600],
                      size: 20,
                    ),
                    onPressed: () => widget.onShare(task),
                    constraints: const BoxConstraints(),
                    padding: EdgeInsets.zero,
                  ),
                ),
                Tooltip(
                  message:
                      canDelete ? 'Delete' : 'Only creator or admin can delete',
                  child: IconButton(
                    icon: Icon(
                      Icons.delete_outline,
                      color: canDelete ? Colors.red : Colors.grey,
                      size: 20,
                    ),
                    onPressed: canDelete
                        ? () => widget.onDelete(task.taskId.toString())
                        : null,
                    constraints: const BoxConstraints(),
                    padding: EdgeInsets.zero,
                  ),
                ),
                Tooltip(
                  message: 'Edit',
                  child: IconButton(
                    icon: Icon(
                      Icons.edit_note,
                      color: Colors.orange[700],
                      size: 20,
                    ),
                    onPressed: () => widget.onEdit(task),
                    constraints: const BoxConstraints(),
                    padding: EdgeInsets.zero,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildColumn(String status) {
    final tasks = columnTasks[status] ?? [];
    final columnColor = _getColumnColor(status);

    return Container(
      width: 300,
      margin: const EdgeInsets.symmetric(horizontal: 8),
      decoration: BoxDecoration(
        color: Colors.grey[100],
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: columnColor, width: 2),
      ),
      child: Column(
        children: [
          // Column Header
          Container(
            decoration: BoxDecoration(
              color: columnColor,
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(6),
                topRight: Radius.circular(6),
              ),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  status,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                    color: Colors.white,
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    tasks.length.toString(),
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                      color: columnColor,
                    ),
                  ),
                ),
              ],
            ),
          ),
          // Tasks List
          Expanded(
            child: tasks.isEmpty
                ? Center(
                    child: Text(
                      'No tasks',
                      style: TextStyle(
                        color: Colors.grey[400],
                        fontSize: 12,
                      ),
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    itemCount: tasks.length,
                    itemBuilder: (context, index) =>
                        _buildTaskCard(tasks[index]),
                  ),
          ),
        ],
      ),
    );
  }

  Color _getColumnColor(String status) {
    switch (status) {
      case 'Not Started':
        return Colors.orange;
      case 'In Progress':
        return Colors.blue;
      case 'On Hold':
        return Colors.amber;
      case 'Completed':
        return Colors.green;
      case 'Cancelled':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: statusColumns.map((status) => _buildColumn(status)).toList(),
      ),
    );
  }
}
