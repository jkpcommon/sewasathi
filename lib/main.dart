import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'dart:io' show Platform;
import 'package:flutter/foundation.dart' show kIsWeb;

import 'screens/full_lyrics_search_screen.dart';
import 'screens/my_task_screen.dart';
import 'screens/my_assets_screen.dart';
import 'screens/admin_screen.dart';
import 'screens/home_screen.dart';
import 'screens/login_screen.dart';
import 'screens/to_do_list_screen.dart';
import 'services/auth_service.dart';
import 'services/notification_service.dart';
import 'services/window_service.dart';
import 'services/kirtan_service.dart';
import 'services/firebase_messaging_service.dart';

void main() async {
  print('🚀 App starting...');
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize Firebase Messaging (with error handling)
  try {
    await FirebaseMessagingService().initialize();
    print('✅ Firebase Messaging initialized');
  } catch (e) {
    print('⚠️ Firebase Messaging initialization failed: $e');
  }

  // Wrap all initialization in try-catch to prevent crashes at startup
  try {
    await AuthService.init();
    print('✅ AuthService initialized');
  } catch (e) {
    print('⚠️ AuthService.init() failed: $e');
  }

  // Initialize window manager for DESKTOP ONLY (Windows, macOS, Linux)
  // Skip on Android/iOS/Web
  if (!kIsWeb && (Platform.isWindows || Platform.isMacOS || Platform.isLinux)) {
    try {
      await WindowService.initializeWindow();
      print('✅ WindowService initialized');
    } catch (e) {
      print('⚠️ WindowService.initializeWindow() failed: $e');
    }
  }

  // Get saved auth status
  bool hasSavedAuth = false;
  try {
    hasSavedAuth = await AuthService.hasSavedAuth();
  } catch (e) {
    print('⚠️ hasSavedAuth check failed: $e');
  }

  runApp(MyApp(hasSavedAuth: hasSavedAuth));
}

class MyApp extends StatefulWidget {
  final bool hasSavedAuth;

  const MyApp({super.key, required this.hasSavedAuth});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  late bool _isLoggedIn;

  @override
  void initState() {
    super.initState();
    // Check if user is already logged in (from token in memory)
    // or if they have saved credentials on this device
    _isLoggedIn = AuthService.isLoggedIn || widget.hasSavedAuth;
    if (_isLoggedIn) {
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => _startNotifications(),
      );
    }
  }

  void _startNotifications() {
    NotificationService().initialize().then((_) {
      NotificationService().startNotificationPolling();
    });
  }

  void _onLoginSuccess() {
    // Preload Kirtan data in background (without awaiting)
    // This ensures data is ready when user navigates to Sankirtan tab
    _preloadKirtanData();
    _startNotifications();

    setState(() => _isLoggedIn = true);
  }

  void _preloadKirtanData() {
    debugPrint('🎵 Starting background preload of Kirtan data...');
    KirtanService.fetchKirtanLyricsFromAPI()
        .then((kirtans) {
          debugPrint(
            '✅ Kirtan preload complete: ${kirtans.length} kirtans ready',
          );
        })
        .catchError((e) {
          debugPrint('⚠️ Kirtan preload error: $e');
        });
  }

  void _onLogout() {
    NotificationService().stopNotificationPolling();
    AuthService.logout();
    setState(() => _isLoggedIn = false);
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Sewa_Sathi',
      scaffoldMessengerKey: NotificationService.scaffoldMessengerKey,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.blue),
        useMaterial3: true,
      ),
      home:
          _isLoggedIn
              ? _ServerStatusWrapper(
                isProduction: true,
                child: RadheHomePage(onLogout: _onLogout),
              )
              : LoginScreen(onLoginSuccess: _onLoginSuccess),
    );
  }
}

class _ServerStatusWrapper extends StatefulWidget {
  final bool isProduction;
  final Widget child;

  const _ServerStatusWrapper({required this.isProduction, required this.child});

  @override
  State<_ServerStatusWrapper> createState() => _ServerStatusWrapperState();
}

class _ServerStatusWrapperState extends State<_ServerStatusWrapper> {
  @override
  void initState() {
    super.initState();
    if (!widget.isProduction) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _showServerStatusDialog();
      });
    }
  }

  void _showServerStatusDialog() {
    showDialog(
      context: context,
      barrierDismissible: true,
      builder:
          (context) => AlertDialog(
            title: const Text('⚠️ Server Status'),
            content: const Text(
              'Production server is unavailable.\n\nUsing local server instead.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('OK'),
              ),
            ],
          ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return widget.child;
  }
}

class RadheHomePage extends StatefulWidget {
  final VoidCallback? onLogout;

  const RadheHomePage({super.key, this.onLogout});

  @override
  State<RadheHomePage> createState() => _RadheHomePageState();
}

