import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/task_model.dart';
import 'auth_service.dart';

class TaskService {
  static String get _baseUrl => AuthService.baseUrl;

  static Uri _uri(String path) => Uri.parse('$_baseUrl$path');

  /// Fetch all tasks (requires authentication)
  static Future<List<Task>> fetchTasks() async {
    final response = await http
        .get(_uri('/api/tasks'), headers: AuthService.getAuthHeaders())
        .timeout(const Duration(seconds: 30));

    if (response.statusCode == 401) {
      throw Exception('Unauthorized - please login again');
    }

    if (response.statusCode != 200) {
      throw Exception('Failed to load tasks (status ${response.statusCode})');
    }

    final data = json.decode(response.body);
    if (data['success'] == true && data['tasks'] is List) {
      return (data['tasks'] as List)
          .map((e) => Task.fromJson(e as Map<String, dynamic>))
          .toList();
    }

    throw Exception(data['message'] ?? 'Unexpected tasks response format');
  }

  /// Fetch only the current user's tasks
  static Future<List<Task>> fetchMyTasks() async {
    final user = AuthService.currentUser;
    final username = user != null ? user['username'] : null;
    final authLevel = user != null ? user['auth_level'] : null;
    final uri = _uri(
      '/api/tasks${username != null && authLevel != null ? '?username=$username&auth_level=$authLevel' : ''}',
    );
    final response = await http
        .get(uri, headers: AuthService.getAuthHeaders())
        .timeout(const Duration(seconds: 30));

    if (response.statusCode == 401) {
      throw Exception('Unauthorized - please login again');
    }

    if (response.statusCode != 200) {
      throw Exception('Failed to load tasks (status ${response.statusCode})');
    }

    final data = json.decode(response.body);
    print(
      'DEBUG: fetchMyTasks response type = ${data.runtimeType}, value = $data',
    );
    if (data is List) {
      return data.map((e) => Task.fromJson(e as Map<String, dynamic>)).toList();
    }
    if (data is Map && data['tasks'] is List) {
      return (data['tasks'] as List)
          .map((e) => Task.fromJson(e as Map<String, dynamic>))
          .toList();
    }
    throw Exception(data['message'] ?? 'Unexpected tasks response format');
  }

  /// Fetch all tasks for admin users (no filtering)
  static Future<List<Task>> fetchAllTasks() async {
    final user = AuthService.currentUser;
    final username = user != null ? user['username'] : null;
    final authLevel = user != null ? user['auth_level'] : null;

    if (username == null) {
      throw Exception('Username is required');
    }

    final uri = _uri(
      '/api/tasks?username=$username&all=true&auth_level=$authLevel',
    );
    print('🔍 [fetchAllTasks] Calling API: $uri');

    final response = await http
        .get(uri, headers: AuthService.getAuthHeaders())
        .timeout(const Duration(seconds: 30));

    print('🔍 [fetchAllTasks] Response status: ${response.statusCode}');
    print('🔍 [fetchAllTasks] Response body length: ${response.body.length}');

    if (response.statusCode == 401) {
      throw Exception('Unauthorized - please login again');
    }

    if (response.statusCode != 200) {
      throw Exception(
        'Failed to load all tasks (status ${response.statusCode})',
      );
    }

    final data = json.decode(response.body);
    print(
      '🔍 [fetchAllTasks] response type = ${data.runtimeType}, got ${data is List ? data.length : 'unknown'} tasks',
    );
    if (data is List) {
      return data.map((e) => Task.fromJson(e as Map<String, dynamic>)).toList();
    }
    if (data is Map && data['tasks'] is List) {
      return (data['tasks'] as List)
          .map((e) => Task.fromJson(e as Map<String, dynamic>))
          .toList();
    }
    throw Exception(data['message'] ?? 'Unexpected tasks response format');
  }

  /// Create a new task
  static Future<Task> createTask(Task task) async {
    final response = await http
        .post(
          _uri('/api/tasks'),
          headers: AuthService.getAuthHeaders(),
          body: json.encode(task.toJson()),
        )
        .timeout(const Duration(seconds: 30));
    print(
      'DEBUG: createTask response status = ${response.statusCode}, body = ${response.body}',
    );

    if (response.statusCode == 401) {
      throw Exception('Unauthorized - please login again');
    }

    if (response.statusCode != 201 && response.statusCode != 200) {
      throw Exception('Failed to create task (status ${response.statusCode})');
    }

    final data = json.decode(response.body);
    if (data is Map<String, dynamic>) {
      // Wrapped envelope: {"success": true, "task": {...}}
      if (data['success'] == true && data['task'] != null) {
        return Task.fromJson(data['task'] as Map<String, dynamic>);
      }
      // Direct task object returned by backend (current behaviour)
      if (data.containsKey('taskid') || data.containsKey('task_name')) {
        return Task.fromJson(data);
      }
      throw Exception(data['message'] ?? 'Failed to create task');
    }

    throw Exception('Failed to create task');
  }

