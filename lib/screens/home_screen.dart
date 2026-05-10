import 'package:flutter/material.dart';
import 'dart:async';
import 'package:wakelock_plus/wakelock_plus.dart'; // Replaced with updated package
import 'package:flutter/services.dart';
import 'dart:io' show Platform;
import 'ask_screen.dart';
import 'to_do_list_screen.dart';
import 'youtube_videos_screen.dart';
import 'in_app_browser_screen.dart';

// Desktop-only import (only load on Windows, macOS, Linux)
// This is conditionally used in _enterFullscreen() method
import 'package:window_manager/window_manager.dart' as wm show windowManager;

// 1. HOME SCREEN
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Home')),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                _HomeIcon(
                  icon: Icons.today,
                  color: Colors.orange,
                  label: 'Daily',
                  onTap: () {
                    print('DEBUG: Daily button tapped');
                  },
                ),
                const SizedBox(width: 32),
                _HomeIcon(
                  icon: Icons.question_answer,
                  color: Colors.purple,
                  label: 'ASK',
                  onTap: () {
                    print('DEBUG: ASK button tapped');
                    try {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const AskScreen(),
                        ),
                      );
                      print('DEBUG: ASK navigation pushed');
                    } catch (e) {
                      print('ERROR in ASK navigation: $e');
                    }
                  },
                ),
                const SizedBox(width: 32),
                _HomeIcon(
                  icon: Icons.access_time,
                  color: Colors.blue,
                  label: 'Clock',
                  onTap: () {
                    print('DEBUG: Clock button tapped');
                    try {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const ClockScreen(),
                        ),
                      );
                      print('DEBUG: Clock navigation pushed');
                    } catch (e) {
                      print('ERROR in Clock navigation: $e');
                    }
                  },
                ),
                const SizedBox(width: 32),
                _HomeIcon(
                  icon: Icons.checklist,
                  color: Colors.green,
                  label: 'To-Do',
                  onTap: () {
                    print('DEBUG: To-Do button tapped');
                    try {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const ToDoListScreen(),
                        ),
                      );
                      print('DEBUG: To-Do navigation pushed');
                    } catch (e) {
                      print('ERROR in To-Do navigation: $e');
                    }
                  },
                ),
                const SizedBox(width: 32),
                _HomeIcon(
                  icon: Icons.play_circle,
                  color: Colors.red,
                  label: 'Youtube',
                  onTap: () {
                    print('DEBUG: Youtube button tapped');
                    try {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const YoutubeVideosScreen(),
                        ),
                      );
                      print('DEBUG: Youtube navigation pushed');
                    } catch (e) {
                      print('ERROR in Youtube navigation: $e');
                    }
                  },
                ),
                const SizedBox(width: 32),
                _HomeIcon(
                  icon: Icons.language,
                  color: Colors.teal,
                  label: 'Browser',
                  onTap: () {
                    print('DEBUG: Browser button tapped');
                    try {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const InAppBrowserScreen(),
                        ),
                      );
                      print('DEBUG: Browser navigation pushed');
                    } catch (e) {
                      print('ERROR in Browser navigation: $e');
                    }
                  },
                ),
                const SizedBox(width: 32),
                _HomeIcon(
                  icon: Icons.note_add,
                  color: Colors.amber,
                  label: 'To-Do Note',
                  onTap: () {
                    print('DEBUG: To-Do Note button tapped');
                    try {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const ToDoListScreen(),
                        ),
                      );
                      print('DEBUG: To-Do Note navigation pushed');
                    } catch (e) {
                      print('ERROR in To-Do Note navigation: $e');
                    }
                  },
                ),
              ],
            ),
            const SizedBox(height: 40),
            const Text('Welcome to Home!', style: TextStyle(fontSize: 24)),
          ],
        ),
      ),
    );
  }
}

// 2. CLOCK SCREEN
class ClockScreen extends StatelessWidget {
  const ClockScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Clock & Stopwatch')),
      body: Column(
        children: [
          Expanded(flex: 2, child: _DigitalClock()),
          const Divider(height: 1, thickness: 1),
          Expanded(flex: 3, child: _StopwatchWidget()),
        ],
      ),
    );
  }
}

