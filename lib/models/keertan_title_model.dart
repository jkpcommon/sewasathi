class KirtanTitle {
  final int id;
  final String kirtanCode;
  final String kirtanTitle;

  KirtanTitle({
    required this.id,
    required this.kirtanCode,
    required this.kirtanTitle,
  });

  /// Factory constructor to create from JSON
  factory KirtanTitle.fromJson(Map<String, dynamic> json) {
    return KirtanTitle(
      id: json['id'] ?? 0,
      kirtanCode: json['keertan_code'] ?? json['kirtan_code'] ?? '',
      kirtanTitle: json['keertan_title'] ?? json['kirtan_title'] ?? '',
    );
  }

  /// Convert to JSON
  Map<String, dynamic> toJson() {
    return {'id': id, 'keertan_code': kirtanCode, 'keertan_title': kirtanTitle};
  }

  @override
  String toString() => '$kirtanTitle ($kirtanCode)';
}
