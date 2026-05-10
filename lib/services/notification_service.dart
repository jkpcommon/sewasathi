import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:local_notifier/local_notifier.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'dart:async';
import 'dart:io' show Platform;
import '../models/notification_model.dart';
import '../services/auth_service.dart';
import '../services/task_service.dart';

class NotificationService {
  static final NotificationService _instance = NotificationService._internal();

  factory NotificationService() {
    return _instance;
  }

  NotificationService._internal();

  late FlutterLocalNotificationsPlugin _flutterLocalNotificationsPlugin;
  Timer? _notificationCheckTimer;
  Timer? _taskCheckTimer;
  final List<NotificationModel> _seenNotifications = [];
  final List<int> _seenTaskIds = [];
  final ValueNotifier<List<NotificationModel>> notificationsNotifier =
      ValueNotifier([]);

  /// Global key so notifications can show SnackBars from anywhere (needed for Windows)
  static final GlobalKey<ScaffoldMessengerState> scaffoldMessengerKey =
      GlobalKey<ScaffoldMessengerState>();

  /// Flag to prevent double initialization
  bool _isInitialized = false;
  bool _isDesktopNotifierReady = false;

  /// Initialize notifications
  Future<void> initialize() async {
    // Early exit if already initialized
    if (_isInitialized) {
      debugPrint('ℹ️ NotificationService is already initialized, skipping.');
      return;
    }

    try {
      _flutterLocalNotificationsPlugin = FlutterLocalNotificationsPlugin();

      // Initialize for Android
      const AndroidInitializationSettings androidSettings =
          AndroidInitializationSettings('@mipmap/ic_launcher');

      // Initialize for iOS
      const DarwinInitializationSettings iosSettings =
          DarwinInitializationSettings(
            requestAlertPermission: true,
            requestBadgePermission: true,
            requestSoundPermission: true,
          );

      // Initialize for Linux/Windows
      const LinuxInitializationSettings linuxSettings =
          LinuxInitializationSettings(defaultActionName: 'Open notification');

      const InitializationSettings initSettings = InitializationSettings(
        android: androidSettings,
        iOS: iosSettings,
        linux: linuxSettings,
      );

      await _flutterLocalNotificationsPlugin.initialize(
        initSettings,
        onDidReceiveNotificationResponse: _handleNotificationTap,
      );

      if (!kIsWeb &&
          (Platform.isWindows || Platform.isLinux || Platform.isMacOS)) {
        await localNotifier.setup(appName: 'Sewa Sathi');
        _isDesktopNotifierReady = true;
      }

      _isInitialized = true;
      debugPrint('✅ Notifications initialized successfully');
    } catch (e) {
      debugPrint('⚠️ Notification initialization warning: $e');
      // Don't rethrow - notification is optional, app should still work
    }
  }

  /// Start polling for notifications every 5 seconds
  void startNotificationPolling() {
    _notificationCheckTimer?.cancel();
    _notificationCheckTimer = Timer.periodic(
      const Duration(seconds: 5),
      (_) => _checkForNewNotifications(),
    );
    debugPrint('Notification polling started');
  }

  /// Stop polling for notifications
  void stopNotificationPolling() {
    _notificationCheckTimer?.cancel();
    _notificationCheckTimer = null;
    debugPrint('Notification polling stopped');
  }

  /// Start polling for new tasks every 30 seconds
  void startTaskPolling() {
    _taskCheckTimer?.cancel();
    _taskCheckTimer = Timer.periodic(
      const Duration(seconds: 30),
      (_) => _checkForNewTasks(),
    );
    debugPrint('🔔 Task polling started (30s interval)');
  }

  /// Stop polling for new tasks
  void stopTaskPolling() {
    _taskCheckTimer?.cancel();
    _taskCheckTimer = null;
    debugPrint('Task polling stopped');
  }

  /// Check for new tasks assigned to current user
  Future<void> _checkForNewTasks() async {
    try {
      final user = AuthService.currentUser;
      if (user == null) {
        debugPrint('⚠️ No authenticated user for task polling');
        return;
      }

      try {
        final tasks = await TaskService.fetchMyTasks();

        // Find new tasks
        for (final task in tasks) {
          final taskId = task.taskId;
          if (taskId != null && !_seenTaskIds.contains(taskId)) {
            _seenTaskIds.add(taskId);
            await _showTaskNotification(task);
          }
        }
      } catch (networkError) {
        debugPrint('❌ Task fetch failed (will retry): $networkError');
        // Fail silently - polling will retry in 30 seconds
      }
    } catch (e) {
      debugPrint('Error checking for new tasks: $e');
    }
  }

