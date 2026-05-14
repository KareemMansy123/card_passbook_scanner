import 'package:card_passbook_scanner/features/passbook_scanner/domain/entities/bank_details.dart';
import 'package:card_passbook_scanner/features/passbook_scanner/domain/parsers/passbook_parser.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const PassbookParser parser = PassbookParser();

  group('PassbookParser — happy paths', () {
    test('extracts holder, account, IFSC and bank from clean SBI page', () {
      const String text = '''
STATE BANK OF INDIA
Branch: M.G. Road, Bengaluru
NAME: KAREEM MANSY
A/C NO: 30123456789
IFSC: SBIN0001234
''';
      final BankDetails d = parser.parse(text);
      expect(d.accountHolderName, 'Kareem Mansy');
      expect(d.accountNumber, '30123456789');
      expect(d.ifscCode, 'SBIN0001234');
      expect(d.bankName, contains('BANK'));
    });

    test('extracts HDFC details with alternative keyword formatting', () {
      const String text = '''
HDFC BANK LIMITED
Customer Name: Priya Sharma
Account Number   50100123456789
IFSC Code: HDFC0001234
Branch: Pune Main
''';
      final BankDetails d = parser.parse(text);
      expect(d.accountHolderName, 'Priya Sharma');
      expect(d.accountNumber, '50100123456789');
      expect(d.ifscCode, 'HDFC0001234');
    });

    test('extracts ICICI details with mixed casing in body', () {
      const String text = '''
ICICI Bank
A/C Holder: RAHUL VERMA
A/C : 624501234567
ifsc: ICIC0006245
''';
      final BankDetails d = parser.parse(text);
      expect(d.accountHolderName, 'Rahul Verma');
      expect(d.accountNumber, '624501234567');
      expect(d.ifscCode, 'ICIC0006245');
    });
  });

  group('PassbookParser — multi-number disambiguation', () {
    test('picks the account number near the A/C keyword, not the phone number', () {
      const String text = '''
AXIS BANK
Mobile: 9876543210
A/C No: 912010012345678
IFSC: UTIB0001234
''';
      final BankDetails d = parser.parse(text);
      expect(d.accountNumber, '912010012345678');
    });

    test('does not return the 6-digit IFSC suffix as account number', () {
      const String text = '''
KOTAK BANK
A/C: 0123456789012
IFSC: KKBK0001234
''';
      final BankDetails d = parser.parse(text);
      expect(d.accountNumber, '0123456789012');
      expect(d.ifscCode, 'KKBK0001234');
    });

    test('picks the longest digit run when no keyword is present', () {
      const String text = '''
PNB
1234567890
SOMEONE WITHOUT KEYWORD
98765432109876
''';
      final BankDetails d = parser.parse(text);
      expect(d.accountNumber, '98765432109876');
    });
  });

  group('PassbookParser — IFSC detection', () {
    test('matches a clean IFSC', () {
      const String text = 'IFSC: SBIN0012345';
      final BankDetails d = parser.parse(text);
      expect(d.ifscCode, 'SBIN0012345');
    });

    test('repairs O→0 in the IFSC 5th position', () {
      // OCR may read "SBINO012345" instead of "SBIN0012345".
      const String text = 'SBINO012345';
      final BankDetails d = parser.parse(text);
      expect(d.ifscCode, 'SBIN0012345');
    });

    test('returns null when no valid IFSC is present', () {
      const String text = 'JUST SOME LINE WITHOUT IFSC';
      final BankDetails d = parser.parse(text);
      expect(d.ifscCode, isNull);
    });
  });

  group('PassbookParser — name extraction', () {
    test('falls back to a clean uppercase line when no NAME: prefix exists', () {
      const String text = '''
INDIAN BANK
ARJUN SINGH RATHOD
ACCOUNT NUMBER: 1234567890123
''';
      final BankDetails d = parser.parse(text);
      expect(d.accountHolderName, 'Arjun Singh Rathod');
    });

    test('accepts a single-letter middle initial in the holder name', () {
      const String text = '''
SBI
PRIYA S SHARMA
A/C: 30123456789
IFSC: SBIN0001234
''';
      final BankDetails d = parser.parse(text);
      expect(d.accountHolderName, 'Priya S Sharma');
    });

    test('does not mangle an IFSC-like token when normalizing for digits', () {
      // 'SBIN0012345' has 6/11 = ~54% digit chars. With the previous 0.5
      // threshold the parser would have mangled it to '581N0012345'.
      const String text = '''
SBIN0012345 30123456789
NAME: Test User
''';
      final BankDetails d = parser.parse(text);
      expect(d.ifscCode, 'SBIN0012345');
      expect(d.accountNumber, '30123456789');
    });

    test('skips bank-name lines when looking for a holder', () {
      const String text = '''
CANARA BANK
STATEMENT
ACCT NO: 1234567890
''';
      final BankDetails d = parser.parse(text);
      expect(d.accountHolderName, isNull);
    });
  });

  group('PassbookParser — edge cases', () {
    test('returns empty bank details for empty input', () {
      final BankDetails d = parser.parse('');
      expect(d.isEmpty, isTrue);
    });

    test('returns empty BankDetails for garbage input', () {
      const String text = 'garbage';
      final BankDetails d = parser.parse(text);
      expect(d.isEmpty, isTrue);
    });

    test('maskedAccount keeps last 4 digits visible', () {
      const BankDetails d = BankDetails(accountNumber: '912010012345678');
      expect(d.maskedAccount(), 'XXXXXXXXXXX5678');
    });

    test('maskedAccount returns the value untouched when too short', () {
      const BankDetails d = BankDetails(accountNumber: '1234');
      expect(d.maskedAccount(), '1234');
    });
  });
}
