import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../core/utils/app_logger.dart';

enum AdCategory {
  categoryA, // İlan Görüntüleme / Detay
  categoryB, // Arama / Filtreleme
  categoryC, // Hatlar & Mesafe Hesaplayıcı
  categoryD, // Yol Yardımı Rehberi
}

class AdService {
  static final AdService instance = AdService._internal();
  AdService._internal();

  InterstitialAd? _interstitialAd;
  bool _isAdLoading = false;
  bool _isSubscribed = false;

  int _categoryABCount = 0;
  int _categoryCDCount = 0;
  String _lastResetDate = '';

  // Google Test Ad Unit IDs (Play Store test mode compliant)
  static const String interstitialAdUnitId = 'ca-app-pub-3940256099942544/1033173712';
  static const String rewardedAdUnitId = 'ca-app-pub-3940256099942544/5224354917';
  static const String bannerAdUnitId = 'ca-app-pub-3940256099942544/6300978111';

  void setSubscribed(bool value) {
    _isSubscribed = value;
  }

  bool get isSubscribed => _isSubscribed;

  Future<void> initialize() async {
    await MobileAds.instance.initialize();
    await _loadCounters();
    _checkDailyReset();
    preloadInterstitial();
  }

  // Preloads interstitial ad in background
  void preloadInterstitial() {
    if (_isSubscribed || _isAdLoading || _interstitialAd != null) return;

    _isAdLoading = true;
    InterstitialAd.load(
      adUnitId: interstitialAdUnitId,
      request: const AdRequest(nonPersonalizedAds: true),
      adLoadCallback: InterstitialAdLoadCallback(
        onAdLoaded: (ad) {
          _interstitialAd = ad;
          _isAdLoading = false;
          AppLogger.i('AdService', 'Interstitial ad preloaded successfully.');
        },
        onAdFailedToLoad: (error) {
          _interstitialAd = null;
          _isAdLoading = false;
          AppLogger.w('AdService', 'Interstitial ad failed to preload: ${error.message}');
        },
      ),
    );
  }

  /// Triggers ad check for given category.
  /// If subscriber -> immediately continues.
  /// If non-subscriber -> evaluates category frequency rules, applies 3-second fail-safe timeout.
  Future<void> showAdIfEligible(AdCategory category) async {
    // 1. Abone muafiyeti
    if (_isSubscribed) {
      AppLogger.i('AdService', 'Active subscriber -> ads completely bypassed.');
      return;
    }

    _checkDailyReset();

    bool shouldShowAd = false;

    // 2. Frekans Kuralları Değerlendirmesi
    if (category == AdCategory.categoryA || category == AdCategory.categoryB) {
      // İlan Paylaşma ve Arama: İlk 2 kullanım reklamsız, sonraki kullanımlar 1 reklamlı - 1 reklamsız döngüsüyle devam eder
      _categoryABCount++;
      _saveCounters();
      if (_categoryABCount <= 2) {
        shouldShowAd = false;
      } else {
        shouldShowAd = ((_categoryABCount - 2) % 2 == 1);
      }
    } else {
      // Hatlar ve Yardım Kısmı: İlk kullanım reklamsız, 2. kullanım reklamlı (1 reklamsız, 1 reklamlı döngü)
      _categoryCDCount++;
      _saveCounters();
      shouldShowAd = (_categoryCDCount % 2 == 0);
    }

    if (!shouldShowAd) {
      AppLogger.d('AdService', 'Ad suppressed by frequency rules (AB: $_categoryABCount, CD: $_categoryCDCount).');
      return;
    }

    // 3. Fail-Safe 3 Saniye Timeout Uygulaması
    await _displayWithTimeout();
  }

  Future<void> _displayWithTimeout() async {
    final completer = Completer<void>();

    // 3 saniye fail-open zaman aşımı
    final timeoutTimer = Timer(const Duration(seconds: 3), () {
      if (!completer.isCompleted) {
        AppLogger.w('AdService', '3-second fail-safe timeout reached -> fail-open continuing UI.');
        completer.complete();
      }
    });

    if (_interstitialAd != null) {
      final ad = _interstitialAd!;
      _interstitialAd = null; // Consume ad

      ad.fullScreenContentCallback = FullScreenContentCallback(
        onAdDismissedFullScreenContent: (ad) {
          ad.dispose();
          preloadInterstitial();
          timeoutTimer.cancel();
          if (!completer.isCompleted) completer.complete();
        },
        onAdFailedToShowFullScreenContent: (ad, error) {
          ad.dispose();
          preloadInterstitial();
          timeoutTimer.cancel();
          if (!completer.isCompleted) completer.complete();
        },
      );

      ad.show();
    } else {
      // Reklam hazır değilse akışı bekletme, fail-open geç
      timeoutTimer.cancel();
      preloadInterstitial();
      if (!completer.isCompleted) completer.complete();
    }

    return completer.future;
  }

  void _checkDailyReset() {
    final now = DateTime.now().toUtc().add(const Duration(hours: 3)); // Europe/Istanbul (UTC+3)
    final today = "${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}";

    if (_lastResetDate != today) {
      _categoryABCount = 0;
      _categoryCDCount = 0;
      _lastResetDate = today;
      _saveCounters();
      AppLogger.i('AdService', 'Daily midnight reset applied for Europe/Istanbul date: $today');
    }
  }

  Future<void> _loadCounters() async {
    final prefs = await SharedPreferences.getInstance();
    _categoryABCount = prefs.getInt('ad_count_ab') ?? 0;
    _categoryCDCount = prefs.getInt('ad_count_cd') ?? 0;
    _lastResetDate = prefs.getString('ad_last_reset_date') ?? '';
  }

  Future<void> _saveCounters() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('ad_count_ab', _categoryABCount);
    await prefs.setInt('ad_count_cd', _categoryCDCount);
    await prefs.setString('ad_last_reset_date', _lastResetDate);
  }

  /// Request European GDPR / UMP User Messaging Platform consent
  Future<void> requestUmpConsent() async {
    final params = ConsentRequestParameters();
    ConsentInformation.instance.requestConsentInfoUpdate(
      params,
      () async {
        if (await ConsentInformation.instance.isConsentFormAvailable()) {
          ConsentForm.loadAndShowConsentFormIfRequired((formError) {
            if (formError != null) {
              AppLogger.e('AdService', 'UMP Form error: ${formError.message}');
            }
          });
        }
      },
      (formError) {
        AppLogger.e('AdService', 'Consent update error: ${formError.message}');
      },
    );
  }
}
