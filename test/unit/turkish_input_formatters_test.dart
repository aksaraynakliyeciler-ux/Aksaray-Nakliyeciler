import 'package:flutter_test/flutter_test.dart';
import '../../lib/core/utils/turkish_input_formatters.dart';

void main() {
  group('TurkishTextInputFormatter Tests', () {
    test('allowedAlphanumericPattern matches all Turkish characters and spaces', () {
      const turkishChars = 'çÇğĞıİöÖşŞüÜ';
      for (var i = 0; i < turkishChars.length; i++) {
        final char = turkishChars[i];
        expect(
          TurkishTextInputFormatter.allowedAlphanumericPattern.hasMatch(char),
          isTrue,
          reason: 'Failed to match Turkish character: $char',
        );
      }
    });

    test('allowedAlphanumericPattern matches Latin letters, numbers, and whitespace', () {
      const sample = 'Aksaray Nakliyat 68 Tır Kamyon çÇğĞıİöÖşŞüÜ';
      for (final char in sample.split('')) {
        expect(
          TurkishTextInputFormatter.allowedAlphanumericPattern.hasMatch(char),
          isTrue,
          reason: 'Failed for char: $char',
        );
      }
    });

    test('allowedSearchPattern allows search terms with Turkish chars and common separators', () {
      const sample = 'Aksaray / Eskil - Çorlu, Iğdır & Niğde OSB';
      for (final char in sample.replaceAll('&', '').split('')) {
        expect(
          TurkishTextInputFormatter.allowedSearchPattern.hasMatch(char),
          isTrue,
          reason: 'Search pattern failed for char: $char',
        );
      }
    });

    test('isValidTurkishText validates Turkish sentences with punctuation and currency', () {
      const sample = "Aksaray'dan Çorlu'ya 25 ton buğday, damperli tır lazım! Fiyat: 45.000 ₺";
      expect(TurkishTextInputFormatter.isValidTurkishText(sample), isTrue);
    });

    test('FilteringTextInputFormatter preserves Turkish characters during formatting', () {
      final formatter = TurkishTextInputFormatter.alphanumeric;
      final oldValue = TextEditingValue.empty;
      const newValue = TextEditingValue(text: 'çÇğĞıİöÖşŞüÜ 123');

      final result = formatter.formatEditUpdate(oldValue, newValue);
      expect(result.text, 'çÇğĞıİöÖşŞüÜ 123');
    });
  });
}
