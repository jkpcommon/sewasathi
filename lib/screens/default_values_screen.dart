import 'package:flutter/material.dart';

class DefaultValuesScreen extends StatelessWidget {
  const DefaultValuesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Default Values')),
      body: const Center(child: Text('Default values settings go here.')),
    );
  }
}
