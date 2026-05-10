import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/task_model.dart';

class TaskDetailsDialog extends StatefulWidget {
  final Task task;

  const TaskDetailsDialog({super.key, required this.task});

  @override
  State<TaskDetailsDialog> createState() => _TaskDetailsDialogState();
}

class _TaskDetailsDialogState extends State<TaskDetailsDialog> {
  late FocusNode _focusNode;

  @override
  void initState() {
    super.initState();
    _focusNode = FocusNode();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _focusNode.requestFocus();
    });
  }

  @override
  void dispose() {
    _focusNode.dispose();
    super.dispose();
  }

  void _handleKeyEvent(RawKeyEvent event) {
    if (event.isKeyPressed(LogicalKeyboardKey.escape)) {
      Navigator.of(context).pop();
    }
  }

  String _formatDate(DateTime? date) {
    if (date == null) return '-';
    return '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    return RawKeyboardListener(
      focusNode: _focusNode,
      onKey: _handleKeyEvent,
      child: Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        child: SingleChildScrollView(
          child: Container(
            padding: const EdgeInsets.all(20),
            constraints: const BoxConstraints(maxWidth: 700),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header with title and close button
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Task Details',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.blue,
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ],
                ),
                const Divider(height: 20),

                // Row 1: Task ID | Project | Task Name
                Row(
                  children: [
                    Expanded(
                      flex: 1,
                      child: _buildDetailField(
                        'Task ID',
                        widget.task.taskId.toString(),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      flex: 1,
                      child: _buildDetailField(
                        'Project',
                        widget.task.project ?? '-',
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      flex: 2,
                      child: _buildDetailField(
                        'Task Name',
                        widget.task.taskName,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Row 2: Start Date | Due Date | Priority
                Row(
                  children: [
                    Expanded(
                      flex: 1,
                      child: _buildDetailField(
                        'Start Date',
                        _formatDate(widget.task.dateStart),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      flex: 1,
                      child: _buildDetailField(
                        'Due Date',
                        _formatDate(widget.task.dateEnd),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      flex: 1,
                      child: _buildDetailField(
                        'Priority',
                        widget.task.priority ?? '-',
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Row 3: Assigned To | Created By | Status
                Row(
                  children: [
                    Expanded(
                      flex: 1,
                      child: _buildDetailField(
                        'Assigned To',
                        widget.task.userName ?? '-',
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      flex: 1,
                      child: _buildDetailField(
                        'Created By',
                        widget.task.createdBy ?? '-',
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      flex: 1,
                      child: _buildDetailField(
                        'Status',
                        widget.task.statusProgress ?? '-',
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Row 4: Actual Start | Actual End | Asset Name
                Row(
                  children: [
                    Expanded(
                      flex: 1,
                      child: _buildDetailField(
                        'Actual Start',
                        _formatDate(widget.task.actualStartDate),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      flex: 1,
                      child: _buildDetailField(
                        'Actual End',
                        _formatDate(widget.task.actualEndDate),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      flex: 1,
                      child: _buildDetailField(
                        'Asset Name (ID)',
                        '${widget.task.assetName ?? '-'} (${widget.task.assetId ?? '-'})',
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Row 5: Remarks (Full Width)
                if (widget.task.remarks != null &&
                    widget.task.remarks!.isNotEmpty)
                  _buildDetailField(
                    'Remarks',
                    widget.task.remarks!,
                    multiline: true,
                  ),
                if (widget.task.remarks == null || widget.task.remarks!.isEmpty)
                  _buildDetailField('Remarks', '-', multiline: true),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDetailField(
    String label,
    String value, {
    bool multiline = false,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            color: Colors.blue,
            fontSize: 12,
          ),
        ),
        const SizedBox(height: 4),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: Colors.grey.shade100,
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: Colors.grey.shade300),
          ),
          child: Text(
            value,
            style: const TextStyle(fontSize: 13, color: Colors.black87),
            maxLines: multiline ? null : 1,
            overflow: multiline ? TextOverflow.visible : TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              label,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                color: Colors.black87,
                fontSize: 13,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(color: Colors.black87, fontSize: 13),
              overflow: TextOverflow.ellipsis,
              maxLines: 2,
            ),
          ),
        ],
      ),
    );
  }
}
