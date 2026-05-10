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

  final TextEditingController _newUserIdController = TextEditingController();
  final TextEditingController _newUsernameController = TextEditingController();
  final TextEditingController _newEmailController = TextEditingController();
  final TextEditingController _newTeamController = TextEditingController();
  final TextEditingController _newRemarkController = TextEditingController();
  final TextEditingController _newPhoneController = TextEditingController();
  final TextEditingController _newPasswordController = TextEditingController();

  String _selectedAuthLevel = '1';
  String _selectedRole = 'Team Leader';
  String _selectedDevice = 'All';

  DateTime _createdAt = DateTime.now();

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
      _usersFuture = UserService.fetchAllUsers();
    });
    // Update default userid for input row
    UserService.fetchAllUsers().then((users) {
      final maxId =
          users.isEmpty
              ? 1
              : (users
                      .map((u) => u.userid ?? 0)
                      .reduce((a, b) => a > b ? a : b) +
                  1);
      _newUserIdController.text = maxId.toString();
    });
  }

  Future<bool> _addNewUser() async {
    try {
      // Find max user_id
      final users = await UserService.fetchAllUsers();
      final maxId =
          users.isEmpty
              ? 1
              : (users
                      .map((u) => u.userid ?? 0)
                      .reduce((a, b) => a > b ? a : b) +
                  1);

      final newUser = UserModel(
        userid: int.tryParse(_newUserIdController.text),
        username: _newUsernameController.text,
        email: _newEmailController.text,
        role: _selectedRole,
        team: _newTeamController.text,
        remark: _newRemarkController.text,
        device: _selectedDevice,
        authLevel: (_selectedAuthLevel.isNotEmpty ? _selectedAuthLevel : '3'),
        phone: _newPhoneController.text,
        password: _newPasswordController.text,
        createdAt: _createdAt.toString(),
      );
      await UserService.createUser(newUser);
      _newUserIdController.text = (maxId + 1).toString();
      _newUsernameController.clear();
      _newEmailController.clear();
      _newTeamController.clear();
      _newRemarkController.clear();
      _newPhoneController.clear();
      _newPasswordController.clear();
      _selectedAuthLevel = '3';
      _selectedRole = 'Team Leader';
      _selectedDevice = 'All';
      _createdAt = DateTime.now();
      setState(() {});
      return true;
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to add user: \\${e.toString()}')),
      );
      return Scaffold(
        appBar: AppBar(title: const Text("View Users")),
        body: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12.0, horizontal: 16.0),
              child: Row(
                children: [
                  ElevatedButton.icon(
                    icon: const Icon(Icons.refresh),
                    label: const Text('Refresh'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.blue,
                      foregroundColor: Colors.white,
                    ),
                    onPressed: _refreshUsers,
                  ),
                ],
              ),
            ),
            Expanded(
              child: FutureBuilder<List<UserModel>>(
                future: _usersFuture,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  } else if (snapshot.hasError) {
                    return Center(child: Text('Error: \${snapshot.error}'));
                  }

                  final users = snapshot.data ?? [];

                  return SingleChildScrollView(
                    scrollDirection: Axis.vertical,
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: DataTable(
                        columns: _buildColumns(),
                        rows: [...users.map((u) => _buildUserRow(u)), _buildInputRow()],
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      );
              ),
            ),
          )
        },
      ),
    )
  }

  List<DataColumn> _buildColumns() {
    const style = TextStyle(fontSize: 13, color: Color(0xFF8B0000));
    return const [
      DataColumn(
        label: SizedBox(width: 32, child: Text('Select', style: style)),
      ),
      DataColumn(
        label: SizedBox(width: 40, child: Text('User ID', style: style)),
      ),
      DataColumn(
        label: SizedBox(width: 90, child: Text('Username', style: style)),
      ),
      DataColumn(
        label: SizedBox(width: 120, child: Text('Email', style: style)),
      ),
      DataColumn(label: SizedBox(width: 80, child: Text('Role', style: style))),
      DataColumn(label: SizedBox(width: 70, child: Text('Team', style: style))),
      DataColumn(
        label: SizedBox(width: 70, child: Text('Remark', style: style)),
      ),
      DataColumn(
        label: SizedBox(width: 60, child: Text('Device', style: style)),
      ),
      DataColumn(
        label: SizedBox(width: 50, child: Text('Authority', style: style)),
      ),
      DataColumn(
        label: SizedBox(width: 90, child: Text('Phone', style: style)),
      ),
      DataColumn(
        label: SizedBox(width: 80, child: Text('Password', style: style)),
      ),
      DataColumn(
        label: SizedBox(width: 80, child: Text('Created At', style: style)),
      ),
      DataColumn(
        label: SizedBox(width: 60, child: Text('Action', style: style)),
      ),
    ];
  }

  DataRow _buildUserRow(UserModel u) {
    final id = u.userid ?? -1;
    return DataRow(
      selected: _selectedUserIds.contains(id),
      onSelectChanged: (selected) {
        setState(() {
          selected == true
              ? _selectedUserIds.add(id)
              : _selectedUserIds.remove(id);
        });
      },
      cells: [
        DataCell(
          Checkbox(
            value: _selectedUserIds.contains(id),
            onChanged:
                (val) => setState(
                  () =>
                      val == true
                          ? _selectedUserIds.add(id)
                          : _selectedUserIds.remove(id),
                ),
          ),
        ),
        DataCell(
          SizedBox(
            width: 40,
            child: Text('${u.userid ?? ''}', style: TextStyle(fontSize: 13)),
          ),
        ),
        DataCell(
          SizedBox(
            width: 90,
            child: Text(u.username, style: TextStyle(fontSize: 13)),
          ),
        ),
        DataCell(
          SizedBox(
            width: 120,
            child: Text(u.email, style: TextStyle(fontSize: 13)),
          ),
        ),
        DataCell(
          SizedBox(
            width: 80,
            child: Text(u.role ?? '', style: TextStyle(fontSize: 13)),
          ),
        ),
        DataCell(
          SizedBox(
            width: 70,
            child: Text(u.team ?? '', style: TextStyle(fontSize: 13)),
          ),
        ),
        DataCell(
          SizedBox(
            width: 70,
            child: Text(u.remark ?? '', style: TextStyle(fontSize: 13)),
          ),
        ),
        DataCell(
          SizedBox(
            width: 60,
            child: Text(u.device ?? '', style: TextStyle(fontSize: 13)),
          ),
        ),
        DataCell(
          SizedBox(
            width: 50,
            child: Text(u.authLevel ?? '', style: TextStyle(fontSize: 13)),
          ),
        ),
        DataCell(
          SizedBox(
            width: 90,
            child: Text(u.phone ?? '', style: TextStyle(fontSize: 13)),
          ),
        ),
        DataCell(
          SizedBox(
            width: 80,
            child: Text(u.password ?? '', style: TextStyle(fontSize: 13)),
          ),
        ),
        DataCell(
          SizedBox(
            width: 80,
            child: Text(u.createdAt ?? '', style: TextStyle(fontSize: 13)),
          ),
        ),
        DataCell(const Icon(Icons.edit, color: Colors.grey)),
      ],
    );
  }

  DataRow _buildInputRow() {
    return DataRow(
      cells: [
        DataCell(Checkbox(value: false, onChanged: null)),
        DataCell(
          SizedBox(
            width: 40,
            child: TextField(
              controller: _newUserIdController,
              decoration: const InputDecoration(hintText: 'User ID'),
              style: TextStyle(fontSize: 13),
            ),
          ),
        ),
        DataCell(
          SizedBox(
            width: 90,
            child: TextField(
              controller: _newUsernameController,
              decoration: const InputDecoration(hintText: 'Username'),
              style: TextStyle(fontSize: 13),
            ),
          ),
        ),
        DataCell(
          SizedBox(
            width: 120,
            child: TextField(
              controller: _newEmailController,
              decoration: const InputDecoration(hintText: 'Email'),
              style: TextStyle(fontSize: 13),
            ),
          ),
        ),
        DataCell(
          SizedBox(
            width: 80,
            child: DropdownButton<String>(
              value: _selectedRole,
              items: const [
                DropdownMenuItem(
                  value: 'Team Leader',
                  child: Text('Team Leader'),
                ),
                DropdownMenuItem(value: 'Owner', child: Text('Owner')),
                DropdownMenuItem(value: 'Support', child: Text('Support')),
                DropdownMenuItem(value: 'Admin', child: Text('Admin')),
              ],
              onChanged: (val) {
                if (val != null) setState(() => _selectedRole = val);
              },
            ),
          ),
        ),
        DataCell(
          SizedBox(
            width: 70,
            child: TextField(
              controller: _newTeamController,
              decoration: const InputDecoration(hintText: 'Team'),
              style: TextStyle(fontSize: 13),
            ),
          ),
        ),
        DataCell(
          SizedBox(
            width: 70,
            child: TextField(
              controller: _newRemarkController,
              decoration: const InputDecoration(hintText: 'Remark'),
              style: TextStyle(fontSize: 13),
            ),
          ),
        ),
        DataCell(
          SizedBox(
            width: 90,
            child: DropdownButton<String>(
              value: _selectedDevice,
              items: const [
                DropdownMenuItem(value: 'All', child: Text('All')),
                DropdownMenuItem(value: 'Android', child: Text('Android')),
                DropdownMenuItem(value: 'Desktop', child: Text('Desktop')),
              ],
              onChanged: (val) {
                if (val != null) setState(() => _selectedDevice = val);
              },
            ),
          ),
        ),
        DataCell(
          SizedBox(
            width: 90,
            child: DropdownButton<String>(
              value: _selectedAuthLevel,
              items: const [
                DropdownMenuItem(value: '1', child: Text('1')),
                DropdownMenuItem(value: '2', child: Text('2')),
                DropdownMenuItem(value: '3', child: Text('3')),
                DropdownMenuItem(value: '4', child: Text('4')),
              ],
              onChanged: (val) {
                if (val != null) setState(() => _selectedAuthLevel = val);
              },
            ),
          ),
        ),
        DataCell(
          SizedBox(
            width: 90,
            child: TextField(
              controller: _newPhoneController,
              decoration: const InputDecoration(hintText: 'Phone'),
              style: TextStyle(fontSize: 13),
            ),
          ),
        ),
        DataCell(
          SizedBox(
            width: 80,
            child: TextField(
              controller: _newPasswordController,
              decoration: const InputDecoration(hintText: 'Password'),
              style: TextStyle(fontSize: 13),
              maxLength: 8,
            ),
          ),
        ),
        DataCell(
          SizedBox(
            width: 80,
            child: Text(_createdAt.toString(), style: TextStyle(fontSize: 13)),
          ),
        ),
        DataCell(
          SizedBox(
            width: 60,
            child: Row(
              children: [
                ElevatedButton(
                  onPressed: () async {
                    final success = await _addNewUser();
                    if (success) _refreshUsers();
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green,
                    foregroundColor: Colors.white,
                    minimumSize: const Size(60, 36),
                  ),
                  child: const Text('Save'),
                ),
                IconButton(
                  icon: const Icon(Icons.refresh, color: Colors.blue),
                  tooltip: 'Refresh',
                  onPressed: _refreshUsers,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
