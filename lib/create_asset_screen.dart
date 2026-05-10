import 'package:flutter/material.dart';
import '../models/asset_model.dart';

class CreateAssetScreen extends StatelessWidget {
  final Asset? asset;
  const CreateAssetScreen({super.key, this.asset});

  @override
  Widget build(BuildContext context) {
    final isEdit = asset != null;
    return Scaffold(
      appBar: AppBar(title: Text(isEdit ? 'Edit Asset' : 'Create Asset')),
      body: Center(
        child: Text(
          isEdit
              ? 'Edit form for asset #${asset?.assetId ?? ''} goes here'
              : 'Asset creation form goes here',
          style: const TextStyle(fontSize: 20, color: Colors.grey),
        ),
      ),
    );
  }
}
