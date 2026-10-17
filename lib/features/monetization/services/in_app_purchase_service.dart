import 'dart:async';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter/foundation.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'ad_service.dart';
import 'ad_frequency_manager.dart';
import '../../../core/utils/app_logger.dart';

/// Aksaray Nakliyeciler Google Play Faturalandırma & Abonelik Servisi
///
/// Production / Release modunda hassas satın alma verilerini sızdırmaz.
/// Hata ve istisna durumları güvenli AppLogger ile yönetilir.
class InAppPurchaseService {
  static final InAppPurchaseService instance = InAppPurchaseService._internal();
  InAppPurchaseService._internal();

  final InAppPurchase _iap = InAppPurchase.instance;
  StreamSubscription<List<PurchaseDetails>>? _subscription;

  static const String subscriptionProductId = 'premium_noads';
  static const Set<String> productIds = {subscriptionProductId};

  List<ProductDetails> products = [];
  bool isAvailable = false;

  Future<void> initialize() async {
    try {
      isAvailable = await _iap.isAvailable();
      if (!isAvailable) {
        AppLogger.w('IAP', 'Google Play Faturalandırma servisi kullanılamıyor.');
        return;
      }

      // Satın alma akışını dinle
      _subscription = _iap.purchaseStream.listen(
        _handlePurchaseUpdates,
        onDone: () => _subscription?.cancel(),
        onError: (error) => AppLogger.e('IAP', 'Satın alma akış hatası', error),
      );

      await loadProducts();
    } catch (e, st) {
      AppLogger.e('IAP', 'IAP başlatma hatası', e, st);
    }
  }

  Future<void> loadProducts() async {
    if (!isAvailable) return;
    try {
      final ProductDetailsResponse response = await _iap.queryProductDetails(productIds);
      if (response.error != null) {
        AppLogger.e('IAP', 'Ürün sorgulama hatası: ${response.error!.message}');
        return;
      }
      products = response.productDetails;
      AppLogger.i('IAP', 'Yüklenen ürün sayısı: ${products.length}');
    } catch (e, st) {
      AppLogger.e('IAP', 'Ürün listeleme istisnası', e, st);
    }
  }

  Future<bool> buySubscription(ProductDetails product) async {
    try {
      final PurchaseParam purchaseParam = PurchaseParam(productDetails: product);
      return await _iap.buyNonConsumable(purchaseParam: purchaseParam);
    } catch (e, st) {
      AppLogger.e('IAP', 'Abonelik satın alma başlatma hatası', e, st);
      return false;
    }
  }

  Future<void> restorePurchases() async {
    if (!isAvailable) return;
    try {
      await _iap.restorePurchases();
    } catch (e, st) {
      AppLogger.e('IAP', 'Satın alımları geri yükleme hatası', e, st);
    }
  }

  Future<void> _handlePurchaseUpdates(List<PurchaseDetails> purchaseDetailsList) async {
    for (final purchaseDetails in purchaseDetailsList) {
      try {
        if (purchaseDetails.status == PurchaseStatus.pending) {
          AppLogger.i('IAP', 'Satın alma işlemi beklemede: ${purchaseDetails.productID}');
        } else if (purchaseDetails.status == PurchaseStatus.error) {
          AppLogger.e('IAP', 'Satın alma işlemi hata aldı: ${purchaseDetails.error?.message}');
          if (purchaseDetails.pendingCompletePurchase) {
            await _iap.completePurchase(purchaseDetails);
          }
        } else if (purchaseDetails.status == PurchaseStatus.purchased ||
            purchaseDetails.status == PurchaseStatus.restored) {
          // Backend üzerinden doğrulama
          final valid = await _verifyWithBackend(purchaseDetails);
          if (valid) {
            AdService.instance.setSubscribed(true);
            await AdFrequencyManager.instance.setPremium(true);
          }

          if (purchaseDetails.pendingCompletePurchase) {
            await _iap.completePurchase(purchaseDetails);
          }
        }
      } catch (e, st) {
        AppLogger.e('IAP', 'Satın alma güncellemesi işlenirken hata', e, st);
      }
    }
  }

  Future<bool> _verifyWithBackend(PurchaseDetails purchaseDetails) async {
    try {
      final callable = FirebaseFunctions.instanceFor(region: 'europe-west1')
          .httpsCallable('verifySubscription');

      final result = await callable.call({
        'purchaseToken': purchaseDetails.verificationData.serverVerificationData,
        'subscriptionId': purchaseDetails.productID,
      }).timeout(const Duration(seconds: 5));

      return result.data['isSubscribed'] == true;
    } catch (e, st) {
      AppLogger.e('IAP', 'Backend abonelik doğrulama hatası', e, st);
      // Geliştirme/test ortamında fail-safe izin verilebilir, production'da ise false döner
      if (kDebugMode) {
        return true;
      }
      return false;
    }
  }

  void dispose() {
    _subscription?.cancel();
  }
}
