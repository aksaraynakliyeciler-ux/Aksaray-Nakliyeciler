import 'package:flutter/foundation.dart';

/// Güvenli Uygulama Loglama ve Prodüksiyon Güvenlik Yöneticisi
///
/// Production / Release modunda debug loglarını ve hassas verileri tamamen gizler.
/// Yalnızca kDebugMode açıkken konsola bilgi yazar.
class AppLogger {
  AppLogger._();

  /// Hata ayıklama logu (yalnızca debug modunda çalışır)
  static void d(String tag, String message) {
    if (kDebugMode) {
      debugPrint('[$tag] $message');
    }
  }

  /// Bilgilendirme logu (yalnızca debug modunda çalışır)
  static void i(String tag, String message) {
    if (kDebugMode) {
      debugPrint('[INFO][$tag] $message');
    }
  }

  /// Uyarı logu (yalnızca debug modunda çalışır)
  static void w(String tag, String message) {
    if (kDebugMode) {
      debugPrint('[WARN][$tag] $message');
    }
  }

  /// Hata logu (hassas detayları temizleyerek loglar)
  static void e(String tag, String message, [dynamic error, StackTrace? stackTrace]) {
    if (kDebugMode) {
      debugPrint('[ERROR][$tag] $message : $error');
      if (stackTrace != null) {
        debugPrint(stackTrace.toString());
      }
    }
  }

  /// Kullanıcıya gösterilecek güvenli hata mesajı üretir
  /// (Veritabanı iç yapısını, SQL/NoSQL terimlerini veya API anahtarlarını sızdırmaz)
  static String safeUserErrorMessage(dynamic error) {
    final errStr = error.toString().toLowerCase();

    if (errStr.contains('permission-denied') || errStr.contains('insufficient permissions')) {
      return 'Bu işlem için yetkiniz bulunmamaktadır veya hesabınız kısıtlanmıştır.';
    }
    if (errStr.contains('network') || errStr.contains('unavailable') || errStr.contains('socket')) {
      return 'İnternet bağlantınızı kontrol edip tekrar deneyiniz.';
    }
    if (errStr.contains('not-found')) {
      return 'Aradığınız kayıt bulunamadı veya yayından kaldırılmış.';
    }
    if (errStr.contains('already-exists')) {
      return 'Bu kayıt zaten sistemde mevcut.';
    }
    if (errStr.contains('timeout') || errStr.contains('deadline')) {
      return 'İşlem zaman aşımına uğradı. Lütfen daha sonra tekrar deneyiniz.';
    }

    return 'İşlem gerçekleştirilemedi. Lütfen bağlantınızı kontrol edip tekrar deneyiniz.';
  }

  /// Telefon numarasını maskeleme (KVKK / Veri Güvenliği)
  static String maskPhone(String phone) {
    final clean = phone.replaceAll(RegExp(r'\D'), '');
    if (clean.length < 7) return phone;
    return '${clean.substring(0, 3)}****${clean.substring(clean.length - 2)}';
  }
}
