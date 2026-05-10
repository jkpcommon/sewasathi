import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'dart:io';
import 'auth_service.dart';

/// Top-level background message handler (must be a top-level function).
@pragma('vm:entry-point')
Future<void> _firebaseBackgroundMessageHandler(RemoteMessage message) async {
  await Firebase.initializeApp();
  print('🔔 Background FCM message: ${message.notification?.title}');
}

class FirebaseMessagingService {
  static final FirebaseMessagingService _instance =
      FirebaseMessagingService._internal();
  factory FirebaseMessagingService() => _instance;
  FirebaseMessagingService._internal();

  late FlutterLocalNotificationsPlugin _localNotificationsPlugin;
  static const AndroidNotificationChannel _channel = AndroidNotificationChannel(
    'task_notifications',
    'Task Notifications',
    description: 'Notifications for task assignments and updates',
    importance: Importance.high,
  );

  Future<void> initialize() async {
    _localNotificationsPlugin = FlutterLocalNotificationsPlugin();

    // Create Android notification channel
    await _localNotificationsPlugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.createNotificationChannel(_channel);

    const AndroidInitializationSettings androidSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');
    const DarwinInitializationSettings iosSettings =
        DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        );
    const InitializationSettings initSettings = InitializationSettings(
      android: androidSettings,
      iOS: iosSettings,
    );

    await _localNotificationsPlugin.initialize(
      initSettings,
      onDidReceiveNotificationResponse: _onNotificationTap,
    );

    // FCM is only supported on Android and iOS
    if (!Platform.isAndroid && !Platform.isIOS) {
      print('📱 FCM not supported on this platform, skipping FCM init');
      return;
    }

    await Firebase.initializeApp();

    // Register background message handler
    FirebaseMessaging.onBackgroundMessage(_firebaseBackgroundMessageHandler);

    final messaging = FirebaseMessaging.instance;

    // Request permission (required on iOS, optional on Android 13+)
    final settings = await messaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );
    print('🔔 FCM permission: ${settings.authorizationStatus}');

    // Foreground notification presentation (iOS)
    await messaging.setForegroundNotificationPresentationOptions(
      alert: true,
      badge: true,
      sound: true,
    );

    // Get and save token
    final token = await messaging.getToken();
    if (token != null) {
      await _saveToken(token);
      print('📲 FCM Token: $token');
    }

    // Listen for token refresh
    messaging.onTokenRefresh.listen((newToken) async {
      await _saveToken(newToken);
      await sendTokenToServer(newToken);
    });

    // Handle foreground messages
    FirebaseMessaging.onMessage.listen(_handleForegroundMessage);

    // Handle notification tap when app is in background (not terminated)
    FirebaseMessaging.onMessageOpenedApp.listen(_handleMessageOpenedApp);

    // Check for initial message (app opened from terminated state via notification)
    final initialMessage = await messaging.getInitialMessage();
    if (initialMessage != null) {
      _handleMessageOpenedApp(initialMessage);
    }
  }

  /// Call this after successful login to send token to backend.
  Future<void> sendTokenToServer(String? token) async {
    token ??= await _getSavedToken();
    if (token == null) return;

    final authToken = AuthService.token;
    final baseUrl = AuthService.baseUrl;

    if (authToken == null) {
      print('⚠️ No auth token — FCM token will be sent after next login');
      return;
    }

    try {
      final response = await http.post(
        Uri.parse('$baseUrl/api/users/fcm-token'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $authToken',
        },
        body: jsonEncode({'fcm_token': token}),
      );

      if (response.statusCode == 200) {
        print('✅ FCM token sent to server');
      } else {
        print('⚠️ FCM token server update failed: ${response.statusCode}');
      }
    } catch (e) {
      print('⚠️ Error sending FCM token: $e');
    }
  }

  Future<void> _saveToken(String token) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('fcm_token', token);
  }

  Future<String?> _getSavedToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('fcm_token');
  }

  void _handleForegroundMessage(RemoteMessage message) {
    print('🔔 Foreground FCM: ${message.notification?.title}');
    final notification = message.notification;
    if (notification == null) return;

    _localNotificationsPlugin.show(
      message.hashCode,
      notification.title,
      notification.body,
      NotificationDetails(
        android: AndroidNotificationDetails(
          _channel.id,
          _channel.name,
          channelDescription: _channel.description,
          importance: Importance.high,
          priority: Priority.high,
          icon: '@mipmap/ic_launcher',
        ),
      ),
      payload: jsonEncode(message.data),
    );
  }

  void _handleMessageOpenedApp(RemoteMessage message) {
    print(
      '🔔 Notification tapped (background): ${message.notification?.title}',
    );
    // TODO: Navigate to relevant screen based on message.data
  }

  void _onNotificationTap(NotificationResponse response) {
    print('🔔 Notification tapped (local): ${response.payload}');
    // TODO: Navigate to relevant screen based on payload
  }

  /// Show a local notification (for use without FCM, e.g. Windows desktop).
  void showLocalNotification(String title, String body) {
    _localNotificationsPlugin.show(
      DateTime.now().millisecondsSinceEpoch ~/ 1000,
      title,
      body,
      NotificationDetails(
        android: AndroidNotificationDetails(
          _channel.id,
          _channel.name,
          channelDescription: _channel.description,
          importance: Importance.high,
          priority: Priority.high,
        ),
        iOS: const DarwinNotificationDetails(),
      ),
    );
  }
}
