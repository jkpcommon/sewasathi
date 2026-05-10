class LyricsRecord {
  final int id;
  final String keertan_title;
  final String hindi_keertan_title;
  final String line_text;
  final String sankirtan_code;

  LyricsRecord({
    required this.id,
    required this.keertan_title,
    required this.hindi_keertan_title,
    required this.line_text,
    required this.sankirtan_code,
  });

  factory LyricsRecord.fromJson(Map<String, dynamic> json) {
    return LyricsRecord(
      id: json['id'] ?? 0,
      keertan_title: json['keertan_title'] ?? '',
      hindi_keertan_title: json['hindi_keertan_title'] ?? '',
      line_text: json['line_text'] ?? '',
      sankirtan_code: json['sankirtan_code'] ?? '',
    );
  }
}
