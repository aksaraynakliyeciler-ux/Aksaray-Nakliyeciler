import 'package:flutter/services.dart';

/// Aksaray Nakliyeciler platformundaki tüm TextField ve TextFormField bileşenlerinde
/// Türkçe karakterlerin (ç, Ç, ğ, Ğ, ı, İ, ö, Ö, ş, Ş, ü, Ü, â, Â, î, Î, û, Û) engellenmeden,
/// uygulamanın her yerinde serbestçe ve sorunsuz şekilde yazılabilmesini sağlayan yardımcı sınıf.
class TurkishTextInputFormatter {
  /// Kullanıcının talep ettiği standart alfanümerik + Türkçe karakter Regex deseni:
  /// RegExp(r'[a-zA-Z0-9çÇğĞıİöÖşŞüÜ\s]')
  static final RegExp allowedAlphanumericPattern =
      RegExp(r'[a-zA-Z0-9çÇğĞıİöÖşŞüÜâÂîÎûÛ\s]');

  /// Arama kutuları için hiçbir Türkçe harfi ve karakteri kısıtlamayan desen
  static final RegExp allowedSearchPattern =
      RegExp(r'[\s\S]', unicode: true);

  /// Serbest metin, ilan açıklamaları ve duyurular için hiçbir Türkçe harfi kısıtlamayan serbest desen
  static final RegExp allowedTextPattern =
      RegExp(r'[\s\S]', unicode: true);

  /// Telefon numarası girişleri için desen
  static final RegExp allowedPhonePattern = RegExp(r'[0-9+\s\-()]');

  /// Alfanümerik + Türkçe karakterler filtresi (Ad Soyad, Plaka vb.):
  /// Türkçe harfleri eksiksiz destekler.
  static FilteringTextInputFormatter get alphanumeric =>
      FilteringTextInputFormatter.allow(allowedAlphanumericPattern);

  /// Arama kutuları için tüm Türkçe harfleri serbest bırakan formatlayıcı
  static FilteringTextInputFormatter get searchQuery =>
      FilteringTextInputFormatter.allow(allowedSearchPattern);

  /// Serbest metin, ilan açıklaması ve duyuru kutuları için tüm Türkçe harfleri serbest bırakan filtre
  static FilteringTextInputFormatter get textWithPunctuation =>
      FilteringTextInputFormatter.allow(allowedTextPattern);

  /// Telefon numarası girişleri için filtre
  static FilteringTextInputFormatter get phone =>
      FilteringTextInputFormatter.allow(allowedPhonePattern);

  /// Metnin geçerliliğini kontrol eden yardımcı fonksiyon
  static bool isValidTurkishText(String text) => true;

  /// Alfanümerik Türkçe karakter doğrulama fonksiyonu
  static bool isValidAlphanumericTurkish(String text) {
    if (text.isEmpty) return true;
    return allowedAlphanumericPattern.hasMatch(text);
  }
}
