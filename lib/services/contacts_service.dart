import 'package:permission_handler/permission_handler.dart';
import 'package:flutter/foundation.dart';

class ContactsService {
  static final ContactsService _instance = ContactsService._internal();

  factory ContactsService() {
    return _instance;
  }

  ContactsService._internal();

  final List<String> _customNames = [];

  List<String> get customNames => _customNames;

  Future<void> initialize() async {
    // Request contact permission for future use
    await _requestContactPermission();
    debugPrint('📱 Contacts service initialized');
  }

  Future<bool> _requestContactPermission() async {
    final status = await Permission.contacts.request();
    return status.isGranted;
  }

  /// Filter contacts/names based on search query
  List<String> filterContacts(String query) {
    // Provide common name suggestions
    final suggestions = [
      'Shekhar',
      'Krish',
      'Mom',
      'Dad',
      'Brother',
      'Sister',
      'Friend',
      'Colleague',
      'Team',
      'Group',
    ];

    // Add any custom names saved by user
    final allNames = [...suggestions, ..._customNames];

    if (query.isEmpty) {
      return allNames;
    }

    return allNames
        .where((name) => name.toLowerCase().contains(query.toLowerCase()))
        .toList();
  }

  /// Add custom name to suggestions
  void addCustomName(String name) {
    if (name.isNotEmpty && !_customNames.contains(name)) {
      _customNames.add(name);
    }
  }
}
