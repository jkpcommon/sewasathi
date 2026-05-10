import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/team_model.dart';
import '../services/team_service.dart';
import '../models/user_model.dart';
import '../services/user_service.dart';

class CreateTeamScreen extends StatefulWidget {
  final TeamModel? team;
  const CreateTeamScreen({super.key, this.team});

  @override
  _CreateTeamScreenState createState() => _CreateTeamScreenState();
}

class _CreateTeamScreenState extends State<CreateTeamScreen> {
  // List to hold selected team members
  final List<UserModel> _selectedMembers = [];
  // Per-member role assigned during team creation
  final Map<UserModel, String> _memberRoles = {};
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _teamNameController = TextEditingController();
  final TextEditingController _teamDescriptionController =
      TextEditingController();
  final TextEditingController _teamRemarksController = TextEditingController();
  final TextEditingController _userSearchController = TextEditingController();
  late FocusNode _keyboardFocusNode;
  late FocusNode _userSearchFocusNode;

  bool _isSubmitting = false;
  bool _isEdit = false;

  List<UserModel> _users = [];
  UserModel? _selectedUser;
  String? _selectedRole;

  @override
  void initState() {
    super.initState();
    // Initialize keyboard focus node for shortcuts
    _keyboardFocusNode = FocusNode();
    _userSearchFocusNode = FocusNode();
    _userSearchController.addListener(_filterUsers);
    if (widget.team != null && widget.team!.teamId != null) {
      _isEdit = true;
      _loadTeamAndUsers(widget.team!.teamId!);
    } else {
      _fetchUsers();
    }
    // Request focus after initial frame and after data might load
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _keyboardFocusNode.requestFocus();
      }
    });
    // Also request focus after a small delay to ensure it sticks
    Future.delayed(const Duration(milliseconds: 100)).then((_) {
      if (mounted) {
        _keyboardFocusNode.requestFocus();
      }
    });
  }

  Future<void> _loadTeamAndUsers(int teamId) async {
    try {
      // Fetch all users for dropdown
      final users = await UserService.fetchAllUsers();
      // Fetch team with all members
      final team = await TeamService.fetchTeamWithMembers(teamId);
      setState(() {
        _users = users;
        if (team != null) {
          _teamNameController.text = team.teamName ?? '';
          _teamDescriptionController.text = team.teamDescription ?? '';
          _teamRemarksController.text = team.teamRemarks ?? '';
          _selectedRole = team.teamRole;
          _selectedMembers.clear();
          _memberRoles.clear();
          if (team.members != null) {
            _selectedMembers.addAll(team.members!);
            for (final m in team.members!) {
              _memberRoles[m] = m.role ?? '';
            }
          }
        }
      });
    } catch (e) {
      // Optionally handle error
    }
  }

  Future<void> _fetchUsers() async {
    try {
      final users = await UserService.fetchAllUsers();
      final roleSet =
          users
              .map((u) => u.role)
              .where((role) => role != null && role.isNotEmpty)
              .toSet();
      setState(() {
        _users = users;
        if (_users.isNotEmpty) {
          if (_isEdit && widget.team != null) {
            _selectedUser = _users.firstWhere(
              (u) => u.userid == widget.team!.teamMemberId,
              orElse: () => _users.first,
            );
            // Ensure _selectedRole is valid
            if (roleSet.contains(widget.team!.teamRole)) {
              _selectedRole = widget.team!.teamRole;
            } else {
              _selectedRole = roleSet.isNotEmpty ? roleSet.first : null;
            }
          } else {
            _selectedUser = _users.first;
            _selectedRole = roleSet.isNotEmpty ? roleSet.first : null;
          }
        }
      });
    } catch (e) {
      // Optionally handle error
    }
  }

  @override
  void dispose() {
    _teamNameController.dispose();
    _teamDescriptionController.dispose();
    _teamRemarksController.dispose();
    _userSearchController.dispose();
    _keyboardFocusNode.dispose();
    _userSearchFocusNode.dispose();
    super.dispose();
  }

  void _filterUsers() {
    if (mounted) {
      setState(() {});
    }
  }

  void _selectUser(UserModel user) {
    setState(() {
      _selectedUser = user;
      if (!_selectedMembers.contains(user)) {
        _selectedMembers.add(user);
        _memberRoles[user] = _selectedRole ?? 'Team Member';
      }
      _userSearchController.clear();
      _selectedUser = null;
    });
  }

  List<UserModel> _availableUsers(String query) {
    final normalizedQuery = query.trim().toLowerCase();
    final availableUsers =
        _users.where((user) => !_selectedMembers.contains(user)).toList();

    availableUsers.sort(
      (a, b) => a.username.toLowerCase().compareTo(b.username.toLowerCase()),
    );

    if (normalizedQuery.isEmpty) {
      return availableUsers;
    }

    return availableUsers.where((user) {
      return user.username.toLowerCase().contains(normalizedQuery) ||
          (user.role ?? '').toLowerCase().contains(normalizedQuery);
    }).toList();
  }

  /// Derive team role from members' roles (use first member's role)
  String _getDerivedTeamRole() {
    if (_selectedMembers.isEmpty) return '';
    return _memberRoles[_selectedMembers.first] ?? '';
  }

  void _submitForm() async {
    // Only validate form fields, not user/member or role dropdowns for update
    if (!_formKey.currentState!.validate()) return;
    // For create, require at least one member; for update, allow zero
    if (!_isEdit && _selectedMembers.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Add at least one team member.')),
      );
      return;
    }
    setState(() => _isSubmitting = true);

    // Derive team role from members' roles
    final derivedTeamRole = _getDerivedTeamRole();

    bool success = false;
    if (_isEdit && widget.team != null && widget.team!.teamId != null) {
      // Update existing team
      final updatedTeam = TeamModel(
        teamId: widget.team!.teamId,
        teamName: _teamNameController.text.trim(),
        teamDescription: _teamDescriptionController.text.trim(),
        teamRole: derivedTeamRole,
        teamRemarks: _teamRemarksController.text.trim(),
        members: _selectedMembers,
      );
      try {
        await TeamService.updateTeam(updatedTeam, memberRoles: _memberRoles);
        success = true;
      } catch (e) {
        success = false;
      }
    } else {
      // Create new team
      success = await TeamService.createTeam(
        teamName: _teamNameController.text.trim(),
        teamDescription: _teamDescriptionController.text.trim(),
        teamRole: derivedTeamRole,
        teamRemarks: _teamRemarksController.text.trim(),
        teamMembers: _selectedMembers,
        memberRoles: _memberRoles,
      );
    }
    setState(() => _isSubmitting = false);
    if (success) {
      if (mounted) {
        Navigator.of(context).pop(true);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              _isEdit
                  ? 'Team updated successfully!'
                  : 'Team created successfully!',
            ),
          ),
        );
      }
    } else {
      if (mounted) {
        showDialog(
          context: context,
          builder:
              (context) => AlertDialog(
                title: const Text('Error'),
                content: Text(
                  _isEdit ? 'Failed to update team.' : 'Failed to create team.',
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('OK'),
                  ),
                ],
              ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    Widget scaffold = Scaffold(
      appBar: AppBar(
        title: Text(
          _isEdit ? 'Edit Team' : 'Create Team',
          style: const TextStyle(color: Color(0xFF8B0000)),
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: ListView(
            children: [
              TextFormField(
                controller: _teamNameController,
                decoration: const InputDecoration(labelText: 'Team Name'),
                validator:
                    (value) =>
                        value == null || value.isEmpty
                            ? 'Enter team name'
                            : null,
              ),
              TextFormField(
                controller: _teamDescriptionController,
                decoration: const InputDecoration(labelText: 'Description'),
              ),
              // Searchable User dropdown
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextField(
                    controller: _userSearchController,
                    focusNode: _userSearchFocusNode,
                    decoration: InputDecoration(
                      labelText: 'User Name',
                      hintText: 'Search user name...',
                      prefixIcon: const Icon(Icons.search),
                      suffixIcon:
                          _userSearchController.text.isNotEmpty
                              ? IconButton(
                                icon: const Icon(Icons.clear),
                                onPressed: () {
                                  _userSearchController.clear();
                                  setState(() {
                                    _selectedUser = null;
                                  });
                                },
                              )
                              : null,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        vertical: 12,
                        horizontal: 12,
                      ),
                    ),
                    onChanged: (value) {
                      final normalizedValue = value.trim().toLowerCase();
                      final matchedUser = _users.cast<UserModel?>().firstWhere(
                        (user) =>
                            user != null &&
                            !_selectedMembers.contains(user) &&
                            user.username.toLowerCase() == normalizedValue,
                        orElse: () => null,
                      );

                      setState(() {
                        _selectedUser = matchedUser;
                      });
                    },
                  ),
                  const SizedBox(height: 6),
                  Container(
                    constraints: const BoxConstraints(maxHeight: 220),
                    decoration: BoxDecoration(
                      border: Border.all(color: Colors.grey.shade300),
                      borderRadius: BorderRadius.circular(8),
                      color: Colors.white,
                    ),
                    child: Builder(
                      builder: (context) {
                        final filteredUsers = _availableUsers(
                          _userSearchController.text,
                        );

                        if (filteredUsers.isEmpty) {
                          return const Padding(
                            padding: EdgeInsets.all(16),
                            child: Text(
                              'No users found',
                              style: TextStyle(color: Colors.grey),
                            ),
                          );
                        }

                        return ListView.builder(
                          padding: EdgeInsets.zero,
                          shrinkWrap: true,
                          itemCount: filteredUsers.length,
                          itemBuilder: (context, index) {
                            final user = filteredUsers[index];
                            return ListTile(
                              dense: true,
                              visualDensity: const VisualDensity(vertical: -4),
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 0,
                              ),
                              title: Text(user.username),
                              onTap: () => _selectUser(user),
                            );
                          },
                        );
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              // ListBox for selected members
              Container(
                constraints: const BoxConstraints(
                  minHeight: 260,
                  maxHeight: 260,
                ),
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.grey),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: ListView.builder(
                  itemCount: _selectedMembers.length,
                  shrinkWrap: true,
                  padding: EdgeInsets.zero,
                  itemBuilder: (context, index) {
                    final member = _selectedMembers[index];
                    final memberRole =
                        _memberRoles[member] ?? member.role ?? '';
                    final availableRoles =
                        _users
                            .map((u) => u.role)
                            .where((role) => role != null && role.isNotEmpty)
                            .cast<String>()
                            .toSet()
                            .toList();
                    return ListTile(
                      dense: true,
                      visualDensity: const VisualDensity(vertical: -4),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 8.0,
                        vertical: 0,
                      ),
                      title: GestureDetector(
                        onTap: () {
                          showDialog(
                            context: context,
                            builder:
                                (context) => AlertDialog(
                                  title: Text(
                                    'Edit role for ${member.username}',
                                  ),
                                  content: DropdownButton<String>(
                                    value: memberRole,
                                    items:
                                        availableRoles
                                            .map(
                                              (role) =>
                                                  DropdownMenuItem<String>(
                                                    value: role,
                                                    child: Text(role),
                                                  ),
                                            )
                                            .toList(),
                                    onChanged: (selectedRole) {
                                      if (selectedRole != null) {
                                        setState(() {
                                          _memberRoles[member] = selectedRole;
                                        });
                                        Navigator.of(context).pop();
                                      }
                                    },
                                  ),
                                  actions: [
                                    TextButton(
                                      onPressed:
                                          () => Navigator.of(context).pop(),
                                      child: const Text('Cancel'),
                                    ),
                                  ],
                                ),
                          );
                        },
                        child: Text(
                          '${member.username} - $memberRole',
                          style: const TextStyle(
                            decoration: TextDecoration.underline,
                            color: Colors.blue,
                          ),
                        ),
                      ),
                      // Removed subtitle (role) to save vertical space
                      trailing: IconButton(
                        icon: const Icon(
                          Icons.remove_circle,
                          color: Colors.red,
                        ),
                        onPressed: () {
                          setState(() {
                            _memberRoles.remove(_selectedMembers[index]);
                            _selectedMembers.removeAt(index);
                          });
                        },
                      ),
                    );
                  },
                ),
              ),
              DropdownButtonFormField<String>(
                initialValue: _selectedRole,
                items:
                    _users
                        .map((u) => u.role)
                        .where((role) => role != null && role.isNotEmpty)
                        .toSet()
                        .map(
                          (role) => DropdownMenuItem<String>(
                            value: role!,
                            child: Text(role),
                          ),
                        )
                        .toList(),
                onChanged: (role) {
                  setState(() {
                    _selectedRole = role;
                  });
                },
                decoration: const InputDecoration(labelText: 'Role'),
                // Remove validator for update
                validator:
                    !_isEdit
                        ? (value) =>
                            value == null || value.isEmpty
                                ? 'Select a role'
                                : null
                        : null,
              ),
              TextFormField(
                controller: _teamRemarksController,
                decoration: const InputDecoration(labelText: 'Remarks'),
              ),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: _isSubmitting ? null : _submitForm,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF8B0000),
                ),
                child:
                    _isSubmitting
                        ? const CircularProgressIndicator(color: Colors.white)
                        : Text(
                          _isEdit ? 'Update' : 'Create Team',
                          style: const TextStyle(color: Colors.white),
                        ),
              ),
            ],
          ),
        ),
      ),
    );

    // Wrap with keyboard listener for form navigation
    return RawKeyboardListener(
      focusNode: _keyboardFocusNode,
      onKey: _handleKeyEvent,
      child: scaffold,
    );
  }

  void _handleKeyEvent(RawKeyEvent event) {
    if (event is RawKeyDownEvent) {
      if (event.logicalKey == LogicalKeyboardKey.escape) {
        Navigator.of(context).pop();
      } else if (event.isControlPressed &&
          event.logicalKey == LogicalKeyboardKey.enter) {
        _submitForm();
      }
    }
  }
}
