import '../../../../core/utils/text_normalizer.dart';
import '../entities/card_details.dart';
import '../validators/luhn_validator.dart';

/// Manual parser for credit/debit card OCR output.
///
/// Pipeline:
///   1. Split raw text into lines.
///   2. For each line:
///      - Strip non-PAN noise; pick out runs of 12–19 OCR-confused digits/letters.
///      - Normalize OCR misreads (O→0, I→1, B→8 …) inside numeric runs only.
///      - Validate against Luhn; keep the first valid one.
///   3. Scan all tokens for expiry patterns: `MM/YY`, `MM-YY`, `MMYY`, `MM/YYYY`.
///   4. Fallback to a name heuristic: an uppercase line of 2+ alphabetic words
///      that isn't a bank-name keyword.
///   5. Brand detection from BIN prefix once the PAN is locked in.
class CardParser {
  CardParser({LuhnValidator? luhn}) : _luhn = luhn ?? const LuhnValidator();

  final LuhnValidator _luhn;

  CardDetails parse(String rawText) {
    if (rawText.trim().isEmpty) {
      return const CardDetails();
    }

    final List<String> lines = TextNormalizer.nonEmptyLines(rawText);

    final String? pan = _findPan(lines);
    final _Expiry? expiry = _findExpiry(rawText);
    final String? name = _findHolderName(lines);

    return CardDetails(
      cardNumber: pan,
      expiryMonth: expiry?.month,
      expiryYear: expiry?.year,
      holderName: name,
      brand: _detectBrand(pan),
      isLuhnValid: pan != null && _luhn.isValid(pan),
    );
  }

  // ---- PAN detection -------------------------------------------------------

  /// Card numbers on real cards are usually a 4-group spaced sequence, but
  /// OCR may drop a group or merge groups. We treat any token of 12–19
  /// digit-ish characters (after letter→digit normalization) as a candidate,
  /// and prefer the first Luhn-valid one.
  String? _findPan(List<String> lines) {
    // We collect *all* digit-runs across lines, keeping order. Some cards
    // print the PAN with embedded chip-text or "Member since" lines mid-PAN;
    // those rarely look like 12+ continuous OCR-digit chars.
    final List<String> candidates = <String>[];

    final RegExp candidateRe = RegExp(r'[\dOoIilBbSsZzGgTtAaQqDd|]{12,}');
    for (final String line in lines) {
      // 1) Single-token candidates (no spaces).
      for (final RegExpMatch m in candidateRe.allMatches(line)) {
        final String numeric = TextNormalizer.digitize(m.group(0)!);
        final String only = TextNormalizer.digitsOnly(numeric);
        if (only.length >= 12 && only.length <= 19) candidates.add(only);
      }
      // 2) Whole-line candidate: strip everything except plausible digit-ish
      //    chars and spaces, then drop spaces. Captures "4111 1111 1111 1111".
      final String compact = TextNormalizer.digitsOnly(
        TextNormalizer.digitize(
          line.replaceAll(RegExp(r'[^\dOoIilBbSsZzGgTtAaQqDd| -]'), ''),
        ),
      );
      if (compact.length >= 12 && compact.length <= 19) {
        candidates.add(compact);
      }
    }

    // Deduplicate preserving order.
    final List<String> uniq = <String>[];
    for (final String c in candidates) {
      if (!uniq.contains(c)) uniq.add(c);
    }

    // Prefer the first Luhn-valid candidate.
    for (final String c in uniq) {
      if (_luhn.isValid(c)) return c;
    }
    // No Luhn match — be very conservative about the fallback. A confidently
    // wrong PAN (built by accidentally splicing the expiry "0822" into a
    // longer digit run) is worse than no PAN at all. Require:
    //   - a known BIN prefix, AND
    //   - canonical length (13, 15, 16, 17, 18 or 19 — i.e. plausible),
    //   - and we score by proximity to 16 digits.
    final List<String> fallback = uniq
        .where(_hasKnownBin)
        .where((String c) {
          final int n = c.length;
          return n == 13 || n == 15 || n == 16 || n == 19;
        })
        .toList()
      ..sort((String a, String b) {
        final int distA = (a.length - 16).abs();
        final int distB = (b.length - 16).abs();
        return distA - distB;
      });
    if (fallback.isNotEmpty) return fallback.first;
    return null;
  }

