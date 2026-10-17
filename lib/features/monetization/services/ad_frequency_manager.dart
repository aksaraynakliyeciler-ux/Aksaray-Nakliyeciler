import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../core/utils/app_logger.dart';

/// Aksaray Nakliyeciler Reklam ve Frekans Modülleri
enum AdModule {
  routesAndHelp, // Hatlar ve Yardım Kısmı
  postAd,        // İlan Paylaşma Kısmı
  search,        // Tır / Nakliyeci Arama Kısmı
}

/// Merkezi Reklam, Sayaç ve Frekans Yönetimi (AdFrequencyManager)
///
/// Kurallar:
/// 1. Günlük Sıfırlanma (Daily Reset): Her gün sonunda (gece yarısı UTC+3) sayaçlar sıfırlanır.
/// 2. Abonelik (Premium): isPremium == true ise tüm reklam döngülerinden muaf tutulur.
/// 3. Modül Döngüleri:
///    - Hatlar ve Yardım: İlk kullanım reklamsız, 2. kullanım reklamlı (1 reklamsız, 1 reklamlı devam eder).
///    - İlan Paylaşma: İlk 2 kullanım reklamsız, sonraki kullanımlar 1 reklamlı - 1 reklamsız devam eder.
///    - Tır / Nakliyeci Arama: İlk 2 kullanım reklamsız, sonraki kullanımlar 1 reklamlı - 1 reklamsız devam eder.
/// 4. 3 Saniye Fail-Safe (Fall-Open): Reklam yüklenirken gecikme olursa max 3 saniyede otomatik geçer.
/// 5. Arayüz ve Kalıcılık: Şık AlertDialog ('Sponsorlu Reklam / Frekans Kuralı') + SharedPreferences kalıcılığı.
class AdFrequencyManager {
  static final AdFrequencyManager instance = AdFrequencyManager._internal();
  AdFrequencyManager._internal();

  // SharedPreferences Anahtarları
  static const String _keyRoutesHelpCount = 'ad_freq_routes_help_count';
  static const String _keyPostAdCount = 'ad_freq_post_ad_count';
  static const String _keySearchCount = 'ad_freq_search_count';
  static const String _keyLastResetDate = 'ad_freq_last_reset_date';
  static const String _keyIsPremium = 'ad_freq_is_premium';

  // Sayaçlar
  int _routesHelpCount = 0;
  int _postAdCount = 0;
  int _searchCount = 0;
  String _lastResetDate = '';
  bool _isPremium = false;

  // Google Test Interstitial Reklam Kimliği (Play Store Uyumlu)
  static const String interstitialAdUnitId = 'ca-app-pub-3940256099942544/1033173712';
  InterstitialAd? _preloadedInterstitial;
  bool _isLoadingInterstitial = false;

  bool get isPremium => _isPremium;
  int get routesHelpCount => _routesHelpCount;
  int get postAdCount => _postAdCount;
  int get searchCount => _searchCount;

  /// Servis başlatma ve yerel verileri yükleme
  Future<void> initialize() async {
    await _loadFromPrefs();
    _checkDailyReset();
    _preloadInterstitialAd();
  }

