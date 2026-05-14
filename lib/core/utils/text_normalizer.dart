/// Shared text utilities for OCR cleanup.
///
/// OCR engines confuse glyphs: `O` ↔ `0`, `I/l` ↔ `1`, `Z` ↔ `2`, `S` ↔ `5`,
/// `B` ↔ `8`, `G` ↔ `6`. We never blindly globally replace these (it would
/// destroy the name field); instead the parsers selectively apply
/// [digitize] only on substrings already known to be numeric.
class TextNormalizer {
  const TextNormalizer._();

  /// Converts characters frequently misread as digits into digits.
  /// Only safe to apply on substrings that should be entirely numeric.
  static String digitize(String input) {
    final StringBuffer out = StringBuffer();
    for (int i = 0; i < input.length; i++) {
      final String ch = input[i];
      out.write(_digitMap[ch] ?? ch);
    }
    return out.toString();
  }

  /// Collapses runs of whitespace into a single space and trims.
  static String collapseWhitespace(String input) =>
      input.replaceAll(RegExp(r'\s+'), ' ').trim();

  /// Returns only ASCII digits from [input].
  static String digitsOnly(String input) =>
      input.replaceAll(RegExp(r'[^0-9]'), '');

  /// Splits multi-line text into trimmed, non-empty lines.
  static List<String> nonEmptyLines(String raw) => raw
      .split(RegExp(r'[\r\n]+'))
      .map((String l) => l.trim())
      .where((String l) => l.isNotEmpty)
      .toList(growable: false);

  static const Map<String, String> _digitMap = <String, String>{
    'O': '0', 'o': '0', 'Q': '0', 'D': '0',
    'I': '1', 'l': '1', '|': '1', 'i': '1',
    'Z': '2', 'z': '2',
    'B': '8',
    'S': '5', 's': '5',
    'G': '6',
    'T': '7',
    'A': '4',
  };
}