  bool _hasKnownBin(String pan) => _detectBrand(pan) != CardBrand.unknown;

  // ---- Expiry detection ----------------------------------------------------

  // Expiry must have a clear separator. We tighten the regex so that a bare
  // 4-digit chunk inside a PAN doesn't get pulled in as month+year.
  static final RegExp _expirySeparatedRe = RegExp(
    r'(?<![0-9])(0[1-9]|1[0-2])\s*[/\-\.]\s*(\d{2}|\d{4})(?![0-9])',
  );
  // Tight-MMYY form: exactly 4 digits surrounded by non-digit boundaries,
  // *and* near a known expiry keyword on the same line.
  static final RegExp _expiryMmyyRe =
      RegExp(r'(?<![0-9])(0[1-9]|1[0-2])(\d{2})(?![0-9])');
  static final RegExp _expiryKeywordRe = RegExp(
    r'(EXP|EXPIRY|VALID|THRU|GOOD\s+THRU)',
    caseSensitive: false,
  );

  _Expiry? _findExpiry(String raw) {
    final List<String> lines = TextNormalizer.nonEmptyLines(raw);
    _Expiry? bestExpiry;
    int bestYear = -1;

    void considerMatch(String mm, String yy) {
      final String year4 = yy.length == 2 ? '20$yy' : yy;
      final int y = int.tryParse(year4) ?? -1;
      if (y < 2000 || y > 2099) return;
      if (y > bestYear) {
        bestYear = y;
        bestExpiry = _Expiry(mm, year4);
      }
    }

    for (final String line in lines) {
      for (final RegExpMatch m in _expirySeparatedRe.allMatches(line)) {
        considerMatch(m.group(1)!, m.group(2)!);
      }
      // Allow bare MMYY only when the line clearly mentions an expiry keyword,
      // so we don't grab the first 4 chars of a card number.
      if (_expiryKeywordRe.hasMatch(line)) {
        for (final RegExpMatch m in _expiryMmyyRe.allMatches(line)) {
          considerMatch(m.group(1)!, m.group(2)!);
        }
      }
      // Or a line that is *only* a 4-digit MMYY (no other content).
      final String compact = line.replaceAll(RegExp(r'\s'), '');
      if (compact.length == 4 && RegExp(r'^[0-9]{4}$').hasMatch(compact)) {
        final RegExpMatch? m = _expiryMmyyRe.firstMatch(compact);
        if (m != null) considerMatch(m.group(1)!, m.group(2)!);
      }
    }
    return bestExpiry;
  }

  // ---- Holder name detection ----------------------------------------------

  static final Set<String> _nameStopwords = <String>{
    // Brands.
    'VISA', 'MASTERCARD', 'MASTER', 'AMERICAN', 'EXPRESS', 'DISCOVER',
    'RUPAY', 'JCB', 'DINERS', 'CLUB', 'INTERNATIONAL',
    // Card tiers / categories.
    'CARD', 'DEBIT', 'CREDIT', 'PLATINUM', 'GOLD', 'SILVER', 'WORLD',
    'CLASSIC', 'BUSINESS', 'CORPORATE', 'PREPAID', 'REWARDS',
    // Label fragments that appear *near* the PAN and easily look like a name.
    'VALID', 'THRU', 'FROM', 'EXPIRES', 'EXPIRY', 'GOOD', 'UNTIL',
    'MONTH', 'YEAR', 'MONT', 'YR', 'MM', 'YY', 'YYYY',
    'AUTHORIZED', 'SIGNATURE', 'CUSTOMER', 'HOLDER', 'NAME',
    'CARDHOLDER', 'CARDMEMBER', 'MEMBER', 'SINCE',
    // Bank-name tokens (Indian + a handful of MENA banks).
    'BANK', 'SBI', 'HDFC', 'ICICI', 'AXIS', 'KOTAK', 'PNB', 'BOB',
    'CANARA', 'YES', 'QNB', 'ALAHLI', 'NBE', 'CIB',
    // Chip / payment-tech labels.
    'CHIP', 'CONTACTLESS', 'EMV', 'PAYWAVE', 'PAYPASS',
  };

