import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'dart:io' show Platform;
import 'package:flutter/foundation.dart' show kIsWeb;
import '../models/team_model.dart';
import '../models/user_model.dart';
import '../services/team_service.dart';
import '../services/user_service.dart';
import '../utils/platform_utils.dart';
import '../widgets/keyboard_navigable_options.dart';
import 'create_team_screen.dart';

class ViewTeamsScreen extends StatelessWidget {
  const ViewTeamsScreen({super.key});

  static final GlobalKey<_ViewTeamsBodyState> _bodyKey =
      GlobalKey<_ViewTeamsBodyState>();

  void _handleKeyEvent(RawKeyEvent event, BuildContext context) {
    if (event is RawKeyDownEvent) {
      if (event.isControlPressed &&
          event.logicalKey == LogicalKeyboardKey.keyN) {
        _createTeam(context);
      } else if (event.logicalKey == LogicalKeyboardKey.f5) {
        _bodyKey.currentState?._refreshTeams();
      } else if (event.logicalKey == LogicalKeyboardKey.delete) {
        _bodyKey.currentState?._deleteSelectedTeams();
      } else if (event.logicalKey == LogicalKeyboardKey.f2) {
        _bodyKey.currentState?._editSelectedTeam();
      } else if (event.logicalKey == LogicalKeyboardKey.escape) {
        // Do nothing or show message
      }
    }
  }

  void _createTeam(BuildContext context) async {
    final result = await Navigator.of(
      context,
    ).push(MaterialPageRoute(builder: (context) => const CreateTeamScreen()));
    if (result == true) {
      _bodyKey.currentState?._refreshTeams();
    }
  }

  @override
  Widget build(BuildContext context) {
    Widget scaffold = Scaffold(
      body: _ViewTeamsBody(
        key: _bodyKey,
        onKeyPressed: _handleKeyEvent,
        onCreateTeam: _createTeam,
      ),
      floatingActionButton: FloatingActionButton(
        heroTag: 'teamsCreateFab',
        onPressed: () => _createTeam(context),
        backgroundColor: const Color(0xFF8B0000),
        tooltip: 'Create Team',
        child: const Icon(Icons.add, color: Colors.white),
      ),
    );

    return scaffold;
  }
}

class _ViewTeamsBody extends StatefulWidget {
  final Function(RawKeyEvent, BuildContext) onKeyPressed;
  final Function(BuildContext) onCreateTeam;

  const _ViewTeamsBody({
    super.key,
    required this.onKeyPressed,
    required this.onCreateTeam,
  });

  @override
  State<_ViewTeamsBody> createState() => _ViewTeamsBodyState();
}

class _ViewTeamsBodyState extends State<_ViewTeamsBody> {
  late Future<List<TeamModel>> _teamsFuture;
  final Set<int> _selectedTeamIds = {};
  final TextEditingController _searchController = TextEditingController();
  bool _isDeleting = false;
  late FocusNode _keyboardFocusNode;

  void _toggleTeamSelection(int id) {
    setState(() {
      if (_selectedTeamIds.contains(id)) {
        _selectedTeamIds.remove(id);
      } else {
        _selectedTeamIds.add(id);
      }
    });
  }

  @override
  void initState() {
    super.initState();
    // Initialize keyboard focus node for shortcuts
    _keyboardFocusNode = FocusNode();
    _refreshTeams();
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

  @override
  void dispose() {
    _searchController.dispose();
    _keyboardFocusNode.dispose();
    super.dispose();
  }

  void _openEditTeam(TeamModel team) async {
    if (team.teamId != null) {
      await _showQuickTeamDialog(editTeamId: team.teamId);
    } else {
      final result = await Navigator.of(context).push(
        MaterialPageRoute(builder: (context) => CreateTeamScreen(team: team)),
      );
      if (result == true) {
        _refreshTeams();
      }
    }
  }

  List<TeamModel> _filterTeams(List<TeamModel> teams) {
    final query = _searchController.text.trim().toLowerCase();
    if (query.isEmpty) return teams;

    return teams.where((team) {
      return (team.teamId?.toString() ?? '').contains(query) ||
          (team.teamName ?? '').toLowerCase().contains(query) ||
          (team.teamDescription ?? '').toLowerCase().contains(query) ||
          (team.teamRole ?? '').toLowerCase().contains(query) ||
          (team.teamMember ?? '').toLowerCase().contains(query);
    }).toList();
  }

  void _refreshTeams() {
    setState(() {
      _teamsFuture = TeamService.fetchAllTeams();
    });
  }

  Future<void> _showQuickTeamDialog({int? editTeamId}) async {
    // Preload users for member picker (no team-name search — creating new team)
    List<UserModel> users = [];
    try {
      users = await UserService.fetchAllUsers();
    } catch (e) {
      // Continue with empty list
    }

    // If editing an existing team, preload its data and members
    TeamModel? editingTeam;
    if (editTeamId != null) {
      try {
        editingTeam = await TeamService.fetchTeamWithMembers(editTeamId);
      } catch (_) {}
      if (editingTeam == null) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Failed to load team for editing')),
        );
        return;
      }
    }