  /// Show notification for new task
  Future<void> _showTaskNotification(dynamic task) async {
    try {
      final taskName = task.taskName ?? 'New Task';
      final projectName = task.project ?? 'General';
      final priority = task.priority ?? 'Medium';
      final createdBy = task.createdBy ?? 'System';

      final body =
          'Project: $projectName\nPriority: $priority\nassigned by: $createdBy';

      try {
        await _showDesktopToast('📌 New Task: $taskName', body);

        await _flutterLocalNotificationsPlugin.show(
          task.taskId ?? DateTime.now().millisecondsSinceEpoch,
          '📌 New Task: $taskName',
          body,
          NotificationDetails(
            android: AndroidNotificationDetails(
              'task_notifications',
              'Task Notifications',
              channelDescription: 'Notifications for new tasks assigned to you',
              importance: Importance.max,
              priority: Priority.high,
              ticker: 'New Task Assigned',
            ),
            iOS: const DarwinNotificationDetails(
              presentAlert: true,
              presentBadge: true,
              presentSound: true,
            ),
            linux: const LinuxNotificationDetails(defaultActionName: 'Open'),
          ),
          payload: jsonEncode({
            'type': 'task',
            'taskId': task.taskId,
            'taskName': taskName,
          }),
        );

        debugPrint('🔔 Task notification: $taskName (Priority: $priority)');
      } catch (notificationError) {
        debugPrint('⚠️ Failed to show task notification: $notificationError');
        // Fail silently - notification is non-critical
      }
    } catch (e) {
      debugPrint('⚠️ Error in _showTaskNotification: $e');
    }
  }

