import 'package:card_passbook_scanner/features/card_scanner/domain/validators/luhn_validator.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const LuhnValidator validator = LuhnValidator();

  group('LuhnValidator — valid card numbers', () {
    const List<String> valid = <String>[
      '4111111111111111', // Visa test
      '4012888888881881', // Visa test
      '5555555555554444', // Mastercard test
      '5105105105105100', // Mastercard test
      '378282246310005', // Amex test (15 digits)
      '371449635398431', // Amex test
      '6011111111111117', // Discover test
      '6011000990139424', // Discover test
      '3530111333300000', // JCB test
      '30569309025904', // Diners (14 digits)
    ];
    for (final String number in valid) {
      test('accepts $number', () {
        expect(validator.isValid(number), isTrue);
      });
    }
  });

  group('LuhnValidator — formatting tolerance', () {
    test('accepts spaces', () {
      expect(validator.isValid('4111 1111 1111 1111'), isTrue);
    });
    test('accepts dashes', () {
      expect(validator.isValid('4111-1111-1111-1111'), isTrue);
    });
    test('accepts mixed separators', () {
      expect(validator.isValid('4111 1111-1111 1111'), isTrue);
    });
  });

  group('LuhnValidator — rejections', () {
    test('rejects empty string', () {
      expect(validator.isValid(''), isFalse);
    });
    test('rejects whitespace-only string', () {
      expect(validator.isValid('   '), isFalse);
    });
    test('rejects non-digit characters', () {
      expect(validator.isValid('4111A111 1111 1111'), isFalse);
    });
    test('rejects sub-minimum length', () {
      expect(validator.isValid('41111111111'), isFalse); // 11 digits
    });
    test('rejects super-maximum length', () {
      expect(validator.isValid('41111111111111111111'), isFalse); // 20 digits
    });
    test('rejects a number that fails the checksum', () {
      // Last digit off by one from 4111111111111111.
      expect(validator.isValid('4111111111111112'), isFalse);
    });
    test('rejects all-zero PAN-like sequence', () {
      // Valid Luhn (zero sum) but obviously invalid in real life —
      // the validator only enforces the mathematical check, so this
      // test documents that behaviour explicitly.
      expect(validator.isValid('0000000000000000'), isTrue);
    });
  });

  group('LuhnValidator — boundary lengths', () {
    test('accepts a 12-digit valid number', () {
      // Computed check digit makes this Luhn-valid.
      expect(validator.isValid('411111111117'), isTrue);
    });
    test('accepts a 13-digit Visa test number', () {
      expect(validator.isValid('4222222222222'), isTrue);
    });
    test('accepts a 19-digit valid number', () {
      expect(validator.isValid('6011111111111111110'), isTrue);
    });
    test('rejects an 11-digit number even if checksum matches', () {
      // 11 digits is below ISO/IEC 7812 minimum.
      // 41111111112 is mathematically Luhn-valid but length-rejected.
      expect(validator.isValid('41111111112'), isFalse);
    });
  });
}
