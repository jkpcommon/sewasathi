import 'package:flutter/material.dart';
import 'package:local_notifier/local_notifier.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tray_manager/tray_manager.dart';
import 'package:window_manager/window_manager.dart';
import 'dart:io' show Platform;

/// Service to handle desktop window size and position persistence
class WindowService extends WindowListener with TrayListener {
  static const String _windowWidthKey = 'window_width';
  static const String _windowHeightKey = 'window_height';
  static const String _windowXKey = 'window_x';
  static const String _windowYKey = 'window_y';
  static const double _defaultWidth = 1200;
  static const double _defaultHeight = 800;
  static final WindowService _instance = WindowService._();
  bool _isQuitting = false;
  bool _closeHintShown = false;
  bool _isTrayNotificationReady = false;

  WindowService._();

  factory WindowService() {
    return _instance;
  }

  /// Initialize window manager and restore saved size/position
  static Future<void> initializeWindow() async {
    // Only run on desktop platforms
    if (!Platform.isWindows && !Platform.isMacOS && !Platform.isLinux) {
      return;
    }

    try {
      await windowManager.ensureInitialized();
      await _instance._initializeTray();
      await _instance._initializeTrayNotification();

      // Set minimum window size to prevent too small windows
      await windowManager.setMinimumSize(const Size(800, 600));
      await windowManager.setPreventClose(true);

      // Always start maximized
      await windowManager.maximize();

      // Add listener to save size/position changes
      windowManager.addListener(_instance);
      trayManager.addListener(_instance);

      print('[WindowService] Window initialized and maximized');
    } catch (e) {
      print('[WindowService] Error initializing window: $e');
    }
  }

  /// Save current window size and position
  static Future<void> saveWindowSize() async {
    // Only run on desktop platforms
    if (!Platform.isWindows && !Platform.isMacOS && !Platform.isLinux) {
      return;
    }

    try {
      final prefs = await SharedPreferences.getInstance();
      final size = await windowManager.getSize();
      final position = await windowManager.getPosition();

      await prefs.setDouble(_windowWidthKey, size.width);
      await prefs.setDouble(_windowHeightKey, size.height);
      await prefs.setDouble(_windowXKey, position.dx);
      await prefs.setDouble(_windowYKey, position.dy);

      print('[WindowService] Window size saved: ${size.width}x${size.height}');
    } catch (e) {
      print('[WindowService] Error saving window size: $e');
    }
  }

  @override
  void onWindowMove() {
    // Save when window is moved
    saveWindowSize();
  }

  @override
  void onWindowResize() {
    // Save when window is resized
    saveWindowSize();
  }

  @override
  void onWindowClose() async {
    // Save before closing
    await saveWindowSize();

    if (_isQuitting) {
      return;
    }

    await windowManager.setSkipTaskbar(true);
    await windowManager.hide();

    if (!_closeHintShown) {
      _closeHintShown = true;
      await _showTrayNotification();
      print(
        '[WindowService] App hidden to tray. Use tray icon to restore or exit.',
      );
    }
  }

  @override
  void onTrayIconMouseDown() {
    restoreFromTray();
  }

  @override
  void onTrayMenuItemClick(MenuItem menuItem) {
    switch (menuItem.key) {
      case 'show_window':
        restoreFromTray();
        break;
      case 'exit_app':
        exitApplication();
        break;
    }
  }

  Future<void> restoreFromTray() async {
    await windowManager.setSkipTaskbar(false);
    await windowManager.show();
    await windowManager.focus();
    if (Platform.isWindows) {
      await windowManager.restore();
    }
  }

  Future<void> exitApplication() async {
    _isQuitting = true;
    await windowManager.setSkipTaskbar(false);
    await windowManager.setPreventClose(false);
    await trayManager.destroy();
    await windowManager.close();
  }

  Future<void> _initializeTrayNotification() async {
    if (!Platform.isWindows && !Platform.isLinux && !Platform.isMacOS) {
      return;
    }

    try {
      await localNotifier.setup(appName: 'Sewa Sathi');
      _isTrayNotificationReady = true;
    } catch (e) {
      print('[WindowService] Error initializing tray notification: $e');
    }
  }

  Future<void> _showTrayNotification() async {
    if (!_isTrayNotificationReady) {
      return;
    }

    try {
      final notification = LocalNotification(
        title: 'Sewa Sathi is still running',
        body:
            'The app was minimized to the system tray and will keep receiving notifications.',
      );
      await notification.show();
    } catch (e) {
      print('[WindowService] Error showing tray notification: $e');
    }
  }

  Future<void> _initializeTray() async {
    if (!Platform.isWindows && !Platform.isLinux && !Platform.isMacOS) {
      return;
    }

    await trayManager.setIcon('windows/runner/resources/app_icon.ico');
    await trayManager.setToolTip('Sewa Sathi');
    await trayManager.setContextMenu(
      Menu(
        items: [
          MenuItem(key: 'show_window', label: 'Show'),
          MenuItem.separator(),
          MenuItem(key: 'exit_app', label: 'Exit'),
        ],
      ),
    );
  }
}
