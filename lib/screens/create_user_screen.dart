import 'package:flutter/material.dart';
import '../models/user_model.dart';
import '../services/user_service.dart';

class CreateUserScreen extends StatefulWidget {
  final UserModel? user;
  const CreateUserScreen({super.key, this.user});

  @override
  State<CreateUserScreen> createState() => _CreateUserScreenState();
}

class _CreateUserScreenState extends State<CreateUserScreen> {
  final _formKey = GlobalKey<FormState>();
  final Map<String, String?> _formData = {
    'username': null,
    'email': null,
    'password': null,
    'role': null,
    'team': null,
    'remark': null,
    'device': null,
    'auth_level': null,
    'phone': null,
  };
  Future<List<UserModel>>? _usersFuture;
  bool _isEdit = false;

  @override
  void initState() {
    super.initState();
    _usersFuture = UserService.fetchAllUsers();
    if (widget.user != null) {
      _isEdit = true;
      final u = widget.user!;
      _formData['username'] = u.username;
      _formData['email'] = u.email;
      _formData['password'] = u.password;
      _formData['role'] = u.role;
      _formData['team'] = u.team;
      _formData['remark'] = u.remark;
      // Normalize device value to match dropdown options
      final deviceOptions = ['all', 'android', 'desktop'];
      String? device = u.device?.toLowerCase();
      if (deviceOptions.contains(device)) {
        _formData['device'] = device;
      } else {
        _formData['device'] = deviceOptions.first;
      }
      _formData['auth_level'] = u.authLevel;
      _formData['phone'] = u.phone;
    }
  }

  @override
  Widget build(BuildContext context) {
    // No createdAt field in UserModel
    return Scaffold(
      appBar: AppBar(title: Text(_isEdit ? 'Edit User' : 'Create New User')),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              height: 200,
              child: FutureBuilder<List<UserModel>>(
                future: _usersFuture,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  } else if (snapshot.hasError) {
                    return Center(child: Text('Error: ${snapshot.error}'));
                  } else if (!snapshot.hasData || snapshot.data!.isEmpty) {
                    return const Center(child: Text('No users found.'));
                  }
                  final users = snapshot.data!;
                  return ListView.builder(
                    itemCount: users.length,
                    itemBuilder: (context, index) {
                      final u = users[index];
                      return ListTile(
                        title: Text(u.username ?? ''),
                        subtitle: Text('Email: ${u.email} | Role: ${u.role}'),
                        trailing: Text('Team: ${u.team}'),
                      );
                    },
                  );
                },
              ),
            ),
            const SizedBox(height: 16),
            Form(
              key: _formKey,
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      width: 120,
                      child: _buildTextField('Username', 'username'),
                    ),
                    const SizedBox(width: 12),
                    SizedBox(
                      width: 180,
                      child: _buildTextField('Email', 'email'),
                    ),
                    const SizedBox(width: 12),
                    SizedBox(
                      width: 140,
                      child: _buildTextField(
                        'Password',
                        'password',
                        obscure: true,
                      ),
                    ),
                    const SizedBox(width: 12),
                    SizedBox(
                      width: 140,
                      child: _buildDropdown('Role', 'role', [
                        'admin',
                        'Team Lead',
                        'Team Member',
                        'Support',
                      ]),
                    ),
                    const SizedBox(width: 12),
                    SizedBox(
                      width: 120,
                      child: _buildTextField('Team', 'team'),
                    ),
                    const SizedBox(width: 12),
                    SizedBox(
                      width: 160,
                      child: _buildTextField('Remark', 'remark'),
                    ),
                    const SizedBox(width: 12),
                    SizedBox(
                      width: 140,
                      child: _buildDropdown('Device', 'device', [
                        'all',
                        'android',
                        'desktop',
                      ]),
                    ),
                    const SizedBox(width: 12),
                    SizedBox(
                      width: 140,
                      child: _buildDropdown('Authority Level', 'auth_level', [
                        '1',
                        '2',
                        '3',
                        '4',
                      ]),
                    ),
                    const SizedBox(width: 12),
                    SizedBox(
                      width: 120,
                      child: _buildTextField('Phone', 'phone'),
                    ),
                    const SizedBox(width: 12),
                    // No createdAt field in UserModel, so omit this field
                    SizedBox(
                      height: 56,
                      child: Align(
                        alignment: Alignment.bottomCenter,
                        child: ElevatedButton(
                          onPressed: () async {
                            if (_formKey.currentState!.validate()) {
                              _formKey.currentState!.save();
                              final user = UserModel(
                                userid: widget.user?.userid,
                                username: _formData['username']!, // required
                                email: _formData['email']!, // required
                                password: _formData['password'],
                                role: _formData['role'],
                                team: _formData['team'],
                                remark: _formData['remark'],
                                device: _formData['device'],
                                authLevel: _formData['auth_level'],
                                phone: _formData['phone'],
                              );
                              if (_isEdit) {
                                await UserService.updateUser(user);
                              } else {
                                await UserService.createUser(user);
                              }
                              if (mounted) Navigator.pop(context, true);
                            }
                          },
                          child: Text(_isEdit ? 'Save Changes' : 'Create User'),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDropdown(String label, String key, List<String> options) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Autocomplete<String>(
        initialValue: TextEditingValue(text: _formData[key] ?? ''),
        optionsBuilder: (TextEditingValue textEditingValue) {
          if (textEditingValue.text == '') {
            return options;
          }
          return options.where((String option) {
            return option.toLowerCase().contains(
              textEditingValue.text.toLowerCase(),
            );
          });
        },
        onSelected: (String selection) {
          setState(() {
            _formData[key] = selection;
          });
        },
        fieldViewBuilder: (
          context,
          textEditingController,
          focusNode,
          onFieldSubmitted,
        ) {
          // Do NOT set textEditingController.text here, let Flutter manage it
          return TextFormField(
            controller: textEditingController,
            focusNode: focusNode,
            decoration: InputDecoration(
              labelText: label,
              border: const OutlineInputBorder(),
            ),
            onChanged: (value) {
              _formData[key] = value;
            },
            onSaved: (value) => _formData[key] = value,
            validator:
                (value) =>
                    (value == null || value.isEmpty)
                        ? 'Please enter $label'
                        : null,
          );
        },
      ),
    );
  }

  Widget _buildTextField(String label, String key, {bool obscure = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: TextFormField(
        decoration: InputDecoration(
          labelText: label,
          border: const OutlineInputBorder(),
        ),
        obscureText: obscure,
        initialValue: _formData[key],
        onSaved: (value) => _formData[key] = value,
        validator:
            (value) =>
                (value == null || value.isEmpty) ? 'Please enter $label' : null,
      ),
    );
  }
}
