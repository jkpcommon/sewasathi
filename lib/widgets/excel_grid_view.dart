import 'package:flutter/material.dart';
import '../models/task_model.dart';
import '../services/auth_service.dart';
import '../utils/platform_utils.dart';

class ExcelGridView extends StatefulWidget {
  final List<Task> tasks;
  final Function(Task) onEdit;
  final Function(String) onDelete;
  final Function(Task) onQC;
  final Function(Task) onShare;
  final Function(Task, String)? onStatusChange;
  final Function(Task)? onCreateSubtask;

  const ExcelGridView({
    super.key,
    required this.tasks,
    required this.onEdit,
    required this.onDelete,
    required this.onQC,
    required this.onShare,
    this.onStatusChange,
    this.onCreateSubtask,
  });

  @override
  State<ExcelGridView> createState() => _ExcelGridViewState();
}

class _ExcelGridViewState extends State<ExcelGridView> {
  final ScrollController _horizontalController = ScrollController();
  final ScrollController _verticalController = ScrollController();

  @override
  void dispose() {
    _horizontalController.dispose();
    _verticalController.dispose();
    super.dispose();
  }

  bool _canDeleteTask(Task task) {
    final loggedInUser = AuthService.currentUser?['username'];
    final authLevel = AuthService.currentUser?['auth_level'] as int?;
    final createdBy = task.createdBy;

    if (authLevel == 1) return true;
    if (loggedInUser != null &&
        createdBy != null &&
        loggedInUser == createdBy) {
      return true;
    }
    return false;
  }

  Color _getPriorityColor(String priority) {
    switch (priority.toLowerCase()) {
      case 'high':
        return Colors.red.shade50;
      case 'medium':
        return Colors.orange.shade50;
      case 'low':
        return Colors.green.shade50;
      default:
        return Colors.grey.shade50;
    }
  }

  Color _getStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'completed':
        return Colors.green.shade50;
      case 'in progress':
        return Colors.blue.shade50;
      case 'on hold':
        return Colors.orange.shade50;
      case 'cancelled':
        return Colors.red.shade50;
      default:
        return Colors.grey.shade50;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // Header row
        _buildHeaderRow(),
        // Data rows
        Expanded(
          child: SingleChildScrollView(
            controller: _verticalController,
            child: SingleChildScrollView(
              controller: _horizontalController,
              scrollDirection: Axis.horizontal,
              child: Column(
                children: List.generate(
                  widget.tasks.length,
                  (index) => _buildDataRow(widget.tasks[index], index),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildHeaderRow() {
    return Container(
      color: Colors.blue.shade900,
      child: SingleChildScrollView(
        controller: _horizontalController,
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            _buildHeaderCell('ID', 60),
            _buildHeaderCell('Task Name', 200),
            _buildHeaderCell('Project', 150),
            _buildHeaderCell('Priority', 100),
            _buildHeaderCell('Status', 120),
            _buildHeaderCell('Assigned To', 130),
            _buildHeaderCell('Due Date', 120),
            _buildHeaderCell('Created By', 130),
            _buildHeaderCell('Actions', 180),
          ],
        ),
      ),
    );
  }

  Widget _buildHeaderCell(String label, double width) {
    return Container(
      width: width,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        border: Border(
          right: BorderSide(color: Colors.grey.shade300),
          bottom: BorderSide(color: Colors.grey.shade300),
        ),
      ),
      child: Text(
        label,
        style: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.bold,
          fontSize: 13,
        ),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
    );
  }

  Widget _buildDataRow(Task task, int index) {
    final isAlternate = index % 2 == 0;
    final bgColor = isAlternate ? Colors.grey.shade50 : Colors.white;

    return Container(
      color: bgColor,
      child: SingleChildScrollView(
        controller: _horizontalController,
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            _buildDataCell(task.taskId?.toString() ?? 'N/A', 60, bgColor),
            _buildDataCell(
              task.taskName ?? 'N/A',
              200,
              bgColor,
              tooltip: task.taskName,
            ),
            _buildDataCell(
              task.project ?? 'N/A',
              150,
              bgColor,
              tooltip: task.project,
            ),
            _buildPriorityCell(task.priority ?? 'Low', 100, bgColor),
            _buildStatusCell(
              task.statusProgress ?? 'Not Started',
              120,
              bgColor,
            ),
            _buildDataCell(
              task.userName ?? 'N/A',
              130,
              bgColor,
              tooltip: task.userName,
            ),
            _buildDateCell(task.dateEnd, 120, bgColor),
            _buildDataCell(
              task.createdBy ?? 'N/A',
              130,
              bgColor,
              tooltip: task.createdBy,
            ),
            _buildActionsCell(task, 180, bgColor),
          ],
        ),
      ),
    );
  }

