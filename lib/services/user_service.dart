import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/user_model.dart';
import 'auth_service.dart';

class UserService {
  static String get _baseUrl => AuthService.baseUrl;
  static Uri _uri(String path) => Uri.parse('$_baseUrl$path');

  // Combined Headers helper to ensure JSON is always accepted
  static Map<String, String> _getHeaders() {
    var headers = AuthService.getAuthHeaders();
    headers['Content-Type'] = 'application/json';
    headers['Accept'] = 'application/json';
    return headers;
  }

  // FETCH ALL USERS
  static Future<List<UserModel>> fetchAllUsers() async {
    try {
      final response = await http.get(
        _uri('/api/users'),
        headers: _getHeaders(),
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final List list = (data is List) ? data : (data['users'] ?? []);
        return list.map<UserModel>((u) => UserModel.fromJson(u)).toList();
      }
      throw Exception(
        'Server Error (${response.statusCode}): ${response.body}',
      );
    } catch (e) {
      throw Exception('Connection to AWS failed: $e');
    }
  }

  // CREATE USER
  static Future<UserModel> createUser(UserModel user) async {
    final response = await http.post(
      _uri('/api/users'),
      headers: _getHeaders(),
      body: json.encode(
        user.toJson(),
      ), // Ensure toJson() matches Laravel validator
    );

    final data = json.decode(response.body);
    if (response.statusCode == 201 ||
        (response.statusCode == 200 && data['success'] == true)) {
      return data['user'] != null ? UserModel.fromJson(data['user']) : user;
    }
    throw Exception(data['message'] ?? 'Failed to create user');
  }

  // UPDATE USER
  static Future<void> updateUser(UserModel user) async {
    // IMPORTANT: If your MySQL column is 'userid', ensure user.userid is not null
    final response = await http.put(
      _uri('/api/users/${user.userid}'),
      headers: _getHeaders(),
      body: json.encode(user.toJson()),
    );

    if (response.statusCode != 200 && response.statusCode != 204) {
      final data = json.decode(response.body);
      throw Exception(data['message'] ?? 'Update failed');
    }
  }

  // DELETE USER
  static Future<void> deleteUser(int userid) async {
    final response = await http.delete(
      _uri('/api/users/$userid'),
      headers: _getHeaders(),
    );

    if (response.statusCode != 200 && response.statusCode != 204) {
      throw Exception('Delete failed for User ID: $userid');
    }
  }

  // BULK DELETE (Optimized with Future.wait)
  static Future<void> deleteMultipleUsers(List<int> userIds) async {
    // Future.wait is faster than a loop because it runs requests in parallel
    await Future.wait(userIds.map((id) => deleteUser(id)));
  }

  // FETCH CURRENT USER'S PHONE NUMBER
  static Future<String?> getCurrentUserPhone() async {
    try {
      // Method 1: Try to get from cached AuthService.currentUser first
      // This should have the phone field if the login endpoint returned it
      final cachedPhone = AuthService.currentUser?['phone']?.toString();
      if (cachedPhone != null && cachedPhone.isNotEmpty) {
        print('[UserService] Found phone in cached currentUser: $cachedPhone');
        return cachedPhone;
      }

      // Method 2: Get current username from cached currentUser (more reliable than currentUsername)
      final currentUsername = AuthService.currentUser?['username']?.toString();
      if (currentUsername == null || currentUsername.isEmpty) {
        print('[UserService] No username found in currentUser');
        return null;
      }

      print('[UserService] Fetching users to find phone for: $currentUsername');
      // Fetch all users and find the current one
      final users = await fetchAllUsers();

      final currentUser = users.firstWhere(
        (user) => user.username == currentUsername,
        orElse: () => UserModel(username: '', email: ''),
      );

      if (currentUser.username.isEmpty) {
        print('[UserService] User not found in users list: $currentUsername');
        return null;
      }

      print('[UserService] Found user, phone: ${currentUser.phone}');
      return currentUser.phone;
    } catch (e) {
      print('[UserService] Error getting phone: $e');
      // Final fallback - return null and let the caller handle it
      return null;
    }
  }
}