    if (!mounted) return;

    final teamNameController = TextEditingController(
      text: editingTeam?.teamName ?? '',
    );
    final userSearchController = TextEditingController();
    final descriptionController = TextEditingController(
      text: editingTeam?.teamDescription ?? '',
    );
    final remarksController = TextEditingController(
      text: editingTeam?.teamRemarks ?? '',
    );

    final teamNameFocusNode = FocusNode();
    FocusNode? userFieldFocusNode;

    String? selectedTeamName = editingTeam?.teamName;
    UserModel? selectedUser;
    String selectedRole = editingTeam == null ? 'Team Lead' : 'Team Member';
    bool showMoreFields =
        (editingTeam?.teamDescription?.isNotEmpty ?? false) ||
        (editingTeam?.teamRemarks?.isNotEmpty ?? false);
    int? createdTeamId = editTeamId; // non-null in edit mode
    bool refreshNeeded = false;
    bool isBusy = false;
    final List<Map<String, String>> addedMembers =
        editingTeam == null
            ? <Map<String, String>>[]
            : (editingTeam.members ?? const <UserModel>[])
                .map<Map<String, String>>(
                  (m) => {
                    'username': m.username,
                    'role': m.role ?? 'Team Member',
                  },
                )
                .toList();

    final userNames = users.map((u) => u.username).toList()..sort();

    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setState) {
            Future<void> handleCreateTeam() async {
              final teamName =
                  (selectedTeamName ?? teamNameController.text).trim();
              if (teamName.isEmpty) {
                ScaffoldMessenger.of(dialogContext).showSnackBar(
                  const SnackBar(content: Text('Please enter a team name')),
                );
                return;
              }
              if (selectedUser == null ||
                  userSearchController.text.trim().isEmpty) {
                ScaffoldMessenger.of(dialogContext).showSnackBar(
                  const SnackBar(content: Text('Please select a user')),
                );
                return;
              }
              setState(() => isBusy = true);

              final ok = await TeamService.createTeam(
                teamName: teamName,
                teamDescription: descriptionController.text.trim(),
                teamRole: selectedRole,
                teamRemarks: remarksController.text.trim(),
                teamMembers: [selectedUser!],
                memberRoles: {selectedUser!: selectedRole},
              );

              int? newTeamId;
              if (ok) {
                try {
                  final teams = await TeamService.fetchAllTeams();
                  final match = teams.lastWhere(
                    (t) =>
                        (t.teamName ?? '').toLowerCase() ==
                        teamName.toLowerCase(),
                    orElse: () => teams.first,
                  );
                  newTeamId = match.teamId;
                } catch (_) {}
              }

              if (!mounted) return;
              setState(() {
                isBusy = false;
                if (ok && newTeamId != null) {
                  createdTeamId = newTeamId;
                  refreshNeeded = true;
                  addedMembers.add({
                    'username': selectedUser!.username,
                    'role': selectedRole,
                  });
                  selectedUser = null;
                  userSearchController.text = '';
                  selectedRole = 'Team Member';
                }
              });
              ScaffoldMessenger.of(dialogContext).showSnackBar(
                SnackBar(
                  content: Text(
                    ok && newTeamId != null
                        ? 'Team created. Add more members below.'
                        : 'Failed to create team',
                  ),
                ),
              );
              if (ok && newTeamId != null) {
                userFieldFocusNode?.requestFocus();
              }
            }

            Future<void> handleAddMember() async {
              if (selectedUser == null ||
                  userSearchController.text.trim().isEmpty) {
                ScaffoldMessenger.of(dialogContext).showSnackBar(
                  const SnackBar(content: Text('Please select a user')),
                );
                return;
              }
              setState(() => isBusy = true);
              bool ok = false;
              try {
                final existing = await TeamService.fetchTeamWithMembers(
                  createdTeamId!,
                );
                final existingMembers = existing?.members ?? <UserModel>[];
                final alreadyIn = existingMembers.any(
                  (m) =>
                      m.userid == selectedUser!.userid ||
                      m.username.toLowerCase() ==
                          selectedUser!.username.toLowerCase(),
                );
                if (alreadyIn) {
                  if (!mounted) return;
                  setState(() => isBusy = false);
                  ScaffoldMessenger.of(dialogContext).showSnackBar(
                    const SnackBar(
                      content: Text('User already a member of this team'),
                    ),
                  );
                  return;
                }
                final updatedMembers = <UserModel>[
                  ...existingMembers,
                  selectedUser!,
                ];
                final memberRoles = <UserModel, String>{
                  for (final m in existingMembers) m: m.role ?? 'Team Member',
                  selectedUser!: selectedRole,
                };
                await TeamService.updateTeam(
                  TeamModel(
                    teamId: createdTeamId,
                    teamName:
                        (selectedTeamName ?? teamNameController.text).trim(),
                    teamDescription: descriptionController.text.trim(),
                    teamRole: selectedRole,
                    teamRemarks: remarksController.text.trim(),
                    members: updatedMembers,
                  ),
                  memberRoles: memberRoles,
                );
                ok = true;
              } catch (e) {
                ok = false;
              }

              if (!mounted) return;
              final addedUsername = selectedUser?.username ?? '';
              setState(() {
                isBusy = false;
                if (ok) {
                  refreshNeeded = true;
                  addedMembers.add({
                    'username': addedUsername,
                    'role': selectedRole,
                  });
                  selectedUser = null;
                  userSearchController.text = '';
                }
              });
              ScaffoldMessenger.of(dialogContext).showSnackBar(
                SnackBar(
                  content: Text(ok ? 'Member added ✓' : 'Failed to add member'),
                ),
              );
              if (ok) {
                userFieldFocusNode?.requestFocus();
              }
            }

            Future<void> handleChangeRole(int idx, String newRole) async {
              if (createdTeamId == null) return;
              final current = addedMembers[idx]['role'] ?? 'Team Member';
              if (current == newRole) return;
              final targetUsername = addedMembers[idx]['username'] ?? '';
              if (targetUsername.isEmpty) return;
              setState(() => isBusy = true);
              bool ok = false;
              try {
                ok = await TeamService.updateMemberRole(
                  teamId: createdTeamId!,
                  teamMember: targetUsername,
                  teamRole: newRole,
                );
              } catch (_) {
                ok = false;
              }
              if (!mounted) return;
              setState(() {
                isBusy = false;
                if (ok) {
                  addedMembers[idx]['role'] = newRole;
                  refreshNeeded = true;
                }
              });
              ScaffoldMessenger.of(dialogContext).showSnackBar(
                SnackBar(
                  content: Text(ok ? 'Role updated' : 'Failed to update role'),
                ),
              );
            }

            Future<void> handleRemoveMember(int idx) async {
              if (addedMembers.length <= 1) {
                ScaffoldMessenger.of(dialogContext).showSnackBar(
                  const SnackBar(
                    content: Text('A team must have at least one member'),
                  ),
                );
                return;
              }
              final target = addedMembers[idx];
              final targetUsername = target['username'] ?? '';
              final confirm = await showDialog<bool>(
                context: dialogContext,
                builder:
                    (ctx) => AlertDialog(
                      title: const Text('Remove Member'),
                      content: Text('Remove "$targetUsername" from this team?'),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(ctx, false),
                          child: const Text('Cancel'),
                        ),
                        TextButton(
                          onPressed: () => Navigator.pop(ctx, true),
                          child: const Text(
                            'Remove',
                            style: TextStyle(color: Colors.red),
                          ),
                        ),
                      ],
                    ),
              );
              if (confirm != true) return;
              setState(() => isBusy = true);
              bool ok = false;
              try {
                final existing = await TeamService.fetchTeamWithMembers(
                  createdTeamId!,
                );
                final existingMembers = existing?.members ?? <UserModel>[];
                final remaining =
                    existingMembers
                        .where(
                          (m) =>
                              m.username.toLowerCase() !=
                              targetUsername.toLowerCase(),
                        )
                        .toList();
                if (remaining.isEmpty) {
                  if (!mounted) return;
                  setState(() => isBusy = false);
                  ScaffoldMessenger.of(dialogContext).showSnackBar(
                    const SnackBar(
                      content: Text('A team must have at least one member'),
                    ),
                  );
                  return;
                }
                final roleByUsername = <String, String>{
                  for (final m in addedMembers)
                    (m['username'] ?? '').toLowerCase():
                        m['role'] ?? 'Team Member',
                };
                final memberRoles = <UserModel, String>{
                  for (final m in remaining)
                    m:
                        roleByUsername[m.username.toLowerCase()] ??
                        m.role ??
                        'Team Member',
                };
                await TeamService.updateTeam(
                  TeamModel(
                    teamId: createdTeamId,
                    teamName: teamNameController.text.trim(),
                    teamDescription: descriptionController.text.trim(),
                    teamRole: existing?.teamRole,
                    teamRemarks: remarksController.text.trim(),
                    members: remaining,
                  ),
                  memberRoles: memberRoles,
                );
                ok = true;
              } catch (_) {
                ok = false;
              }
              if (!mounted) return;
              setState(() {
                isBusy = false;
                if (ok) {
                  refreshNeeded = true;
                  addedMembers.removeAt(idx);
                }
              });
              ScaffoldMessenger.of(dialogContext).showSnackBar(
                SnackBar(
                  content: Text(
                    ok ? 'Member removed' : 'Failed to remove member',
                  ),
                ),
              );
            }

            Future<void> closeDialog() async {
              // In edit mode, persist any description/remarks changes
              if (editTeamId != null && createdTeamId != null) {
                try {
                  final existing = await TeamService.fetchTeamWithMembers(
                    createdTeamId!,
                  );
                  if (existing != null) {
                    final newDesc = descriptionController.text.trim();
                    final newRemarks = remarksController.text.trim();
                    if (newDesc != (existing.teamDescription ?? '') ||
                        newRemarks != (existing.teamRemarks ?? '')) {
                      final existingMembers = existing.members ?? <UserModel>[];
                      final roleByUsername = <String, String>{
                        for (final m in addedMembers)
                          (m['username'] ?? '').toLowerCase():
                              m['role'] ?? 'Team Member',
                      };
                      final memberRoles = <UserModel, String>{
                        for (final m in existingMembers)
                          m:
                              roleByUsername[m.username.toLowerCase()] ??
                              m.role ??
                              'Team Member',
                      };
                      await TeamService.updateTeam(
                        TeamModel(
                          teamId: createdTeamId,
                          teamName: teamNameController.text.trim(),
                          teamDescription: newDesc,
                          teamRole: existing.teamRole,
                          teamRemarks: newRemarks,
                          members: existingMembers,
                        ),
                        memberRoles: memberRoles,
                      );
                      refreshNeeded = true;
                    }
                  }
                } catch (_) {}
              }
              teamNameController.dispose();
              userSearchController.dispose();
              descriptionController.dispose();
              remarksController.dispose();
              teamNameFocusNode.dispose();
              if (dialogContext.mounted) {
                Navigator.of(dialogContext).pop();
              }
              if (refreshNeeded && mounted) {
                _refreshTeams();
              }
            }

            return AlertDialog(
              title: Text(
                editTeamId != null
                    ? 'Edit Team — ${editingTeam?.teamName ?? ''}'
                    : (createdTeamId == null
                        ? 'Create Quick Team'
                        : 'Add Members to Team'),
                style: const TextStyle(color: Color(0xFF8B0000)),
              ),
              content: SizedBox(
                width: createdTeamId == null ? 480 : 640,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Team Name (plain text input — creating new team)
                      Container(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: TextFormField(
                          controller: teamNameController,
                          focusNode: teamNameFocusNode,
                          autofocus: true,
                          enabled: createdTeamId == null,
                          textInputAction: TextInputAction.next,
                          decoration: InputDecoration(
                            labelText: 'Team Name',
                            hintText: 'Enter new team name...',
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                          onChanged: (val) {
                            selectedTeamName = val.trim();
                          },
                          onFieldSubmitted: (_) {
                            selectedTeamName = teamNameController.text.trim();
                            if (mounted) {
                              userFieldFocusNode?.requestFocus();
                            }
                          },
                        ),
                      ),
                      const SizedBox(height: 12),
                      // User / Team Member  +  inline action button
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Expanded(
                            child: Container(
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              child: Autocomplete<String>(
                                initialValue: TextEditingValue(
                                  text: userSearchController.text,
                                ),
                                optionsBuilder: (
                                  TextEditingValue textEditingValue,
                                ) {
                                  final query =
                                      textEditingValue.text
                                          .trim()
                                          .toLowerCase();
                                  if (query.isEmpty) return userNames;
                                  return userNames.where(
                                    (n) => n.toLowerCase().contains(query),
                                  );
                                },
                                displayStringForOption: (option) => option,
                                onSelected: (String selection) {
                                  setState(() {
                                    userSearchController.text = selection;
                                    try {
                                      selectedUser = users.firstWhere(
                                        (u) => u.username == selection,
                                      );
                                    } catch (_) {
                                      selectedUser = null;
                                    }
                                  });
                                },
                                fieldViewBuilder: (
                                  context,
                                  textEditingController,
                                  focusNode,
                                  onFieldSubmitted,
                                ) {
                                  userFieldFocusNode = focusNode;
                                  if (textEditingController.text !=
                                      userSearchController.text) {
                                    textEditingController.value =
                                        userSearchController.value;
                                  }
                                  focusNode.addListener(() {
                                    if (focusNode.hasFocus) {
                                      textEditingController
                                          .selection = TextSelection(
                                        baseOffset: 0,
                                        extentOffset:
                                            textEditingController.text.length,
                                      );
                                    }
                                  });
                                  return Focus(
                                    canRequestFocus: false,
                                    onKeyEvent: (node, event) {
                                      if (event is KeyDownEvent &&
                                          event.logicalKey ==
                                              LogicalKeyboardKey.tab) {
                                        onFieldSubmitted();
                                      }
                                      return KeyEventResult.ignored;
                                    },
                                    child: TextFormField(
                                      controller: textEditingController,
                                      focusNode: focusNode,
                                      decoration: InputDecoration(
                                        labelText: 'Team Member (User)',
                                        hintText: 'Search user...',
                                        suffixIcon: const Icon(
                                          Icons.arrow_drop_down,
                                        ),
                                        border: OutlineInputBorder(
                                          borderRadius: BorderRadius.circular(
                                            8,
                                          ),
                                        ),
                                      ),
                                      onChanged: (val) {
                                        userSearchController.text = val;
                                      },
                                      onFieldSubmitted:
                                          (_) => onFieldSubmitted(),
                                    ),
                                  );
                                },
                                optionsViewBuilder: (
                                  context,
                                  onSelected,
                                  options,
                                ) {
                                  return KeyboardNavigableOptions(
                                    options: options,
                                    onSelected: onSelected,
                                    maxHeight: 240,
                                    maxWidth: 420,
                                  );
                                },
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          SizedBox(
                            width: 160,
                            child:
                                createdTeamId == null
                                    ? ElevatedButton.icon(
                                      icon: const Icon(
                                        Icons.group_add,
                                        size: 18,
                                      ),
                                      label: const Text('Create Team'),
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: const Color(
                                          0xFF8B0000,
                                        ),
                                        foregroundColor: Colors.white,
                                        padding: const EdgeInsets.symmetric(
                                          vertical: 14,
                                        ),
                                      ),
                                      onPressed:
                                          isBusy ? null : handleCreateTeam,
                                    )
                                    : ElevatedButton.icon(
                                      icon: const Icon(
                                        Icons.person_add,
                                        size: 18,
                                      ),
                                      label: const Text('Add Member'),
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: const Color(
                                          0xFF8B0000,
                                        ),
                                        foregroundColor: Colors.white,
                                        padding: const EdgeInsets.symmetric(
                                          vertical: 14,
                                        ),
                                      ),
                                      onPressed:
                                          isBusy ? null : handleAddMember,
                                    ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      // Role chips + inline Cancel/Done button (right aligned)
                      Row(
                        children: [
                          const Text(
                            'Role:',
                            style: TextStyle(fontWeight: FontWeight.w500),
                          ),
                          const SizedBox(width: 12),
                          ...['Team Member', 'Team Lead'].map((r) {
                            final isSelected = selectedRole == r;
                            return Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: ChoiceChip(
                                label: Text(r),
                                selected: isSelected,
                                selectedColor: const Color(
                                  0xFF8B0000,
                                ).withOpacity(0.18),
                                labelStyle: TextStyle(
                                  color:
                                      isSelected
                                          ? const Color(0xFF8B0000)
                                          : Colors.black87,
                                  fontWeight:
                                      isSelected
                                          ? FontWeight.bold
                                          : FontWeight.normal,
                                ),
                                side: BorderSide(
                                  color:
                                      isSelected
                                          ? const Color(0xFF8B0000)
                                          : Colors.grey.shade400,
                                  width: isSelected ? 1.5 : 1,
                                ),
                                onSelected: (_) {
                                  setState(() {
                                    selectedRole = r;
                                  });
                                },
                              ),
                            );
                          }),
                          const Spacer(),
                          SizedBox(
                            width: 160,
                            child: OutlinedButton(
                              onPressed: isBusy ? null : closeDialog,
                              style: OutlinedButton.styleFrom(
                                foregroundColor: const Color(0xFF8B0000),
                                side: const BorderSide(
                                  color: Color(0xFF8B0000),
                                ),
                                padding: const EdgeInsets.symmetric(
                                  vertical: 12,
                                ),
                              ),
                              child: Text(
                                createdTeamId == null ? 'Cancel' : 'Done',
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: TextButton.icon(
                          onPressed: () {
                            setState(() {
                              showMoreFields = !showMoreFields;
                            });
                          },
                          icon: Icon(
                            showMoreFields
                                ? Icons.expand_less
                                : Icons.expand_more,
                          ),
                          label: Text(
                            showMoreFields
                                ? 'Hide details'
                                : 'Show More details',
                          ),
                        ),
                      ),
                      if (showMoreFields) ...[
                        Container(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          child: TextField(
                            controller: descriptionController,
                            decoration: InputDecoration(
                              labelText: 'Description',
                              filled: true,
                              fillColor: Colors.white,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                            maxLines: 2,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          child: TextField(
                            controller: remarksController,
                            decoration: InputDecoration(
                              labelText: 'Remarks',
                              filled: true,
                              fillColor: Colors.white,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                            maxLines: 2,
                          ),
                        ),
                      ],
                      if (createdTeamId != null && addedMembers.isNotEmpty) ...[
                        const SizedBox(height: 16),
                        const Divider(height: 1),
                        const SizedBox(height: 8),
                        const Text(
                          'Members added',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF8B0000),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Container(
                          decoration: BoxDecoration(
                            border: Border.all(color: Colors.grey.shade300),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Column(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 8,
                                ),
                                color: const Color(
                                  0xFF8B0000,
                                ).withOpacity(0.08),
                                child: const Row(
                                  children: [
                                    Expanded(
                                      flex: 3,
                                      child: Text(
                                        'Team Name',
                                        style: TextStyle(
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                    Expanded(
                                      flex: 3,
                                      child: Text(
                                        'Member',
                                        style: TextStyle(
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                    Expanded(
                                      flex: 2,
                                      child: Text(
                                        'Role',
                                        style: TextStyle(
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                    SizedBox(width: 36),
                                  ],
                                ),
                              ),
                              ...addedMembers.asMap().entries.map((entry) {
                                final idx = entry.key;
                                final m = entry.value;
                                final isEven = idx.isEven;
                                return Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 4,
                                  ),
                                  color:
                                      isEven
                                          ? Colors.white
                                          : Colors.grey.shade50,
                                  child: Row(
                                    children: [
                                      Expanded(
                                        flex: 3,
                                        child: Text(
                                          teamNameController.text,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                      Expanded(
                                        flex: 3,
                                        child: Text(
                                          m['username'] ?? '',
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                      Expanded(
                                        flex: 2,
                                        child: DropdownButtonHideUnderline(
                                          child: DropdownButton<String>(
                                            value:
                                                (m['role'] == 'Team Lead' ||
                                                        m['role'] ==
                                                            'Team Member')
                                                    ? m['role']
                                                    : 'Team Member',
                                            isDense: true,
                                            isExpanded: true,
                                            icon: const Icon(
                                              Icons.arrow_drop_down,
                                              size: 18,
                                            ),
                                            style: TextStyle(
                                              fontSize: 14,
                                              color:
                                                  (m['role'] == 'Team Lead')
                                                      ? const Color(0xFF8B0000)
                                                      : Colors.black87,
                                              fontWeight:
                                                  (m['role'] == 'Team Lead')
                                                      ? FontWeight.w600
                                                      : FontWeight.normal,
                                            ),
                                            items: const [
                                              DropdownMenuItem(
                                                value: 'Team Member',
                                                child: Text('Team Member'),
                                              ),
                                              DropdownMenuItem(
                                                value: 'Team Lead',
                                                child: Text(
                                                  'Team Lead',
                                                  style: TextStyle(
                                                    color: Color(0xFF8B0000),
                                                    fontWeight: FontWeight.w600,
                                                  ),
                                                ),
                                              ),
                                            ],
                                            onChanged:
                                                isBusy || createdTeamId == null
                                                    ? null
                                                    : (val) {
                                                      if (val != null) {
                                                        handleChangeRole(
                                                          idx,
                                                          val,
                                                        );
                                                      }
                                                    },
                                          ),
                                        ),
                                      ),
                                      SizedBox(
                                        width: 36,
                                        child: IconButton(
                                          tooltip: 'Remove member',
                                          padding: EdgeInsets.zero,
                                          constraints: const BoxConstraints(
                                            minWidth: 32,
                                            minHeight: 32,
                                          ),
                                          icon: const Icon(
                                            Icons.close,
                                            size: 18,
                                            color: Colors.redAccent,
                                          ),
                                          onPressed:
                                              isBusy
                                                  ? null
                                                  : () =>
                                                      handleRemoveMember(idx),
                                        ),
                                      ),
                                    ],
                                  ),
                                );
                              }),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              actions: const [],
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    const double contentMaxWidth = 1120;

    Widget content = Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(8, 4, 8, 4),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: contentMaxWidth),
              child: Row(
                children: [
                  IconButton(
                    icon: const Icon(
                      Icons.add_circle,
                      color: Color(0xFF8B0000),
                      size: 28,
                    ),
                    tooltip: 'Create Quick Team',
                    onPressed: () => _showQuickTeamDialog(),
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: SizedBox(
                      height: 38,
                      child: TextField(
                        controller: _searchController,
                        onChanged: (_) => setState(() {}),
                        decoration: InputDecoration(
                          hintText: 'Search teams...',
                          prefixIcon: const Icon(Icons.search),
                          suffixIcon:
                              _searchController.text.isNotEmpty
                                  ? IconButton(
                                    tooltip: 'Clear',
                                    icon: const Icon(Icons.clear),
                                    onPressed: () {
                                      _searchController.clear();
                                      setState(() {});
                                    },
                                  )
                                  : null,
                          contentPadding: const EdgeInsets.symmetric(
                            vertical: 0,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                  IconButton(
                    icon: const Icon(Icons.refresh, color: Color(0xFF8B0000)),
                    tooltip: 'Refresh',
                    onPressed: _refreshTeams,
                  ),
                  const SizedBox(width: 4),
                  ElevatedButton.icon(
                    icon: const Icon(Icons.delete),
                    label: const Text('Delete'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFB71C1C),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    onPressed:
                        _selectedTeamIds.isEmpty || _isDeleting
                            ? null
                            : _handleDelete,
                  ),
                ],
              ),
            ),
          ),
        ),
        Expanded(
          child: FutureBuilder<List<TeamModel>>(
            future: _teamsFuture,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              } else if (snapshot.hasError) {
                return Center(child: Text('Error: ${snapshot.error}'));
              }
              final teams = snapshot.data ?? [];
              final filteredTeams = _filterTeams(teams);
              return Padding(
                padding: const EdgeInsets.fromLTRB(8, 0, 8, 0),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      maxWidth: contentMaxWidth,
                    ),
                    child: Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: const Color(0xFFD8DCE3)),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x14000000),
                            blurRadius: 10,
                            offset: Offset(0, 2),
                          ),
                        ],
                      ),
                      child: SingleChildScrollView(
                        scrollDirection: Axis.vertical,
                        child: SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: DataTable(
                            showCheckboxColumn: false,
                            headingRowColor: WidgetStateProperty.all(
                              const Color(0xFFF5F7FB),
                            ),
                            dataRowMinHeight: 52,
                            dataRowMaxHeight: 56,
                            columnSpacing: 36,
                            horizontalMargin: 20,
                            dividerThickness: 0.6,
                            columns: _buildColumns(),
                            rows:
                                filteredTeams
                                    .asMap()
                                    .entries
                                    .map(
                                      (entry) =>
                                          _buildDataRow(entry.value, entry.key),
                                    )
                                    .toList(),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );

    // On mobile, show card list instead of DataTable
    if (isMobile()) {
      return _buildMobileScaffold(context);
    }

    // Wrap with keyboard listener for desktop and web shortcuts
    if (kIsWeb ||
        (!kIsWeb &&
            (Platform.isWindows || Platform.isMacOS || Platform.isLinux))) {
      return RawKeyboardListener(
        focusNode: _keyboardFocusNode,
        onKey: (event) => widget.onKeyPressed(event, context),
        child: content,
      );
    } else {
      return content;
    }
  }

  Widget _buildMobileScaffold(BuildContext context) {
    return Column(
      children: [
        // Search + toolbar
        Padding(
          padding: const EdgeInsets.fromLTRB(8, 8, 8, 4),
          child: Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 40,
                  child: TextField(
                    controller: _searchController,
                    onChanged: (_) => setState(() {}),
                    decoration: InputDecoration(
                      hintText: 'Search teams...',
                      prefixIcon: const Icon(Icons.search, size: 20),
                      suffixIcon:
                          _searchController.text.isNotEmpty
                              ? IconButton(
                                icon: const Icon(Icons.clear, size: 18),
                                onPressed: () {
                                  _searchController.clear();
                                  setState(() {});
                                },
                              )
                              : null,
                      contentPadding: const EdgeInsets.symmetric(vertical: 0),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  ),
                ),
              ),
              IconButton(
                icon: const Icon(Icons.refresh, color: Color(0xFF8B0000)),
                onPressed: _refreshTeams,
              ),
              if (_selectedTeamIds.isNotEmpty)
                IconButton(
                  icon:
                      _isDeleting
                          ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                          : const Icon(Icons.delete, color: Color(0xFFB71C1C)),
                  onPressed: _isDeleting ? null : _handleDelete,
                  tooltip: 'Delete selected',
                ),
            ],
          ),
        ),
        // Team card list
        Expanded(
          child: FutureBuilder<List<TeamModel>>(
            future: _teamsFuture,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              } else if (snapshot.hasError) {
                return Center(child: Text('Error: \${snapshot.error}'));
              }
              final teams = snapshot.data ?? [];
              final filteredTeams = _filterTeams(teams);
              if (filteredTeams.isEmpty) {
                return const Center(child: Text('No teams found.'));
              }
              return ListView.builder(
                padding: const EdgeInsets.fromLTRB(8, 4, 8, 80),
                itemCount: filteredTeams.length,
                itemBuilder: (context, index) {
                  final t = filteredTeams[index];
                  final id = t.teamId ?? -1;
                  final isSelected = _selectedTeamIds.contains(id);
                  return Card(
                    margin: const EdgeInsets.symmetric(vertical: 4),
                    color: isSelected ? const Color(0x268B0000) : Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                      side: BorderSide(
                        color:
                            isSelected
                                ? const Color(0xFF8B0000)
                                : const Color(0xFFD8DCE3),
                        width: isSelected ? 1.5 : 0.8,
                      ),
                    ),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(8),
                      onTap: () => _toggleTeamSelection(id),
                      onLongPress: () => _openEditTeam(t),
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Checkbox
                            Checkbox(
                              value: isSelected,
                              activeColor: const Color(0xFF8B0000),
                              onChanged: (val) {
                                setState(() {
                                  if (val == true) {
                                    _selectedTeamIds.add(id);
                                  } else {
                                    _selectedTeamIds.remove(id);
                                  }
                                });
                              },
                            ),
                            const SizedBox(width: 8),
                            // Team info
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Text(
                                        '#\$id',
                                        style: const TextStyle(
                                          fontSize: 11,
                                          color: Colors.grey,
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Text(
                                          t.teamName ?? '',
                                          style: const TextStyle(
                                            fontSize: 15,
                                            fontWeight: FontWeight.bold,
                                            color: Color(0xFF1A237E),
                                          ),
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                    ],
                                  ),
                                  if ((t.teamDescription ?? '').isNotEmpty) ...[
                                    const SizedBox(height: 4),
                                    Text(
                                      t.teamDescription!,
                                      style: const TextStyle(
                                        fontSize: 13,
                                        color: Colors.black87,
                                      ),
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ],
                                  if ((t.teamRole ?? '').isNotEmpty) ...[
                                    const SizedBox(height: 4),
                                    Row(
                                      children: [
                                        const Icon(
                                          Icons.badge,
                                          size: 13,
                                          color: Color(0xFF8B0000),
                                        ),
                                        const SizedBox(width: 4),
                                        Text(
                                          t.teamRole!,
                                          style: const TextStyle(
                                            fontSize: 12,
                                            color: Color(0xFF8B0000),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                  if ((t.teamMember ?? '').isNotEmpty) ...[
                                    const SizedBox(height: 2),
                                    Row(
                                      children: [
                                        const Icon(
                                          Icons.people,
                                          size: 13,
                                          color: Colors.grey,
                                        ),
                                        const SizedBox(width: 4),
                                        Expanded(
                                          child: Text(
                                            t.teamMember!,
                                            style: const TextStyle(
                                              fontSize: 12,
                                              color: Colors.grey,
                                            ),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ],
                              ),
                            ),
                            // Edit button
                            IconButton(
                              icon: const Icon(
                                Icons.edit,
                                color: Colors.blue,
                                size: 20,
                              ),
                              onPressed: () => _openEditTeam(t),
                              tooltip: 'Edit',
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints(),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }

  List<DataColumn> _buildColumns() {
    const headerStyle = TextStyle(
      fontSize: 16,
      color: Color(0xFF8B0000),
      fontWeight: FontWeight.bold,
    );
    return const [
      DataColumn(label: Text('Select', style: headerStyle)),
      DataColumn(label: Text('Team ID', style: headerStyle)),
      DataColumn(label: Text('Team Name', style: headerStyle)),
      DataColumn(label: Text('Description', style: headerStyle)),
      DataColumn(label: Text('Role', style: headerStyle)),
      DataColumn(label: Text('Member', style: headerStyle)),
      DataColumn(label: Text('Edit', style: headerStyle)),
    ];
  }

  DataRow _buildDataRow(TeamModel t, int rowIndex) {
    final int id = t.teamId ?? -1;
    final bool isSelected = _selectedTeamIds.contains(id);
    return DataRow(
      selected: isSelected,
      color: WidgetStateProperty.resolveWith<Color?>((states) {
        if (isSelected) {
          return const Color(0x268B0000);
        }
        return rowIndex.isEven ? Colors.white : const Color(0xFFFAFBFD);
      }),
      cells: [
        DataCell(
          Checkbox(
            value: isSelected,
            activeColor: const Color(0xFF8B0000),
            onChanged: (val) {
              setState(() {
                if (val == true) {
                  _selectedTeamIds.add(id);
                } else {
                  _selectedTeamIds.remove(id);
                }
              });
            },
          ),
        ),
        DataCell(
          Text(id.toString()),
          onTap: () => _toggleTeamSelection(id),
          onDoubleTap: () => _openEditTeam(t),
        ),
        DataCell(
          Text(t.teamName ?? ''),
          onTap: () => _toggleTeamSelection(id),
          onDoubleTap: () => _openEditTeam(t),
        ),
        DataCell(
          Text(t.teamDescription ?? ''),
          onTap: () => _toggleTeamSelection(id),
          onDoubleTap: () => _openEditTeam(t),
        ),
        DataCell(
          Text(t.teamRole ?? ''),
          onTap: () => _toggleTeamSelection(id),
          onDoubleTap: () => _openEditTeam(t),
        ),
        DataCell(
          Text(t.teamMember ?? ''),
          onTap: () => _toggleTeamSelection(id),
          onDoubleTap: () => _openEditTeam(t),
        ),
        DataCell(
          Row(
            children: [
              IconButton(
                icon: const Icon(Icons.edit, color: Colors.blue),
                onPressed: () => _openEditTeam(t),
              ),
              IconButton(
                icon: const Icon(Icons.delete, color: Colors.red),
                tooltip: 'Delete',
                onPressed: () async {
                  final confirm = await showDialog<bool>(
                    context: context,
                    builder:
                        (ctx) => AlertDialog(
                          title: const Text('Delete Team'),
                          content: Text(
                            'Are you sure you want to delete team "${t.teamName}"?',
                          ),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.of(ctx).pop(false),
                              child: const Text('Cancel'),
                            ),
                            TextButton(
                              onPressed: () => Navigator.of(ctx).pop(true),
                              child: const Text(
                                'Delete',
                                style: TextStyle(color: Colors.red),
                              ),
                            ),
                          ],
                        ),
                  );
                  if (confirm == true) {
                    await TeamService.deleteTeam(id);
                    _refreshTeams();
                  }
                },
              ),
            ],
          ),
        ),
      ],
    );
  }

  Future<void> _handleDelete() async {
    setState(() => _isDeleting = true);
    try {
      for (final id in _selectedTeamIds) {
        await TeamService.deleteTeam(id);
      }
      _selectedTeamIds.clear();
      _refreshTeams();
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Selected teams deleted')));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Delete failed: \\$e')));
      }
    } finally {
      if (mounted) setState(() => _isDeleting = false);
    }
  }

  void _deleteSelectedTeams() {
    _handleDelete();
  }

  void _editSelectedTeam() {
    // For now, do nothing or show message
    if (_selectedTeamIds.isNotEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Edit team not implemented yet')),
      );
    }
  }
}
