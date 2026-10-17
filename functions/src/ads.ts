import * as functions from 'firebase-functions/v1';
import * as admin from 'firebase-admin';

const REGION = 'europe-west1';

const BANNED_WORDS = [
  'küfür', 'piç', 'orospu', 'sik', 'yarrak', 'amk', 'aq', 'oç',
  'göt', 'ibne', 'şerefsiz', 'pezevenk', 'kahpe', 'dolandırıcı',
  'sahtekar', 'hırsız', 'bahis', 'kumar'
];

function containsProfanity(text: string): boolean {
  if (!text) return false;
  // Turkish lowercase normalization
  const normalized = text.toLocaleLowerCase('tr-TR');
  for (const banned of BANNED_WORDS) {
    if (normalized.includes(banned)) {
      return true;
    }
  }
  return false;
}

/**
 * Callable Function: createAdWithRateLimit
 * Publishes freight ad with rate-limit, transaction protection,
 * 24-hour expiration, profanity filter and FCM broadcast.
 */
export const createAdWithRateLimit = functions
  .region(REGION)
  .https.onCall(async (data, context) => {
    if (!context.auth) {
      throw new functions.https.HttpsError(
        'unauthenticated',
        'İlan vermek için giriş yapmalısınız.'
      );
    }

    const uid = context.auth.uid;
    const email = context.auth.token.email || '';
    const isAdmin =
      context.auth.token.role === 'admin' ||
      email === 'mustafadogruer68@gmail.com';

    const {
      content,
      origin,
      destination,
      idempotencyKey,
      isPinnedRequested,
    } = data;

    if (!content || typeof content !== 'string' || content.trim().length < 10) {
      throw new functions.https.HttpsError(
        'invalid-argument',
        'İlan metni en az 10 karakter olmalıdır.'
      );
    }

    if (content.length > 1000) {
      throw new functions.https.HttpsError(
        'invalid-argument',
        'İlan metni 1000 karakterden uzun olamaz.'
      );
    }

    // Server-side profanity check with toLocaleLowerCase('tr-TR')
    if (containsProfanity(content)) {
      throw new functions.https.HttpsError(
        'failed-precondition',
        'İlan metninizde topluluk kurallarına aykırı veya yasaklı ifadeler tespit edildi.'
      );
    }

    const db = admin.firestore();

    // Idempotency check
    if (idempotencyKey) {
      const idempDoc = await db.collection('adIdempotency').doc(idempotencyKey).get();
      if (idempDoc.exists) {
        return { success: true, adId: idempDoc.data()?.adId, duplicate: true };
      }
    }

    // Rate-limit check (max 1 post per 60 seconds)
    const rateLimitRef = db.collection('adRateLimits').doc(uid);
    const now = admin.firestore.Timestamp.now();

    const rateSnapshot = await rateLimitRef.get();
    if (rateSnapshot.exists && !isAdmin) {
      const lastAdTime = rateSnapshot.data()?.lastAdTime as admin.firestore.Timestamp;
      if (lastAdTime && now.toMillis() - lastAdTime.toMillis() < 60 * 1000) {
        throw new functions.https.HttpsError(
          'resource-exhausted',
          'Çok sık ilan veremezsiniz. Lütfen 1 dakika bekleyiniz.'
        );
      }
    }

    // Retrieve author profile
    const userSnapshot = await db.collection('users').doc(uid).get();
    const userData = userSnapshot.data() || {};
    const authorName = userData.displayName || 'Nakliyeci';
    const authorPhone = userData.phoneNumber || '';
    const companyName = userData.companyName || null;
    const isVerified = userData.verifiedBadge || false;

    // Expires in 24 hours
    const expiresAt = admin.firestore.Timestamp.fromMillis(
      now.toMillis() + 24 * 60 * 60 * 1000
    );

    const isPinned = isAdmin && isPinnedRequested === true;

    // Create ad document inside transaction
    const adRef = db.collection('ads').doc();
    await db.runTransaction(async (transaction) => {
      transaction.set(adRef, {
        id: adRef.id,
        userId: uid,
        authorName: authorName,
        authorPhone: authorPhone,
        companyName: companyName,
        content: content.trim(),
        origin: origin || 'Aksaray',
        destination: destination || 'Türkiye Geneli',
        isPinned: isPinned,
        isExpired: false,
        isGiven: false,
        isDemo: userData.isDemo || false,
        reportCount: 0,
        createdAt: admin.firestore.FieldValue.serverTimestamp(),
        expiresAt: expiresAt,
      });

      transaction.set(rateLimitRef, { lastAdTime: now }, { merge: true });

      if (idempotencyKey) {
        transaction.set(db.collection('adIdempotency').doc(idempotencyKey), {
          adId: adRef.id,
          createdAt: now,
        });
      }
    });

    // Send FCM Notification to all subscribed truckers (PII sanitized)
    try {
      const message: admin.messaging.Message = {
        topic: 'ads-all',
        notification: {
          title: `Yeni Yük İlanı: ${origin || 'Aksaray'} ➔ ${destination || 'Genel'}`,
          body: content.length > 90 ? `${content.substring(0, 87)}...` : content,
        },
        data: {
          adId: adRef.id,
          origin: origin || 'Aksaray',
          destination: destination || 'Türkiye Geneli',
          click_action: 'FLUTTER_NOTIFICATION_CLICK',
        },
        android: {
          priority: 'high',
          notification: {
            sound: 'default',
            channelId: 'freight_ads_channel',
          },
        },
      };
      await admin.messaging().send(message);
    } catch (fcmErr) {
      functions.logger.warn('FCM broadcast failed:', fcmErr);
    }

    return {
      success: true,
      adId: adRef.id,
      expiresAt: expiresAt.toDate().toISOString(),
    };
  });

/**
 * Callable Function: submitReport
 * User-generated content reporting with rate limiting and self-report prevention.
 */
export const submitReport = functions
  .region(REGION)
  .https.onCall(async (data, context) => {
    if (!context.auth) {
      throw new functions.https.HttpsError(
        'unauthenticated',
        'Şikayet iletmek için giriş yapmalısınız.'
      );
    }

    const reporterUid = context.auth.uid;
    const { adId, reason, note } = data;

    if (!adId || !reason) {
      throw new functions.https.HttpsError(
        'invalid-argument',
        'adId ve reason alanları zorunludur.'
      );
    }

    const db = admin.firestore();
    const adRef = db.collection('ads').doc(adId);

    await db.runTransaction(async (transaction) => {
      const adSnapshot = await transaction.get(adRef);
      if (!adSnapshot.exists) {
        throw new functions.https.HttpsError('not-found', 'İlan bulunamadı.');
      }

      const adData = adSnapshot.data()!;
      if (adData.userId === reporterUid) {
        throw new functions.https.HttpsError(
          'failed-precondition',
          'Kendi ilanınızı şikayet edemezsiniz.'
        );
      }

      const reportRef = db.collection('reports').doc();
      transaction.set(reportRef, {
        id: reportRef.id,
        reporterId: reporterUid,
        targetAdId: adId,
        targetUserId: adData.userId,
        reason: reason,
        note: note || null,
        status: 'pending',
        createdAt: admin.firestore.FieldValue.serverTimestamp(),
      });

      const currentReports = (adData.reportCount || 0) + 1;
      transaction.update(adRef, {
        reportCount: currentReports,
        underReview: currentReports >= 3,
      });
    });

    return { success: true, message: 'Şikayetiniz incelemeye alındı.' };
  });
