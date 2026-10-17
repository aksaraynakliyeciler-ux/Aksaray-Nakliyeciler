import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../models/ad_model.dart';
import '../../../core/utils/app_logger.dart';

/// Firebase Firestore Canlı İlan Veritabanı Servisi
///
/// Test/Dummy veriler tamamen kaldırılmış olup, doğrudan canlı Firestore
/// 'ads' koleksiyonu üzerinden gerçek zamanlı (Stream) ve Future işlemleri yürütülür.
class FirestoreAdService {
  static final FirestoreAdService instance = FirestoreAdService._internal();
  FirestoreAdService._internal();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Canlı, gerçek zamanlı aktif yük ilanları akışı (Stream)
  /// En yeniden eskiye sıralı, 3 saniye fail-safe korumalı
  Stream<List<AdModel>> streamActiveAds() {
    try {
      return _firestore
          .collection('ads')
          .orderBy('createdAt', descending: true)
          .snapshots()
          .map((snapshot) {
        return snapshot.docs.map((doc) {
          try {
            return AdModel.fromMap(doc.data(), doc.id);
          } catch (e, st) {
            AppLogger.e('FirestoreAdService', 'Doküman dönüştürme hatası: ${doc.id}', e, st);
            return null;
          }
        }).whereType<AdModel>().where((ad) {
          // Yalnızca süresi dolmamış ve verilmemiş aktif ilanları listele
          return !ad.isExpired && !ad.isGiven;
        }).toList();
      }).handleError((error, st) {
        AppLogger.e('FirestoreAdService', 'İlan akışı hatası', error, st);
        return <AdModel>[];
      });
    } catch (e, st) {
      AppLogger.e('FirestoreAdService', 'streamActiveAds başlatma hatası', e, st);
      return Stream.value(<AdModel>[]);
    }
  }

  /// Belirli bir kullanıcının (veya nakliyecinin) ilanları akışı
  Stream<List<AdModel>> streamUserAds(String userId) {
    if (userId.isEmpty) return Stream.value(<AdModel>[]);

    try {
      return _firestore
          .collection('ads')
          .where('userId', isEqualTo: userId)
          .snapshots()
          .map((snapshot) {
        final list = snapshot.docs.map((doc) {
          try {
            return AdModel.fromMap(doc.data(), doc.id);
          } catch (e) {
            return null;
          }
        }).whereType<AdModel>().toList();

        // Tarihe göre sırala
        list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
        return list;
      }).handleError((error, st) {
        AppLogger.e('FirestoreAdService', 'Kullanıcı ilanları akışı hatası: $userId', error, st);
        return <AdModel>[];
      });
    } catch (e, st) {
      AppLogger.e('FirestoreAdService', 'streamUserAds başlatma hatası', e, st);
      return Stream.value(<AdModel>[]);
    }
  }

  /// Yeni yük ilanı yayınla (3 Saniye Timeout & Fail-Safe Korumalı)
  Future<bool> postAd(AdModel ad) async {
    try {
      final docRef = _firestore.collection('ads').doc(ad.id.isNotEmpty ? ad.id : null);
      final finalAd = AdModel(
        id: docRef.id,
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
        createdAt: DateTime.now(),
        expiresAt: DateTime.now().add(const Duration(hours: 24)),
      );

      await docRef
          .set(finalAd.toMap())
          .timeout(const Duration(seconds: 4));

      AppLogger.i('FirestoreAdService', 'İlan başarıyla canlı veritabanına kaydedildi: ${docRef.id}');
      return true;
    } catch (e, st) {
      AppLogger.e('FirestoreAdService', 'İlan kaydetme hatası', e, st);
      return false;
    }
  }

  /// İlanı 'Yük Verildi' olarak işaretle veya geri al
  Future<bool> toggleAdGiven(String adId, bool isGiven) async {
    try {
      await _firestore
          .collection('ads')
          .doc(adId)
          .update({'isGiven': isGiven})
          .timeout(const Duration(seconds: 4));
      return true;
    } catch (e, st) {
      AppLogger.e('FirestoreAdService', 'İlan durumu güncelleme hatası: $adId', e, st);
      return false;
    }
  }

  /// İlanı kalıcı olarak sil
  Future<bool> deleteAd(String adId) async {
    try {
      await _firestore
          .collection('ads')
          .doc(adId)
          .delete()
          .timeout(const Duration(seconds: 4));
      return true;
    } catch (e, st) {
      AppLogger.e('FirestoreAdService', 'İlan silme hatası: $adId', e, st);
      return false;
    }
  }
}