// --- Digital Clock Widget ---
class _DigitalClock extends StatefulWidget {
  @override
  State<_DigitalClock> createState() => _DigitalClockState();
}

class _DigitalClockState extends State<_DigitalClock> {
  late DateTime _now;
  StreamSubscription? _subscription;

  @override
  void initState() {
    super.initState();
    _now = DateTime.now();
    _subscription = Stream.periodic(const Duration(seconds: 1)).listen((_) {
      if (mounted) setState(() => _now = DateTime.now());
    });
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }

  Future<void> _enterFullscreen() async {
    bool isDesktop = false;
    try {
      isDesktop = Platform.isWindows || Platform.isLinux || Platform.isMacOS;
    } catch (_) {}

    // DESKTOP ONLY: Use window manager for fullscreen
    if (isDesktop) {
      try {
        await wm.windowManager.setFullScreen(true);
      } catch (e) {
        debugPrint('⚠️ Failed to set fullscreen on desktop: $e');
      }
    } else {
      // MOBILE: Use system chrome for immersive mode
      await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersive);
    }

    if (!mounted) return;
    await showDialog(
      context: context,
      barrierDismissible: false,
      builder:
          (context) => _FullscreenClock(
            onExit: () {
              Navigator.pop(context);
            },
          ),
    );

    if (isDesktop) {
      try {
        await wm.windowManager.setFullScreen(false);
      } catch (e) {
        debugPrint('⚠️ Failed to exit fullscreen on desktop: $e');
      }
    } else {
      await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    }
  }

  String _formatTime(DateTime dt) {
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(dt.hour)}:${two(dt.minute)}:${two(dt.second)}';
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Center(
          child: Text(
            _formatTime(_now),
            style: const TextStyle(fontSize: 60, fontWeight: FontWeight.bold),
          ),
        ),
        Positioned(
          top: 8,
          right: 8,
          child: IconButton(
            icon: const Icon(Icons.fullscreen),
            onPressed: _enterFullscreen,
          ),
        ),
      ],
    );
  }
}

// --- Stopwatch Widget ---
class _StopwatchWidget extends StatefulWidget {
  @override
  State<_StopwatchWidget> createState() => _StopwatchWidgetState();
}

class _StopwatchWidgetState extends State<_StopwatchWidget> {
  final Stopwatch _stopwatch = Stopwatch();
  Timer? _timer;
  Duration _elapsed = Duration.zero;

  void _toggle() {
    if (_stopwatch.isRunning) {
      _stopwatch.stop();
      _timer?.cancel();
    } else {
      _stopwatch.start();
      _timer = Timer.periodic(const Duration(milliseconds: 100), (_) {
        if (mounted) setState(() => _elapsed = _stopwatch.elapsed);
      });
    }
    setState(() {});
  }

  void _reset() {
    _stopwatch.reset();
    setState(() => _elapsed = Duration.zero);
  }

  Future<void> _enterFullscreen() async {
    bool isDesktop = false;
    try {
      isDesktop = Platform.isWindows || Platform.isLinux || Platform.isMacOS;
    } catch (_) {}

    // DESKTOP ONLY: Use window manager for fullscreen
    if (isDesktop) {
      try {
        await wm.windowManager.setFullScreen(true);
      } catch (e) {
        debugPrint('⚠️ Failed to set fullscreen on desktop: $e');
      }
    } else {
      // MOBILE: Use system chrome for immersive mode
      await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersive);
    }

    if (!mounted) return;
    await showDialog(
      context: context,
      barrierDismissible: false,
      builder:
          (context) => _FullscreenStopwatch(
            onExit: () {
              Navigator.pop(context);
            },
            stopwatch: _stopwatch,
          ),
    );

