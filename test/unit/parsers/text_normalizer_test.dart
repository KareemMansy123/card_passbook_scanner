import 'package:card_passbook_scanner/core/utils/text_normalizer.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('TextNormalizer.digitize', () {
    test('replaces common OCR letter confusions with digits', () {
      expect(TextNormalizer.digitize('O0Il|BSG'), '00111856');
    });
    test('leaves already-numeric input untouched', () {
      expect(TextNormalizer.digitize('1234567890'), '1234567890');
    });
  });

  group('TextNormalizer.digitsOnly', () {
    test('keeps digits only', () {
      expect(TextNormalizer.digitsOnly('abc 123-456'), '123456');
    });
  });

  group('TextNormalizer.nonEmptyLines', () {
    test('splits on CR/LF and trims', () {
      const String input = '  one\n\ntwo\r\n  three  \n';
      expect(TextNormalizer.nonEmptyLines(input), <String>['one', 'two', 'three']);
    });
  });
}
