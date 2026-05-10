class KirtanRecord {
  final String kirtanName;
  final String keertanTitleTranslated;
  final String sankirtanCode;
  final String keertanCode;
  final String bookName;
  final String pageNumber;
  final String madhuri;
  final String kirtanNumber;
  final String lineText;

  KirtanRecord({
    required this.kirtanName,
    required this.keertanTitleTranslated,
    required this.sankirtanCode,
    required this.keertanCode,
    this.bookName = '',
    this.pageNumber = '',
    this.madhuri = '',
    this.kirtanNumber = '',
    this.lineText = '',
  });

  bool matchesAdvancedFilters({
    required String searchQuery,
    required String bookName,
    required String pageNumber,
    required String madhuri,
    required String kirtanNumber,
  }) {
    String normalize(String s) =>
        s
            .toLowerCase()
            .replaceAll(RegExp(r"[!,.?;:'\-]"), '')
            .replaceAll(RegExp(r'\s+'), ' ')
            .trim();

    bool allWordsMatch(String query, String target) {
      final queryWords =
          normalize(query).split(' ').where((w) => w.isNotEmpty).toList();
      final targetNorm = normalize(target);
      return queryWords.every((word) => targetNorm.contains(word));
    }

    final query = searchQuery.trim();

    bool matchesText =
        query.isEmpty ||
        allWordsMatch(query, kirtanName) ||
        allWordsMatch(query, keertanTitleTranslated) ||
        allWordsMatch(query, sankirtanCode) ||
        allWordsMatch(query, keertanCode);

    bool matchesBook = bookName.isEmpty || this.bookName == bookName;
    bool matchesMadhuri = madhuri.isEmpty || this.madhuri == madhuri;
    bool matchesPage = pageNumber.isEmpty || this.pageNumber == pageNumber;
    bool matchesNumber =
        kirtanNumber.isEmpty || this.kirtanNumber == kirtanNumber;

    return matchesText &&
        matchesBook &&
        matchesMadhuri &&
        matchesPage &&
        matchesNumber;
  }
}
