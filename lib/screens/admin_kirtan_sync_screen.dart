import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'dart:async';

/// Admin panel screen for syncing Kirtan Lyrics from master API
///
/// Features:
/// - Sync single audio by ID
/// - Sync batch of audio IDs
/// - View sync status
/// - Display results and errors
class AdminKirtanSyncScreen extends StatefulWidget {
  const AdminKirtanSyncScreen({super.key});

  @override
  State<AdminKirtanSyncScreen> createState() => _AdminKirtanSyncScreenState();
}

class _AdminKirtanSyncScreenState extends State<AdminKirtanSyncScreen> {
  static const String apiBaseUrl = 'http://apiknmam.kripalunidhi.org/api';

  // UI State
  bool _isSyncing = false;
  String? _syncMessage;
  bool _isSuccess = false;
  int _syncedCount = 0;

  // Controllers
  late TextEditingController _audioIdController;
  late TextEditingController _batchAudioIdsController;

  // Sync Status
  Map<String, dynamic>? _syncStatus;

  @override
  void initState() {
    super.initState();
    _audioIdController = TextEditingController();
    _batchAudioIdsController = TextEditingController();
    _loadSyncStatus();
  }

  @override
  void dispose() {
    _audioIdController.dispose();
    _batchAudioIdsController.dispose();
    super.dispose();
  }

