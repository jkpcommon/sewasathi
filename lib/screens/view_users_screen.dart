import 'package:flutter/material.dart';
import '../models/user_model.dart';
import '../services/user_service.dart';

class ViewUsersScreen extends StatefulWidget {
  const ViewUsersScreen({super.key});

  @override
  State<ViewUsersScreen> createState() => _ViewUsersScreenState();
}

class _ViewUsersScreenState extends State<ViewUsersScreen> {
  late Future<List<UserModel>> _usersFuture;
  final Set<int> _selectedUserIds = {};
  List<UserModel> _allUsers = [];
  List<UserModel> _filteredUsers = [];
  String _viewMode = 'table'; // 'table' or 'card'

  // Controllers for the Inline "Add New" Row
  final TextEditingController _newUserIdController = TextEditingController();
  final TextEditingController _newUsernameController = TextEditingController();
  final TextEditingController _newEmailController = TextEditingController();
  final TextEditingController _newTeamController = TextEditingController();
  final TextEditingController _newRemarkController = TextEditingController();
  final TextEditingController _newPhoneController = TextEditingController();
  final TextEditingController _newPasswordController = TextEditingController();
  final TextEditingController _searchController = TextEditingController();

  String _selectedAuthLevel = '1';
  String _selectedRole = 'Team Member';
  String _selectedDevice = 'All';

  @override
  void initState() {
    super.initState();
    _refreshUsers();
    _searchController.addListener(_performSearch);
  }

