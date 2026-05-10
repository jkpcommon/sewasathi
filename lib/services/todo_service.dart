import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'auth_service.dart';

class TodoItem {
  final int? todoId;
  final int userId;
  final String todoTopic;
  final String? todoFor;
  final DateTime scheduledAt;
  final String status; // pending, completed, cancelled
  final bool notificationSent;
  final DateTime? completedAt;
  final DateTime createdAt;
  final DateTime updatedAt;

  TodoItem({
    this.todoId,
    required this.userId,
    required this.todoTopic,
    this.todoFor,
    required this.scheduledAt,
    this.status = 'pending',
    this.notificationSent = false,
    this.completedAt,
    required this.createdAt,
    required this.updatedAt,
  });

  factory TodoItem.fromJson(Map<String, dynamic> json) {
    return TodoItem(
      todoId: json['todo_id'],
      userId: json['user_id'],
      todoTopic: json['todo_topic'],
      todoFor: json['todo_for'],
      scheduledAt: DateTime.parse(json['scheduled_at']),
      status: json['status'] ?? 'pending',
      notificationSent: json['notification_sent'] ?? false,
      completedAt:
          json['completed_at'] != null
              ? DateTime.parse(json['completed_at'])
              : null,
      createdAt: DateTime.parse(json['created_at']),
      updatedAt: DateTime.parse(json['updated_at']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'todo_id': todoId,
      'user_id': userId,
      'todo_topic': todoTopic,
      'todo_for': todoFor,
      'scheduled_at': scheduledAt.toIso8601String(),
      'status': status,
      'notification_sent': notificationSent,
      'completed_at': completedAt?.toIso8601String(),
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }
}

class TodoService {
  String _getBaseUrl() {
    // Use the same URL AuthService resolved (production or local)
    final authUrl = AuthService.baseUrl;
    if (authUrl.endsWith('/api')) return authUrl;
    return '$authUrl/api';
  }

  String? _getAuthToken() {
    // Get current user ID from AuthService
    final user = AuthService.currentUser;
    return user?['userid']?.toString();
  }

  Map<String, String> _getHeaders() {
    return {'Content-Type': 'application/json', 'Accept': 'application/json'};
  }

  /// Fetch all todos for the logged-in user
  Future<List<TodoItem>> fetchTodos() async {
    try {
      debugPrint('🔍 Current user object: ${AuthService.currentUser}');
      final userId = _getAuthToken();
      debugPrint('🔍 Extracted user ID: $userId (type: ${userId.runtimeType})');

      if (userId == null || userId.isEmpty) {
        debugPrint('❌ No user ID found or empty string');
        return [];
      }

      final url = _getBaseUrl();
      final fullUrl = '$url/todos?user_id=$userId';
      debugPrint('🌐 Calling API: $fullUrl');

      final response = await http
          .get(Uri.parse(fullUrl), headers: _getHeaders())
          .timeout(const Duration(seconds: 30));

      debugPrint('📊 Response status: ${response.statusCode}');
      debugPrint('📊 Response headers: ${response.headers}');
      debugPrint('📊 Raw response body: ${response.body}');

      if (response.statusCode == 200) {
        try {
          final Map<String, dynamic> data = jsonDecode(response.body);
          debugPrint('📊 Parsed response: $data');
          debugPrint('📊 success field: ${data['success']}');
          debugPrint('📊 data field type: ${data['data'].runtimeType}');
          debugPrint('📊 data field is List: ${data['data'] is List}');

          if (data['success'] == true && data['data'] is List) {
            final todos =
                (data['data'] as List)
                    .map(
                      (item) => TodoItem.fromJson(item as Map<String, dynamic>),
                    )
                    .toList();
            debugPrint('✅ Successfully parsed ${todos.length} todos');
            return todos;
          } else {
            debugPrint(
              '❌ Response success is ${data['success']}, data is ${data['data'].runtimeType}',
            );
          }
        } catch (parseError) {
          debugPrint('❌ JSON parse error: $parseError');
          return [];
        }
      } else {
        debugPrint('❌ Error fetching todos: HTTP ${response.statusCode}');
      }
      return [];
    } catch (e) {
      debugPrint('❌ Exception fetching todos: $e');
      return [];
    }
  }

  /// Create a new todo
  Future<TodoItem?> createTodo({
    required String todoTopic,
    String? todoFor,
    required DateTime scheduledAt,
  }) async {
    try {
      final userId = _getAuthToken();
      if (userId == null) {
        debugPrint('❌ No user ID found');
        return null;
      }

      final url = _getBaseUrl();
      final requestBody = {
        'user_id': userId,
        'todo_topic': todoTopic,
        'todo_for': todoFor,
        'scheduled_at':
            scheduledAt.toString().split('.')[0], // Remove microseconds
      };
      debugPrint('📤 Sending todo create request:');
      debugPrint('   URL: $url/todos');
      debugPrint('   User ID: $userId');
      debugPrint('   Topic length: ${todoTopic.length} characters');
      final preview = todoTopic.substring(
        0,
        todoTopic.length > 50 ? 50 : todoTopic.length,
      );
      debugPrint('   Topic preview: $preview...');
      debugPrint('   Body: $requestBody');

      final response = await http
          .post(
            Uri.parse('$url/todos'),
            headers: _getHeaders(),
            body: jsonEncode(requestBody),
          )
          .timeout(const Duration(seconds: 30));

      debugPrint('📥 Response status: ${response.statusCode}');
      debugPrint('📥 Response body: ${response.body}');

      if (response.statusCode == 201 || response.statusCode == 200) {
        final Map<String, dynamic> data = jsonDecode(response.body);
        if (data['success'] == true && data['data'] != null) {
          final todo = TodoItem.fromJson(data['data'] as Map<String, dynamic>);
          debugPrint('✅ Todo created: ${todo.todoTopic}');
          return todo;
        } else {
          debugPrint('❌ Success false or no data in response: $data');
        }
      } else {
        debugPrint(
          '❌ Error creating todo: ${response.statusCode} - ${response.body}',
        );
      }
      return null;
    } catch (e) {
      debugPrint('❌ Exception creating todo: $e');
      return null;
    }
  }

  /// Update an existing todo
  Future<TodoItem?> updateTodo({
    required int todoId,
    String? todoTopic,
    String? todoFor,
    DateTime? scheduledAt,
    String? status,
    DateTime? completedAt,
  }) async {
    try {
      final url = _getBaseUrl();
      final userId = _getAuthToken();
      if (userId == null) {
        debugPrint('❌ No user ID found for update');
        return null;
      }

      final body = <String, dynamic>{'user_id': userId};
      if (todoTopic != null) body['todo_topic'] = todoTopic;
      if (todoFor != null) body['todo_for'] = todoFor;
      if (scheduledAt != null) {
        body['scheduled_at'] = scheduledAt.toString().split('.')[0];
      }
      if (status != null) body['status'] = status;
      if (completedAt != null) {
        body['completed_at'] = completedAt.toString().split('.')[0];
      }

      final response = await http
          .put(
            Uri.parse('$url/todos/$todoId'),
            headers: _getHeaders(),
            body: jsonEncode(body),
          )
          .timeout(const Duration(seconds: 30));

      debugPrint('📥 Response status: ${response.statusCode}');
      debugPrint('📥 Response body: ${response.body}');

      if (response.statusCode == 200) {
        final Map<String, dynamic> data = jsonDecode(response.body);
        if (data['success'] == true && data['data'] != null) {
          final todo = TodoItem.fromJson(data['data'] as Map<String, dynamic>);
          debugPrint('✅ Todo updated: ${todo.todoTopic}');
          return todo;
        }
      } else if (response.statusCode == 422) {
        debugPrint('❌ Validation error (422): ${response.body}');
        try {
          final Map<String, dynamic> errorData = jsonDecode(response.body);
          if (errorData['errors'] != null) {
            debugPrint('📋 Validation errors: ${errorData['errors']}');
          }
        } catch (e) {
          debugPrint('Could not parse validation error: $e');
        }
      } else {
        debugPrint('❌ Error updating todo: ${response.statusCode}');
        debugPrint('📋 Response: ${response.body}');
      }
      return null;
    } catch (e) {
      debugPrint('❌ Exception updating todo: $e');
      return null;
    }
  }

  /// Mark todo as completed
  Future<TodoItem?> markCompleted(int todoId) async {
    try {
      final url = _getBaseUrl();
      final userId = _getAuthToken();
      if (userId == null) {
        debugPrint('❌ No user ID found for mark completed');
        return null;
      }

      final markUrl = '$url/todos/$todoId/mark-completed?user_id=$userId';
      final response = await http
          .put(Uri.parse(markUrl), headers: _getHeaders())
          .timeout(const Duration(seconds: 30));

      if (response.statusCode == 200) {
        final Map<String, dynamic> data = jsonDecode(response.body);
        if (data['success'] == true && data['data'] != null) {
          debugPrint('✅ Todo marked as completed');
          return TodoItem.fromJson(data['data'] as Map<String, dynamic>);
        }
      } else {
        debugPrint('❌ Error marking todo completed: ${response.statusCode}');
      }
      return null;
    } catch (e) {
      debugPrint('❌ Exception marking todo completed: $e');
      return null;
    }
  }

  /// Delete a todo
  Future<bool> deleteTodo(int todoId) async {
    try {
      final url = _getBaseUrl();
      final userId = _getAuthToken();
      if (userId == null) {
        debugPrint('❌ No user ID found for delete');
        return false;
      }

      final deleteUrl = '$url/todos/$todoId?user_id=$userId';
      final response = await http
          .delete(Uri.parse(deleteUrl), headers: _getHeaders())
          .timeout(const Duration(seconds: 30));

      if (response.statusCode == 200) {
        final Map<String, dynamic> data = jsonDecode(response.body);
        if (data['success'] == true) {
          debugPrint('✅ Todo deleted');
          return true;
        }
      } else {
        debugPrint('❌ Error deleting todo: ${response.statusCode}');
      }
      return false;
    } catch (e) {
      debugPrint('❌ Exception deleting todo: $e');
      return false;
    }
  }

  /// Get todos by status
  Future<List<TodoItem>> getTodosByStatus(String status) async {
    try {
      final userId = _getAuthToken();
      if (userId == null) {
        debugPrint('❌ No user ID found');
        return [];
      }

      final url = _getBaseUrl();
      final response = await http
          .get(
            Uri.parse('$url/todos/status/$status?user_id=$userId'),
            headers: _getHeaders(),
          )
          .timeout(const Duration(seconds: 30));

      if (response.statusCode == 200) {
        final Map<String, dynamic> data = jsonDecode(response.body);
        if (data['success'] == true && data['data'] is List) {
          return (data['data'] as List)
              .map((item) => TodoItem.fromJson(item as Map<String, dynamic>))
              .toList();
        }
      } else {
        debugPrint('❌ Error fetching todos by status: ${response.statusCode}');
      }
      return [];
    } catch (e) {
      debugPrint('❌ Exception fetching todos by status: $e');
      return [];
    }
  }
}