  /// Check for new delivered notifications — polls server for recently delivered ones
  /// Only shows notifications that haven't been displayed before (deduplication)
  Future<void> _checkForNewNotifications() async {
    try {
      final user = AuthService.currentUser;
      if (user == null) return;
      final username = user['username']?.toString() ?? '';
      if (username.isEmpty) return;

      final response = await http
          .get(
            Uri.parse(
              '${AuthService.baseUrl}/api/notifications/poll?username=${Uri.encodeComponent(username)}',
            ),
            headers: {'Content-Type': 'application/json'},
          )
          .timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['success'] == true && data['notifications'] != null) {
          final List<dynamic> list = data['notifications'];
          for (final n in list) {
            final notifId = n['id'];
            
            // Check if we've already shown this notification (deduplication)
            final alreadySeen = _seenNotifications.any((notif) => notif.id == notifId);
            
            if (!alreadySeen) {
              final title = n['title']?.toString() ?? 'Notification';
              final message = n['message']?.toString() ?? '';
              
              // Create notification model and add to seen list
              final notification = NotificationModel(
                id: notifId,
                title: title,
                message: message,
              );
              _seenNotifications.add(notification);
              
              // Show the notification
              await _showBannerNotification(title, message, id: notifId);
            }
          }
        }
      }
    } catch (e) {
      debugPrint('Error polling notifications: $e');
    }
  }

  /// Show a banner notification — tries flutter_local_notifications, falls back to SnackBar (Windows)
  Future<void> _showBannerNotification(
    String title,
    String message, {
    dynamic id,
  }) async {
    await _showDesktopToast(title, message);

    // Try flutter_local_notifications (works on Android/iOS/Linux, not Windows)
    try {
      final int notifId =
          (id != null)
              ? (id is int ? id % 100000 : id.hashCode % 100000)
              : DateTime.now().millisecondsSinceEpoch % 100000;
      await _flutterLocalNotificationsPlugin.show(
        notifId,
        title,
        message,
        const NotificationDetails(
          android: AndroidNotificationDetails(
            'task_notifications',
            'Task Notifications',
            channelDescription: 'Notifications for tasks',
            importance: Importance.max,
            priority: Priority.high,
          ),
          iOS: DarwinNotificationDetails(
            presentAlert: true,
            presentBadge: true,
            presentSound: true,
          ),
          linux: LinuxNotificationDetails(defaultActionName: 'Open'),
        ),
      );
    } catch (_) {
      // flutter_local_notifications may not support this platform — use SnackBar below
    }

    // SnackBar fallback — works on Windows and all other platforms
    scaffoldMessengerKey.currentState?.showSnackBar(
      SnackBar(
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
            if (message.isNotEmpty) Text(message),
          ],
        ),
        duration: const Duration(seconds: 6),
        backgroundColor: Colors.blueGrey.shade800,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _showDesktopToast(String title, String message) async {
    if (!_isDesktopNotifierReady) {
      return;
    }

    try {
      final notification = LocalNotification(title: title, body: message);
      await notification.show();
    } catch (e) {
      debugPrint('⚠️ Failed to show desktop toast: $e');
    }
  }

  /// Handle notification tap
  void _handleNotificationTap(NotificationResponse response) {
    try {
      if (response.payload != null && response.payload!.isNotEmpty) {
        final notification = NotificationModel.fromJson(
          jsonDecode(response.payload!),
        );
        debugPrint('Notification tapped: ${notification.title}');
        // You can navigate to a specific screen here if needed
      }
    } catch (e) {
      debugPrint('Error handling notification tap: $e');
    }
  }

  /// Fetch unread notifications from API
  Future<List<NotificationModel>> fetchUnreadNotifications() async {
    try {
      final user = AuthService.currentUser;
      if (user == null) {
        return [];
      }

      final response = await http
          .get(
            Uri.parse('${AuthService.baseUrl}/api/notifications/unread'),
            headers: {
              'Content-Type': 'application/json',
              'Authorization': 'Bearer ${user['token'] ?? ''}',
            },
          )
          .timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);

        if (data['success'] == true && data['notifications'] != null) {
          final List<dynamic> notificationsList = data['notifications'];
          return notificationsList
              .map((n) => NotificationModel.fromJson(n))
              .toList();
        }
      }
      return [];
    } catch (e) {
      debugPrint('Error fetching notifications: $e');
      return [];
    }
  }

  /// Fetch all notifications (paginated)
  Future<Map<String, dynamic>> fetchAllNotifications({
    int limit = 20,
    int page = 1,
  }) async {
    try {
      final user = AuthService.currentUser;
      if (user == null) {
        return {'success': false, 'data': []};
      }

      final response = await http
          .get(
            Uri.parse(
              '${AuthService.baseUrl}/api/notifications?limit=$limit&page=$page',
            ),
            headers: {
              'Content-Type': 'application/json',
              'Authorization': 'Bearer ${user['token'] ?? ''}',
            },
          )
          .timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);

        if (data['success'] == true && data['data'] != null) {
          final List<dynamic> notificationsList = data['data'];
          final notifications =
              notificationsList
                  .map((n) => NotificationModel.fromJson(n))
                  .toList();

          return {
            'success': true,
            'data': notifications,
            'pagination': data['pagination'] ?? {},
          };
        }
      }
      return {'success': false, 'data': []};
    } catch (e) {
      debugPrint('Error fetching all notifications: $e');
      return {'success': false, 'data': []};
    }
  }

  /// Mark a notification as read
  Future<bool> markAsRead(int notificationId) async {
    try {
      final user = AuthService.currentUser;
      if (user == null) return false;

      final response = await http
          .post(
            Uri.parse(
              '${AuthService.baseUrl}/api/notifications/$notificationId/read',
            ),
            headers: {
              'Content-Type': 'application/json',
              'Authorization': 'Bearer ${user['token'] ?? ''}',
            },
          )
          .timeout(const Duration(seconds: 10));

      return response.statusCode == 200;
    } catch (e) {
      debugPrint('Error marking notification as read: $e');
      return false;
    }
  }

  /// Mark all notifications as read
  Future<bool> markAllAsRead() async {
    try {
      final user = AuthService.currentUser;
      if (user == null) return false;

      final response = await http
          .post(
            Uri.parse('${AuthService.baseUrl}/api/notifications/read-all'),
            headers: {
              'Content-Type': 'application/json',
              'Authorization': 'Bearer ${user['token'] ?? ''}',
            },
          )
          .timeout(const Duration(seconds: 10));

      return response.statusCode == 200;
    } catch (e) {
      debugPrint('Error marking all notifications as read: $e');
      return false;
    }
  }

  /// Delete a notification
  Future<bool> deleteNotification(int notificationId) async {
    try {
      final user = AuthService.currentUser;
      if (user == null) return false;

      final response = await http
          .delete(
            Uri.parse(
              '${AuthService.baseUrl}/api/notifications/$notificationId',
            ),
            headers: {
              'Content-Type': 'application/json',
              'Authorization': 'Bearer ${user['token'] ?? ''}',
            },
          )
          .timeout(const Duration(seconds: 10));

      return response.statusCode == 200;
    } catch (e) {
      debugPrint('Error deleting notification: $e');
      return false;
    }
  }

  /// Cleanup
  void dispose() {
    stopNotificationPolling();
    stopTaskPolling();
    notificationsNotifier.dispose();
  }
}