  /// Load sync status from API
  Future<void> _loadSyncStatus() async {
    try {
      final response = await http
          .get(
            Uri.parse('$apiBaseUrl/admin/sync-status'),
            headers: {'Accept': 'application/json'},
          )
          .timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        setState(() {
          _syncStatus = data['data'];
        });
      }
    } catch (e) {
      print('Error loading sync status: $e');
    }
  }

  /// Sync single audio ID
  Future<void> _syncSingleAudio() async {
    final audioId = _audioIdController.text.trim();

    if (audioId.isEmpty) {
      _showMessage('Please enter an audio ID', isSuccess: false);
      return;
    }

    await _performSync(
      uri: Uri.parse('$apiBaseUrl/admin/sync-kirtan-lyrics?audio_id=$audioId'),
      method: 'POST',
      body: null,
    );
  }

  /// Sync batch of audio IDs
  Future<void> _syncBatch() async {
    final idsString = _batchAudioIdsController.text.trim();

    if (idsString.isEmpty) {
      _showMessage(
        'Please enter audio IDs (comma-separated)',
        isSuccess: false,
      );
      return;
    }

    try {
      final audioIds =
          idsString.split(',').map((id) => int.parse(id.trim())).toList();

      await _performSync(
        uri: Uri.parse('$apiBaseUrl/admin/sync-kirtan-lyrics-batch'),
        method: 'POST',
        body: jsonEncode({'audio_ids': audioIds}),
      );
    } catch (e) {
      _showMessage('Invalid audio IDs format', isSuccess: false);
    }
  }

  /// Common sync API call
  Future<void> _performSync({
    required Uri uri,
    required String method,
    required String? body,
  }) async {
    setState(() {
      _isSyncing = true;
      _syncMessage = 'Syncing...';
    });

    try {
      final response = await http
          .post(uri, headers: {'Content-Type': 'application/json'}, body: body)
          .timeout(const Duration(seconds: 60));

      final data = jsonDecode(response.body);

      if (response.statusCode == 200 && data['success'] == true) {
        final syncedCount =
            data['synced_count'] ?? data['synced_audios']?.length ?? 0;

        _showMessage(
          data['message'] ?? 'Sync completed successfully',
          isSuccess: true,
        );

        setState(() => _syncedCount = syncedCount);
        await _loadSyncStatus();
      } else {
        _showMessage(data['message'] ?? 'Sync failed', isSuccess: false);
      }
    } on TimeoutException {
      _showMessage(
        'Request timed out. Check your connection.',
        isSuccess: false,
      );
    } catch (e) {
      _showMessage('Error: ${e.toString()}', isSuccess: false);
    } finally {
      setState(() => _isSyncing = false);
    }
  }

  /// Show message to user
  void _showMessage(String message, {required bool isSuccess}) {
    setState(() {
      _syncMessage = message;
      _isSuccess = isSuccess;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('🎵 Sync Kirtan Lyrics'),
        backgroundColor: Colors.blue,
        centerTitle: true,
        elevation: 2,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Status Card
            _buildStatusCard(),
            const SizedBox(height: 24),

            // Sync Single Audio Section
            _buildSyncSingleSection(),
            const SizedBox(height: 24),

            // Sync Batch Section
            _buildSyncBatchSection(),
            const SizedBox(height: 24),

            // Message Display
            if (_syncMessage != null) _buildMessageCard(),
          ],
        ),
      ),
    );
  }

  /// Status Card Widget
  Widget _buildStatusCard() {
    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              '📊 Sync Status',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: Colors.blue,
              ),
            ),
            const SizedBox(height: 12),
            if (_syncStatus != null) ...[
              _statusRow(
                'Total Kirtans',
                _syncStatus!['total_kirtans'].toString(),
              ),
              _statusRow(
                'Unique Audios',
                _syncStatus!['unique_audio_ids'].toString(),
              ),
              _statusRow(
                'Last Updated',
                _formatDateTime(_syncStatus!['last_updated']),
              ),
            ] else
              const Text(
                'Loading status...',
                style: TextStyle(color: Colors.grey),
              ),
          ],
        ),
      ),
    );
  }

  /// Sync Single Audio Section
  Widget _buildSyncSingleSection() {
    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              '🔄 Sync Single Audio',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _audioIdController,
              enabled: !_isSyncing,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                hintText: 'Enter audio ID (e.g., 330525088)',
                prefixIcon: const Icon(Icons.numbers),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 12,
                ),
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _isSyncing ? null : _syncSingleAudio,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.blue,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                child: Text(
                  _isSyncing ? '⏳ Syncing...' : '➕ Sync Single',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Sync Batch Section
  Widget _buildSyncBatchSection() {
    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              '📋 Sync Batch',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _batchAudioIdsController,
              enabled: !_isSyncing,
              keyboardType: TextInputType.number,
              maxLines: 3,
              decoration: InputDecoration(
                hintText:
                    'Enter audio IDs separated by commas\n'
                    'e.g., 330525088, 330525089, 330525090',
                prefixIcon: const Icon(Icons.list),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 12,
                ),
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _isSyncing ? null : _syncBatch,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.green,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                child: Text(
                  _isSyncing ? '⏳ Syncing...' : '📤 Sync Batch',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Message Card Widget
  Widget _buildMessageCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _isSuccess ? Colors.green[50] : Colors.red[50],
        border: Border.all(
          color: _isSuccess ? Colors.green : Colors.red,
          width: 1.5,
        ),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                _isSuccess ? Icons.check_circle : Icons.error,
                color: _isSuccess ? Colors.green : Colors.red,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  _syncMessage!,
                  style: TextStyle(
                    color: _isSuccess ? Colors.green[900] : Colors.red[900],
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
          if (_syncedCount > 0) ...[
            const SizedBox(height: 8),
            Text(
              '✅ Synced: $_syncedCount kirtans',
              style: TextStyle(color: Colors.green[700], fontSize: 12),
            ),
          ],
        ],
      ),
    );
  }

  /// Status Row Helper
  Widget _statusRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(color: Colors.grey, fontSize: 12)),
          Text(
            value,
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
          ),
        ],
      ),
    );
  }

  /// Format DateTime
  String _formatDateTime(String? dateString) {
    if (dateString == null) return 'Never';
    try {
      final dateTime = DateTime.parse(dateString);
      return '${dateTime.year}-${dateTime.month.toString().padLeft(2, '0')}-${dateTime.day.toString().padLeft(2, '0')} ${dateTime.hour.toString().padLeft(2, '0')}:${dateTime.minute.toString().padLeft(2, '0')}';
    } catch (e) {
      return 'Unknown';
    }
  }
}