    if (isDesktop) {
      try {
        await wm.windowManager.setFullScreen(false);
      } catch (e) {
        debugPrint('⚠️ Failed to exit fullscreen on desktop: $e');
      }
    } else {
      await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    }
  }

  String _format(Duration d) {
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(d.inHours)}:${two(d.inMinutes.remainder(60))}:${two(d.inSeconds.remainder(60))}';
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        GestureDetector(
          onTap: _toggle,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                _format(_elapsed),
                style: const TextStyle(
                  fontSize: 48,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 24),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  ElevatedButton(
                    onPressed: _toggle,
                    child: Text(_stopwatch.isRunning ? 'Pause' : 'Start'),
                  ),
                  const SizedBox(width: 16),
                  ElevatedButton(onPressed: _reset, child: const Text('Reset')),
                ],
              ),
            ],
          ),
        ),
        Positioned(
          top: 8,
          right: 8,
          child: IconButton(
            icon: const Icon(Icons.fullscreen),
            onPressed: _enterFullscreen,
          ),
        ),
      ],
    );
  }
}

// --- Fullscreen View Widgets ---

class _FullscreenClock extends StatefulWidget {
  final VoidCallback onExit;
  const _FullscreenClock({required this.onExit});

  @override
  State<_FullscreenClock> createState() => _FullscreenClockState();
}

class _FullscreenClockState extends State<_FullscreenClock> {
  late DateTime _now;
  late Timer _timer;

  @override
  void initState() {
    super.initState();
    WakelockPlus.enable(); // Prevent screen sleep
    // Enable auto-rotate and start in landscape
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);
    _now = DateTime.now();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _now = DateTime.now());
    });
  }

  @override
  void dispose() {
    WakelockPlus.disable(); // Allow screen sleep again
    _timer.cancel();
    // Reset to portrait mode when exiting fullscreen
    SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.black,
      child: Stack(
        children: [
          Center(
            child: FittedBox(
              child: Text(
                '${_now.hour.toString().padLeft(2, '0')}:${_now.minute.toString().padLeft(2, '0')}:${_now.second.toString().padLeft(2, '0')}',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 300,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
          Positioned(
            top: 40,
            right: 40,
            child: IconButton(
              icon: const Icon(Icons.close, color: Colors.white, size: 40),
              onPressed: widget.onExit,
            ),
          ),
        ],
      ),
    );
  }
}

class _FullscreenStopwatch extends StatefulWidget {
  final VoidCallback onExit;
  final Stopwatch stopwatch;
  const _FullscreenStopwatch({required this.onExit, required this.stopwatch});

  @override
  State<_FullscreenStopwatch> createState() => _FullscreenStopwatchState();
}

class _FullscreenStopwatchState extends State<_FullscreenStopwatch> {
  late Timer _timer;

  @override
  void initState() {
    super.initState();
    WakelockPlus.enable();
    // Enable auto-rotate and start in landscape
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);
    _timer = Timer.periodic(const Duration(milliseconds: 100), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    WakelockPlus.disable();
    _timer.cancel();
    // Reset to portrait mode when exiting fullscreen
    SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final d = widget.stopwatch.elapsed;
    String two(int n) => n.toString().padLeft(2, '0');
    final timeStr =
        '${two(d.inHours)}:${two(d.inMinutes.remainder(60))}:${two(d.inSeconds.remainder(60))}';

    return Material(
      color: Colors.black,
      child: Stack(
        children: [
          GestureDetector(
            onTap: () {
              if (widget.stopwatch.isRunning) {
                widget.stopwatch.stop();
              } else {
                widget.stopwatch.start();
              }
              setState(() {});
            },
            child: Center(
              child: FittedBox(
                child: Text(
                  timeStr,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 300,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            top: 40,
            right: 40,
            child: IconButton(
              icon: const Icon(Icons.close, color: Colors.white, size: 40),
              onPressed: widget.onExit,
            ),
          ),
        ],
      ),
    );
  }
}

class _HomeIcon extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String label;
  final VoidCallback onTap;

  const _HomeIcon({
    required this.icon,
    required this.color,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        children: [
          CircleAvatar(
            backgroundColor: color.withOpacity(0.2),
            child: Icon(icon, color: color),
          ),
          const SizedBox(height: 8),
          Text(label),
        ],
      ),
    );
  }
}
