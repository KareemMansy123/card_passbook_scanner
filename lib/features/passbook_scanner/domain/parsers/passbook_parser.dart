import '../../../../core/utils/text_normalizer.dart';
import '../entities/bank_details.dart';

/// Manual parser for Indian-style bank passbook OCR output.
///
/// Strategy:
///   1. Split into trimmed lines.
///   2. Find an IFSC: 11 chars, 4 letters + '0' + 6 alphanumerics.
///   3. Find an account number using a scoring heuristic:
///      - The token must be 9–18 digits long after OCR normalization.
///      - Adjacent / same-line keywords ("A/C", "ACCOUNT", "ACC NO", "AC NO")
///        score the highest.
///      - Otherwise prefer the longest pure-digit run that is NOT the IFSC's
///        6-digit branch code and not a date / pincode / mobile (10 digits
///        starting with 6-9 are deprioritized).
///   4. Account holder name: explicit "NAME:" line wins; otherwise first
///      uppercase 2-4 word line that isn't a bank/branch keyword.
///   5. Bank name: any line that contains "BANK" once we've cleaned it.
class PassbookParser {
  const PassbookParser();

  BankDetails parse(String rawText) {
    if (rawText.trim().isEmpty) return const BankDetails();

    final List<String> lines = TextNormalizer.nonEmptyLines(rawText);

    final String? ifsc = _findIfsc(lines);
    final String? account = _findAccountNumber(lines, ifsc: ifsc);
    final String? name = _findHolderName(lines);
    final String? bank = _findBankName(lines);

    return BankDetails(
      accountHolderName: name,
      accountNumber: account,
      ifscCode: ifsc,
      bankName: bank,
    );
  }

  // ---- IFSC ---------------------------------------------------------------

  /// Official RBI format: 4 letters + '0' (zero) + 6 alphanumerics.
  /// We're tolerant: OCR may turn the 5th char into the letter 'O'.
  static final RegExp _ifscRe =
      RegExp(r'\b([A-Z]{4})[0O]([A-Z0-9]{6})\b');

  String? _findIfsc(List<String> lines) {
    for (final String line in lines) {
      final String upper = line.toUpperCase();
      final RegExpMatch? m = _ifscRe.firstMatch(upper);
      if (m != null) {
        return '${m.group(1)}0${m.group(2)}';
      }
    }
    return null;
  }

  // ---- Account number -----------------------------------------------------

  /// Indian bank account numbers are typically 9–18 digits.
  static const int _minAcctLen = 9;
  static const int _maxAcctLen = 18;

  static final RegExp _digitRunRe = RegExp(r'\d{9,18}');
  static final RegExp _keywordRe = RegExp(
    r'(A\s*/\s*C|ACCOUNT|ACC\.?\s*NO|A\.?C\.?\s*NO|ACCT\.?\s*NO|CUSTOMER\s+ID)',
    caseSensitive: false,
  );

  String? _findAccountNumber(List<String> lines, {String? ifsc}) {
    final List<_AccountCandidate> candidates = <_AccountCandidate>[];

    for (int i = 0; i < lines.length; i++) {
      final String original = lines[i];
      // Normalize numeric-looking sequences so OCR misreads don't kill us.
      final String normalized = _normalizeForDigits(original);
      final bool keywordOnLine = _keywordRe.hasMatch(original);
      final bool keywordOnPrev = i > 0 && _keywordRe.hasMatch(lines[i - 1]);

      for (final RegExpMatch m in _digitRunRe.allMatches(normalized)) {
        final String digits = m.group(0)!;
        if (digits.length < _minAcctLen || digits.length > _maxAcctLen) continue;

        // Filter: 10-digit mobile-like numbers starting 6-9 are *usually*
        // phone numbers, not account numbers — score them low.
        final bool mobileLike =
            digits.length == 10 && RegExp(r'^[6-9]').hasMatch(digits);

        int score = 0;
        if (keywordOnLine) score += 100;
        if (keywordOnPrev) score += 60;
        score += digits.length; // longer is generally better
        if (mobileLike) score -= 50;
        // Penalize matches that are wedged inside the IFSC suffix.
        if (ifsc != null && ifsc.contains(digits)) score -= 80;

        candidates.add(_AccountCandidate(digits, score));
      }
    }

    if (candidates.isEmpty) return null;
    candidates.sort((_AccountCandidate a, _AccountCandidate b) =>
        b.score.compareTo(a.score));
    return candidates.first.value;
  }

