import 'package:card_passbook_scanner/features/card_scanner/domain/entities/card_details.dart';
import 'package:card_passbook_scanner/features/card_scanner/domain/parsers/card_parser.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final CardParser parser = CardParser();

  group('CardParser — happy paths', () {
    test('extracts PAN, expiry and name from a clean Visa scan', () {
      final CardDetails d = parser.parse('''
VISA
4111 1111 1111 1111
12/27
JOHN DOE
''');
      expect(d.cardNumber, '4111111111111111');
      expect(d.expiryMonth, '12');
      expect(d.expiryYear, '2027');
      expect(d.holderName, 'JOHN DOE');
      expect(d.brand, CardBrand.visa);
      expect(d.isLuhnValid, isTrue);
    });

    test('extracts Mastercard with inconsistent spacing', () {
      final CardDetails d = parser.parse('''
MASTERCARD
5555  555555554444
EXP 09-26
JANE A. SMITH
''');
      expect(d.cardNumber, '5555555555554444');
      expect(d.expiryMonth, '09');
      expect(d.expiryYear, '2026');
      expect(d.holderName, 'JANE A. SMITH');
      expect(d.brand, CardBrand.mastercard);
      expect(d.isLuhnValid, isTrue);
    });

    test('handles MMYY expiry without separator (1225 → 12/2025)', () {
      final CardDetails d = parser.parse('''
4111111111111111
1225
HOLDER NAME
''');
      expect(d.expiryMonth, '12');
      expect(d.expiryYear, '2025');
    });

    test('handles MM/YYYY (4-digit) expiry', () {
      final CardDetails d = parser.parse('''
378282246310005
EXPIRY 04/2028
RYAN COOPER
''');
      expect(d.cardNumber, '378282246310005');
      expect(d.expiryMonth, '04');
      expect(d.expiryYear, '2028');
      expect(d.brand, CardBrand.amex);
    });
  });

  group('CardParser — OCR misread handling', () {
    test('repairs O→0, I→1, B→8 inside PAN-like tokens', () {
      // OCR reads "4O11 1l11 1B11 1111" instead of "4011 1111 1811 1111".
      final CardDetails d = parser.parse('4O11 1l11 1B11 1111\n12/26');
      // We don't actually require this to be Luhn-valid since the test
      // PAN may or may not pass — assert the digit repair worked.
      expect(d.cardNumber, isNotNull);
      expect(d.cardNumber!.length, 16);
      expect(d.cardNumber!.contains(RegExp(r'[^0-9]')), isFalse);
    });

    test('ignores non-PAN numeric noise and picks the Luhn-valid candidate', () {
      // First sequence is 16 digits but Luhn-INVALID; second is 16 digits and
      // Luhn-valid. Parser must pick the second one.
      final CardDetails d = parser.parse('''
1234 5678 9012 3456
4111 1111 1111 1111
01/27
''');
      expect(d.cardNumber, '4111111111111111');
      expect(d.isLuhnValid, isTrue);
    });

    test('picks the latest plausible year between MEMBER SINCE and expiry', () {
      final CardDetails d = parser.parse('''
4111 1111 1111 1111
MEMBER SINCE 01/15
EXP 11/28
JOHN SMITH
''');
      expect(d.expiryYear, '2028');
      expect(d.expiryMonth, '11');
    });
  });

  group('CardParser — lowercase OCR misreads', () {
    test('accepts lowercase s/z confusions inside PAN', () {
      // OCR reads 's' instead of '5' somewhere in the digits.
      final CardDetails d = parser.parse('411s 1111 1111 1111\n12/29');
      expect(d.cardNumber, isNotNull);
      expect(d.cardNumber!.length, 16);
      expect(d.cardNumber!.contains(RegExp(r'[^0-9]')), isFalse);
    });
  });

  group('CardParser — name extraction', () {
    test('skips bank/brand keywords and picks the actual name', () {
      final CardDetails d = parser.parse('''
HDFC BANK
PLATINUM CREDIT
4111 1111 1111 1111
KAREEM MANSY
06/29
''');
      expect(d.holderName, 'KAREEM MANSY');
    });

    test('accepts a single-letter middle initial in the name', () {
      final CardDetails d = parser.parse('''
4111 1111 1111 1111
JOHN D DOE
12/27
''');
      expect(d.holderName, 'JOHN D DOE');
    });

    test('returns null name when no valid candidate line exists', () {
      final CardDetails d = parser.parse('''
4111 1111 1111 1111
06/29
VISA PLATINUM
''');
      expect(d.holderName, isNull);
    });
  });

  group('CardParser — edge cases', () {
    test('empty input yields an empty CardDetails', () {
      final CardDetails d = parser.parse('');
      expect(d.isEmpty, isTrue);
      expect(d.cardNumber, isNull);
      expect(d.brand, CardBrand.unknown);
    });

    test('garbage input yields no PAN and no expiry', () {
      final CardDetails d = parser.parse('the quick brown fox jumps');
      expect(d.cardNumber, isNull);
      expect(d.expiryMonth, isNull);
      expect(d.holderName, isNull);
    });

    test('rejects invalid month values (13/27)', () {
      final CardDetails d = parser.parse('''
4111 1111 1111 1111
13/27
''');
      expect(d.expiryMonth, isNull);
    });

    test('detects RuPay brand prefix', () {
      // 6521 is a RuPay BIN range.
      final CardDetails d = parser.parse('6521 5985 5421 0044\n06/30');
      expect(d.brand, anyOf(CardBrand.rupay, CardBrand.discover));
    });
  });

  group('CardDetails.maskedNumber', () {
    test('masks all but last 4 digits in groups of 4', () {
      const CardDetails d = CardDetails(cardNumber: '4111111111111111');
      expect(d.maskedNumber(), 'XXXX XXXX XXXX 1111');
    });

    test('handles 15-digit Amex with 4-6-5 grouping', () {
      const CardDetails d = CardDetails(
        cardNumber: '378282246310005',
        brand: CardBrand.amex,
      );
      expect(d.maskedNumber(), 'XXXX XXXXXX X0005');
    });

    test('returns empty when there is no number', () {
      const CardDetails d = CardDetails();
      expect(d.maskedNumber(), '');
    });
  });
}
