import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
// import 'package:desktop_drop/desktop_drop.dart'; // Not supported on Windows
import 'dart:convert';
import 'dart:io';
import '../services/todo_service.dart';
import '../services/notification_service.dart';
import '../services/auth_service.dart';

class ToDoListScreen extends StatefulWidget {
  const ToDoListScreen({super.key});

  @override
  State<ToDoListScreen> createState() => _ToDoListScreenState();
}

class _ToDoListScreenState extends State<ToDoListScreen>
    with WidgetsBindingObserver {
  // State variables
  List<TodoItem> _toDoList = [];
  DateTime _selectedDate = DateTime.now();
  TimeOfDay _selectedTime = TimeOfDay.now();
  int? _editingTodoId;
  String _sortBy = 'date';
  bool _selectionMode = false;
  final Set<int> _selectedTodoIds = {};
  final Map<int, TextEditingController> _editControllers = {};
  final Map<int, TextEditingController> _editForControllers = {};
  String _searchText = '';
  late TextEditingController _searchController;
  late TodoService _todoService;
  late NotificationService _notificationService;
  bool _isLoading = false;
  final bool _isDragging = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _searchController = TextEditingController();
    _todoService = TodoService();
    _notificationService = NotificationService();
    _notificationService.initialize();
    _fetchTodosFromBackend();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _searchController.dispose();
    _disposeAllControllers();
    super.dispose();
  }

  void _disposeAllControllers() {
    for (var controller in _editControllers.values) {
      controller.dispose();
    }
    for (var controller in _editForControllers.values) {
      controller.dispose();
    }
    _editControllers.clear();
    _editForControllers.clear();
  }

  void _initControllers(TodoItem todo) {
    if (todo.todoId == null) return;
    if (!_editControllers.containsKey(todo.todoId)) {
      _editControllers[todo.todoId!] = TextEditingController(
        text: todo.todoTopic,
      );
    }
    if (!_editForControllers.containsKey(todo.todoId)) {
      _editForControllers[todo.todoId!] = TextEditingController(
        text: todo.todoFor ?? '',
      );
    }
  }

  Future<void> _fetchTodosFromBackend() async {
    if (!mounted) return;
    setState(() => _isLoading = true);
    try {
      final todos = await _todoService.fetchTodos();
      if (mounted) {
        setState(() {
          _toDoList = todos;
          _isLoading = false;
        });
      }
    } catch (e) {
      debugPrint('❌ Error fetching todos: $e');
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error loading todos: $e')));
      }
    }
  }

  void _addToDo() {
    final userId =
        int.tryParse(AuthService.currentUser?['userid']?.toString() ?? '') ?? 0;
    final newTodo = TodoItem(
      todoId: DateTime.now().millisecondsSinceEpoch * -1,
      userId: userId,
      todoTopic: '',
      todoFor: '',
      scheduledAt: DateTime(
        _selectedDate.year,
        _selectedDate.month,
        _selectedDate.day,
        _selectedTime.hour,
        _selectedTime.minute,
      ),
      status: 'pending',
      notificationSent: false,
      completedAt: null,
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );

    setState(() {
      _toDoList.insert(0, newTodo);
      _editingTodoId = newTodo.todoId;
      _initControllers(newTodo);
    });
  }

  Future<void> _selectDate(BuildContext context) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
    );
    if (picked != null && mounted) {
      setState(() => _selectedDate = picked);
    }
  }

  Future<void> _selectTime(BuildContext context) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _selectedTime,
    );
    if (picked != null && mounted) {
      setState(() => _selectedTime = picked);
    }
  }

  List<TodoItem> _getSortedTodos() {
    List<TodoItem> filtered =
        _toDoList
            .where(
              (todo) =>
                  todo.todoTopic.toLowerCase().contains(_searchText) ||
                  (todo.todoFor?.toLowerCase().contains(_searchText) ?? false),
            )
            .toList();

    switch (_sortBy) {
      case 'for':
        filtered.sort((a, b) => (a.todoFor ?? '').compareTo(b.todoFor ?? ''));
        break;
      case 'topic':
        filtered.sort((a, b) => a.todoTopic.compareTo(b.todoTopic));
        break;
      case 'date':
      default:
        filtered.sort((a, b) => b.scheduledAt.compareTo(a.scheduledAt));
    }

    return filtered;
  }

  void _scheduleNotification(TodoItem todo) {
    final now = DateTime.now();
    final scheduledTime = todo.scheduledAt;

    if (scheduledTime.isAfter(now)) {
      // Notification scheduling (temporarily disabled pending backend setup)
      debugPrint('Notification scheduled for: ${todo.todoTopic}');
    }
  }

  Future<void> _markCompleted(TodoItem todo) async {
    try {
      final updated = TodoItem(
        todoId: todo.todoId,
        userId: todo.userId,
        todoTopic: todo.todoTopic,
        todoFor: todo.todoFor,
        scheduledAt: todo.scheduledAt,
        status: 'completed',
        notificationSent: todo.notificationSent,
        completedAt: DateTime.now(),
        createdAt: todo.createdAt,
        updatedAt: DateTime.now(),
      );

      final result = await _todoService.updateTodo(
        todoId: todo.todoId!,
        status: 'completed',
        completedAt: DateTime.now(),
      );
      if (result != null && mounted) {
        setState(() {
          final index = _toDoList.indexWhere((t) => t.todoId == todo.todoId);
          if (index != -1) {
            _toDoList[index] = updated;
          }
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('✅ Todo marked as complete')),
        );
      }
    } catch (e) {
      debugPrint('❌ Error marking todo complete: $e');
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    }
  }

  Future<void> _deleteToDo(TodoItem todo) async {
    try {
      if (todo.todoId! < 0) {
        // Not yet saved - just remove from local list
        setState(() {
          _toDoList.removeWhere((t) => t.todoId == todo.todoId);
          _editingTodoId = null;
        });
        _editControllers.remove(todo.todoId);
        _editForControllers.remove(todo.todoId);
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Sticky note discarded')));
      } else {
        // Delete from backend
        final success = await _todoService.deleteTodo(todo.todoId!);
        if (success && mounted) {
          setState(() {
            _toDoList.removeWhere((t) => t.todoId == todo.todoId);
          });
          _editControllers.remove(todo.todoId);
          _editForControllers.remove(todo.todoId);
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('✅ Sticky note deleted')),
          );
        }
      }
    } catch (e) {
      debugPrint('❌ Error deleting todo: $e');
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error deleting: $e')));
      }
    }
  }

  Future<void> _deleteMultipleTodos(List<int> todoIds) async {
    try {
      int successCount = 0;
      for (final id in todoIds) {
        if (id < 0) {
          // Local todo - just remove
          setState(() {
            _toDoList.removeWhere((t) => t.todoId == id);
          });
          successCount++;
        } else {
          // Delete from backend
          final success = await _todoService.deleteTodo(id);
          if (success) {
            setState(() {
              _toDoList.removeWhere((t) => t.todoId == id);
            });
            successCount++;
          }
        }
        _editControllers.remove(id);
        _editForControllers.remove(id);
      }

      setState(() {
        _selectionMode = false;
        _selectedTodoIds.clear();
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('✅ Deleted $successCount todo(s)')),
        );
      }
    } catch (e) {
      debugPrint('❌ Error deleting multiple todos: $e');
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    }
  }

  Future<void> _saveToDo(TodoItem todo) async {
    final updatedTopic = (_editControllers[todo.todoId]?.text ?? '').trim();
    final updatedFor = (_editForControllers[todo.todoId]?.text ?? '').trim();

    if (updatedTopic.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter note content')),
      );
      return;
    }

    try {
      final updatedDateTime = DateTime(
        _selectedDate.year,
        _selectedDate.month,
        _selectedDate.day,
        _selectedTime.hour,
        _selectedTime.minute,
      );

      if (todo.todoId! < 0) {
        // New todo - create on backend
        final created = await _todoService.createTodo(
          todoTopic: updatedTopic,
          todoFor: updatedFor.isEmpty ? null : updatedFor,
          scheduledAt: updatedDateTime,
        );

        if (created != null && mounted) {
          setState(() {
            final index = _toDoList.indexWhere((t) => t.todoId == todo.todoId);
            if (index != -1) {
              _toDoList[index] = created;
            }
            _editingTodoId = null;
            _selectedDate = DateTime.now();
            _selectedTime = TimeOfDay.now();
          });
          _scheduleNotification(created);
          debugPrint('✅ Todo created: $updatedTopic');
        }
      } else {
        // Update existing todo
        final updated = TodoItem(
          todoId: todo.todoId,
          userId: todo.userId,
          todoTopic: updatedTopic,
          todoFor: updatedFor.isEmpty ? null : updatedFor,
          scheduledAt: updatedDateTime,
          status: todo.status,
          notificationSent: todo.notificationSent,
          completedAt: todo.completedAt,
          createdAt: todo.createdAt,
          updatedAt: DateTime.now(),
        );

        final success = await _todoService.updateTodo(
          todoId: todo.todoId!,
          todoTopic: updatedTopic,
          todoFor: updatedFor.isEmpty ? null : updatedFor,
          scheduledAt: updatedDateTime,
        );
        if (success != null && mounted) {
          setState(() {
            final index = _toDoList.indexWhere((t) => t.todoId == todo.todoId);
            if (index != -1) {
              _toDoList[index] = updated;
            }
            _editingTodoId = null;
            _selectedDate = DateTime.now();
            _selectedTime = TimeOfDay.now();
          });
        }
        debugPrint('✅ Todo saved: $updatedTopic');
      }
    } catch (e) {
      debugPrint('❌ Error saving todo: $e');
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error saving: $e')));
      }
    }
  }

  // Read file content with multiple encoding fallbacks
  Future<String?> _readFileContent(String filePath) async {
    try {
      final file = File(filePath);
      debugPrint('📂 Reading file: $filePath');

      if (!await file.exists()) {
        debugPrint('❌ File not found: $filePath');
        if (mounted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(const SnackBar(content: Text('File not found')));
        }
        return null;
      }

      final bytes = await file.readAsBytes();
      debugPrint('📦 File size: ${bytes.length} bytes');

      // Try UTF-8 with allowMalformed first (most common)
      try {
        final content = utf8.decode(bytes, allowMalformed: true);
        debugPrint(
          '✅ File read successfully (UTF-8): ${content.length} characters',
        );
        return content;
      } catch (e1) {
        debugPrint('⚠️ UTF-8 decoding failed: $e1');
      }

      // Try Latin-1 (ISO-8859-1) - handles most Western European text
      try {
        final content = latin1.decode(bytes);
        debugPrint(
          '✅ File read successfully (Latin-1): ${content.length} characters',
        );
        return content;
      } catch (e2) {
        debugPrint('⚠️ Latin-1 decoding failed: $e2');
      }

      // Try Windows-1252 (common for Windows files)
      try {
        const win1252Codec = Latin1Codec();
        final content = win1252Codec.decode(bytes);
        debugPrint(
          '✅ File read successfully (Windows-1252): ${content.length} characters',
        );
        return content;
      } catch (e3) {
        debugPrint('⚠️ Windows-1252 decoding failed: $e3');
      }

      // Last resort: try ASCII
      try {
        final content = ascii.decode(bytes);
        debugPrint(
          '✅ File read successfully (ASCII): ${content.length} characters',
        );
        return content;
      } catch (e4) {
        debugPrint('⚠️ ASCII decoding failed: $e4');
        throw Exception(
          'Unable to decode file. Tried: UTF-8, Latin-1, Windows-1252, ASCII. File may be in unsupported encoding.',
        );
      }
    } catch (e) {
      final errorMsg = e.toString();
      debugPrint('❌ Error reading file: $errorMsg');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: ${e.toString().substring(0, 50)}...'),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 4),
          ),
        );
      }
      return null;
    }
  }

  // Ask user if they want to split long text
  // Note: No character limit - all text is supported via LONGTEXT database field
  Future<bool> _askSplitLongText(String text) async {
    // Always keep as one note - no splitting needed since backend supports full text
    return false;
  }

  // Create todos from file content
  Future<void> _createTodosFromFile(String filePath) async {
    debugPrint('📁 Starting file processing: $filePath');

    final content = await _readFileContent(filePath);
    if (content == null || content.isEmpty) {
      debugPrint('❌ File is empty or could not be read: $filePath');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('File is empty or could not be read')),
        );
      }
      return;
    }

    debugPrint('📄 File content length: ${content.length} characters');

    final shouldSplit = await _askSplitLongText(content);
    List<String> todoTopics = [];

    if (shouldSplit) {
      // Split by paragraphs (double newline or single long paragraph)
      todoTopics =
          content
              .split(RegExp(r'\n\n+|\n(?=\s*[A-Z])'))
              .map((p) => p.trim())
              .where((p) => p.isNotEmpty)
              .toList();
      debugPrint('📑 Split into ${todoTopics.length} topics');
    } else {
      todoTopics = [content.trim()];
      debugPrint('📝 Keeping as single topic');
    }

    // Create todos for each topic
    int createdCount = 0;
    int failedCount = 0;

    for (String topic in todoTopics) {
      if (topic.isEmpty) continue;

      try {
        debugPrint(
          '🔄 Creating todo with topic: "${topic.length > 50 ? topic.substring(0, 50) : topic}"',
        );

        final newTodo = await _todoService.createTodo(
          todoTopic: topic,
          scheduledAt: DateTime.now(),
        );

        if (newTodo != null) {
          debugPrint('✅ Todo created successfully: ID=${newTodo.todoId}');
          setState(() {
            _toDoList.insert(0, newTodo);
          });
          createdCount++;
          _scheduleNotification(newTodo);
        } else {
          debugPrint('❌ API returned null for todo creation');
          failedCount++;
        }
      } catch (e) {
        debugPrint('❌ Error creating todo: $e');
        failedCount++;
      }
    }

    if (mounted) {
      if (createdCount > 0) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('✅ Created $createdCount todo(s) from file'),
            backgroundColor: Colors.green,
          ),
        );
        debugPrint(
          '✅ File processing complete: $createdCount created, $failedCount failed',
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              '❌ Failed to create todos from file ($failedCount errors)',
            ),
            backgroundColor: Colors.red,
          ),
        );
        debugPrint('❌ File processing failed: 0 created, $failedCount failed');
      }
    }
  }

  // File picker functionality disabled - file_picker package removed for Android compatibility
  // Future<void> _pickFileAndCreateTodo() async { ... }

  // Show expanded view of sticky note
  void _showExpandedView(TodoItem todo) {
    showDialog(
      context: context,
      builder:
          (BuildContext context) => Dialog(
            insetPadding: const EdgeInsets.all(20),
            child: Container(
              decoration: BoxDecoration(
                color:
                    todo.status == 'completed'
                        ? Colors.grey[100]
                        : Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.grey[300]!, width: 1),
              ),
              child: Column(
                children: [
                  // Header
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.blue[50],
                      borderRadius: const BorderRadius.only(
                        topLeft: Radius.circular(12),
                        topRight: Radius.circular(12),
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Topic: ${todo.todoFor ?? "Not assigned"}',
                                style: TextStyle(
                                  fontSize: 13,
                                  color: Colors.grey[600],
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                DateFormat(
                                  'MMMM dd, yyyy  hh:mm a',
                                ).format(todo.scheduledAt),
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.grey[500],
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close),
                          onPressed: () => Navigator.pop(context),
                        ),
                      ],
                    ),
                  ),
                  // Content
                  Expanded(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.all(20),
                      child: Text(
                        todo.todoTopic,
                        style: TextStyle(
                          fontSize: 16,
                          height: 1.6,
                          color: Colors.black87,
                          fontWeight: FontWeight.bold,
                          decoration:
                              todo.status == 'completed'
                                  ? TextDecoration.lineThrough
                                  : TextDecoration.none,
                        ),
                      ),
                    ),
                  ),
                  // Footer with actions
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      border: Border(top: BorderSide(color: Colors.grey[300]!)),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        if (todo.status != 'completed')
                          ElevatedButton.icon(
                            icon: const Icon(Icons.check, size: 16),
                            label: const Text('Mark Complete'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.green,
                            ),
                            onPressed: () {
                              Navigator.pop(context);
                              _markCompleted(todo);
                            },
                          ),
                        const SizedBox(width: 8),
                        ElevatedButton.icon(
                          icon: const Icon(Icons.delete, size: 16),
                          label: const Text('Delete'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.red,
                          ),
                          onPressed: () {
                            Navigator.pop(context);
                            _deleteToDo(todo);
                          },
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Todo-Notes'),
        elevation: 0,
        actions: [
          // Sort Dropdown
          if (_toDoList.isNotEmpty)
            PopupMenuButton<String>(
              onSelected: (String value) {
                setState(() => _sortBy = value);
              },
              itemBuilder:
                  (BuildContext context) => [
                    _buildSortMenuItem('date', 'Date', Icons.calendar_today),
                    _buildSortMenuItem('for', 'Topic', Icons.person),
                    _buildSortMenuItem('topic', 'Content', Icons.subject),
                  ],
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Center(
                  child: Tooltip(
                    message: 'Sort by: ${_getSortLabel(_sortBy)}',
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.sort, size: 20),
                        const SizedBox(width: 4),
                        Text(
                          _getSortLabel(_sortBy).split(' ').last,
                          style: const TextStyle(fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          // Selection Mode Toggle
          if (_toDoList.isNotEmpty)
            Tooltip(
              message:
                  _selectionMode
                      ? 'Exit selection mode'
                      : 'Select multiple notes to delete',
              child: IconButton(
                icon: Icon(
                  _selectionMode ? Icons.cancel : Icons.check_circle_outline,
                  color: _selectionMode ? Colors.orange : null,
                ),
                onPressed: () {
                  setState(() {
                    _selectionMode = !_selectionMode;
                    if (!_selectionMode) {
                      _selectedTodoIds.clear();
                    }
                  });
                },
              ),
            ),
          // Selective Delete Button (show only in selection mode)
          if (_selectionMode && _selectedTodoIds.isNotEmpty)
            Tooltip(
              message: 'Delete ${_selectedTodoIds.length} selected note(s)',
              child: IconButton(
                icon: const Icon(Icons.delete_sweep, color: Colors.red),
                onPressed: () {
                  showDialog(
                    context: context,
                    builder:
                        (context) => AlertDialog(
                          title: const Text('Delete Multiple Notes'),
                          content: Text(
                            'Delete ${_selectedTodoIds.length} selected note(s)?',
                          ),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.pop(context),
                              child: const Text('Cancel'),
                            ),
                            TextButton(
                              onPressed: () {
                                _deleteMultipleTodos(_selectedTodoIds.toList());
                                Navigator.pop(context);
                              },
                              child: const Text(
                                'Delete All',
                                style: TextStyle(color: Colors.red),
                              ),
                            ),
                          ],
                        ),
                  );
                },
              ),
            ),
          // Sync Button
          IconButton(
            icon: const Icon(Icons.sync),
            onPressed: _fetchTodosFromBackend,
            tooltip: 'Sync with backend',
          ),
        ],
      ),
      body:
          _isLoading
              ? const Center(child: CircularProgressIndicator())
              : Container(
                color: Colors.transparent,
                child: Column(
                  children: [
                    // Compact Date/Time Picker Bar
                    Container(
                      color: Colors.blue.shade50,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                      child: Row(
                        children: [
                          // Create Note Button - Bright Green
                          Tooltip(
                            message: 'Create new sticky note',
                            child: ElevatedButton.icon(
                              onPressed: _addToDo,
                              icon: const Icon(Icons.add_circle, size: 18),
                              label: const Text('Create Note'),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.green.shade400,
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 8,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(6),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 16),
                          // Date picker
                          GestureDetector(
                            onTap: () => _selectDate(context),
                            child: Container(
                              decoration: BoxDecoration(
                                border: Border.all(color: Colors.grey),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 8,
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(
                                    Icons.calendar_today,
                                    size: 16,
                                    color: Colors.blue,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    DateFormat('MM/dd').format(_selectedDate),
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          // Time picker
                          GestureDetector(
                            onTap: () => _selectTime(context),
                            child: Container(
                              decoration: BoxDecoration(
                                border: Border.all(color: Colors.grey),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 8,
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(
                                    Icons.access_time,
                                    size: 16,
                                    color: Colors.orange,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    _selectedTime.format(context),
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(width: 16),
                          // Search Box
                          Expanded(
                            child: TextField(
                              controller: _searchController,
                              decoration: InputDecoration(
                                hintText: 'Search sticky notes...',
                                prefixIcon: const Icon(Icons.search, size: 18),
                                suffixIcon:
                                    _searchText.isNotEmpty
                                        ? IconButton(
                                          icon: const Icon(
                                            Icons.clear,
                                            size: 18,
                                          ),
                                          onPressed: () {
                                            _searchController.clear();
                                            setState(() => _searchText = '');
                                          },
                                        )
                                        : null,
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 6,
                                ),
                              ),
                              style: const TextStyle(fontSize: 12),
                              onChanged: (value) {
                                setState(
                                  () => _searchText = value.toLowerCase(),
                                );
                              },
                            ),
                          ),
                        ],
                      ),
                    ),

                    // To-Do List
                    Expanded(
                      child:
                          _toDoList.isEmpty
                              ? Center(
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(
                                      Icons.checklist,
                                      size: 64,
                                      color: Colors.grey[300],
                                    ),
                                    const SizedBox(height: 16),
                                    Text(
                                      'No todo-notes yet',
                                      style: TextStyle(
                                        fontSize: 18,
                                        color: Colors.grey[500],
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      'Add one to get started or drag files here!',
                                      style: TextStyle(
                                        fontSize: 14,
                                        color: Colors.grey[400],
                                      ),
                                    ),
                                  ],
                                ),
                              )
                              : _getSortedTodos().isEmpty
                              ? Center(
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(
                                      Icons.search,
                                      size: 64,
                                      color: Colors.grey[300],
                                    ),
                                    const SizedBox(height: 16),
                                    Text(
                                      'No results found',
                                      style: TextStyle(
                                        fontSize: 18,
                                        color: Colors.grey[500],
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      'No sticky notes match "$_searchText"',
                                      style: TextStyle(
                                        fontSize: 14,
                                        color: Colors.grey[400],
                                      ),
                                    ),
                                  ],
                                ),
                              )
                              : _buildStickyNotesView(),
                    ),
                  ],
                ),
              ),
    );
  }

  PopupMenuItem<String> _buildSortMenuItem(
    String value,
    String label,
    IconData icon,
  ) {
    final isActive = _sortBy == value;
    return PopupMenuItem<String>(
      value: value,
      child: Row(
        children: [
          Checkbox(
            value: isActive,
            onChanged: (bool? checked) {
              Navigator.pop(context);
              setState(() => _sortBy = value);
            },
          ),
          const SizedBox(width: 8),
          Icon(icon, size: 16, color: Colors.grey[700]),
          const SizedBox(width: 8),
          Text(label),
        ],
      ),
    );
  }

  String _getSortLabel(String sortBy) {
    switch (sortBy) {
      case 'for':
        return 'By Topic';
      case 'topic':
        return 'By Content';
      case 'date':
      default:
        return 'By Date';
    }
  }

  Widget _buildStickyNotesView() {
    final sortedTodos = _getSortedTodos();
    return GridView.builder(
      padding: const EdgeInsets.all(16),
      gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
        maxCrossAxisExtent: 300,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        mainAxisExtent: 280,
      ),
      itemCount: sortedTodos.length,
      itemBuilder: (context, index) {
        final todo = sortedTodos[index];
        final isEditing = _editingTodoId == todo.todoId;
        final isCompleted = todo.status == 'completed';

        // If currently editing (newly created), use bright orange. Otherwise alternate slightly chromatic colors
        Color bgColor;
        if (isEditing) {
          bgColor = const Color(
            0xFFFFBE40,
          ); // Bright orange for editing/newly created - more visible
        } else {
          bgColor =
              (index % 2 == 0)
                  ? const Color(0xFFFFFCE0) // Slightly chromatic yellow
                  : const Color(0xFFDCEAF5); // Slightly chromatic blue
        }

        return _buildStickyNote(todo, isEditing, isCompleted, bgColor);
      },
    );
  }

  Widget _buildStickyNote(
    TodoItem todo,
    bool isEditing,
    bool isCompleted,
    Color bgColor,
  ) {
    _initControllers(todo);

    // Build the sticky note card
    Widget card = Container(
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: isEditing ? Colors.deepOrange : Colors.grey.shade300,
          width: isEditing ? 3 : 1,
        ),
        boxShadow: [
          if (isEditing)
            BoxShadow(
              color: Colors.orange.withValues(alpha: 0.4),
              blurRadius: 8,
              offset: const Offset(0, 3),
              spreadRadius: 1,
            )
          else
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.1),
              blurRadius: 4,
              offset: const Offset(0, 2),
            ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Top bar: "For" label and date+time with action icons
          Padding(
            padding: const EdgeInsets.only(top: 8, left: 12, right: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                // "For" label on left
                Expanded(
                  child:
                      isEditing
                          ? SizedBox(
                            height: 28,
                            child: TextField(
                              controller: _editForControllers[todo.todoId],
                              decoration: InputDecoration(
                                hintText: 'Topic...',
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 4,
                                ),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                isDense: true,
                              ),
                              style: const TextStyle(fontSize: 13),
                              maxLines: 1,
                            ),
                          )
                          : Text(
                            'Topic: ${todo.todoFor ?? "—"}',
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: Colors.grey,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                ),
                const SizedBox(width: 4),
                // Date on same line
                Text(
                  DateFormat('MMM dd').format(todo.scheduledAt),
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: Colors.blueGrey,
                  ),
                ),
                const SizedBox(width: 2),
                // Time on same line
                Text(
                  DateFormat('hh:mm a').format(todo.scheduledAt),
                  style: const TextStyle(fontSize: 11, color: Colors.blueGrey),
                ),
                const SizedBox(width: 4),
                // Action icons on right
                if (isEditing)
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // More menu
                      PopupMenuButton(
                        itemBuilder:
                            (context) => [
                              PopupMenuItem(
                                child: const Row(
                                  children: [
                                    Icon(
                                      Icons.expand,
                                      size: 18,
                                      color: Colors.blue,
                                    ),
                                    SizedBox(width: 8),
                                    Text('Expand'),
                                  ],
                                ),
                                onTap: () {
                                  _showExpandedView(todo);
                                },
                              ),
                              PopupMenuItem(
                                child: const Row(
                                  children: [
                                    Icon(
                                      Icons.attach_file,
                                      size: 18,
                                      color: Colors.green,
                                    ),
                                    SizedBox(width: 8),
                                    Text('Attach'),
                                  ],
                                ),
                                onTap: () {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text(
                                        'File attach feature temporarily disabled',
                                      ),
                                      duration: Duration(seconds: 2),
                                    ),
                                  );
                                },
                              ),
                            ],
                        icon: const Icon(Icons.more_vert, size: 18),
                        padding: EdgeInsets.zero,
                      ),
                    ],
                  )
                else
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Edit button
                      IconButton(
                        icon: const Icon(Icons.edit, size: 18),
                        color: Colors.blue,
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(),
                        onPressed: () {
                          setState(() {
                            _editingTodoId = todo.todoId;
                            _selectedDate = DateTime(
                              todo.scheduledAt.year,
                              todo.scheduledAt.month,
                              todo.scheduledAt.day,
                            );
                            _selectedTime = TimeOfDay(
                              hour: todo.scheduledAt.hour,
                              minute: todo.scheduledAt.minute,
                            );
                          });
                        },
                        tooltip: 'Edit note',
                      ),
                      const SizedBox(width: 4),
                      // Delete button (visible)
                      IconButton(
                        icon: const Icon(
                          Icons.delete,
                          size: 16,
                          color: Colors.red,
                        ),
                        onPressed: () {
                          showDialog(
                            context: context,
                            builder:
                                (context) => AlertDialog(
                                  title: const Text('Delete Note'),
                                  content: const Text(
                                    'Are you sure you want to delete this note?',
                                  ),
                                  actions: [
                                    TextButton(
                                      onPressed: () => Navigator.pop(context),
                                      child: const Text('Cancel'),
                                    ),
                                    TextButton(
                                      onPressed: () {
                                        _deleteToDo(todo);
                                        Navigator.pop(context);
                                      },
                                      child: const Text(
                                        'Delete',
                                        style: TextStyle(color: Colors.red),
                                      ),
                                    ),
                                  ],
                                ),
                          );
                        },
                        tooltip: 'Delete note',
                      ),
                      const SizedBox(width: 4),
                      // More menu
                      PopupMenuButton(
                        itemBuilder:
                            (context) => [
                              PopupMenuItem(
                                child: const Row(
                                  children: [
                                    Icon(
                                      Icons.expand,
                                      size: 18,
                                      color: Colors.blue,
                                    ),
                                    SizedBox(width: 8),
                                    Text('Expand'),
                                  ],
                                ),
                                onTap: () {
                                  _showExpandedView(todo);
                                },
                              ),
                              PopupMenuItem(
                                child: const Row(
                                  children: [
                                    Icon(
                                      Icons.attach_file,
                                      size: 18,
                                      color: Colors.green,
                                    ),
                                    SizedBox(width: 8),
                                    Text('Attach'),
                                  ],
                                ),
                                onTap: () {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text(
                                        'File attach feature temporarily disabled',
                                      ),
                                      duration: Duration(seconds: 2),
                                    ),
                                  );
                                },
                              ),
                              PopupMenuItem(
                                child: const Row(
                                  children: [
                                    Icon(Icons.check, size: 18),
                                    SizedBox(width: 8),
                                    Text('Complete'),
                                  ],
                                ),
                                onTap: () {
                                  _markCompleted(todo);
                                },
                              ),
                            ],
                        icon: const Icon(Icons.more_vert, size: 18),
                        padding: EdgeInsets.zero,
                      ),
                    ],
                  ),
              ],
            ),
          ),
          const Divider(height: 8, thickness: 0.5),

          // Main content area
          Expanded(
            child: GestureDetector(
              onTap: () {
                if (!isEditing) {
                  setState(() {
                    _editingTodoId = todo.todoId;
                    _selectedDate = DateTime(
                      todo.scheduledAt.year,
                      todo.scheduledAt.month,
                      todo.scheduledAt.day,
                    );
                    _selectedTime = TimeOfDay(
                      hour: todo.scheduledAt.hour,
                      minute: todo.scheduledAt.minute,
                    );
                  });
                }
              },
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child:
                    isEditing
                        ? Focus(
                          onKey: (node, event) {
                            if (event.isKeyPressed(LogicalKeyboardKey.escape)) {
                              if (todo.todoId! < 0) {
                                setState(() {
                                  _toDoList.removeWhere(
                                    (t) => t.todoId == todo.todoId,
                                  );
                                  _editingTodoId = null;
                                });
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text('Sticky note discarded'),
                                    duration: Duration(seconds: 2),
                                  ),
                                );
                              } else {
                                setState(() => _editingTodoId = null);
                              }
                              return KeyEventResult.handled;
                            }
                            return KeyEventResult.ignored;
                          },
                          child: TextField(
                            controller: _editControllers[todo.todoId],
                            decoration: InputDecoration(
                              hintText: 'Note Content.',
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(4),
                              ),
                              isDense: true,
                              contentPadding: const EdgeInsets.all(8),
                            ),
                            maxLines: null,
                            expands: true,
                            textAlignVertical: TextAlignVertical.top,
                            style: TextStyle(
                              fontSize: 16,
                              color: Colors.black,
                              decoration:
                                  isCompleted
                                      ? TextDecoration.lineThrough
                                      : TextDecoration.none,
                            ),
                          ),
                        )
                        : SingleChildScrollView(
                          child: Text(
                            todo.todoTopic,
                            style: TextStyle(
                              fontSize: 16,
                              height: 1.4,
                              color: Colors.black87,
                              fontWeight: FontWeight.bold,
                              decoration:
                                  isCompleted
                                      ? TextDecoration.lineThrough
                                      : TextDecoration.none,
                            ),
                          ),
                        ),
              ),
            ),
          ),

          // Bottom bar with save button (only when editing)
          if (isEditing)
            Padding(
              padding: const EdgeInsets.all(8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  ElevatedButton.icon(
                    icon: const Icon(Icons.close, size: 16),
                    label: const Text('Cancel', style: TextStyle(fontSize: 12)),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.grey,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                    ),
                    onPressed: () {
                      if (todo.todoId! < 0) {
                        setState(() {
                          _toDoList.removeWhere((t) => t.todoId == todo.todoId);
                          _editingTodoId = null;
                        });
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Sticky note discarded'),
                            duration: Duration(seconds: 2),
                          ),
                        );
                      } else {
                        _editControllers[todo.todoId]?.text = todo.todoTopic;
                        _editForControllers[todo.todoId]?.text =
                            todo.todoFor ?? '';
                        setState(() {
                          _editingTodoId = null;
                          _selectedDate = DateTime.now();
                          _selectedTime = TimeOfDay.now();
                        });
                      }
                    },
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton.icon(
                    icon: const Icon(Icons.save, size: 16),
                    label: const Text('Save', style: TextStyle(fontSize: 12)),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                    ),
                    onPressed: () {
                      _saveToDo(todo);
                    },
                  ),
                ],
              ),
            ),
        ],
      ),
    );

    // Wrap in checkbox row if in selection mode
    if (_selectionMode) {
      return Row(
        children: [
          Checkbox(
            value: _selectedTodoIds.contains(todo.todoId),
            onChanged: (value) {
              setState(() {
                if (value ?? false) {
                  _selectedTodoIds.add(todo.todoId!);
                } else {
                  _selectedTodoIds.remove(todo.todoId);
                }
              });
            },
          ),
          Expanded(child: card),
        ],
      );
    }

    return card;
  }
}
