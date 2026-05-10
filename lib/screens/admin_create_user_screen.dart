import 'package:flutter/material.dart';
import '../models/user_model.dart';
import '../services/user_service.dart';

class AdminCreateUserScreen extends StatefulWidget {
  const AdminCreateUserScreen({super.key});

  @override
  State<AdminCreateUserScreen> createState() => _AdminCreateUserScreenState();
}

class _AdminCreateUserScreenState extends State<AdminCreateUserScreen> {
  final _formKey = GlobalKey<FormState>();
  bool _isSaving = false;

  // Controllers
  final _usernameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _teamController = TextEditingController();
  final _remarkController = TextEditingController();
  final _deviceController = TextEditingController();
  final _phoneController = TextEditingController();

  String? _selectedAuthLevel;
  String? _selectedRole;

  final List<String> _authLevels = ['1', '2', '3', '4'];
  final List<String> _roles = ['admin', 'Team Leader', 'Team Member', 'Support'];

  @override
  void dispose() {
    _usernameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _teamController.dispose();
    _remarkController.dispose();
    _deviceController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  void _saveUser() async {
    if (!_formKey.currentState!.validate() ||
        _selectedAuthLevel == null ||
        _selectedRole == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please fill all required fields')),
      );
      return;
    }

    setState(() => _isSaving = true);

    try {
      final user = UserModel(
        username: _usernameController.text.trim(),
        email: _emailController.text.trim(),
        password: _passwordController.text.trim(),
        role: _selectedRole,
        team: _teamController.text.trim().isEmpty ? null : _teamController.text.trim(),
        remark: _remarkController.text.trim().isEmpty ? null : _remarkController.text.trim(),
        device: _deviceController.text.trim().isEmpty ? null : _deviceController.text.trim(),
        // Parse the String dropdown value to int for the backend
        auth_level: int.tryParse(_selectedAuthLevel!), 
        phone: _phoneController.text.trim().isEmpty ? null : _phoneController.text.trim(),
      );

      await UserService.createUser(user);

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('User created successfully!')),
      );

      // Reset form after success
      _formKey.currentState!.reset();
      _usernameController.clear();
      _emailController.clear();
      _passwordController.clear();
      setState(() {
        _selectedAuthLevel = null;
        _selectedRole = null;
      });
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e')),
      );
    } finally {
      setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Create New User')),
      body: _isSaving 
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16.0),
              child: Form(
                key: _formKey,
                child: Column(
                  children: [
                    _buildTextField(_usernameController, 'Username', Icons.person),
                    _buildTextField(_emailController, 'Email', Icons.email, isEmail: true),
                    _buildTextField(_passwordController, 'Password', Icons.lock, isPassword: true),
                    _buildTextField(_phoneController, 'Phone Number', Icons.phone),
                    
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(child: _buildDropdown('Role', _selectedRole, _roles, (val) => setState(() => _selectedRole = val))),
                        const SizedBox(width: 10),
                        Expanded(child: _buildDropdown('Auth Level', _selectedAuthLevel, _authLevels, (val) => setState(() => _selectedAuthLevel = val))),
                      ],
                    ),
                    
                    _buildTextField(_teamController, 'Team', Icons.group),
                    _buildTextField(_deviceController, 'Device Info', Icons.devices),
                    _buildTextField(_remarkController, 'Remarks', Icons.note, maxLines: 3),
                    
                    const SizedBox(height: 24),
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: ElevatedButton(
                        onPressed: _saveUser,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.blueAccent,
                          foregroundColor: Colors.white,
                        ),
                        child: const Text('CREATE USER', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildTextField(TextEditingController controller, String label, IconData icon, {bool isPassword = false, bool isEmail = false, int maxLines = 1}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: TextFormField(
        controller: controller,
        obscureText: isPassword,
        maxLines: maxLines,
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: Icon(icon),
          border: const OutlineInputBorder(),
        ),
        validator: (value) {
          if (value == null || value.isEmpty) return 'Enter $label';
          if (isEmail && !value.contains('@')) return 'Invalid email';
          return null;
        },
      ),
    );
  }

  Widget _buildDropdown(String label, String? value, List<String> options, ValueChanged<String?> onChanged) {
    return DropdownButtonFormField<String>(
      initialValue: value,
      decoration: InputDecoration(labelText: label, border: const OutlineInputBorder()),
      items: options.map((opt) => DropdownMenuItem(value: opt, child: Text(opt))).toList(),
      onChanged: onChanged,
      validator: (v) => v == null ? 'Required' : null,
    );
  }
}