  /// Tokens that, when *all* words on the line belong here, indicate the
  /// line is a label row ("MONTH YEAR", "VALID THRU", "GOOD THRU") rather
  /// than an actual cardholder name.
  static final Set<String> _labelOnlyWords = <String>{
    'MONTH', 'MONT', 'YEAR', 'VALID', 'THRU', 'GOOD', 'FROM',
    'EXPIRES', 'EXPIRY', 'NAME', 'CARDHOLDER', 'HOLDER', 'AUTHORIZED',
    'SIGNATURE', 'YR', 'MM', 'YY',
  };

  /// Picks the first line that looks like a person's name:
  ///  - all-uppercase or title-case
  ///  - 2-4 word tokens
  ///  - alphabetic-only tokens (with optional dot/apostrophe)
  ///  - none of the tokens is a stopword (VISA, BANK, …)
  String? _findHolderName(List<String> lines) {
    for (final String line in lines) {
      final String cleaned = line
          .replaceAll(RegExp(r"[^A-Za-z\.\'’\s]"), ' ')
          .replaceAll(RegExp(r'\s+'), ' ')
          .trim();
      if (cleaned.isEmpty) continue;
      final List<String> words = cleaned.split(' ');
      if (words.length < 2 || words.length > 5) continue;

      bool allAlpha = true;
      bool hasStopword = false;
      bool mostlyUppercase = true;
      int labelWordCount = 0;
      for (final String w in words) {
        // Allow single-letter middle initials (e.g. "JOHN D DOE", "PRIYA S.").
        final bool isInitial = RegExp(r"^[A-Za-z]\.?$").hasMatch(w);
        if (!isInitial && w.length < 2) {
          allAlpha = false;
          break;
        }
        if (!RegExp(r"^[A-Za-z][A-Za-z\.\'’]*$").hasMatch(w)) {
          allAlpha = false;
          break;
        }
        final String upper = w.toUpperCase();
        if (_nameStopwords.contains(upper)) {
          hasStopword = true;
          break;
        }
        if (_labelOnlyWords.contains(upper)) {
          labelWordCount += 1;
        }
        if (w != w.toUpperCase() && !_isTitleCase(w)) {
          mostlyUppercase = false;
        }
      }
      if (!allAlpha || hasStopword) continue;
      if (!mostlyUppercase) continue;
      // If every word on the line is a label fragment ("MONTH YEAR",
      // "VALID THRU"), it's a card label, not a name.
      if (labelWordCount == words.length) continue;
      return words.map((String w) => w.toUpperCase()).join(' ');
    }
    return null;
  }

  bool _isTitleCase(String w) =>
      w[0].toUpperCase() == w[0] && w.substring(1).toLowerCase() == w.substring(1);

  // ---- Brand detection -----------------------------------------------------

  CardBrand _detectBrand(String? pan) {
    if (pan == null || pan.isEmpty) return CardBrand.unknown;
    final int n2 = int.tryParse(pan.substring(0, pan.length >= 2 ? 2 : 1)) ?? -1;
    final int n4 = pan.length >= 4 ? int.tryParse(pan.substring(0, 4)) ?? -1 : -1;
    final int n6 = pan.length >= 6 ? int.tryParse(pan.substring(0, 6)) ?? -1 : -1;

    if (pan.startsWith('4')) return CardBrand.visa;
    if (n2 >= 51 && n2 <= 55) return CardBrand.mastercard;
    if (n4 >= 2221 && n4 <= 2720) return CardBrand.mastercard;
    if (n2 == 34 || n2 == 37) return CardBrand.amex;
    if (pan.startsWith('6011') || n2 == 65) return CardBrand.discover;
    if (n6 >= 622126 && n6 <= 622925) return CardBrand.discover;
    if (n4 == 6500 || n4 == 5081 || n4 == 5082 || pan.startsWith('60')) {
      return CardBrand.rupay;
    }
    if (n2 == 36 || n2 == 30 || n2 == 38) return CardBrand.dinersClub;
    if (pan.startsWith('35')) return CardBrand.jcb;
    return CardBrand.unknown;
  }
}

class _Expiry {
  _Expiry(this.month, this.year);
  final String month;
  final String year;
}
