import 'package:equatable/equatable.dart';

enum CardBrand { visa, mastercard, amex, discover, rupay, dinersClub, jcb, unknown }

class CardDetails extends Equatable {
  const CardDetails({
    this.cardNumber,
    this.expiryMonth,
    this.expiryYear,
    this.holderName,
    this.brand = CardBrand.unknown,
    this.isLuhnValid = false,
  });

  /// 13-19 digit PAN with no spaces. `null` if not detected.
  final String? cardNumber;

  /// Two-digit month string `01`..`12`.
  final String? expiryMonth;

  /// Four-digit year string, e.g. `2027`.
  final String? expiryYear;

  /// Card holder name as printed (uppercase). `null` if not detected.
  final String? holderName;

  final CardBrand brand;
  final bool isLuhnValid;

  bool get hasNumber => cardNumber != null && cardNumber!.isNotEmpty;
  bool get hasExpiry => expiryMonth != null && expiryYear != null;
  bool get isEmpty => !hasNumber && !hasExpiry && (holderName == null);

  /// Returns the PAN with all but the last 4 digits masked.
  /// Uses brand-aware grouping: Amex/Diners are 4-6-N, everything else is 4-4-4-N.
  String maskedNumber({String maskChar = 'X'}) {
    if (!hasNumber) return '';
    final String pan = cardNumber!;
    const int keep = 4;
    final String last =
        pan.length >= keep ? pan.substring(pan.length - keep) : pan;
    final int hiddenCount = pan.length - last.length;
    final String hidden = maskChar * hiddenCount;
    final String combined = '$hidden$last';

    final List<int> groups = _groupSizes(combined.length);
    final StringBuffer out = StringBuffer();
    int cursor = 0;
    for (int i = 0; i < groups.length; i++) {
      final int end = cursor + groups[i];
      out.write(combined.substring(cursor, end));
      if (i != groups.length - 1) out.write(' ');
      cursor = end;
    }
    return out.toString();
  }

  List<int> _groupSizes(int total) {
    if (brand == CardBrand.amex && total == 15) return <int>[4, 6, 5];
    if (brand == CardBrand.dinersClub && total == 14) return <int>[4, 6, 4];
    // Default: groups of four, last group absorbs the remainder.
    final List<int> groups = <int>[];
    int remaining = total;
    while (remaining > 4) {
      groups.add(4);
      remaining -= 4;
    }
    if (remaining > 0) groups.add(remaining);
    return groups;
  }

  String get formattedExpiry =>
      hasExpiry ? '$expiryMonth/${expiryYear!.substring(expiryYear!.length - 2)}' : '';

  @override
  List<Object?> get props => <Object?>[
        cardNumber,
        expiryMonth,
        expiryYear,
        holderName,
        brand,
        isLuhnValid,
      ];
}