  /// Update an existing task
  static Future<Task> updateTask(int taskId, Task task) async {
    final payload = {
      'user_name': task.userName,
      'role': task.role,
      'task_name': task.taskName,
      'project': task.project,
      'asset_id': task.assetId,
      'priority': task.priority,
      'date_start': task.toJson()['date_start'],
      'date_end': task.toJson()['date_end'],
      'status_progress': task.statusProgress,
      'remarks': task.remarks,
      'created_by': task.createdBy,
      'last_update': task.lastUpdate,
      'effort_hrs': task.effortHrs,
      'others': task.others,
      'updated_at': task.toJson()['updated_at'],
    };

    final response = await http
        .put(
          _uri('/api/tasks/$taskId'),
          headers: AuthService.getAuthHeaders(),
          body: json.encode(payload),
        )
        .timeout(const Duration(seconds: 30));

    if (response.statusCode == 401) {
      throw Exception('Unauthorized - please login again');
    }

    if (response.statusCode != 200) {
      throw Exception('Failed to update task (status ${response.statusCode})');
    }

    final data = json.decode(response.body);
    if (data is Map<String, dynamic>) {
      if (data['success'] == true && data['task'] != null) {
        return Task.fromJson(data['task'] as Map<String, dynamic>);
      }

      if (data['success'] == true) {
        return task.copyWith(id: taskId);
      }

      if (data.containsKey('taskid') || data.containsKey('task_name')) {
        return Task.fromJson(data);
      }
    }

    throw Exception(
      data is Map<String, dynamic>
          ? data['message'] ?? 'Failed to update task'
          : 'Failed to update task',
    );
  }

  /// Delete a task
  static Future<void> deleteTask(int taskId) async {
    final currentUser = AuthService.currentUser;
    final username = currentUser?['username'] ?? '';
    final authLevel = currentUser?['auth_level'] ?? 99;

    final response = await http
        .delete(
          _uri('/api/tasks/$taskId?username=$username&auth_level=$authLevel'),
          headers: AuthService.getAuthHeaders(),
        )
        .timeout(const Duration(seconds: 30));

    if (response.statusCode == 401) {
      throw Exception('Unauthorized - please login again');
    }

    if (response.statusCode == 403) {
      final data = jsonDecode(response.body);
      throw Exception(data['error'] ?? 'Permission denied');
    }

    if (response.statusCode != 200) {
      throw Exception('Failed to delete task (status ${response.statusCode})');
    }
  }

  /// Fetch tasks using comprehensive three-level visibility logic:
  /// 1. Tasks where user is a team member (via shared projects)
  /// 2. Tasks assigned directly to user
  /// 3. Tasks created by the user
  ///
  /// NOTE: Auth_level is NOT used - all users see their entitled tasks
  Future<List<Task>> fetchTeamBasedTasks() async {
    final user = AuthService.currentUser;
    final username = user != null ? user['username'] : null;

    if (username == null) {
      throw Exception('User not authenticated');
    }

    // Use the main /api/tasks endpoint which now has comprehensive logic
    final uri = _uri('/api/tasks?username=$username');
    final response = await http
        .get(uri, headers: AuthService.getAuthHeaders())
        .timeout(const Duration(seconds: 30));

    if (response.statusCode == 401) {
      throw Exception('Unauthorized - please login again');
    }

    if (response.statusCode != 200) {
      throw Exception(
        'Failed to load team-based tasks (status ${response.statusCode})',
      );
    }

    final data = json.decode(response.body);
    if (data is List) {
      return data.map((e) => Task.fromJson(e as Map<String, dynamic>)).toList();
    }

    throw Exception('Unexpected team-based tasks response format');
  }

  /// Fetch all team members for user's projects
  Future<List<String>> fetchTeamMembers() async {
    try {
      print('📋 Fetching team members from /api/users...');

      final uri = _uri('/api/users');
      final response = await http
          .get(uri, headers: AuthService.getAuthHeaders())
          .timeout(const Duration(seconds: 30));

      print('📋 Team members response status: ${response.statusCode}');

      if (response.statusCode == 401) {
        throw Exception('Unauthorized - please login again');
      }

      if (response.statusCode != 200) {
        throw Exception(
          'Failed to load team members (status ${response.statusCode})',
        );
      }

      final data = json.decode(response.body);
      print('📋 Decoded data type: ${data.runtimeType}');

      if (data is List) {
        final result = <String>{};
        for (final user in data) {
          if (user is Map && user['username'] != null) {
            final username = user['username'].toString().trim();
            if (username.isNotEmpty) {
              result.add(username);
            }
          }
        }
        final sortedList = result.toList()..sort();

        print(
          '📋 Final team members list (${sortedList.length} users): $sortedList',
        );
        return sortedList;
      }

      throw Exception(
        'Unexpected team members response format: ${data.runtimeType}',
      );
    } catch (e) {
      print('⚠️ Failed to load team members: $e');
      return [];
    }
  }

