import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

class DailyScreen extends StatelessWidget {
  const DailyScreen({super.key});

  // NOTE: This API key is embedded in the app binary.
  // For production, prefer calling Drive via a backend service.
  static const String _apiKey = 'AIzaSyBosJxZMpjTYlj6cwPT7SKdUnatOLF7BKY';

  // Parent folder that contains date-wise subfolders like 01.02.2026
  static const String _rootFolderId = '1E0hto0uiOpHGvigmQHqte-JcMugYhddY';

  Future<List<_DriveImageFile>> _fetchDriveImages() async {
    // Build candidate folder names in DD.MM.YYYY format (e.g. 12.02.2026)
    String formatDate(DateTime dt) {
      final d = dt.day.toString().padLeft(2, '0');
      final m = dt.month.toString().padLeft(2, '0');
      final y = dt.year.toString();
      return '$d.$m.$y';
    }

    final nowLocal = DateTime.now();
    final nowIst = nowLocal.toUtc().add(const Duration(hours: 5, minutes: 30));

    final candidateNames = <String>{formatDate(nowLocal), formatDate(nowIst)};

    String todayFolderId = '';
    String lastApiResponse = '';
    int lastStatusCode = 0;

    // DEBUG: First list ALL subfolders in the parent to see what exists
    final debugUri = Uri.https('www.googleapis.com', '/drive/v3/files', {
      'q':
          "'$_rootFolderId' in parents and mimeType = 'application/vnd.google-apps.folder' and trashed = false",
      'fields': 'files(id,name)',
      'key': _apiKey,
      'pageSize': '50',
    });
    final debugResponse = await http.get(debugUri);
    final allFolders = debugResponse.body;

    // Step 1: Find today's subfolder inside the root folder, trying
    // both local-date and IST-date names to avoid timezone issues
    for (final name in candidateNames) {
      final folderUri = Uri.https('www.googleapis.com', '/drive/v3/files', {
        'q':
            "'$_rootFolderId' in parents and mimeType = 'application/vnd.google-apps.folder' and name = '$name' and trashed = false",
        'fields': 'files(id,name)',
        'key': _apiKey,
      });

      final folderResponse = await http.get(folderUri);
      lastStatusCode = folderResponse.statusCode;
      lastApiResponse = folderResponse.body;

      if (folderResponse.statusCode != 200) {
        throw Exception('API error ($lastStatusCode): $lastApiResponse');
      }

      final folderData =
          jsonDecode(folderResponse.body) as Map<String, dynamic>;
      final folderFiles = (folderData['files'] as List<dynamic>? ?? [])
          .cast<Map<String, dynamic>>();

      if (folderFiles.isNotEmpty) {
        todayFolderId = folderFiles.first['id'] as String? ?? '';
        if (todayFolderId.isNotEmpty) {
          break;
        }
      }
    }

    if (todayFolderId.isEmpty) {
      // Debug: show which folder names were searched and all available folders
      throw Exception(
        'Searched: ${candidateNames.join(", ")}\nAll folders in parent:\n$allFolders',
      );
    }

    // Step 2: Load all images from today's folder
    final uri = Uri.https('www.googleapis.com', '/drive/v3/files', {
      'q':
          "'$todayFolderId' in parents and mimeType contains 'image/' and trashed = false",
      'fields': 'files(id,name,thumbnailLink)',
      'key': _apiKey,
    });

    final response = await http.get(uri);

    if (response.statusCode != 200) {
      throw Exception(
        'Failed to load images from Drive (${response.statusCode})',
      );
    }

    final data = jsonDecode(response.body) as Map<String, dynamic>;
    final files = (data['files'] as List<dynamic>? ?? [])
        .cast<Map<String, dynamic>>();

    return files.map((file) {
      final id = file['id'] as String? ?? '';
      final name = file['name'] as String? ?? '';
      String thumbUrl = (file['thumbnailLink'] as String?) ?? '';

      if (thumbUrl.isEmpty && id.isNotEmpty) {
        thumbUrl = 'https://drive.google.com/thumbnail?id=$id&sz=w400-h400';
      }

      final fullUrl = id.isEmpty ? '' : 'https://drive.google.com/uc?id=$id';

      return _DriveImageFile(
        id: id,
        name: name,
        thumbnailUrl: thumbUrl,
        fullImageUrl: fullUrl,
      );
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Daily')),
      body: FutureBuilder<List<_DriveImageFile>>(
        future: _fetchDriveImages(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Text(
                  'Could not load Daily images.\n${snapshot.error}',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }

          final files = snapshot.data ?? const <_DriveImageFile>[];

          if (files.isEmpty) {
            return const Center(
              child: Text('No Daily images found for today.'),
            );
          }

          return Padding(
            padding: const EdgeInsets.all(8.0),
            child: GridView.builder(
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                mainAxisSpacing: 8,
                crossAxisSpacing: 8,
              ),
              itemCount: files.length,
              itemBuilder: (context, index) {
                final file = files[index];
                return GestureDetector(
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => DailyImageViewerPage(
                          files: files,
                          initialIndex: index,
                        ),
                      ),
                    );
                  },
                  child: _DailyImageCard(file: file),
                );
              },
            ),
          );
        },
      ),
    );
  }
}

