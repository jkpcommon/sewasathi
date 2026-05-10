/// Model representing an image file from Google Drive.
class DriveImageFile {
  const DriveImageFile({
    required this.id,
    required this.name,
    required this.thumbnailUrl,
    required this.fullImageUrl,
  });

  final String id;
  final String name;
  final String thumbnailUrl;
  final String fullImageUrl;

  factory DriveImageFile.fromDriveApi(Map<String, dynamic> json) {
    final id = json['id'] as String? ?? '';
    final name = json['name'] as String? ?? '';
    String thumbUrl = (json['thumbnailLink'] as String?) ?? '';

    if (thumbUrl.isEmpty && id.isNotEmpty) {
      thumbUrl = 'https://drive.google.com/thumbnail?id=$id&sz=w400-h400';
    }

    final fullUrl = id.isEmpty ? '' : 'https://drive.google.com/uc?id=$id';

    return DriveImageFile(
      id: id,
      name: name,
      thumbnailUrl: thumbUrl,
      fullImageUrl: fullUrl,
    );
  }
}
