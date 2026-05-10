class Task {
  Task copyWith({
    int? id,
    String? userName,
    String? role,
    String? taskName,
    String? project,
    String? assetId,
    String? assetName,
    String? priority,
    DateTime? dateStart,
    DateTime? dateEnd,
    String? statusProgress,
    String? remarks,
    String? createdBy,
    String? lastUpdate,
    double? effortHrs,
    String? others,
    DateTime? createdAt,
    DateTime? updatedAt,
    DateTime? actualStartDate,
    DateTime? actualEndDate,
  }) {
    return Task(
      id: id ?? this.id,
      userName: userName ?? this.userName,
      role: role ?? this.role,
      taskName: taskName ?? this.taskName,
      project: project ?? this.project,
      assetId: assetId ?? this.assetId,
      assetName: assetName ?? this.assetName,
      priority: priority ?? this.priority,
      dateStart: dateStart ?? this.dateStart,
      dateEnd: dateEnd ?? this.dateEnd,
      statusProgress: statusProgress ?? this.statusProgress,
      remarks: remarks ?? this.remarks,
      createdBy: createdBy ?? this.createdBy,
      lastUpdate: lastUpdate ?? this.lastUpdate,
      effortHrs: effortHrs ?? this.effortHrs,
      others: others ?? this.others,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      actualStartDate: actualStartDate ?? this.actualStartDate,
      actualEndDate: actualEndDate ?? this.actualEndDate,
    );
  }

  int? get taskId => id;
  int? get parentTaskId {
    if (others == null || others!.isEmpty) return null;
    return int.tryParse(others!);
  }

  final int? id;
  final String userName;
  final String? role;
  final String taskName;
  final String? project;
  final String? assetId;
  final String? assetName;
  final String priority;
  final DateTime? dateStart;
  final DateTime? dateEnd;
  final String statusProgress;
  final String? remarks;
  final String? createdBy;
  final String? lastUpdate;
  final double? effortHrs;
  final String? others;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final DateTime? actualStartDate;
  final DateTime? actualEndDate;

  Task({
    this.id,
    required this.userName,
    this.role,
    required this.taskName,
    this.project,
    this.assetId,
    this.assetName,
    required this.priority,
    this.dateStart,
    this.dateEnd,
    required this.statusProgress,
    this.remarks,
    this.createdBy,
    this.lastUpdate,
    this.effortHrs,
    this.others,
    this.createdAt,
    this.updatedAt,
    this.actualStartDate,
    this.actualEndDate,
  });

  factory Task.fromJson(Map<String, dynamic> json) {
    DateTime? parseDate(dynamic value) {
      if (value == null || value.toString().isEmpty) return null;
      return DateTime.tryParse(value.toString());
    }

    double? parseDouble(dynamic value) {
      if (value == null || value.toString().isEmpty) return null;
      return double.tryParse(value.toString());
    }

    int? parseInt(dynamic value) {
      if (value is int) return value;
      if (value == null) return null;
      return int.tryParse(value.toString());
    }

    final rawTaskId = json['taskid'] ?? json['id'];
    final parsedTaskId = parseInt(rawTaskId);
    print('DEBUG: taskid raw=$rawTaskId parsed=$parsedTaskId');
    return Task(
      id: parsedTaskId,
      userName: json['user_name']?.toString() ?? '',
      role: json['role']?.toString(),
      taskName: json['task_name']?.toString() ?? '',
      project: json['project']?.toString(),
      assetId: json['asset_id']?.toString(),
      assetName: json['asset_name']?.toString(),
      priority: json['priority']?.toString() ?? 'Medium',
      dateStart: parseDate(json['date_start']),
      dateEnd: parseDate(json['date_end']),
      statusProgress: json['status_progress']?.toString() ?? 'Not Started',
      remarks: json['remarks']?.toString(),
      createdBy: json['created_by']?.toString(),
      lastUpdate: json['last_update']?.toString(),
      effortHrs: parseDouble(json['effort_hrs']),
      others: json['others']?.toString(),
      createdAt: parseDate(json['created_at']),
      updatedAt: parseDate(json['updated_at']),
      actualStartDate: parseDate(json['actual_start_date']),
      actualEndDate: parseDate(json['actual_end_date']),
    );
  }

  Map<String, dynamic> toJson() {
    String? fmtDate(DateTime? d) =>
        d == null
            ? null
            : '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

    return {
      if (id != null) 'taskid': id,
      'user_name': userName,
      'role': role,
      'task_name': taskName,
      'project': project,
      'asset_id': assetId,
      'asset_name': assetName,
      'priority': priority,
      'date_start': fmtDate(dateStart),
      'date_end': fmtDate(dateEnd),
      'status_progress': statusProgress,
      'remarks': remarks,
      'created_by': createdBy,
      'last_update': lastUpdate,
      'effort_hrs': effortHrs,
      'others': others,
      'created_at': fmtDate(createdAt),
      'updated_at': fmtDate(updatedAt),
      // Note: actual_start_date and actual_end_date are stored locally only
      // and not sent to backend yet (backend API doesn't support these fields)
    };
  }
}
