import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import '../models/task_model.dart';
import '../services/task_service.dart';
import '../services/auth_service.dart';

class QuickTaskDialogWidget extends StatefulWidget {
  final Task? editingTask;
  final List<String> allTeams;
  final List<String> allUsers;
  final TextEditingController projectController;
  final Set<String> selectedUsers;
  final TextEditingController taskNameController;
  final TextEditingController assetIdController;
  final TextEditingController remarksController;
  final TextEditingController effortHrsController;
  final DateTime? dateStart;
  final DateTime? dateEnd;
  final String priority;
  final bool showMoreFields;
  final VoidCallback onTaskCreated;

  const QuickTaskDialogWidget({
    super.key,
    this.editingTask,
    required this.allTeams,
    required this.allUsers,
    required this.projectController,
    required this.selectedUsers,
    required this.taskNameController,
    required this.assetIdController,
    required this.remarksController,
    required this.effortHrsController,
    this.dateStart,
    this.dateEnd,
    required this.priority,
    required this.showMoreFields,
    required this.onTaskCreated,
  });

  @override
  State<QuickTaskDialogWidget> createState() => _QuickTaskDialogWidgetState();
}

class _QuickTaskDialogWidgetState extends State<QuickTaskDialogWidget> {
  late String _selectedProject;
  late String _selectedUser;
  late String _localPriority;
  late bool _showMoreFields;
  bool _colorMode = true; // true = colorful, false = basic
  late DateTime? _localDateStart;
  late DateTime? _localDateEnd;

  String _projectSearch = '';
  String _userSearch = '';
  bool _showProjectDropdown = false;
  bool _showUserDropdown = false;
  int _projectHighlightedIndex = -1;
  int _userHighlightedIndex = -1;

  late TextEditingController _projectSearchController;
  late TextEditingController _userSearchController;
  late FocusNode _projectFocusNode;
  late FocusNode _userFocusNode;
  late FocusNode _taskNameFocusNode;
  late FocusNode _dateStartFocusNode;
  late FocusNode _dateEndFocusNode;
  late FocusNode _assetIdFocusNode;
  late FocusNode _remarksFocusNode;
  late FocusNode _effortHrsFocusNode;
  late FocusNode _createButtonFocusNode;