  /// Premium abonelik durumunu güncelle
  Future<void> setPremium(bool value) async {
    _isPremium = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyIsPremium, value);
    AppLogger.i('AdFrequencyManager', 'Premium status updated: $_isPremium');
  }

  /// Günlük sıfırlanma (Daily Reset) kontrolü - Türkiye Saati (UTC+3)
  void _checkDailyReset() {
    final now = DateTime.now().toUtc().add(const Duration(hours: 3));
    final todayStr = "${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}";

    if (_lastResetDate != todayStr) {
      AppLogger.i('AdFrequencyManager', 'Yeni gün başladı ($todayStr). Sayaçlar sıfırlanıyor.');
      _routesHelpCount = 0;
      _postAdCount = 0;
      _searchCount = 0;
      _lastResetDate = todayStr;
      _saveToPrefs();
    }
  }

  /// Modüle göre sonraki işlemde reklam gösterilmesi gerekiyor mu hesapla ve sayacı artır
  bool _incrementAndEvaluate(AdModule module) {
    _checkDailyReset();

    // 1. Premium Kontrolü: Aktif aboneler tüm reklam döngülerinden muaftır
    if (_isPremium) {
      AppLogger.d('AdFrequencyManager', 'Kullanıcı Premium -> Reklam döngüsü atlandı.');
      return false;
    }

    bool shouldShow = false;

    switch (module) {
      case AdModule.routesAndHelp:
        // Hatlar ve Yardım Kısmı:
        // İlk kullanım reklamsız (1), 2. kullanım reklamlı (2)
        // 3 reklamsız, 4 reklamlı (1 reklamsız, 1 reklamlı şeklinde devam eder)
        _routesHelpCount++;
        shouldShow = (_routesHelpCount % 2 == 0);
        AppLogger.d('AdFrequencyManager', 'Hatlar & Yardım Sayacı: $_routesHelpCount -> Reklam: $shouldShow');
        break;

      case AdModule.postAd:
        // İlan Paylaşma Kısmı:
        // İlk 2 kullanım reklamsız (1, 2)
        // Sonraki kullanımlar 1 reklamlı - 1 reklamsız döngüsüyle devam eder (3: reklamlı, 4: reklamsız, 5: reklamlı, 6: reklamsız...)
        _postAdCount++;
        if (_postAdCount <= 2) {
          shouldShow = false;
        } else {
          shouldShow = ((_postAdCount - 2) % 2 == 1);
        }
        AppLogger.d('AdFrequencyManager', 'İlan Paylaşma Sayacı: $_postAdCount -> Reklam: $shouldShow');
        break;

      case AdModule.search:
        // Tır / Nakliyeci Arama Kısmı:
        // İlk 2 kullanım reklamsız (1, 2)
        // Sonraki kullanımlar 1 reklamlı - 1 reklamsız döngüsüyle devam eder (3: reklamlı, 4: reklamsız, 5: reklamlı, 6: reklamsız...)
        _searchCount++;
        if (_searchCount <= 2) {
          shouldShow = false;
        } else {
          shouldShow = ((_searchCount - 2) % 2 == 1);
        }
        AppLogger.d('AdFrequencyManager', 'Arama Sayacı: $_searchCount -> Reklam: $shouldShow');
        break;
    }

    _saveToPrefs();
    return shouldShow;
  }

  /// Bir modül eylemini çalıştırırken frekans kurallarını ve reklam/fail-safe akışını yürütür.
  /// Reklam gösterilecekse şık `AlertDialog` açar, 3 saniye Fail-Safe korumasını işletir.
  Future<void> handleActionWithAd({
    required BuildContext context,
    required AdModule module,
    required VoidCallback onProceed,
  }) async {
    final needsAd = _incrementAndEvaluate(module);

    if (!needsAd) {
      // Reklamsız hak veya Premium -> hemen devam et
      onProceed();
      return;
    }

    // Reklam gösterilmesi gerekiyor: Şık Dialog ve 3 Saniye Fail-Safe koruması
    if (!context.mounted) {
      onProceed();
      return;
    }

    await _showAdDialogWithFailSafe(
      context: context,
      module: module,
      onProceed: onProceed,
    );
  }

  /// 3 Saniye Fail-Safe (Fall-Open) korumalı Şık Reklam Dialogu
  Future<void> _showAdDialogWithFailSafe({
    required BuildContext context,
    required AdModule module,
    required VoidCallback onProceed,
  }) async {
    final completer = Completer<void>();
    Timer? failSafeTimer;

    // Modül Bilgileri
    String moduleTitle = '';
    String ruleExplanation = '';
    int currentUsage = 0;

    switch (module) {
      case AdModule.routesAndHelp:
        moduleTitle = 'Hatlar ve 7/24 Yol Yardımı';
        ruleExplanation = '1 reklamsız, 1 reklamlı dönüşümlü kullanım kuralı';
        currentUsage = _routesHelpCount;
        break;
      case AdModule.postAd:
        moduleTitle = 'Yük İlanı Paylaşımı';
        ruleExplanation = 'İlk 2 ilan reklamsız, ardından 1 reklamlı - 1 reklamsız döngüsü';
        currentUsage = _postAdCount;
        break;
      case AdModule.search:
        moduleTitle = 'Tır / Yük Arama & Filtreleme';
        ruleExplanation = 'İlk 2 arama reklamsız, ardından 1 reklamlı - 1 reklamsız döngüsü';
        currentUsage = _searchCount;
        break;
    }

    void finishFlow() {
      failSafeTimer?.cancel();
      if (!completer.isCompleted) {
        completer.complete();
        onProceed();
      }
    }

    // 3 Saniye Fail-Safe Koruması:
    // İnternet veya sunucu gecikirse kullanıcı asla kilitlenmez, en fazla 3 sn içinde içeriğe geçer.
    failSafeTimer = Timer(const Duration(seconds: 3), () {
      AppLogger.w('AdFrequencyManager', '3 Saniye Fail-Safe devreye girdi (Fall-Open).');
      if (context.mounted && Navigator.canPop(context)) {
        try {
          Navigator.pop(context);
        } catch (_) {}
      }
      finishFlow();
    });

    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogCtx) {
        return _AdFrequencyRuleDialog(
          moduleTitle: moduleTitle,
          ruleExplanation: ruleExplanation,
          currentUsage: currentUsage,
          onSkipAndContinue: () {
            Navigator.pop(dialogCtx);
            finishFlow();
          },
        );
      },
    );

    // Dialog kapandığında güvence tamamlama
    finishFlow();
  }

  /// Arka planda geçiş reklamı ön yükleme (Google Mobile Ads)
  void _preloadInterstitialAd() {
    if (_isPremium || _isLoadingInterstitial || _preloadedInterstitial != null) return;

    _isLoadingInterstitial = true;
    InterstitialAd.load(
      adUnitId: interstitialAdUnitId,
      request: const AdRequest(nonPersonalizedAds: true),
      adLoadCallback: InterstitialAdLoadCallback(
        onAdLoaded: (ad) {
          _preloadedInterstitial = ad;
          _isLoadingInterstitial = false;
          AppLogger.i('AdFrequencyManager', 'Interstitial ad hazır.');
        },
        onAdFailedToLoad: (error) {
          _preloadedInterstitial = null;
          _isLoadingInterstitial = false;
          AppLogger.w('AdFrequencyManager', 'Interstitial yüklenemedi: ${error.message}');
        },
      ),
    );
  }

  /// Sayaçları SharedPreferences'tan oku
  Future<void> _loadFromPrefs() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _routesHelpCount = prefs.getInt(_keyRoutesHelpCount) ?? 0;
      _postAdCount = prefs.getInt(_keyPostAdCount) ?? 0;
      _searchCount = prefs.getInt(_keySearchCount) ?? 0;
      _lastResetDate = prefs.getString(_keyLastResetDate) ?? '';
      _isPremium = prefs.getBool(_keyIsPremium) ?? false;
    } catch (e, st) {
      AppLogger.e('AdFrequencyManager', 'Tercihleri okuma hatası', e, st);
    }
  }

  /// Sayaçları SharedPreferences'a kaydet
  Future<void> _saveToPrefs() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(_keyRoutesHelpCount, _routesHelpCount);
      await prefs.setInt(_keyPostAdCount, _postAdCount);
      await prefs.setInt(_keySearchCount, _searchCount);
      await prefs.setString(_keyLastResetDate, _lastResetDate);
      await prefs.setBool(_keyIsPremium, _isPremium);
    } catch (e, st) {
      AppLogger.e('AdFrequencyManager', 'Tercihleri kaydetme hatası', e, st);
    }
  }
}

