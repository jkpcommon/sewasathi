import 'package:flutter/material.dart';
import '../services/user_service.dart';
import '../services/auth_service.dart';
import './message_dialog.dart';

class UserListPopup extends StatefulWidget {
  const UserListPopup({super.key});

  @override
  State<UserListPopup> createState() => _UserListPopupState();
}

class _UserListPopupState extends State<UserListPopup> {
  List<Map<String, dynamic>> _users = [];
  List<Map<String, dynamic>> _filteredUsers = [];
  bool _isLoading = true;
  final TextEditingController _searchController = TextEditingController();
  String? _currentUsername;

  @override
  void initState() {
    super.initState();
    _currentUsername = AuthService.currentUser?['username'];
    _loadUsers();
    _searchController.addListener(_filterUsers);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadUsers() async {
    try {
      setState(() => _isLoading = true);
      final userModels = await UserService.fetchAllUsers();

      // Convert UserModel to Map and filter out current user
      final users =
          userModels
              .map(
                (user) => {
                  'userid': user.userid,
                  'username': user.username,
                  'role': user.role ?? 'User',
                },
              )
              .where((user) => user['username'] != _currentUsername)
              .toList();

      setState(() {
        _users = users;
        _filteredUsers = users;
        _isLoading = false;
      });
    } catch (e) {
      debugPrint('Error loading users: $e');
      setState(() => _isLoading = false);
    }
  }

  void _filterUsers() {
    final query = _searchController.text.toLowerCase();
    setState(() {
      _filteredUsers =
          _users
              .where(
                (user) =>
                    user['username'].toLowerCase().contains(query) ||
                    (user['role'] ?? '').toLowerCase().contains(query),
              )
              .toList();
    });
  }

  void _openMessageDialog(int userId, String userName) {
    Navigator.of(context).pop(); // Close popup
    showDialog(
      context: context,
      builder:
          (context) =>
              MessageDialog(selectedUserId: userId, selectedUserName: userName),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Container(
        width: 350,
        height: 500,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          color: Colors.white,
        ),
        child: Column(
          children: [
            // Header
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.blue[400],
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(12),
                  topRight: Radius.circular(12),
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Select User',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close, color: Colors.white),
                  ),
                ],
              ),
            ),

            // Search Box
            Padding(
              padding: const EdgeInsets.all(12),
              child: TextField(
                controller: _searchController,
                decoration: InputDecoration(
                  hintText: 'Search users...',
                  prefixIcon: const Icon(Icons.search),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                ),
              ),
            ),

            // User List
            Expanded(
              child:
                  _isLoading
                      ? const Center(child: CircularProgressIndicator())
                      : _filteredUsers.isEmpty
                      ? Center(
                        child: Text(
                          _searchController.text.isEmpty
                              ? 'No users available'
                              : 'No users found',
                          style: const TextStyle(color: Colors.grey),
                        ),
                      )
                      : ListView.builder(
                        itemCount: _filteredUsers.length,
                        itemBuilder: (context, index) {
                          final user = _filteredUsers[index];
                          final userId = user['userid'] as int;
                          final username = user['username'] as String;
                          final role = user['role'] as String? ?? 'Unknown';

                          return ListTile(
                            leading: CircleAvatar(
                              backgroundColor: Colors.blue[400],
                              child: Text(
                                username.isNotEmpty
                                    ? username[0].toUpperCase()
                                    : '?',
                                style: const TextStyle(color: Colors.white),
                              ),
                            ),
                            title: Text(username),
                            subtitle: Text(role),
                            trailing: const Icon(
                              Icons.message,
                              color: Colors.blue,
                            ),
                            onTap: () => _openMessageDialog(userId, username),
                          );
                        },
                      ),
            ),
          ],
        ),
      ),
    );
  }
}
