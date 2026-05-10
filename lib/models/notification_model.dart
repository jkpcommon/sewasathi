class NotificationModel {
  final int? id;
  final int? userId;
  final int? createdById;
  final int? taskId;
  final String? type;
  final String? title;
  final String? message;
  final String? referenceId;
  final bool isRead;
  final String? readAt;
  final String? createdAt;
  final String? updatedAt;
  final Map<String, dynamic>? createdBy;
  final Map<String, dynamic>? task;

  NotificationModel({
    this.id,
    this.userId,
    this.createdById,
    this.taskId,
    this.type,
    this.title,
    this.message,
    this.referenceId,
    this.isRead = false,
    this.readAt,
    this.createdAt,
    this.updatedAt,
    this.createdBy,
    this.task,
  });

  factory NotificationModel.fromJson(Map<String, dynamic> json) {
    return NotificationModel(
      id: json['id'] as int?,
      userId: json['user_id'] as int?,
      createdById: json['created_by_id'] as int?,
      taskId: json['task_id'] as int?,
      type: json['type'] as String?,
      title: json['title'] as String?,
      message: json['message'] as String?,
      referenceId: json['reference_id'] as String?,
      isRead: json['is_read'] == true || json['is_read'] == 1,
      readAt: json['read_at'] as String?,
      createdAt: json['created_at'] as String?,
      updatedAt: json['updated_at'] as String?,
      createdBy: json['created_by'] as Map<String, dynamic>?,
      task: json['task'] as Map<String, dynamic>?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'user_id': userId,
      'created_by_id': createdById,
      'task_id': taskId,
      'type': type,
      'title': title,
      'message': message,
      'reference_id': referenceId,
      'is_read': isRead,
      'read_at': readAt,
      'created_at': createdAt,
      'updated_at': updatedAt,
      'created_by': createdBy,
      'task': task,
    };
  }
}