/// Sponsorlu Reklam ve Frekans Kuralı Dialogu (Material 3)
class _AdFrequencyRuleDialog extends StatefulWidget {
  final String moduleTitle;
  final String ruleExplanation;
  final int currentUsage;
  final VoidCallback onSkipAndContinue;

  const _AdFrequencyRuleDialog({
    required this.moduleTitle,
    required this.ruleExplanation,
    required this.currentUsage,
    required this.onSkipAndContinue,
  });

  @override
  State<_AdFrequencyRuleDialog> createState() => _AdFrequencyRuleDialogState();
}

class _AdFrequencyRuleDialogState extends State<_AdFrequencyRuleDialog> {
  int _remainingSeconds = 3;
  Timer? _countdownTimer;

  @override
  void initState() {
    super.initState();
    _startCountdown();
  }

  void _startCountdown() {
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      setState(() {
        if (_remainingSeconds > 1) {
          _remainingSeconds--;
        } else {
          _remainingSeconds = 0;
          timer.cancel();
        }
      });
    });
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      titlePadding: const EdgeInsets.fromLTRB(20, 20, 20, 10),
      contentPadding: const EdgeInsets.symmetric(horizontal: 20),
      actionsPadding: const EdgeInsets.fromLTRB(20, 10, 20, 20),
      title: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: const Color(0xFF1E3A8A).withOpacity(0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(Icons.campaign, color: Color(0xFF1E3A8A), size: 28),
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Sponsorlu Reklam',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF1E3A8A),
                  ),
                ),
                Text(
                  'Frekans Kuralı',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFFD97706),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Divider(height: 1),
            const SizedBox(height: 12),

            // Modül ve Sayaç Bilgisi Kartı
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFF1F5F9),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFCBD5E1)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.tune, size: 16, color: Color(0xFF475569)),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          widget.moduleTitle,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF1E293B),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Bugünkü Kullanım: ${widget.currentUsage}. işlem (Reklamlı döngü)',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF1E3A8A),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    widget.ruleExplanation,
                    style: const TextStyle(
                      fontSize: 11,
                      color: Color(0xFF64748B),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),

            // Sponsor / Reklam Alanı Temsili
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF1E3A8A), Color(0xFF2563EB)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Column(
                children: [
                  const Icon(Icons.local_shipping, size: 40, color: Colors.white),
                  const SizedBox(height: 8),
                  const Text(
                    'Aksaray Nakliyeciler Sponsor Alanı',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Aksaray Ağır Vasıta Yedek Parça & Lastik Servisleri',
                    style: TextStyle(fontSize: 11, color: Colors.white70),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),

            // Fail-Safe Koruması Bildirimi
            Row(
              children: [
                const Icon(Icons.security, size: 15, color: Color(0xFF16A34A)),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    _remainingSeconds > 0
                        ? '3 Saniye Fail-Safe (Fall-Open) koruması devrede: $_remainingSeconds sn'
                        : 'Fail-Safe süresi tamamlandı. Beklemeden devam edebilirsiniz.',
                    style: TextStyle(
                      fontSize: 11,
                      color: _remainingSeconds > 0 ? const Color(0xFF475569) : const Color(0xFF16A34A),
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            const Text(
              '• Aktif Premium aboneler tüm reklam döngülerinden muaftır.\n• Sayaçlar her gece yarısı otomatik sıfırlanır.',
              style: TextStyle(fontSize: 10.5, color: Color(0xFF94A3B8)),
            ),
          ],
        ),
      ),
      actions: [
        SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFF1E3A8A),
              padding: const EdgeInsets.symmetric(vertical: 12),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            onPressed: widget.onSkipAndContinue,
            icon: const Icon(Icons.skip_next, size: 20),
            label: Text(
              _remainingSeconds > 0
                  ? 'Reklamı Geç & Devam Et ($_remainingSeconds sn)'
                  : 'Reklamı Geç & Devam Et',
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
            ),
          ),
        ),
      ],
    );
  }
}
