import 'package:flutter/services.dart';

/// Aksaray Nakliyeciler platformundaki tüm TextField ve TextFormField bileşenlerinde
/// Türkçe karakterlerin (ç, Ç, ğ, Ğ, ı, İ, ö, Ö, ş, Ş, ü, Ü) engellenmeden,
/// sorunsuz şekilde yazılabilmesini sağlayan standart InputFormatter ve Regex tanımları.
class TurkishTextInputFormatter {
  /// Kullanıcının talep ettiği standart alfanümerik + Türkçe karakter Regex deseni:
  /// [a-zA-Z0-9çÇğĞıİöÖşŞüÜ\s]
  static final RegExp allowedAlphanumericPattern =
      RegExp(r'[a-zA-Z0-9çÇğĞıİöÖşŞüÜ\s]');

  /// Arama alanları ve metin girişleri için harf, rakam, Türkçe karakterler, boşluk
  /// ve standart noktalama işaretlerini kapsayan genişletilmiş desen
  static final RegExp allowedTextPattern =
      RegExp(r"[a-zA-Z0-9çÇğĞıİöÖşŞüÜ\s.,!?:;/\-()#%+*@\'\"’]");

  /// Sadece rakamlar ve uluslararası telefon ön eki (+) için desen
  static final RegExp allowedPhonePattern = RegExp(r'[0-9+\s]');

  /// Alfanümerik + Türkçe karakterler filtresi (Ad Soyad, Plaka, Şehir vb.)
  static FilteringTextInputFormatter get alphanumeric =>
      FilteringTextInputFormatter.allow(allowedAlphanumericPattern);

  /// Serbest metin, ilan açıklaması ve arama kutuları için Türkçe uyumlu filtre
  static FilteringTextInputFormatter get textWithPunctuation =>
      FilteringTextInputFormatter.allow(allowedTextPattern);

  /// Telefon numarası girişleri için filtre
  static FilteringTextInputFormatter get phone =>
      FilteringTextInputFormatter.allow(allowedPhonePattern);

  /// Özel Türkçe karakter regex kontrolü
  static bool isValidTurkishText(String text) {
    if (text.isEmpty) return true;
    return allowedTextPattern.hasMatch(text);
  }
}