  Widget _buildDataCell(
    String text,
    double width,
    Color bgColor, {
    String? tooltip,
  }) {
    return Container(
      width: width,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        border: Border(
          right: BorderSide(color: Colors.grey.shade300),
          bottom: BorderSide(color: Colors.grey.shade300),
        ),
      ),
      child: Tooltip(
        message: tooltip ?? text,
        child: Text(
          text,
          style: const TextStyle(fontSize: 11),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
      ),
    );
  }

  Widget _buildPriorityCell(String priority, double width, Color bgColor) {
    Color color = Colors.grey;
    if (priority.toLowerCase().contains('high')) {
      color = Colors.red;
    } else if (priority.toLowerCase().contains('medium')) {
      color = Colors.orange;
    } else if (priority.toLowerCase().contains('low')) {
      color = Colors.green;
    }

    return Container(
      width: width,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        border: Border(
          right: BorderSide(color: Colors.grey.shade300),
          bottom: BorderSide(color: Colors.grey.shade300),
        ),
      ),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: color.withOpacity(0.2),
          borderRadius: BorderRadius.circular(4),
          border: Border.all(color: color),
        ),
        child: Text(
          priority,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.bold,
            color: color,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ),
    );
  }

  Widget _buildStatusCell(String status, double width, Color bgColor) {
    Color color = Colors.grey;
    if (status.toLowerCase() == 'completed') {
      color = Colors.green;
    } else if (status.toLowerCase() == 'in progress') {
      color = Colors.blue;
    } else if (status.toLowerCase() == 'on hold') {
      color = Colors.orange;
    } else if (status.toLowerCase() == 'cancelled') {
      color = Colors.red;
    }

    return Container(
      width: width,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        border: Border(
          right: BorderSide(color: Colors.grey.shade300),
          bottom: BorderSide(color: Colors.grey.shade300),
        ),
      ),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: color.withOpacity(0.2),
          borderRadius: BorderRadius.circular(4),
          border: Border.all(color: color),
        ),
        child: Text(
          status,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.bold,
            color: color,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ),
    );
  }

  Widget _buildDateCell(DateTime? date, double width, Color bgColor) {
    final dateStr =
        date != null
            ? '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}'
            : 'N/A';

    return Container(
      width: width,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        border: Border(
          right: BorderSide(color: Colors.grey.shade300),
          bottom: BorderSide(color: Colors.grey.shade300),
        ),
      ),
      child: Text(
        dateStr,
        style: const TextStyle(fontSize: 11),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
    );
  }

  Widget _buildActionsCell(Task task, double width, Color bgColor) {
    return Container(
      width: width,
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        border: Border(
          right: BorderSide(color: Colors.grey.shade300),
          bottom: BorderSide(color: Colors.grey.shade300),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          // QC Button
          Tooltip(
            message: 'Create QC Task',
            child: IconButton(
              icon: const Icon(
                Icons.assignment_turned_in,
                color: Colors.blue,
                size: 16,
              ),
              onPressed: () => widget.onQC(task),
              constraints: const BoxConstraints(),
              padding: const EdgeInsets.all(2),
            ),
          ),
          const SizedBox(width: 4),
          // Share Button
          Tooltip(
            message: 'Share on WhatsApp',
            child: IconButton(
              icon: const Icon(Icons.share, color: Colors.green, size: 16),
              onPressed: () => widget.onShare(task),
              constraints: const BoxConstraints(),
              padding: const EdgeInsets.all(2),
            ),
          ),
          const SizedBox(width: 4),
          // Delete Button
          Tooltip(
            message:
                _canDeleteTask(task)
                    ? 'Delete'
                    : 'Only creator or admin can delete',
            child: IconButton(
              icon: Icon(
                Icons.delete_outline,
                color: _canDeleteTask(task) ? Colors.red : Colors.grey,
                size: 16,
              ),
              onPressed:
                  _canDeleteTask(task)
                      ? () => widget.onDelete(task.taskId.toString())
                      : null,
              constraints: const BoxConstraints(),
              padding: const EdgeInsets.all(2),
            ),
          ),
          const SizedBox(width: 4),
          // Edit Button
          Tooltip(
            message: 'Edit',
            child: IconButton(
              icon: const Icon(Icons.edit_note, color: Colors.orange, size: 16),
              onPressed: () => widget.onEdit(task),
              constraints: const BoxConstraints(),
              padding: const EdgeInsets.all(2),
            ),
          ),
        ],
      ),
    );
  }
}