  /// Fetch team members with full details (username, team, role)
  /// Returns map of username -> {team, role}
  Future<Map<String, Map<String, String>>> fetchTeamMembersWithDetails() async {
    try {
      print('📋 Fetching team members with details from /api/users...');

      final uri = _uri('/api/users');
      final response = await http
          .get(uri, headers: AuthService.getAuthHeaders())
          .timeout(const Duration(seconds: 30));

      print('📋 Team members response status: ${response.statusCode}');

      if (response.statusCode == 401) {
        throw Exception('Unauthorized - please login again');
      }

      if (response.statusCode != 200) {
        throw Exception(
          'Failed to load team members (status ${response.statusCode})',
        );
      }

      final data = json.decode(response.body);
      print('📋 Decoded data type: ${data.runtimeType}');

      if (data is List) {
        final result = <String, Map<String, String>>{};
        for (final user in data) {
          if (user is Map && user['username'] != null) {
            final username = user['username'].toString().trim();
            final team = user['team']?.toString() ?? 'Unknown';
            final role = user['role']?.toString() ?? 'Member';
            if (username.isNotEmpty) {
              result[username] = {'team': team, 'role': role};
              print('👥 User: $username, Team: $team, Role: $role');
            }
          }
        }

        print('📋 Fetched ${result.length} users with team details');
        return result;
      }

      throw Exception(
        'Unexpected team members response format: ${data.runtimeType}',
      );
    } catch (e) {
      print('⚠️ Failed to load team members with details: $e');
      return {};
    }
  }

  /// Fetch team members for a specific user across ALL teams they belong to
  /// Uses the teams table to determine membership across multiple teams/projects
  /// Returns list of usernames (team members excluding Team Leads)
  Future<List<String>> fetchUserTeamMembers(String username) async {
    try {
      print(
        '👥 [SERVICE] Fetching team members for $username from /api/tasks/user-team-members...',
      );

      final uri = _uri('/api/tasks/user-team-members?username=$username');
      print('👥 [SERVICE] Full URI: $uri');

      final response = await http
          .get(uri, headers: AuthService.getAuthHeaders())
          .timeout(const Duration(seconds: 30));

      print('👥 [SERVICE] Response status: ${response.statusCode}');
      print('👥 [SERVICE] Response body: ${response.body}');

      if (response.statusCode == 401) {
        throw Exception('Unauthorized - please login again');
      }

      if (response.statusCode != 200) {
        throw Exception(
          'Failed to load team members (status ${response.statusCode})',
        );
      }

      final data = json.decode(response.body);
      print('👥 [SERVICE] Decoded data type: ${data.runtimeType}');
      print('👥 [SERVICE] Decoded data: $data');

      if (data is List) {
        final result = <String>{};
        for (final name in data) {
          final user = name.toString().trim();
          if (user.isNotEmpty) {
            result.add(user);
          }
        }
        final sortedList = result.toList()..sort();

        print(
          '👥 [SERVICE] ✅ SUCCESS - Team members for $username: ${sortedList.length} users',
        );
        print('👥 [SERVICE] Members: $sortedList');
        return sortedList;
      }

      throw Exception('Unexpected response format: ${data.runtimeType}');
    } catch (e) {
      print(
        '👥 [SERVICE] ❌ ERROR: Failed to load team members for $username: $e',
      );
      return [];
    }
  }

  /// Fetch tasks of team members only (excluding tasks created by user or assigned to user)
  /// Returns tasks assigned to team members in the same projects/teams
  /// NOTE: Auth_level is NOT used - shows all team member tasks
  Future<List<Task>> fetchTeamOnlyTasks() async {
    final user = AuthService.currentUser;
    final username = user != null ? user['username'] : null;

    if (username == null) {
      throw Exception('User not authenticated');
    }

    final uri = _uri('/api/tasks/team-only?username=$username');

    print('🔍 Fetching team-only tasks from: $uri');

    final response = await http
        .get(uri, headers: AuthService.getAuthHeaders())
        .timeout(const Duration(seconds: 30));

    print('📨 Team-only tasks response status: ${response.statusCode}');

    if (response.statusCode == 401) {
      throw Exception('Unauthorized - please login again');
    }

    if (response.statusCode != 200) {
      throw Exception(
        'Failed to load team tasks (status ${response.statusCode})',
      );
    }

    final data = json.decode(response.body);
    print('📦 Team-only tasks raw data type: ${data.runtimeType}');

    if (data is List) {
      final tasks =
          data.map((e) => Task.fromJson(e as Map<String, dynamic>)).toList();
      print('✅ Parsed ${tasks.length} team-only tasks');
      return tasks;
    }

    throw Exception('Unexpected team tasks response format');
  }
}
