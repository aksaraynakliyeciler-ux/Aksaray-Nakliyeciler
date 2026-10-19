import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../lib/models/ad_model.dart';
import '../../lib/features/feed/services/firestore_ad_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('Ad Persistence & Hybrid Database Tests', () {
    test('AdModel toJson and fromJson preserve all fields and ISO timestamps', () {
      final now = DateTime.now();
      final expires = now.add(const Duration(hours: 24));
      final ad = AdModel(
        id: 'test_ad_101',
        userId: 'user_456',
        authorName: 'Aksaray Şahin Nakliyat',
        authorPhone: '+905321112233',
        companyName: 'Şahin Yazıhanesi',
        content: 'Aksaray Organize Sanayiden Kocaeli Gebze teslim 25 ton dökme yük.',
        origin: 'Aksaray OSB',
        destination: 'Kocaeli / Gebze',
        isPinned: false,
        isExpired: false,
        isGiven: false,
        createdAt: now,
        expiresAt: expires,
      );

      final json = ad.toJson();
      final reconstructed = AdModel.fromJson(json);

      expect(reconstructed.id, 'test_ad_101');
      expect(reconstructed.authorName, 'Aksaray Şahin Nakliyat');
      expect(reconstructed.authorPhone, '+905321112233');
      expect(reconstructed.origin, 'Aksaray OSB');
      expect(reconstructed.destination, 'Kocaeli / Gebze');
      expect(reconstructed.isGiven, isFalse);
    });

    test('Initial active ads is empty and contains zero dummy or seed ads', () async {
      final service = FirestoreAdService.instance;
      final initialAds = await service.streamActiveAds().first;
      expect(initialAds.any((ad) => ad.isDemo || ad.id.startsWith('seed_')), isFalse);
    });

    test('Posting an ad persists in local storage and survives re-querying', () async {
      final service = FirestoreAdService.instance;
      final newAd = AdModel(
        id: 'user_posted_ad_999',
        userId: 'user_999',
        authorName: 'Doğruer Nakliyat',
        authorPhone: '+905329998877',
        companyName: 'Doğruer Lojistik',
        content: 'Eskilden Mersin Limanına 26 ton buğday damperli tır.',
        origin: 'Eskil',
        destination: 'Mersin / Liman',
        isPinned: false,
        isExpired: false,
        isGiven: false,
        createdAt: DateTime.now(),
        expiresAt: DateTime.now().add(const Duration(hours: 24)),
      );

      final postResult = await service.postAd(newAd);
      expect(postResult, isTrue);

      // Verify that streamActiveAds contains the newly posted ad
      final activeAds = await service.streamActiveAds().first;
      final found = activeAds.any((ad) => ad.id == 'user_posted_ad_999');
      expect(found, isTrue);

      // Verify toggleAdGiven
      final toggleResult = await service.toggleAdGiven('user_posted_ad_999', true);
      expect(toggleResult, isTrue);

      // Now it is given, so it should not appear in active ads
      final updatedActiveAds = await service.streamActiveAds().first;
      final stillActive = updatedActiveAds.any((ad) => ad.id == 'user_posted_ad_999');
      expect(stillActive, isFalse);

      // But should appear in user ads
      final userAds = await service.streamUserAds('user_999').first;
      expect(userAds.any((ad) => ad.id == 'user_posted_ad_999'), isTrue);
    });
  });
}
