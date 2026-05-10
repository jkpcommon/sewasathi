import 'package:flutter/material.dart';
import '../models/task_model.dart';
import '../utils/platform_utils.dart';

void showTaskDetailDialog(BuildContext context, Task task) {
  showDialog(
    context: context,
    barrierDismissible: true,
    builder: (ctx) => TaskDetailDialog(task: task),
  );
}

class TaskDetailDialog extends StatelessWidget {
  final Task task;
  const TaskDetailDialog({super.key, required this.task});

  String _fmtDate(DateTime? dt) {
    if (dt == null) return '-';
    return '${dt.year}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final isAndroid = isMobile();
    return PopScope(
      canPop: true,
      child: Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header row with back/close arrow
              Padding(
                padding: EdgeInsets.fromLTRB(
                  isAndroid ? 4 : 20,
                  12,
                  isAndroid ? 20 : 4,
                  0,
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (isAndroid)
                      IconButton(
                        icon: const Icon(Icons.arrow_back),
                        tooltip: 'Close',
                        onPressed: () => Navigator.of(context).pop(),
                      ),
                    Expanded(
                      child: Padding(
                        padding: EdgeInsets.only(
                          top: 12,
                          left: isAndroid ? 0 : 0,
                        ),
                        child: Text(
                          '#${task.taskId ?? '-'} - ${task.taskName}'
                          '${task.project != null && task.project!.isNotEmpty ? ' (${task.project})' : ''}',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                          ),
                        ),
                      ),
                    ),
                    if (!isAndroid)
                      IconButton(
                        icon: const Icon(Icons.arrow_back),
                        tooltip: 'Close',
                        onPressed: () => Navigator.of(context).pop(),
                      ),
                  ],
                ),
              ),
              const Divider(height: 1),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: _row('Start Date:', _fmtDate(task.dateStart)),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: _row('Due Date:', _fmtDate(task.dateEnd)),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    _row('Assigned to:', task.userName),
                    const SizedBox(height: 10),
                    _row('Assigned By:', task.createdBy ?? '-'),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(child: _row('Priority:', task.priority)),
                        const SizedBox(width: 16),
                        Expanded(
                          child: _row(
                            'Effort:',
                            task.effortHrs != null ? '${task.effortHrs}h' : '-',
                          ),
                        ),
                      ],
                    ),
                    if (task.assetId != null || task.assetName != null) ...[
                      const SizedBox(height: 10),
                      _row(
                        'Asset:',
                        [
                          if (task.assetId != null && task.assetId!.isNotEmpty)
                            task.assetId!,
                          if (task.assetName != null &&
                              task.assetName!.isNotEmpty)
                            '(${task.assetName})',
                        ].join(' '),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _row(String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontWeight: FontWeight.w600,
            color: Colors.black54,
            fontSize: 13,
          ),
        ),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            value.isEmpty ? '-' : value,
            style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 13),
          ),
        ),
      ],
    );
  }
}
