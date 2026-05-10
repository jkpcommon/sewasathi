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

  // Controllers for the Inline "Add New" Row
  final TextEditingController _newUserIdController = TextEditingController();
  final TextEditingController _newUsernameController = TextEditingController();
  final TextEditingController _newEmailController = TextEditingController();
  final TextEditingController _newTeamController = TextEditingController();
  final TextEditingController _newRemarkController = TextEditingController();
  final TextEditingController _newPhoneController = TextEditingController();
  final TextEditingController _newPasswordController = TextEditingController();

  String _selectedAuthLevel = '1';
  String _selectedRole = 'Team Member';
  String _selectedDevice = 'All';

  @override
  void initState() {
    super.initState();
    _refreshUsers();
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
    super.dispose();
  }

  void _refreshUsers() {
    setState(() {
      _usersFuture = UserService.fetchAllUsers().then((users) {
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
                              labelText: 'Remark',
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
                                ['1', '2', '3', '4']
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
                          password: editPassword.text,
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
        title: const Text("View Users"),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        elevation: 0,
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

          final users = snapshot.data ?? [];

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
                    ...users.map((u) => _buildUserRow(u)),
                    _buildInputRow(),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  List<DataColumn> _buildColumns() {
    const style = TextStyle(
      fontSize: 13,
      color: Color(0xFF8B0000),
      fontWeight: FontWeight.bold,
    );
    return const [
      DataColumn(label: Text('User ID', style: style)),
      DataColumn(label: Text('Username', style: style)),
      DataColumn(label: Text('Email', style: style)),
      DataColumn(label: Text('Role', style: style)),
      DataColumn(label: Text('Team', style: style)),
      DataColumn(label: Text('Remark', style: style)),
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
        DataCell(Text(u.username ?? '')),
        DataCell(Text(u.email ?? '')),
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
                hintText: 'Remark',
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
                ['1', '2', '3', '4']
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
        DataCell(const Text('Now', style: TextStyle(fontSize: 11))),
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
                child: const Text('Save', style: TextStyle(fontSize: 11)),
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
}
