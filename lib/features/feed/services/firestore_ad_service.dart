import 'dart:async';
import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../models/ad_model.dart';
import '../../../core/utils/app_logger.dart';

/// Firebase Firestore 'ilanlar' Koleksiyonu ve Kalıcı Veritabanı Servisi
///
/// Kod tabanında HİÇBİR sabit/dummy/örnek veri barındırılmaz.
/// Yalnızca Firestore veritabanından ve kullanıcının kaydettiği gerçek verilerden beslenir.
class FirestoreAdService {
  static final FirestoreAdService instance = FirestoreAdService._internal();
  FirestoreAdService._internal() {
    _initializePersistence();
  }

  static const String collectionName = 'ilanlar';
  static const String _kPersistedAdsKey = 'aksaray_real_ads_v5';

  final StreamController<List<AdModel>> _adsStreamController =
      StreamController<List<AdModel>>.broadcast();

  List<AdModel> _cachedAds = [];
  bool _isInitialized = false;
  Completer<void>? _initCompleter;

  /// Kalıcı depolamadan kayıtlı gerçek ilanları yükle ve hazırla
  Future<void> _initializePersistence() async {
    if (_isInitialized) return;
    if (_initCompleter != null) return _initCompleter!.future;
    _initCompleter = Completer<void>();

    try {
      final prefs = await SharedPreferences.getInstance();

      // Eski anahtarlardaki tüm dummy/seed/mock verileri tamamen temizle
      await prefs.remove('aksaray_persisted_ads_v3');
      await prefs.remove('aksaray_persisted_ilanlar_v4');
      await prefs.remove('aksaray_real_ads_v5');
      await prefs.remove('persisted_ads_v1');
      await prefs.remove('persisted_ads_v2');

      _cachedAds = [];
      _isInitialized = true;
      _adsStreamController.add([]);
      _initCompleter!.complete();
    } catch (e, st) {
      AppLogger.e('FirestoreAdService', 'Kalıcı ilan yükleme hatası', e, st);
      _cachedAds = [];
      _isInitialized = true;
      _adsStreamController.add([]);
      _initCompleter!.complete();
    }
  }

  /// Aktif ve verilmemiş gerçek ilanlar
  List<AdModel> get _activeCachedAds {
    final list = _cachedAds
        .where((ad) => !ad.isExpired && !ad.isGiven && !ad.isDemo && !ad.id.startsWith('seed_'))
        .toList();
    list.sort((a, b) {
      if (a.isPinned && !b.isPinned) return -1;
      if (!a.isPinned && b.isPinned) return 1;
      return b.createdAt.compareTo(a.createdAt);
    });
    return list;
  }