class _DriveImageFile {
  const _DriveImageFile({
    required this.id,
    required this.name,
    required this.thumbnailUrl,
    required this.fullImageUrl,
  });

  final String id;
  final String name;
  final String thumbnailUrl;
  final String fullImageUrl;
}

class DailyImageViewerPage extends StatefulWidget {
  const DailyImageViewerPage({
    super.key,
    required this.files,
    required this.initialIndex,
  });

  final List<_DriveImageFile> files;
  final int initialIndex;

  @override
  State<DailyImageViewerPage> createState() => _DailyImageViewerPageState();
}

class _DailyImageViewerPageState extends State<DailyImageViewerPage> {
  late final PageController _pageController;
  late int _currentIndex;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex.clamp(0, widget.files.length - 1);
    _pageController = PageController(initialPage: _currentIndex);
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: Text(
          '${_currentIndex + 1} / ${widget.files.length}',
          style: const TextStyle(color: Colors.white),
        ),
      ),
      body: PageView.builder(
        controller: _pageController,
        itemCount: widget.files.length,
        onPageChanged: (index) {
          setState(() {
            _currentIndex = index;
          });
        },
        itemBuilder: (context, index) {
          final file = widget.files[index];
          final url = file.fullImageUrl.isNotEmpty
              ? file.fullImageUrl
              : file.thumbnailUrl;

          if (url.isEmpty) {
            return Center(
              child: Icon(
                Icons.image_not_supported,
                color: Colors.white70,
                size: 64,
              ),
            );
          }

          return Center(
            child: InteractiveViewer(
              child: Image.network(
                url,
                fit: BoxFit.contain,
                loadingBuilder: (context, child, loadingProgress) {
                  if (loadingProgress == null) return child;
                  return const Center(
                    child: CircularProgressIndicator(color: Colors.white),
                  );
                },
                errorBuilder: (context, error, stackTrace) => const Center(
                  child: Icon(
                    Icons.broken_image,
                    color: Colors.white70,
                    size: 64,
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _DailyImageCard extends StatelessWidget {
  const _DailyImageCard({required this.file});

  final _DriveImageFile file;

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: file.thumbnailUrl.isEmpty
                ? Container(
                    color: Colors.blueGrey.shade50,
                    child: const Icon(Icons.image, size: 40),
                  )
                : Image.network(
                    file.thumbnailUrl,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) => Container(
                      color: Colors.blueGrey.shade50,
                      child: const Icon(Icons.broken_image, size: 40),
                    ),
                  ),
          ),
          Padding(
            padding: const EdgeInsets.all(6.0),
            child: Text(
              file.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
        ],
      ),
    );
  }
}