  @override
  void initState() {
    super.initState();
    _selectedProject = widget.projectController.text;
    _selectedUser =
        widget.selectedUsers.isNotEmpty ? widget.selectedUsers.first : '';
    _localPriority = widget.priority;
    _showMoreFields = widget.showMoreFields;
    _localDateStart = widget.dateStart;
    _localDateEnd = widget.dateEnd;

    _projectSearchController = TextEditingController();
    _userSearchController = TextEditingController();
    _projectFocusNode = FocusNode();
    _userFocusNode = FocusNode();
    _taskNameFocusNode = FocusNode();
    _dateStartFocusNode = FocusNode();
    _dateEndFocusNode = FocusNode();
    _assetIdFocusNode = FocusNode();
    _remarksFocusNode = FocusNode();
    _effortHrsFocusNode = FocusNode();
    _createButtonFocusNode = FocusNode();

    // Pre-fill search controllers from parent-supplied defaults
    if (_selectedProject.isNotEmpty) {
      _projectSearchController.text = _selectedProject;
    }
    if (_selectedUser.isNotEmpty) {
      _userSearchController.text = _selectedUser;
    }

    // Auto-select all text in the Assign To field when it gains focus
    _userFocusNode.addListener(() {
      if (_userFocusNode.hasFocus && _userSearchController.text.isNotEmpty) {
        _userSearchController.selection = TextSelection(
          baseOffset: 0,
          extentOffset: _userSearchController.text.length,
        );
      } else if (!_userFocusNode.hasFocus) {
        _normalizeUserSelection();
      }
    });

    _projectFocusNode.addListener(() {
      if (!_projectFocusNode.hasFocus) {
        _normalizeProjectSelection();
      }
    });

    // Focus project field and auto-select its text if pre-filled
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _projectFocusNode.requestFocus();
      if (_projectSearchController.text.isNotEmpty) {
        _projectSearchController.selection = TextSelection(
          baseOffset: 0,
          extentOffset: _projectSearchController.text.length,
        );
      }
    });
  }

  @override
  void dispose() {
    _projectSearchController.dispose();
    _userSearchController.dispose();
    _projectFocusNode.dispose();
    _userFocusNode.dispose();
    _taskNameFocusNode.dispose();
    _dateStartFocusNode.dispose();
    _dateEndFocusNode.dispose();
    _assetIdFocusNode.dispose();
    _remarksFocusNode.dispose();
    _effortHrsFocusNode.dispose();
    _createButtonFocusNode.dispose();
    super.dispose();
  }

  List<String> getFilteredTeams() {
    final query = _projectSearch.toLowerCase();
    if (query.isEmpty) return [];
    return widget.allTeams
        .where((team) => team.toLowerCase().contains(query))
        .toList();
  }

  List<String> getFilteredUsers() {
    final query = _userSearch.toLowerCase();
    if (query.isEmpty) return [];
    return widget.allUsers
        .where((user) => user.toLowerCase().contains(query))
        .toList();
  }

  String? _findBestMatch(String value, List<String> options) {
    final normalizedValue = value.trim().toLowerCase();
    if (normalizedValue.isEmpty) {
      return null;
    }

    for (final option in options) {
      if (option.toLowerCase() == normalizedValue) {
        return option;
      }
    }

    for (final option in options) {
      if (option.toLowerCase().startsWith(normalizedValue)) {
        return option;
      }
    }

    for (final option in options) {
      if (option.toLowerCase().contains(normalizedValue)) {
        return option;
      }
    }

    return null;
  }

  void _applyProjectSelection(String value) {
    _selectedProject = value;
    _projectSearchController.text = value;
    widget.projectController.text = value;
    _showProjectDropdown = false;
    _projectSearch = '';
    _projectHighlightedIndex = -1;
  }

  void _applyUserSelection(String value) {
    _selectedUser = value;
    _userSearchController.text = value;
    _showUserDropdown = false;
    _userSearch = '';
    _userHighlightedIndex = -1;
  }

  void _normalizeProjectSelection() {
    final fallbackProject =
        _selectedProject.isNotEmpty
            ? _selectedProject
            : (widget.allTeams.isNotEmpty ? widget.allTeams.first : '');
    final matchedProject = _findBestMatch(
      _projectSearchController.text,
      widget.allTeams,
    );
    final resolvedProject = matchedProject ?? fallbackProject;

    if (resolvedProject.isEmpty) {
      return;
    }

    setState(() {
      _applyProjectSelection(resolvedProject);
    });
  }

  void _normalizeUserSelection() {
    final fallbackUser =
        _selectedUser.isNotEmpty
            ? _selectedUser
            : (widget.allUsers.isNotEmpty ? widget.allUsers.first : '');
    final matchedUser = _findBestMatch(
      _userSearchController.text,
      widget.allUsers,
    );
    final resolvedUser = matchedUser ?? fallbackUser;

    if (resolvedUser.isEmpty) {
      return;
    }

    setState(() {
      _applyUserSelection(resolvedUser);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      clipBehavior: Clip.antiAlias,
      child: SizedBox(
        width: 520,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // ── Gradient header ──────────────────────────────────
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(20, 18, 16, 18),
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [Color(0xFF1565C0), Color(0xFF42A5F5)],
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                ),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.add_task_rounded,
                      color: Colors.white,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    widget.editingTask != null
                        ? 'Edit Task'
                        : 'Create Quick Task',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.3,
                    ),
                  ),
                  const Spacer(),
                  GestureDetector(
                    onTap: () => Navigator.pop(context),
                    child: Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.15),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: const Icon(
                        Icons.close,
                        color: Colors.white,
                        size: 18,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // ── Form content ─────────────────────────────────────
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 8),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _buildProjectField(),
                    const SizedBox(height: 12),
                    _buildMultiSelectUserField(),
                    const SizedBox(height: 12),
                    // Task Name
                    Focus(
                      onKey: (node, event) {
                        if (event.isKeyPressed(LogicalKeyboardKey.tab)) {
                          Future.microtask(
                            () => _dateStartFocusNode.requestFocus(),
                          );
                          return KeyEventResult.handled;
                        }
                        return KeyEventResult.ignored;
                      },
                      child: TextField(
                        focusNode: _taskNameFocusNode,
                        controller: widget.taskNameController,
                        decoration: InputDecoration(
                          labelText: 'Task Name',
                          prefixIcon: Icon(
                            Icons.edit_note_rounded,
                            color:
                                _colorMode
                                    ? const Color(0xFFFF8F00)
                                    : Colors.grey.shade600,
                          ),
                          labelStyle: TextStyle(
                            color:
                                _colorMode
                                    ? const Color(0xFFFF8F00)
                                    : Colors.grey.shade700,
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderSide: BorderSide(
                              color:
                                  _colorMode
                                      ? const Color(0xFFFF8F00)
                                      : Colors.grey.shade700,
                              width: 2,
                            ),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderSide: BorderSide(
                              color:
                                  _colorMode
                                      ? Colors.orange.shade200
                                      : Colors.grey.shade400,
                            ),
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                        ),
                        minLines: 2,
                        maxLines: 2,
                      ),
                    ),
                    const SizedBox(height: 12),
                    _buildDateRange(),
                    const SizedBox(height: 12),
                    _buildShowMoreToggle(),
                    if (_showMoreFields) ...[
                      const SizedBox(height: 12),
                      _buildMoreFields(),
                    ],
                    const SizedBox(height: 8),
                  ],
                ),
              ),
            ),

            // ── Divider ──────────────────────────────────────────
            const Divider(height: 1, thickness: 1),

            // ── Action row ───────────────────────────────────────
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
              child: Row(
                children: [
                  // Color Mode toggle
                  Tooltip(
                    message:
                        _colorMode
                            ? 'Switch to basic colors'
                            : 'Switch to color mode',
                    child: InkWell(
                      borderRadius: BorderRadius.circular(8),
                      onTap: () => setState(() => _colorMode = !_colorMode),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color:
                              _colorMode
                                  ? Colors.blue.shade50
                                  : Colors.grey.shade100,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color:
                                _colorMode
                                    ? Colors.blue.shade300
                                    : Colors.grey.shade300,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              _colorMode
                                  ? Icons.palette_rounded
                                  : Icons.palette_outlined,
                              size: 16,
                              color:
                                  _colorMode
                                      ? Colors.blue.shade700
                                      : Colors.grey.shade600,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              'Color Mode',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color:
                                    _colorMode
                                        ? Colors.blue.shade700
                                        : Colors.grey.shade600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const Spacer(),
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    style: TextButton.styleFrom(
                      foregroundColor: Colors.grey.shade700,
                    ),
                    child: const Text('Cancel'),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton.icon(
                    focusNode: _createButtonFocusNode,
                    onPressed: _handleCreateOrUpdate,
                    icon: const Icon(
                      Icons.check_rounded,
                      size: 16,
                      color: Colors.white,
                    ),
                    label: Text(
                      widget.editingTask != null ? 'Update' : 'Create',
                      style: const TextStyle(color: Colors.white),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF1565C0),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 10,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProjectField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Focus(
          onKey: (node, event) {
            final filteredTeams = getFilteredTeams();

            // Handle Tab key to move to next field
            if (event.isKeyPressed(LogicalKeyboardKey.tab)) {
              Future.microtask(() => _userFocusNode.requestFocus());
              return KeyEventResult.handled;
            }

            if (filteredTeams.isEmpty) return KeyEventResult.ignored;

            if (event.isKeyPressed(LogicalKeyboardKey.arrowDown)) {
              setState(() {
                _projectHighlightedIndex =
                    (_projectHighlightedIndex + 1) % filteredTeams.length;
              });
              return KeyEventResult.handled;
            } else if (event.isKeyPressed(LogicalKeyboardKey.arrowUp)) {
              setState(() {
                _projectHighlightedIndex =
                    _projectHighlightedIndex <= 0
                        ? filteredTeams.length - 1
                        : _projectHighlightedIndex - 1;
              });
              return KeyEventResult.handled;
            } else if (event.isKeyPressed(LogicalKeyboardKey.enter)) {
              if (_projectHighlightedIndex >= 0 &&
                  _projectHighlightedIndex < filteredTeams.length) {
                final selectedTeam = filteredTeams[_projectHighlightedIndex];
                setState(() {
                  _applyProjectSelection(selectedTeam);
                });
                Future.microtask(() => _userFocusNode.requestFocus());
              }
              return KeyEventResult.handled;
            }
            return KeyEventResult.ignored;
          },
          child: TextField(
            focusNode: _projectFocusNode,
            controller: _projectSearchController,
            onEditingComplete: () {
              _normalizeProjectSelection();
              _userFocusNode.requestFocus();
            },
            onChanged: (value) {
              setState(() {
                _projectSearch = value;
                _showProjectDropdown = true;
                _projectHighlightedIndex = -1;
              });
            },
            decoration: InputDecoration(
              labelText: 'Project Name',
              hintText: 'Search project',
              prefixIcon: Icon(
                Icons.folder_rounded,
                color:
                    _colorMode ? const Color(0xFF1565C0) : Colors.grey.shade600,
              ),
              labelStyle: TextStyle(
                color:
                    _colorMode ? const Color(0xFF1565C0) : Colors.grey.shade700,
              ),
              focusedBorder: OutlineInputBorder(
                borderSide: BorderSide(
                  color:
                      _colorMode
                          ? const Color(0xFF1565C0)
                          : Colors.grey.shade700,
                  width: 2,
                ),
              ),
              enabledBorder: OutlineInputBorder(
                borderSide: BorderSide(
                  color:
                      _colorMode ? Colors.blue.shade200 : Colors.grey.shade400,
                ),
              ),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 10,
              ),
            ),
          ),
        ),
        if (_showProjectDropdown && getFilteredTeams().isNotEmpty)
          Container(
            margin: const EdgeInsets.only(top: 4),
            constraints: const BoxConstraints(maxHeight: 200),
            decoration: BoxDecoration(
              border: Border.all(color: Colors.grey),
              borderRadius: BorderRadius.circular(4),
              color: Colors.white,
            ),
            child: ListView.builder(
              shrinkWrap: true,
              itemCount: getFilteredTeams().length,
              itemBuilder: (context, index) {
                final team = getFilteredTeams()[index];
                final isHighlighted = index == _projectHighlightedIndex;
                return Material(
                  color: isHighlighted ? Colors.blue.shade100 : Colors.white,
                  child: InkWell(
                    onTap: () {
                      setState(() {
                        _applyProjectSelection(team);
                      });
                      // Auto-move to next field
                      Future.microtask(() => _userFocusNode.requestFocus());
                    },
                    onHover: (hover) {
                      if (hover) {
                        setState(() => _projectHighlightedIndex = index);
                      }
                    },
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      child: Text(team),
                    ),
                  ),
                );
              },
            ),
          ),
      ],
    );
  }

  Widget _buildMultiSelectUserField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Focus(
          onKey: (node, event) {
            final filteredUsers = getFilteredUsers();

            // Handle Tab key to move to next field
            if (event.isKeyPressed(LogicalKeyboardKey.tab)) {
              Future.microtask(() => _taskNameFocusNode.requestFocus());
              return KeyEventResult.handled;
            }

            if (filteredUsers.isEmpty) return KeyEventResult.ignored;

            if (event.isKeyPressed(LogicalKeyboardKey.arrowDown)) {
              setState(() {
                _userHighlightedIndex =
                    (_userHighlightedIndex + 1) % filteredUsers.length;
              });
              return KeyEventResult.handled;
            } else if (event.isKeyPressed(LogicalKeyboardKey.arrowUp)) {
              setState(() {
                _userHighlightedIndex =
                    _userHighlightedIndex <= 0
                        ? filteredUsers.length - 1
                        : _userHighlightedIndex - 1;
              });
              return KeyEventResult.handled;
            } else if (event.isKeyPressed(LogicalKeyboardKey.enter)) {
              if (_userHighlightedIndex >= 0 &&
                  _userHighlightedIndex < filteredUsers.length) {
                final selectedUser = filteredUsers[_userHighlightedIndex];
                setState(() {
                  _applyUserSelection(selectedUser);
                });
                Future.microtask(() => _taskNameFocusNode.requestFocus());
              }
              return KeyEventResult.handled;
            }
            return KeyEventResult.ignored;
          },
          child: TextField(
            focusNode: _userFocusNode,
            controller: _userSearchController,
            onEditingComplete: () {
              _normalizeUserSelection();
              _taskNameFocusNode.requestFocus();
            },
            onChanged: (value) {
              setState(() {
                _userSearch = value;
                _showUserDropdown = true;
                _userHighlightedIndex = -1;
              });
            },
            decoration: InputDecoration(
              labelText: 'Assign To',
              hintText: 'Search user',
              prefixIcon: Icon(
                Icons.person_rounded,
                color:
                    _colorMode ? const Color(0xFF2E7D32) : Colors.grey.shade600,
              ),
              labelStyle: TextStyle(
                color:
                    _colorMode ? const Color(0xFF2E7D32) : Colors.grey.shade700,
              ),
              focusedBorder: OutlineInputBorder(
                borderSide: BorderSide(
                  color:
                      _colorMode
                          ? const Color(0xFF2E7D32)
                          : Colors.grey.shade700,
                  width: 2,
                ),
              ),
              enabledBorder: OutlineInputBorder(
                borderSide: BorderSide(
                  color:
                      _colorMode ? Colors.green.shade200 : Colors.grey.shade400,
                ),
              ),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 10,
              ),
            ),
          ),
        ),
        if (_showUserDropdown && getFilteredUsers().isNotEmpty)
          Container(
            margin: const EdgeInsets.only(top: 4),
            constraints: const BoxConstraints(maxHeight: 200),
            decoration: BoxDecoration(
              border: Border.all(color: Colors.grey),
              borderRadius: BorderRadius.circular(4),
              color: Colors.white,
            ),
            child: ListView.builder(
              shrinkWrap: true,
              itemCount: getFilteredUsers().length,
              itemBuilder: (context, index) {
                final user = getFilteredUsers()[index];
                final isHighlighted = index == _userHighlightedIndex;
                return Material(
                  color: isHighlighted ? Colors.blue.shade100 : Colors.white,
                  child: InkWell(
                    onTap: () {
                      setState(() {
                        _applyUserSelection(user);
                      });
                      // Auto-move to next field
                      Future.microtask(() => _taskNameFocusNode.requestFocus());
                    },
                    onHover: (hover) {
                      if (hover) {
                        setState(() => _userHighlightedIndex = index);
                      }
                    },
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      child: Text(user),
                    ),
                  ),
                );
              },
            ),
          ),
      ],
    );
  }

  Widget _buildDateRange() {
    return Row(
      children: [
        Expanded(
          child: Focus(
            onKey: (node, event) {
              if (event.isKeyPressed(LogicalKeyboardKey.tab)) {
                Future.microtask(() => _dateEndFocusNode.requestFocus());
                return KeyEventResult.handled;
              }
              return KeyEventResult.ignored;
            },
            child: GestureDetector(
              onTap: () async {
                final picked = await showDatePicker(
                  context: context,
                  initialDate: _localDateStart ?? DateTime.now(),
                  firstDate: DateTime(2020),
                  lastDate: DateTime(2100),
                );
                if (picked != null) {
                  setState(() => _localDateStart = picked);
                }
              },
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  border: Border.all(
                    color:
                        _colorMode
                            ? Colors.purple.shade200
                            : Colors.grey.shade300,
                  ),
                  borderRadius: BorderRadius.circular(4),
                  color: _colorMode ? Colors.purple.shade50 : Colors.white,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Start',
                          style: TextStyle(
                            fontSize: 10,
                            color:
                                _colorMode
                                    ? Colors.purple.shade400
                                    : Colors.grey.shade600,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Text(
                          _localDateStart != null
                              ? _localDateStart.toString().split(' ')[0]
                              : 'Pick date',
                          style: TextStyle(
                            color:
                                _localDateStart != null
                                    ? (_colorMode
                                        ? Colors.purple.shade900
                                        : Colors.grey.shade800)
                                    : Colors.grey.shade400,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                    Icon(
                      Icons.calendar_month_rounded,
                      size: 18,
                      color:
                          _colorMode
                              ? Colors.purple.shade400
                              : Colors.grey.shade600,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Focus(
            onKey: (node, event) {
              if (event.isKeyPressed(LogicalKeyboardKey.tab)) {
                Future.microtask(
                  () =>
                      _showMoreFields
                          ? _assetIdFocusNode.requestFocus()
                          : _remarksFocusNode.requestFocus(),
                );
                return KeyEventResult.handled;
              }
              return KeyEventResult.ignored;
            },
            child: GestureDetector(
              onTap: () async {
                final picked = await showDatePicker(
                  context: context,
                  initialDate:
                      _localDateEnd ??
                      DateTime.now().add(const Duration(days: 3)),
                  firstDate: DateTime(2020),
                  lastDate: DateTime(2100),
                );
                if (picked != null) {
                  setState(() => _localDateEnd = picked);
                }
              },
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  border: Border.all(
                    color:
                        _colorMode
                            ? Colors.deepPurple.shade200
                            : Colors.grey.shade300,
                  ),
                  borderRadius: BorderRadius.circular(4),
                  color: _colorMode ? Colors.deepPurple.shade50 : Colors.white,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'End',
                          style: TextStyle(
                            fontSize: 10,
                            color:
                                _colorMode
                                    ? Colors.deepPurple.shade400
                                    : Colors.grey.shade600,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Text(
                          _localDateEnd != null
                              ? _localDateEnd.toString().split(' ')[0]
                              : 'Pick date',
                          style: TextStyle(
                            color:
                                _localDateEnd != null
                                    ? (_colorMode
                                        ? Colors.deepPurple.shade900
                                        : Colors.grey.shade800)
                                    : Colors.grey.shade400,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                    Icon(
                      Icons.event_rounded,
                      size: 18,
                      color:
                          _colorMode
                              ? Colors.deepPurple.shade400
                              : Colors.grey.shade600,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildShowMoreToggle() {
    return GestureDetector(
      onTap: () => setState(() => _showMoreFields = !_showMoreFields),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          children: [
            Icon(
              _showMoreFields ? Icons.expand_less : Icons.expand_more,
              color: Colors.blue,
              size: 20,
            ),
            const SizedBox(width: 8),
            Text(
              _showMoreFields ? 'Hide more fields' : 'Show more fields',
              style: const TextStyle(
                color: Colors.blue,
                fontWeight: FontWeight.w600,
                fontSize: 14,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMoreFields() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.grey[100],
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.grey[300]!),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Focus(
                  onKey: (node, event) {
                    if (event.isKeyPressed(LogicalKeyboardKey.tab)) {
                      Future.microtask(() => _effortHrsFocusNode.requestFocus());
                      return KeyEventResult.handled;
                    }
                    return KeyEventResult.ignored;
                  },
                  child: TextField(
                    focusNode: _assetIdFocusNode,
                    controller: widget.assetIdController,
                    decoration: InputDecoration(
                      labelText: 'Asset ID',
                      border: const OutlineInputBorder(),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Focus(
                  onKey: (node, event) {
                    if (event.isKeyPressed(LogicalKeyboardKey.tab)) {
                      Future.microtask(() => _remarksFocusNode.requestFocus());
                      return KeyEventResult.handled;
                    }
                    return KeyEventResult.ignored;
                  },
                  child: TextField(
                    focusNode: _effortHrsFocusNode,
                    controller: widget.effortHrsController,
                    decoration: InputDecoration(
                      labelText: 'Effort Hours',
                      border: const OutlineInputBorder(),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                    ),
                    keyboardType: TextInputType.number,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Priority',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 8),
              Wrap(spacing: 8, children: _buildPriorityChips()),
            ],
          ),
          const SizedBox(height: 10),
          Focus(
            onKey: (node, event) {
              if (event.isKeyPressed(LogicalKeyboardKey.tab)) {
                Future.microtask(() => _createButtonFocusNode.requestFocus());
                return KeyEventResult.handled;
              }
              return KeyEventResult.ignored;
            },
            child: TextField(
              focusNode: _remarksFocusNode,
              controller: widget.remarksController,
              decoration: InputDecoration(
                labelText: 'Remarks',
                border: const OutlineInputBorder(),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
              ),
              minLines: 2,
              maxLines: 2,
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _buildPriorityChips() {
    const priorities = ['Low', 'Medium', 'High', 'Critical'];
    final colors =
        _colorMode
            ? [Colors.green, Colors.blue, Colors.orange, Colors.red]
            : [
              Colors.blueGrey,
              Colors.blueGrey,
              Colors.blueGrey,
              Colors.blueGrey,
            ];
    final chips = <Widget>[];
    for (var i = 0; i < priorities.length; i++) {
      final p = priorities[i];
      final c = colors[i];
      final selected = _localPriority == p;
      chips.add(
        FilterChip(
          label: Text(
            p,
            style: TextStyle(
              color: selected ? Colors.white : c.shade700,
              fontWeight: FontWeight.w600,
              fontSize: 12,
            ),
          ),
          selected: selected,
          onSelected: (_) => setState(() => _localPriority = p),
          backgroundColor: c.shade50,
          selectedColor: c.shade500,
          checkmarkColor: Colors.white,
          side: BorderSide(color: selected ? c.shade500 : c.shade200),
          padding: const EdgeInsets.symmetric(horizontal: 6),
        ),
      );
    }
    return chips;
  }

  // Fetch the role of a user in a specific team from the teams table
  Future<String?> _getUserRoleInTeam(String username, String teamName) async {
    try {
      final url = Uri.parse(
        'http://apiknmam.kripalunidhi.org/api/teams?team_name=${Uri.encodeComponent(teamName)}&team_member=${Uri.encodeComponent(username)}',
      );
      final response = await http
          .get(url)
          .timeout(
            const Duration(seconds: 5),
            onTimeout: () => throw 'Request timeout',
          );

      if (response.statusCode == 200) {
        final json = jsonDecode(response.body);
        final data = json['data'] as List<dynamic>?;
        if (data != null && data.isNotEmpty) {
          return data.first['team_role']?.toString();
        }
      }
      return null;
    } catch (e) {
      debugPrint('Error fetching user role: $e');
      return null;
    }
  }

  Future<void> _handleCreateOrUpdate() async {
    _normalizeProjectSelection();
    _normalizeUserSelection();

    // Fetch user's role in the selected team
    final userRole = await _getUserRoleInTeam(_selectedUser, _selectedProject);

    if (!mounted) return;

    // Validate required fields
    if (_selectedProject.isEmpty ||
        _selectedUser.isEmpty ||
        widget.taskNameController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please fill all required fields'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    try {
      if (widget.editingTask != null) {
        final updatedTask = widget.editingTask!.copyWith(
          project: _selectedProject,
          userName: _selectedUser,
          taskName: widget.taskNameController.text,
          assetId: widget.assetIdController.text,
          remarks: widget.remarksController.text,
          priority: _localPriority,
          dateStart: _localDateStart,
          dateEnd: _localDateEnd,
          effortHrs:
              widget.effortHrsController.text.isNotEmpty
                  ? double.parse(widget.effortHrsController.text)
                  : null,
          role: userRole,
          updatedAt: DateTime.now(),
        );
        await TaskService.updateTask(widget.editingTask!.id!, updatedTask);
        if (mounted) {
          Navigator.pop(context);
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Task updated successfully ✓'),
              backgroundColor: Colors.green,
            ),
          );
          widget.onTaskCreated();
        }
      } else {
        final newTask = Task(
          id: null,
          project: _selectedProject,
          userName: _selectedUser,
          taskName: widget.taskNameController.text,
          assetId: widget.assetIdController.text,
          remarks: widget.remarksController.text,
          priority: _localPriority,
          dateStart: _localDateStart,
          dateEnd: _localDateEnd,
          effortHrs:
              widget.effortHrsController.text.isNotEmpty
                  ? double.parse(widget.effortHrsController.text)
                  : null,
          statusProgress: 'Not Started',
          createdAt: DateTime.now(),
          createdBy: AuthService.currentUsername,
          role: userRole,
          updatedAt: DateTime.now(),
        );
        await TaskService.createTask(newTask);
        if (mounted) {
          Navigator.pop(context);
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Task created successfully ✓'),
              backgroundColor: Colors.green,
            ),
          );
          widget.onTaskCreated();
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }
}
