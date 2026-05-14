/// Implementation of the Luhn (mod-10) algorithm.
///
/// Spec: starting from the rightmost digit, double every second digit; if the
/// doubled value exceeds 9, subtract 9 (equivalent to summing its decimal
/// digits). The total — including the un-doubled positions — must be a
/// multiple of 10.
///
/// Manual implementation per assignment rules — no third-party library.
class LuhnValidator {
  const LuhnValidator();

  /// Returns true when [cardNumber] passes the Luhn check.
  /// Whitespace and dashes are stripped; non-digits cause a `false`.
  /// Cards shorter than 12 or longer than 19 digits are rejected to match
  /// real-world PAN length bounds (ISO/IEC 7812).
  bool isValid(String cardNumber) {
    final String stripped = cardNumber.replaceAll(RegExp(r'[\s-]'), '');
    if (stripped.isEmpty) return false;
    if (stripped.length < 12 || stripped.length > 19) return false;
    if (!_allDigits(stripped)) return false;

    int sum = 0;
    bool doubleIt = false;
    for (int i = stripped.length - 1; i >= 0; i--) {
      int digit = stripped.codeUnitAt(i) - 0x30; // '0'
      if (doubleIt) {
        digit *= 2;
        if (digit > 9) digit -= 9;
      }
      sum += digit;
      doubleIt = !doubleIt;
    }
    return sum % 10 == 0;
  }

  bool _allDigits(String s) {
    for (int i = 0; i < s.length; i++) {
      final int c = s.codeUnitAt(i);
      if (c < 0x30 || c > 0x39) return false;
    }
    return true;
  }
}