class _RadheHomePageState extends State<RadheHomePage>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  late List<Tab> _tabs;
  late List<Widget> _tabViews;
  final FocusNode _kirtanSearchFocusNode = FocusNode();
  @override
  void initState() {
    super.initState();
    _buildTabsBasedOnAuthLevel();
    _tabController = TabController(length: _tabs.length, vsync: this);
    // Preload Kirtan data immediately at app startup (don't wait for frame)
    // This ensures data is cached before user navigates to tabs
    _preloadKirtanDataInBackground();
    HardwareKeyboard.instance.addHandler(_handleKeyEvent);
  }

  void _buildTabsBasedOnAuthLevel() {
    final authLevel = AuthService.currentUser?['auth_level'];
    print('DEBUG: Auth Level = $authLevel');
    final bool showAdmin = authLevel == 1;
    print('DEBUG: showAdmin = $showAdmin');

    _tabs = [
      const Tab(text: 'Tasks', icon: Icon(Icons.assignment)),
      const Tab(text: 'Asset', icon: Icon(Icons.video_library)),
      const Tab(text: 'Sankirtan', icon: Icon(Icons.menu_book)),
      const Tab(text: 'Todo_Notes', icon: Icon(Icons.note_add)),
      if (showAdmin)
        const Tab(text: 'Admin', icon: Icon(Icons.admin_panel_settings)),
    ];

    _tabViews = [
      const MyTaskScreen(),
      const MyAssetsScreen(),
      FullLyricsSearchScreen(searchFocusNode: _kirtanSearchFocusNode),
      const ToDoListScreen(),
      if (showAdmin) AdminScreen(),
    ];
    print('DEBUG: Total tabs created = ${_tabs.length}');
    print('DEBUG: Total tab views created = ${_tabViews.length}');
  }

  void _preloadKirtanDataInBackground() {
    debugPrint(
      '🎵 Starting background preload of Kirtan data from home screen...',
    );
    KirtanService.fetchKirtanLyricsFromAPI()
        .then((kirtans) {
          debugPrint(
            '✅ Kirtan preload complete: ${kirtans.length} kirtans ready',
          );
        })
        .catchError((e) {
          debugPrint('⚠️ Kirtan preload error: $e');
        });
  }

  bool _handleKeyEvent(KeyEvent event) {
    if (event is KeyDownEvent && event.logicalKey == LogicalKeyboardKey.f5) {
      // Switch to Sankirtan tab (index 2) and focus search
      final sankirtanIndex = _tabs.indexWhere((t) => t.text == 'Sankirtan');
      if (sankirtanIndex != -1) {
        _tabController.animateTo(sankirtanIndex);
        WidgetsBinding.instance.addPostFrameCallback((_) {
          _kirtanSearchFocusNode.requestFocus();
        });
      }
      return true;
    }
    return false;
  }

  @override
  void dispose() {
    HardwareKeyboard.instance.removeHandler(_handleKeyEvent);
    _kirtanSearchFocusNode.dispose();
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final username = AuthService.currentUser?['username'] ?? 'User';

    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 0,
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        bottom: TabBar(
          controller: _tabController,
          tabs: _tabs,
          isScrollable: true,
        ),
      ),
      body: Column(
        children: [
          // Main tab content
          Expanded(
            child: TabBarView(controller: _tabController, children: _tabViews),
          ),
          // Bottom quick-access "tabs" (icon + text, like top tabs)
          Container(
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surfaceContainerHighest,
              border: const Border(
                top: BorderSide(color: Colors.blueGrey, width: 0.5),
              ),
            ),
            padding: EdgeInsets.only(
              top: 6,
              bottom: 6 + MediaQuery.of(context).padding.bottom,
              left: 8,
              right: 8,
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Recorded Kirtan tab removed
                // KN Quiz tab moved to top
                // Daily tab removed
                PopupMenuButton(
                  icon: Builder(
                    builder: (context) => Container(
                      width: 5,
                      height: 5,
                      decoration: BoxDecoration(
                        color: IconTheme.of(
                          context,
                        ).color?.withOpacity(0.55),
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                  tooltip: 'More Options',
                  onSelected: (String value) {
                    print('DEBUG: Menu option selected: $value');
                    try {
                      if (value == 'home') {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const HomeScreen(),
                          ),
                        );
                        print('DEBUG: Home navigation pushed');
                      }
                    } catch (e) {
                      print('ERROR in navigation: $e');
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('Navigation error: $e')),
                      );
                    }
                  },
                  itemBuilder:
                      (BuildContext context) => [
                        const PopupMenuItem(
                          value: 'home',
                          child: Row(
                            children: [
                              Icon(Icons.home),
                              SizedBox(width: 12),
                              Text('Home'),
                            ],
                          ),
                        ),
                      ],
                ),
                const SizedBox(width: 12),
                Flexible(
                  child: Text(
                    username,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      fontSize:
                          (Theme.of(context).textTheme.bodySmall?.fontSize ??
                              12) *
                          1.3,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                if (widget.onLogout != null) ...[
                  const SizedBox(width: 4),
                  IconButton(
                    icon: const Icon(Icons.logout, size: 18),
                    tooltip: 'Logout',
                    visualDensity: VisualDensity.compact,
                    onPressed: widget.onLogout,
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