  @override
  void dispose() {
    _newUserIdController.dispose();
    _newUsernameController.dispose();
    _newEmailController.dispose();
    _newTeamController.dispose();
    _newRemarkController.dispose();
    _newPhoneController.dispose();
    _newPasswordController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _refreshUsers() {
    setState(() {
      _usersFuture = UserService.fetchAllUsers().then((users) {
        _allUsers = users;
        _performSearch();
        if (users.isNotEmpty) {
          final maxId = users
              .map((u) => u.userid ?? 0)
              .reduce((a, b) => a > b ? a : b);
          _newUserIdController.text = (maxId + 1).toString();
        } else {
          _newUserIdController.text = "1";
        }
        return users;
      });
    });
  }

  void _performSearch() {
    final query = _searchController.text.toLowerCase();
    
    if (query.isEmpty) {
      _filteredUsers = _allUsers;
    } else {
      _filteredUsers = _allUsers.where((user) {
        return user.username.toLowerCase().contains(query) ||
            (user.email.toLowerCase().contains(query) ?? false) ||
            (user.phone?.toLowerCase().contains(query) ?? false) ||
            (user.team?.toLowerCase().contains(query) ?? false) ||
            (user.remark?.toLowerCase().contains(query) ?? false) ||
            user.userid.toString().contains(query);
      }).toList();
    }
    
    setState(() {});
  }

  // Edit Dialog including Password and visibility toggle
  void _showEditDialog(UserModel user) {
    final editUsername = TextEditingController(text: user.username);
    final editEmail = TextEditingController(text: user.email);
    final editTeam = TextEditingController(text: user.team);
    final editRemark = TextEditingController(text: user.remark);
    final editPhone = TextEditingController(text: user.phone);
    final editPassword = TextEditingController(text: user.password);
    String editRole = user.role ?? 'Team Member';
    String editDevice = user.device ?? 'All';
    String editAuth = user.auth_level?.toString() ?? '1';
    bool isPasswordVisible = false;

    showDialog(
      context: context,
      builder:
          (context) => StatefulBuilder(
            builder:
                (context, setDialogState) => AlertDialog(
                  title: Text(
                    "Edit User #${user.userid}",
                    style: const TextStyle(
                      color: Color(0xFF1A237E),
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  content: SizedBox(
                    width: 450,
                    child: SingleChildScrollView(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          TextField(
                            controller: editUsername,
                            decoration: const InputDecoration(
                              labelText: 'Username',
                            ),
                          ),
                          TextField(
                            controller: editEmail,
                            decoration: const InputDecoration(
                              labelText: 'Email',
                            ),
                          ),
                          DropdownButtonFormField<String>(
                            initialValue: editRole,
                            items:
                                [
                                      'Team Lead',
                                      'Team Member',
                                      'Owner',
                                      'Support',
                                      'Admin',
                                    ]
                                    .map(
                                      (r) => DropdownMenuItem(
                                        value: r,
                                        child: Text(r),
                                      ),
                                    )
                                    .toList(),
                            onChanged:
                                (v) => setDialogState(() => editRole = v!),
                            decoration: const InputDecoration(
                              labelText: 'Role',
                            ),
                          ),
                          TextField(
                            controller: editTeam,
                            decoration: const InputDecoration(
                              labelText: 'Team',
                            ),
                          ),
                          TextField(
                            controller: editRemark,
                            decoration: const InputDecoration(
                              labelText: 'Full Name',
                            ),
                          ),
                          TextField(
                            controller: editPassword,
                            obscureText: !isPasswordVisible,
                            decoration: InputDecoration(
                              labelText: 'Password',
                              suffixIcon: IconButton(
                                icon: Icon(
                                  isPasswordVisible
                                      ? Icons.visibility
                                      : Icons.visibility_off,
                                ),
                                onPressed:
                                    () => setDialogState(
                                      () =>
                                          isPasswordVisible =
                                              !isPasswordVisible,
                                    ),
                              ),
                            ),
                          ),
                          DropdownButtonFormField<String>(
                            initialValue: editDevice,
                            items:
                                ['All', 'Android', 'Desktop']
                                    .map(
                                      (d) => DropdownMenuItem(
                                        value: d,
                                        child: Text(d),
                                      ),
                                    )
                                    .toList(),
                            onChanged:
                                (v) => setDialogState(() => editDevice = v!),
                            decoration: const InputDecoration(
                              labelText: 'Device',
                            ),
                          ),
                          DropdownButtonFormField<String>(
                            initialValue: editAuth,
                            items:
                                ['1', '2', '3', '4', '5']
                                    .map(
                                      (a) => DropdownMenuItem(
                                        value: a,
                                        child: Text(a),
                                      ),
                                    )
                                    .toList(),
                            onChanged:
                                (v) => setDialogState(() => editAuth = v!),
                            decoration: const InputDecoration(
                              labelText: 'Authority',
                            ),
                          ),
                          TextField(
                            controller: editPhone,
                            decoration: const InputDecoration(
                              labelText: 'Phone',
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text("Cancel"),
                    ),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.blue,
                        foregroundColor: Colors.white,
                      ),
                      onPressed: () async {
                        final updated = UserModel(
                          userid: user.userid,
                          username: editUsername.text,
                          email: editEmail.text,
                          role: editRole,
                          team: editTeam.text,
                          remark: editRemark.text,
                          device: editDevice,
                          auth_level: int.tryParse(editAuth),
                          phone: editPhone.text,
                          password:
                              editPassword.text.isNotEmpty
                                  ? editPassword.text
                                  : null,
                          createdAt: user.createdAt,
                        );
                        // Ensure updateUser exists in UserService
                        await UserService.updateUser(updated);
                        Navigator.pop(context);
                        _refreshUsers();
                      },
                      child: const Text("UPDATE"),
                    ),
                  ],
                ),
          ),
    );
  }

  Future<bool> _addNewUser() async {
    try {
      final newUser = UserModel(
        userid: int.tryParse(_newUserIdController.text),
        username: _newUsernameController.text,
        email: _newEmailController.text,
        role: _selectedRole,
        team: _newTeamController.text,
        remark: _newRemarkController.text,
        device: _selectedDevice,
        auth_level: int.tryParse(_selectedAuthLevel),
        phone: _newPhoneController.text,
        password: _newPasswordController.text,
        createdAt: DateTime.now().toString(),
      );
      await UserService.createUser(newUser);
      _newUsernameController.clear();
      _newEmailController.clear();
      _newTeamController.clear();
      _newRemarkController.clear();
      _newPhoneController.clear();
      _newPasswordController.clear();
      return true;
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Failed: $e')));
      return false;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        elevation: 0,
        toolbarHeight: 0,
      ),
      body: FutureBuilder<List<UserModel>>(
        future: _usersFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }

          return Column(
            children: [
              // Search Bar and Toggle View
              Padding(
                padding: const EdgeInsets.fromLTRB(16.0, 8.0, 16.0, 8.0),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _searchController,
                        decoration: InputDecoration(
                          hintText: 'Search users by name, email, phone, or team...',
                          prefixIcon: const Icon(Icons.search),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 12,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    // Toggle View Button
                    SegmentedButton<String>(
                      segments: const [
                        ButtonSegment(
                          value: 'table',
                          label: Icon(Icons.table_chart),
                          tooltip: 'Table View',
                        ),
                        ButtonSegment(
                          value: 'card',
                          label: Icon(Icons.view_agenda),
                          tooltip: 'Card View',
                        ),
                      ],
                      selected: {_viewMode},
                      onSelectionChanged: (Set<String> newSelection) {
                        setState(() {
                          _viewMode = newSelection.first;
                        });
                      },
                    ),
                  ],
                ),
              ),
              // Users Count
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16.0),
                child: Text(
                  'Showing ${_filteredUsers.length} of ${_allUsers.length} users',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
              const SizedBox(height: 4),
              // Content Area
              Expanded(
                child: _viewMode == 'table'
                    ? _buildTableView()
                    : _buildCardView(),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildTableView() {
    return SingleChildScrollView(
      scrollDirection: Axis.vertical,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Theme(
          data: Theme.of(context).copyWith(
            dividerTheme: const DividerThemeData(
              thickness: 1.5,
              color: Colors.black12,
            ),
          ),
          child: DataTable(
            showCheckboxColumn: true,
            columns: _buildColumns(),
            rows: [
              ..._filteredUsers.map((u) => _buildUserRow(u)),
              _buildInputRow(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCardView() {
    return GridView.builder(
      padding: const EdgeInsets.all(12),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 6,
        childAspectRatio: 1.2,
        crossAxisSpacing: 8,
        mainAxisSpacing: 8,
      ),
      itemCount: _filteredUsers.length,
      itemBuilder: (context, index) {
        final user = _filteredUsers[index];
        return _buildUserCard(user, index);
      },
    );
  }

  Widget _buildUserCard(UserModel user, int index) {
    // Alternating background colors - light blue and light cream
    final bgColor = index % 2 == 0 
        ? const Color(0xFFE8F4F8) // Light blue background
        : const Color(0xFFFFF8E7); // Light cream background
    final darkText = const Color(0xFF1A1A1A);
    final accentColor = const Color(0xFFFDB913); // Golden accent
    // Border color for 3D effect - slightly darker shade
    final borderColor = index % 2 == 0
        ? const Color(0xFFBFDEE7) // Darker blue border
        : const Color(0xFFE8D7B8); // Darker cream border
    
    return MouseRegion(
      onEnter: (_) => setState(() {}),
      onExit: (_) => setState(() {}),
      child: GestureDetector(
        onTap: () => _showEditDialog(user),
        child: Container(
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: borderColor,
              width: 2,
            ),
            boxShadow: [
              BoxShadow(
                color: borderColor.withOpacity(0.4),
                blurRadius: 8,
                offset: const Offset(2, 2),
              ),
            ],
          ),
          child: Stack(
            children: [
              // Gradient accent at top right
              Positioned(
                top: -15,
                right: -15,
                child: Container(
                  width: 60,
                  height: 60,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        accentColor.withOpacity(0.15),
                        Colors.transparent,
                      ],
                    ),
                  ),
                ),
              ),
              // Main content
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 6, 8, 6),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    // Header with ID badge and edit button
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                          decoration: BoxDecoration(
                            color: accentColor.withOpacity(0.2),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: accentColor.withOpacity(0.4),
                              width: 0.8,
                            ),
                          ),
                          child: Text(
                            '#${user.userid}',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 18,
                              color: Colors.black,
                            ),
                          ),
                        ),
                        Row(
                          children: [
                            GestureDetector(
                              onTap: () => _showEditDialog(user),
                              child: Container(
                                padding: const EdgeInsets.all(4),
                                decoration: BoxDecoration(
                                  color: accentColor.withOpacity(0.15),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Icon(
                                  Icons.edit,
                                  color: accentColor,
                                  size: 12,
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            GestureDetector(
                              onTap: () => _showDeleteDialog(user),
                              child: Container(
                                padding: const EdgeInsets.all(4),
                                decoration: BoxDecoration(
                                  color: Colors.red.withOpacity(0.15),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Icon(
                                  Icons.delete,
                                  color: Colors.red,
                                  size: 12,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    
                    // Username
                    Text(
                      user.username,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 21,
                        color: Colors.black,
                      ),
                    ),
                    const SizedBox(height: 2),
                    
                    // Email
                    Text(
                      user.email,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 18,
                        color: Colors.black,
                      ),
                    ),
                    const SizedBox(height: 2),
                    
                    // Full Name
                    Text(
                      user.remark ?? '-',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 18,
                        color: Colors.black,
                      ),
                    ),
                    const SizedBox(height: 2),
                    
                    // Phone
                    Text(
                      user.phone ?? '-',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 18,
                        color: Colors.black,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Color _getRoleColor(String? role) {
    switch (role?.toLowerCase() ?? 'member') {
      case 'admin':
        return Colors.red;
      case 'owner':
        return Colors.orange;
      case 'team lead':
        return Colors.blue;
      case 'team member':
        return Colors.teal;
      case 'support':
        return Colors.green;
      default:
        return Colors.blueGrey;
    }
  }

  List<DataColumn> _buildColumns() {
    const style = TextStyle(
      fontSize: 25,
      color: Colors.black,
      fontWeight: FontWeight.bold,
    );
    return const [
      DataColumn(label: Text('User ID', style: style)),
      DataColumn(label: Text('Username', style: style)),
      DataColumn(label: Text('Email', style: style)),
      DataColumn(label: Text('Role', style: style)),
      DataColumn(label: Text('Team', style: style)),
      DataColumn(label: Text('Full Name', style: style)),
      DataColumn(label: Text('Device', style: style)),
      DataColumn(label: Text('Auth', style: style)),
      DataColumn(label: Text('Phone', style: style)),
      DataColumn(label: Text('Password', style: style)),
      DataColumn(label: Text('Created At', style: style)),
      DataColumn(label: Text('Action', style: style)),
    ];
  }

  DataRow _buildUserRow(UserModel u) {
    final id = u.userid ?? -1;
    return DataRow(
      selected: _selectedUserIds.contains(id),
      onSelectChanged: (selected) {
        setState(() {
          if (selected == true) {
            _selectedUserIds.add(id);
          } else {
            _selectedUserIds.remove(id);
          }
        });
      },
      cells: [
        DataCell(Text(id.toString())),
        DataCell(Text(u.username)),
        DataCell(Text(u.email)),
        DataCell(Text(u.role ?? '')),
        DataCell(Text(u.team ?? '')),
        DataCell(Text(u.remark ?? '')),
        DataCell(Text(u.device ?? '')),
        DataCell(Text(u.auth_level?.toString() ?? '')),
        DataCell(Text(u.phone ?? '')),
        DataCell(const Text('********')),
        DataCell(Text(u.createdAt?.split(' ')[0] ?? '')),
        DataCell(
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                icon: const Icon(Icons.edit, color: Colors.blue, size: 20),
                onPressed: () => _showEditDialog(u),
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
              ),
              const SizedBox(width: 8),
              IconButton(
                icon: const Icon(Icons.delete, color: Colors.red, size: 20),
                onPressed: () {}, // Implement delete logic here
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
              ),
            ],
          ),
        ),
      ],
    );
  }

  DataRow _buildInputRow() {
    return DataRow(
      cells: [
        DataCell(
          SizedBox(
            width: 40,
            child: TextField(
              controller: _newUserIdController,
              decoration: const InputDecoration(isDense: true),
              style: const TextStyle(fontSize: 12),
            ),
          ),
        ),
        DataCell(
          SizedBox(
            width: 80,
            child: TextField(
              controller: _newUsernameController,
              decoration: const InputDecoration(
                isDense: true,
                hintText: 'Username',
              ),
              style: const TextStyle(fontSize: 12),
            ),
          ),
        ),
        DataCell(
          SizedBox(
            width: 100,
            child: TextField(
              controller: _newEmailController,
              decoration: const InputDecoration(
                isDense: true,
                hintText: 'Email',
              ),
              style: const TextStyle(fontSize: 12),
            ),
          ),
        ),
        DataCell(
          DropdownButton<String>(
            value: _selectedRole,
            isDense: true,
            style: const TextStyle(fontSize: 12, color: Colors.black),
            items:
                ['Team Lead', 'Team Member', 'Owner', 'Support', 'Admin']
                    .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                    .toList(),
            onChanged: (v) => setState(() => _selectedRole = v!),
          ),
        ),
        DataCell(
          SizedBox(
            width: 60,
            child: TextField(
              controller: _newTeamController,
              decoration: const InputDecoration(
                isDense: true,
                hintText: 'Team',
              ),
              style: const TextStyle(fontSize: 12),
            ),
          ),
        ),
        DataCell(
          SizedBox(
            width: 60,
            child: TextField(
              controller: _newRemarkController,
              decoration: const InputDecoration(
                isDense: true,
                hintText: 'Full Name',
              ),
              style: const TextStyle(fontSize: 12),
            ),
          ),
        ),
        DataCell(
          DropdownButton<String>(
            value: _selectedDevice,
            isDense: true,
            style: const TextStyle(fontSize: 12, color: Colors.black),
            items:
                ['All', 'Android', 'Desktop']
                    .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                    .toList(),
            onChanged: (v) => setState(() => _selectedDevice = v!),
          ),
        ),
        DataCell(
          DropdownButton<String>(
            value: _selectedAuthLevel,
            isDense: true,
            style: const TextStyle(fontSize: 12, color: Colors.black),
            items:
                ['1', '2', '3', '4', '5']
                    .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                    .toList(),
            onChanged: (v) => setState(() => _selectedAuthLevel = v!),
          ),
        ),
        DataCell(
          SizedBox(
            width: 80,
            child: TextField(
              controller: _newPhoneController,
              decoration: const InputDecoration(
                isDense: true,
                hintText: 'Phone',
              ),
              style: const TextStyle(fontSize: 12),
            ),
          ),
        ),
        DataCell(
          SizedBox(
            width: 60,
            child: TextField(
              controller: _newPasswordController,
              decoration: const InputDecoration(
                isDense: true,
                hintText: 'Pass',
              ),
              style: const TextStyle(fontSize: 12),
              maxLength: 8,
            ),
          ),
        ),
        DataCell(const Text('Now', style: TextStyle(fontSize: 21, color: Colors.black))),
        DataCell(
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              ElevatedButton(
                onPressed: () async {
                  if (await _addNewUser()) _refreshUsers();
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.green,
                  foregroundColor: Colors.white,
                  minimumSize: const Size(45, 30),
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                ),
                child: const Text('Save', style: TextStyle(fontSize: 21, color: Colors.white)),
              ),
              IconButton(
                icon: const Icon(Icons.refresh, color: Colors.blue, size: 18),
                onPressed: _refreshUsers,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
              ),
            ],
          ),
        ),
      ],
    );
  }

  void _showDeleteDialog(UserModel user) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          'Delete User #${user.userid}?',
          style: const TextStyle(
            color: Color(0xFF1A237E),
            fontWeight: FontWeight.bold,
          ),
        ),
        content: Text(
          'Are you sure you want to delete ${user.username}? This action cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              try {
                await UserService.deleteUser(user.userid ?? 0);
                Navigator.pop(context);
                _refreshUsers();
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('User deleted successfully')),
                );
              } catch (e) {
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Failed to delete user: $e')),
                );
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }
}
