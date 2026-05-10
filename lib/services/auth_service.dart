import 'dart:convert';
import 'dart:io' show Platform;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class AuthService {
  /// Public username for use in other screens
  static String? currentUsername;

  // Production API base URL
  static const String _productionUrl = 'http://apiknmam.kripalunidhi.org';

  // Local API base URL
  static String get _localUrl {
    if (kIsWeb) {
      return 'http://localhost:8000';
    }
    try {
      if (Platform.isAndroid) {
        return 'http://10.0.2.2:8000';
      }
    } catch (_) {}
    return 'http://localhost:8000';
  }

  // Current base URL (can be overridden by user)
  // DEFAULT: Using production server
  static String _currentBaseUrl = _productionUrl;

  static String? _token;
  static Map<String, dynamic>? _currentUser;

  /// Call this after successful login
  static void setCurrentUsername(String username) {
    currentUsername = username;
  }

  static String get baseUrl => _currentBaseUrl;
  static String? get token => _token;
  static Map<String, dynamic>? get currentUser => _currentUser;
  static bool get isLoggedIn => _token != null;

  /// Get connection status: "Online" if production, "Local Server" if local
  static String get connectionStatus {
    if (_currentBaseUrl == _productionUrl) {
      return 'Online';
    } else {
      return 'Local Server';
    }
  }

  /// Check if connected to online (production) or local
  static bool get isOnline => _currentBaseUrl == _productionUrl;

  /// Initialize auth state from stored preferences
  /// Does NOT check connection - that's handled by main.dart
  static Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    _token = prefs.getString('auth_token');
    final userJson = prefs.getString('current_user');
    if (userJson != null) {
      _currentUser = json.decode(userJson);
      // Initialize currentUsername from stored user object
      if (_currentUser?['username'] != null) {
        currentUsername = _currentUser!['username'];
      }
    }

    // Default to production URL - will be validated by main.dart
    _currentBaseUrl = _productionUrl;
  }

  /// Try to connect to production URL first, fall back to local if needed
  /// Returns true if production is reachable, false if fallback to local
  static Future<bool> tryProductionOrFallback() async {
    try {
      // Try to ping production server with a simple HEAD request (no endpoint required)
      final response = await http
          .head(
            Uri.parse(_productionUrl),
            headers: {
              'Content-Type': 'application/json',
              'Accept': 'application/json',
            },
          )
          .timeout(const Duration(seconds: 5));

      // Only accept 2xx status codes as successful connection
      if (response.statusCode >= 200 && response.statusCode < 300) {
        _currentBaseUrl = _productionUrl;
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('api_base_url', _productionUrl);
        print('✅ Connected to production server online');
        return true;
      }
    } catch (e) {
      // Production not reachable (timeout, error, 4xx, 5xx)
      print('⚠️ Production unreachable, falling back to local');
    }

    // Fallback to local server
    _currentBaseUrl = _localUrl;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('api_base_url', _localUrl);
    return false;
  }

  /// Manually set API base URL
  static Future<void> setApiBaseUrl(String url) async {
    _currentBaseUrl = url;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('api_base_url', url);
  }

  /// Get local API URL
  static String get localUrl => _localUrl;

  /// Login with username and password
  static Future<Map<String, dynamic>> login(
    String username,
    String password,
  ) async {
    final response = await http.post(
      Uri.parse('$_currentBaseUrl/api/login'),
      headers: {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
      },
      body: json.encode({'username': username, 'password': password}),
    );

    final data = json.decode(response.body);

    if (response.statusCode == 200 && data['success'] == true) {
      // Some backends may not return a token; only store if present
      _token = data['token'];
      _currentUser = data['user'];

      // Initialize currentUsername from user object for quick access
      if (_currentUser?['username'] != null) {
        currentUsername = _currentUser!['username'];
      }

      final prefs = await SharedPreferences.getInstance();
      if (_token != null) {
        await prefs.setString('auth_token', _token!);
      } else {
        await prefs.remove('auth_token');
      }
      if (_currentUser != null) {
        await prefs.setString('current_user', json.encode(_currentUser));
      } else {
        await prefs.remove('current_user');
      }

      return data;
    }

    throw Exception(data['message'] ?? 'Login failed');
  }

  /// Get all users from the database (for login dropdown)
  static Future<Map<String, dynamic>> getAllUsers() async {
    try {
      final response = await http
          .get(
            Uri.parse('$_currentBaseUrl/api/users/usernames/all'),
            headers: {
              'Content-Type': 'application/json',
              'Accept': 'application/json',
            },
          )
          .timeout(const Duration(seconds: 10));

      final data = json.decode(response.body) as Map<String, dynamic>;

      if (response.statusCode == 200 && data['success'] == true) {
        return data;
      }

      return {
        'success': false,
        'users': <Map<String, dynamic>>[],
        'message': 'Failed to load users',
      };
    } catch (e) {
      return {
        'success': false,
        'users': <Map<String, dynamic>>[],
        'message': 'Error loading users: ${e.toString()}',
      };
    }
  }

  /// Register a new user
  static Future<Map<String, dynamic>> register({
    required String username,
    required String email,
    required String password,
    String? phone,
  }) async {
    final response = await http.post(
      Uri.parse('$_currentBaseUrl/api/register'),
      headers: {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
      },
      body: json.encode({
        'username': username,
        'email': email,
        'password': password,
        'password_confirmation': password,
        'phone': phone,
      }),
    );

    final data = json.decode(response.body);

    if ((response.statusCode == 200 || response.statusCode == 201) &&
        data['success'] == true) {
      _token = data['token'];
      _currentUser = data['user'];

      // Initialize currentUsername from user object for quick access
      if (_currentUser?['username'] != null) {
        currentUsername = _currentUser!['username'];
      }

      // Persist to storage
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('auth_token', _token!);
      await prefs.setString('current_user', json.encode(_currentUser));

      return data;
    }

    throw Exception(data['message'] ?? 'Registration failed');
  }

  /// Logout and clear stored credentials
  static Future<void> logout() async {
    if (_token != null) {
      try {
        await http.post(
          Uri.parse('$_currentBaseUrl/api/logout'),
          headers: getAuthHeaders(),
        );
      } catch (_) {
        // Ignore logout API errors
      }
    }

    _token = null;
    _currentUser = null;
    currentUsername = null;

    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('auth_token');
    await prefs.remove('current_user');
    await prefs.remove('saved_username');
    await prefs.remove('remember_me');
  }

  /// Save username locally if "Remember Me" is checked
  static Future<void> saveAuthLocal(String username) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('saved_username', username);
    await prefs.setBool('remember_me', true);
  }

  /// Get saved username from local storage
  static Future<String?> getSavedUsername() async {
    final prefs = await SharedPreferences.getInstance();
    final rememberMe = prefs.getBool('remember_me') ?? false;
    if (rememberMe) {
      return prefs.getString('saved_username');
    }
    return null;
  }

  /// Check if there's saved authentication
  static Future<bool> hasSavedAuth() async {
    final prefs = await SharedPreferences.getInstance();
    final rememberMe = prefs.getBool('remember_me') ?? false;
    final savedUsername = prefs.getString('saved_username');
    return rememberMe && savedUsername != null && savedUsername.isNotEmpty;
  }

  /// Clear saved authentication (used when user logs out)
  static Future<void> clearAuthLocal() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('saved_username');
    await prefs.remove('remember_me');
  }

  /// Get headers with auth token for API requests
  static Map<String, String> getAuthHeaders() {
    return {
      'Content-Type': 'application/json',
      'Accept': 'application/json',
      if (_token != null) 'Authorization': 'Bearer $_token',
    };
  }
}
