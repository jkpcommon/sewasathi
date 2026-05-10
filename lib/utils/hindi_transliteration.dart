/// Hindi Devanagari transliteration helper
class HindiTransliteration {
  /// Map of common Hindi Devanagari characters to Latin transliterations
  static const Map<String, String> hindiToLatinMap = {
    // Vowels
    'अ': 'a',
    'आ': 'aa',
    'इ': 'i',
    'ई': 'ee',
    'उ': 'u',
    'ऊ': 'oo',
    'ए': 'e',
    'ऐ': 'ai',
    'ओ': 'o',
    'औ': 'au',

    // Consonants
    'क': 'k',
    'ख': 'kh',
    'ग': 'g',
    'घ': 'gh',
    'ङ': 'ng',
    'च': 'ch',
    'छ': 'chh',
    'ज': 'j',
    'झ': 'jh',
    'ञ': 'ny',
    'ट': 't',
    'ठ': 'th',
    'ड': 'd',
    'ढ': 'dh',
    'ण': 'n',
    'त': 't',
    'थ': 'th',
    'द': 'd',
    'ध': 'dh',
    'न': 'n',
    'प': 'p',
    'फ': 'ph',
    'ब': 'b',
    'भ': 'bh',
    'म': 'm',
    'य': 'y',
    'र': 'r',
    'ल': 'l',
    'व': 'v',
    'श': 'sh',
    'ष': 'sh',
    'स': 's',
    'ह': 'h',
    'क्ष': 'ksh',
    'त्र': 'tr',
    'ज्ञ': 'gyn',

    // Vowel modifiers
    'ा': 'a',
    'ि': 'i',
    'ी': 'ee',
    'ु': 'u',
    'ू': 'oo',
    'े': 'e',
    'ै': 'ai',
    'ो': 'o',
    'ौ': 'au',

    // Other
    'ंः': 'h',
    'ं': 'n',
    'ः': 'h',
    'ँ': 'n',
  };

  /// Convert Hindi Devanagari text to Latin transliteration
  static String hindiToLatin(String text) {
    if (text.isEmpty) return '';

    String result = '';
    for (int i = 0; i < text.length; i++) {
      String char = text[i];
      result += hindiToLatinMap[char] ?? char;
    }
    return result.toLowerCase();
  }

  /// Normalize text for searching (handles both Latin and Devanagari)
  static String normalizeForSearch(String text) {
    // Convert to lowercase
    text = text.toLowerCase();

    // If text contains Hindi Devanagari characters, transliterate it
    if (_containsDevnagari(text)) {
      text = hindiToLatin(text);
    }

    return text.trim();
  }

  /// Check if text contains Devanagari characters
  static bool _containsDevnagari(String text) {
    // Devanagari Unicode range: U+0900 to U+097F
    final devanagariRegex = RegExp(r'[\u0900-\u097F]');
    return devanagariRegex.hasMatch(text);
  }

  /// Search helper - checks if haystack contains needle (supporting both Hindi and Latin)
  static bool searchContains(String haystack, String needle) {
    if (needle.isEmpty) return true;

    final normalizedHaystack = normalizeForSearch(haystack);
    final normalizedNeedle = normalizeForSearch(needle);

    return normalizedHaystack.contains(normalizedNeedle);
  }
}
