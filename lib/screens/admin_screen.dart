import 'package:flutter/material.dart';
import 'dart:io' show Platform;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'view_teams_screen.dart';
import 'view_users_screen.dart';
import 'default_values_screen.dart';
import 'data_source_management_screen.dart';

class AdminScreen extends StatefulWidget {
  const AdminScreen({super.key});

  @override
  State<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends State<AdminScreen> {
  // Track the currently selected tab
  int _selectedTab = 0;

  // The list of screens for each tab
  final List<Widget> _pages = [
    const ViewTeamsScreen(),
    const ViewUsersScreen(),
    const DefaultValuesScreen(),
    const DataSourceManagementScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    Widget scaffold = Scaffold(
      appBar: AppBar(title: const Text('Admin Management'), elevation: 2),
      // Display the page corresponding to the selected index
      body: IndexedStack(index: _selectedTab, children: _pages),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _selectedTab,
        onTap: (index) {
          setState(() {
            _selectedTab = index;
          });
        },
        // Styling to match your previous 4-tab setup
        type: BottomNavigationBarType.fixed,
        selectedItemColor: const Color(
          0xFF8B0000,
        ), // Dark Red matching your style
        unselectedItemColor: Colors.grey,
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.group), label: 'Teams'),
          BottomNavigationBarItem(icon: Icon(Icons.people), label: 'Users'),
          BottomNavigationBarItem(
            icon: Icon(Icons.settings),
            label: 'Defaults',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.storage),
            label: 'Data Source',
          ),
        ],
      ),
    );

    // Apply platform-specific scaling for Android if necessary
    if (!kIsWeb && Platform.isAndroid) {
      final baseTheme = Theme.of(context);
      scaffold = Theme(
        data: baseTheme.copyWith(
          textTheme: baseTheme.textTheme.apply(fontSizeFactor: 0.92),
        ),
        child: scaffold,
      );
    }

    // Return scaffold without keyboard listener (sub-screens have their own)
    return scaffold;
  }
}
