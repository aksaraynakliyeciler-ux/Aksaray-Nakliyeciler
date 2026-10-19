import 'package:flutter_test/flutter_test.dart';
import '../../lib/core/utils/normalization_utils.dart';

void main() {
  group('Post Ad Origin and Destination Validation Tests', () {
    test('Validates identical origin and destination (e.g. Karaman -> Karaman)', () {
      const origin = 'Karaman';
      const destination = 'Karaman';

      final isSameCity = normalizeTr(origin) == normalizeTr(destination);
      expect(isSameCity, isTrue);
    });

    test('Validates case-insensitive and Turkish accented equality (e.g. KARAMAN -> karaman)', () {
      const origin = 'KARAMAN';
      const destination = 'karaman';

      final isSameCity = normalizeTr(origin) == normalizeTr(destination);
      expect(isSameCity, isTrue);
    });

    test('Validates Aksaray -> Aksaray equality', () {
      const origin = 'Aksaray';
      const destination = 'Aksaray';

      final isSameCity = normalizeTr(origin) == normalizeTr(destination);
      expect(isSameCity, isTrue);
    });

    test('Allows distinct origin and destination (e.g. Aksaray -> Karaman)', () {
      const origin = 'Aksaray';
      const destination = 'Karaman';

      final isSameCity = normalizeTr(origin) == normalizeTr(destination);
      expect(isSameCity, isFalse);
    });

    test('Allows distinct origin and destination (e.g. Karaman -> İstanbul)', () {
      const origin = 'Karaman';
      const destination = 'İstanbul';

      final isSameCity = normalizeTr(origin) == normalizeTr(destination);
      expect(isSameCity, isFalse);
    });
  });
}
