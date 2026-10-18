import 'package:flutter_test/flutter_test.dart';
import '../../lib/core/utils/normalization_utils.dart';
import '../../lib/core/utils/crypto_utils.dart';

void main() {
  group('Turkish String Normalization (normalizeTr)', () {
    test('Correctly converts dotted and dotless I without collation bugs', () {
      expect(normalizeTr('İSTANBUL'), 'istanbul');
      expect(normalizeTr('ISPARTA'), 'ısparta');
      expect(normalizeTr('IĞDIR'), 'ığdır');
      expect(normalizeTr('İZMİR'), 'izmir');
      expect(normalizeTr('ŞANLIURFA'), 'şanlıurfa');
      expect(normalizeTr('ÇANKIRI'), 'çankırı');
      expect(normalizeTr('ÖDEMİŞ'), 'ödemiş');
    });

    test('Correctly preserves lowercase and handles empty input', () {
      expect(normalizeTr(''), '');
      expect(normalizeTr('aksaray'), 'aksaray');
      expect(normalizeTr('Eskil Nakliyat'), 'eskil nakliyat');
    });
  });

  group('Phone Number Normalization (normalizePhoneNumber)', () {
    test('Standardizes valid formats to +905XXXXXXXXX', () {
      expect(normalizePhoneNumber('5321234567'), '+905321234567');
      expect(normalizePhoneNumber('0532 123 45 67'), '+905321234567');
      expect(normalizePhoneNumber('0 (532) 123-4567'), '+905321234567');
      expect(normalizePhoneNumber('+905321234567'), '+905321234567');
      expect(normalizePhoneNumber('905321234567'), '+905321234567');
      expect(normalizePhoneNumber('00905321234567'), '+905321234567');
    });

    test('Throws ArgumentError on invalid phone numbers', () {
      expect(() => normalizePhoneNumber(''), throwsArgumentError);
      expect(() => normalizePhoneNumber('12345'), throwsArgumentError);
      expect(() => normalizePhoneNumber('02123456789'), throwsArgumentError); // landline
      expect(() => normalizePhoneNumber('0532123456'), throwsArgumentError); // 9 digits
      expect(() => normalizePhoneNumber('053212345678'), throwsArgumentError); // 11 digits
    });
  });

  group('FCM Topic Sanitization (slugifyTopic)', () {
    test('Converts Turkish characters and punctuation to valid FCM topic format', () {
      expect(slugifyTopic('Aksaray - İstanbul'), 'aksaray-istanbul');
      expect(slugifyTopic('İç Anadolu / Eskil'), 'ic-anadolu-eskil');
      expect(slugifyTopic('Ağır Vasıta & Damper'), 'agir-vasita-damper');
      expect(slugifyTopic('   '), 'general');
    });
  });

  group('CryptoUtils SHA-256 Verification', () {
    test('Produces exact expected hash for master credentials', () {
      final hash = CryptoUtils.sha256('17159900440');
      expect(hash, 'fa75c24a51bf3625b7978f72b3bc64534ed8043ab50e3c8eb3e077c0ff460cc2');
    });
  });
}