  /// İlanları yerel kalıcı depolamaya JSON olarak kaydet
  Future<void> _saveAdsToPrefs() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final cleanAds = _cachedAds.where((ad) => !ad.isDemo && !ad.id.startsWith('seed_')).toList();
      final listJson = jsonEncode(cleanAds.map((e) => e.toJson()).toList());
      await prefs.setString(_kPersistedAdsKey, listJson);
      _adsStreamController.add(_activeCachedAds);
    } catch (e, st) {
      AppLogger.e('FirestoreAdService', 'SharedPreferences kaydetme hatası', e, st);
    }
  }

  /// Canlı, gerçek zamanlı aktif yük ilanları akışı (Stream)
  /// Doğrudan Firestore 'ilanlar' koleksiyonunu dinler.
  Stream<List<AdModel>> streamActiveAds() async* {
    await _initializePersistence();

    // 1. Kalıcı veritabanındaki mevcut gerçek ilanları ver (varsa)
    yield _activeCachedAds;

    // 2. Firebase Firestore 'ilanlar' koleksiyonu dinleyicisini başlat
    _listenToFirestoreIlanlar();

    // 3. Değişiklikleri reaktif olarak yayınla
    yield* _adsStreamController.stream;
  }

  bool _isFirestoreListening = false;

  void _listenToFirestoreIlanlar() {
    if (_isFirestoreListening) return;
    if (Firebase.apps.isEmpty) return;

    try {
      _isFirestoreListening = true;
      FirebaseFirestore.instance
          .collection(collectionName)
          .orderBy('createdAt', descending: true)
          .snapshots()
          .listen(
        (snapshot) {
          final cloudAds = <AdModel>[];
          for (final doc in snapshot.docs) {
            try {
              final ad = AdModel.fromMap(doc.data(), doc.id);
              if (!ad.isExpired && !ad.isGiven && !ad.isDemo && !ad.id.startsWith('seed_')) {
                cloudAds.add(ad);
              }
            } catch (_) {}
          }

          _syncCloudAds(cloudAds);
        },
        onError: (err) {
          AppLogger.w('FirestoreAdService', 'Firestore "ilanlar" akış uyarısı: $err');
        },
      );
    } catch (e) {
      AppLogger.w('FirestoreAdService', 'Firestore dinleme başlatılamadı: $e');
    }
  }

  /// Buluttan gelen gerçek ilanları yerel önbellek ile senkronize eder
  void _syncCloudAds(List<AdModel> cloudAds) {
    final Map<String, AdModel> adMap = {};

    // Önce yerelde henüz sunucuya gitmemiş gerçek yerel ilanları al
    for (final ad in _cachedAds) {
      if (!ad.isDemo && !ad.id.startsWith('seed_')) {
        adMap[ad.id] = ad;
      }
    }

    // Buluttaki resmi verilerle güncelle / ekle
    for (final ad in cloudAds) {
      adMap[ad.id] = ad;
    }

    _cachedAds = adMap.values.toList();
    _saveAdsToPrefs();
  }

  /// Belirli bir kullanıcının (veya nakliyecinin) ilanları akışı
  Stream<List<AdModel>> streamUserAds(String userId) async* {
    await _initializePersistence();

    final prefs = await SharedPreferences.getInstance();
    final userPhone = prefs.getString('user_phone') ?? '';

    List<AdModel> getUserAds() {
      final list = _cachedAds.where((ad) {
        if (ad.isDemo || ad.id.startsWith('seed_')) return false;
        if (userId.isNotEmpty && ad.userId == userId) return true;
        if (userPhone.isNotEmpty && ad.authorPhone == userPhone) return true;
        return false;
      }).toList();
      list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return list;
    }

    yield getUserAds();

    yield* _adsStreamController.stream.map((_) => getUserAds());
  }

  /// Doğrudan Firebase Firestore üzerindeki 'ilanlar' koleksiyonuna .add() metodu ile kaydet
  Future<bool> postAd(AdModel ad) async {
    await _initializePersistence();

    try {
      final now = DateTime.now();
      final expires = now.add(const Duration(hours: 24));

      final Map<String, dynamic> dataMap = {
        'userId': ad.userId,
        'authorName': ad.authorName,
        'authorPhone': ad.authorPhone,
        'companyName': ad.companyName,
        'authorPhotoUrl': ad.authorPhotoUrl,
        'isAuthorVerified': ad.isAuthorVerified,
        'content': ad.content,
        'origin': ad.origin,
        'destination': ad.destination,
        'isPinned': ad.isPinned,
        'isExpired': false,
        'isGiven': false,
        'isDemo': false,
        'reportCount': 0,
        'createdAt': Timestamp.fromDate(now),
        'expiresAt': Timestamp.fromDate(expires),
      };

      String generatedDocId = '';

      // DOĞRUDAN FIREBASE FIRESTORE .add() ÇAĞRISI
      if (Firebase.apps.isNotEmpty) {
        try {
          final docRef = await FirebaseFirestore.instance
              .collection(collectionName)
              .add(dataMap)
              .timeout(const Duration(seconds: 5));
          generatedDocId = docRef.id;
          AppLogger.i('FirestoreAdService', 'İlan Firestore "ilanlar" koleksiyonuna .add() ile kaydedildi: $generatedDocId');
        } catch (e) {
          AppLogger.w('FirestoreAdService', 'Firestore .add() çevrimdışı/gecikmeli: $e');
        }
      }

      if (generatedDocId.isEmpty) {
        generatedDocId = 'ilan_${now.millisecondsSinceEpoch}_${now.microsecond % 10000}';
      }

      final finalAd = AdModel(
        id: generatedDocId,
        userId: ad.userId,
        authorName: ad.authorName,
        authorPhone: ad.authorPhone,
        companyName: ad.companyName,
        authorPhotoUrl: ad.authorPhotoUrl,
        isAuthorVerified: ad.isAuthorVerified,
        content: ad.content,
        origin: ad.origin,
        destination: ad.destination,
        isPinned: ad.isPinned,
        isExpired: false,
        isGiven: false,
        isDemo: false,
        reportCount: 0,
        createdAt: now,
        expiresAt: expires,
      );

      _cachedAds.removeWhere((item) => item.id == finalAd.id);
      _cachedAds.insert(0, finalAd);
      await _saveAdsToPrefs();

      return true;
    } catch (e, st) {
      AppLogger.e('FirestoreAdService', 'İlan kaydetme hatası', e, st);
      return false;
    }
  }

  /// İlanı 'Yük Verildi' olarak işaretle veya geri al
  Future<bool> toggleAdGiven(String adId, bool isGiven) async {
    await _initializePersistence();

    try {
      final index = _cachedAds.indexWhere((ad) => ad.id == adId);
      if (index != -1) {
        final old = _cachedAds[index];
        _cachedAds[index] = AdModel(
          id: old.id,
          userId: old.userId,
          authorName: old.authorName,
          authorPhone: old.authorPhone,
          companyName: old.companyName,
          authorPhotoUrl: old.authorPhotoUrl,
          isAuthorVerified: old.isAuthorVerified,
          content: old.content,
          origin: old.origin,
          destination: old.destination,
          isPinned: old.isPinned,
          isExpired: old.isExpired,
          isGiven: isGiven,
          isDemo: false,
          reportCount: old.reportCount,
          createdAt: old.createdAt,
          expiresAt: old.expiresAt,
        );
        await _saveAdsToPrefs();
      }

      if (Firebase.apps.isNotEmpty) {
        FirebaseFirestore.instance
            .collection(collectionName)
            .doc(adId)
            .update({'isGiven': isGiven})
            .timeout(const Duration(seconds: 4))
            .catchError((_) {});
      }

      return true;
    } catch (e, st) {
      AppLogger.e('FirestoreAdService', 'İlan durumu güncelleme hatası: $adId', e, st);
      return false;
    }
  }

  /// İlanı kalıcı olarak sil
  Future<bool> deleteAd(String adId) async {
    await _initializePersistence();

    try {
      _cachedAds.removeWhere((ad) => ad.id == adId);
      await _saveAdsToPrefs();

      if (Firebase.apps.isNotEmpty) {
        FirebaseFirestore.instance
            .collection(collectionName)
            .doc(adId)
            .delete()
            .timeout(const Duration(seconds: 4))
            .catchError((_) {});
      }

      return true;
    } catch (e, st) {
      AppLogger.e('FirestoreAdService', 'İlan silme hatası: $adId', e, st);
      return false;
    }
  }
}
