import 'package:flutter/material.dart';
import 'dart:async';
import '../services/auth_service.dart';

/// Diagnostic screen shown during app startup to check connection status
class StartupCheckScreen extends StatefulWidget {
  final Function(bool isProduction) onCheckComplete;

  const StartupCheckScreen({super.key, required this.onCheckComplete});

  @override
  State<StartupCheckScreen> createState() => _StartupCheckScreenState();
}

class _StartupCheckScreenState extends State<StartupCheckScreen> {
  String _status = 'Checking server connection...';
  bool _isConnected = false;

  @override
  void initState() {
    super.initState();
    _checkConnection();
  }

  Future<void> _checkConnection() async {
    try {
      setState(() => _status = '🔄 Attempting production server...');

      try {
        final isProduction = await AuthService.tryProductionOrFallback()
            .timeout(const Duration(seconds: 5));

        setState(() {
          _isConnected = true;
          _status =
              isProduction
                  ? '✅ Connected to Production Server\nhttp://apiknmam.kripalunidhi.org'
                  : '⚠️ Using Fallback Local Server\n(Production unreachable)';
        });

        // Wait 2 seconds to show confirmation
        await Future.delayed(const Duration(seconds: 2));

        if (mounted) {
          widget.onCheckComplete(isProduction);
        }
      } on TimeoutException {
        print('⚠️ Connection check timed out, using fallback');
        setState(() {
          _isConnected = true;
          _status = '⚠️ Connection Timeout\nUsing Local Server';
        });

        await Future.delayed(const Duration(seconds: 2));
        if (mounted) {
          widget.onCheckComplete(false);
        }
      }
    } catch (e) {
      print('❌ Connection check error: $e');
      setState(() {
        _status = '❌ Connection Error\n$e\n\nTap to retry';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: GestureDetector(
            onTap: _isConnected ? null : _checkConnection,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const SizedBox(height: 40),
                const Text(
                  'Sewa Sathi',
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                    color: Colors.blue,
                  ),
                ),
                const SizedBox(height: 40),
                Text(
                  _status,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 16,
                    height: 1.5,
                    color: _isConnected ? Colors.grey[700] : Colors.red,
                  ),
                ),
                if (!_isConnected) ...[
                  const SizedBox(height: 40),
                  ElevatedButton.icon(
                    onPressed: _checkConnection,
                    icon: const Icon(Icons.refresh),
                    label: const Text('Retry Connection'),
                  ),
                ] else
                  const SizedBox(height: 40),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