  /// Within a line, replace common OCR digit-confusions but ONLY in tokens
  /// that look mostly numeric (so we don't mangle names containing 'O' or 'I').
  String _normalizeForDigits(String line) {
    final StringBuffer out = StringBuffer();
    final List<String> tokens = line.split(RegExp(r'\s+'));
    for (int i = 0; i < tokens.length; i++) {
      final String token = tokens[i];
      final int digitCount =
          token.replaceAll(RegExp(r'[^0-9]'), '').length;
      // If a token is at least 70% digits AND at least 9 chars long, fix
      // letter→digit confusions inside it. The 0.7 threshold keeps tokens
      // like 'SBIN0012345' (IFSC, ~55% digit) from being mangled.
      if (token.length >= 9 && digitCount / token.length >= 0.7) {
        out.write(TextNormalizer.digitize(token));
      } else {
        out.write(token);
      }
      if (i != tokens.length - 1) out.write(' ');
    }
    return out.toString();
  }

  // ---- Holder name --------------------------------------------------------

  static final RegExp _nameKeywordRe =
      RegExp(r'^(NAME|A/C\s*HOLDER|ACCOUNT\s*HOLDER|CUSTOMER\s*NAME)\s*[:\-]\s*(.+)$',
          caseSensitive: false);

  static final Set<String> _bankStopwords = <String>{
    'BANK', 'BRANCH', 'IFSC', 'MICR', 'PIN', 'CODE', 'ADDRESS', 'PASSBOOK',
    'SAVINGS', 'CURRENT', 'JOINT', 'STATEMENT', 'ACCOUNT', 'BALANCE',
    'CUSTOMER', 'ID', 'PHONE', 'MOBILE', 'EMAIL', 'INDIA', 'LIMITED', 'LTD',
    'SBIN', 'HDFC', 'ICIC', 'UTIB', 'PUNB', 'BKID',
    'ACCT', 'NO', 'NUMBER', 'HOLDER', 'NAME', 'TYPE', 'OPENING', 'DATE',
  };

  String? _findHolderName(List<String> lines) {
    // 1. Explicit `NAME: …` lines win.
    for (final String line in lines) {
      final RegExpMatch? m = _nameKeywordRe.firstMatch(line);
      if (m != null) {
        final String? candidate = _cleanName(m.group(2)!);
        if (candidate != null) return candidate;
      }
    }
    // 2. Heuristic fallback.
    for (final String line in lines) {
      final String? candidate = _cleanName(line);
      if (candidate != null) return candidate;
    }
    return null;
  }

  String? _cleanName(String input) {
    final String cleaned = input
        .replaceAll(RegExp(r"[^A-Za-z\.\'’\s]"), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    if (cleaned.isEmpty) return null;
    final List<String> words = cleaned.split(' ');
    if (words.length < 2 || words.length > 5) return null;
    for (final String w in words) {
      // Allow single-letter middle initials, e.g. "PRIYA S SHARMA".
      final bool isInitial = RegExp(r"^[A-Za-z]\.?$").hasMatch(w);
      if (!isInitial && w.length < 2) return null;
      if (_bankStopwords.contains(w.toUpperCase())) return null;
      if (!RegExp(r"^[A-Za-z][A-Za-z\.\'’]*$").hasMatch(w)) return null;
    }
    // Names are typically uppercase OR title case on passbooks.
    final bool isUpper = words.every((String w) => w == w.toUpperCase());
    final bool isTitle =
        words.every((String w) => w[0] == w[0].toUpperCase());
    if (!isUpper && !isTitle) return null;
    return words.map((String w) => _titleCase(w)).join(' ');
  }

  String _titleCase(String w) =>
      w[0].toUpperCase() + w.substring(1).toLowerCase();

  // ---- Bank name ----------------------------------------------------------

  String? _findBankName(List<String> lines) {
    for (final String line in lines) {
      final String upper = line.toUpperCase();
      if (upper.contains('BANK')) {
        // Trim down to the bank-name span.
        final String cleaned = upper
            .replaceAll(RegExp(r'[^A-Z\s]'), ' ')
            .replaceAll(RegExp(r'\s+'), ' ')
            .trim();
        if (cleaned.length >= 4 && cleaned.length <= 60) return cleaned;
      }
    }
    return null;
  }
}

class _AccountCandidate {
  _AccountCandidate(this.value, this.score);
  final String value;
  final int score;
}
