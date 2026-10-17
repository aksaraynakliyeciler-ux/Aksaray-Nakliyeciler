import * as functions from 'firebase-functions/v1';
import * as admin from 'firebase-admin';

const REGION = 'europe-west1';

/**
 * Callable Function: deleteUserAccount
 * Google Play Store compliant complete account deletion and data lifecycle cleanup.
 */
export const deleteUserAccount = functions
  .region(REGION)
  .https.onCall(async (data, context) => {
    if (!context.auth) {
      throw new functions.https.HttpsError(
        'unauthenticated',
        'Hesap silmek için oturum açık olmalıdır.'
      );
    }

    const uid = context.auth.uid;
    const db = admin.firestore();
    const storage = admin.storage();

    functions.logger.info(`Starting complete account deletion for UID: ${uid}`);

    try {
      // 1. Delete all ads belonging to this user
      const adsSnapshot = await db
        .collection('ads')
        .where('userId', '==', uid)
        .get();

      const batch = db.batch();
      adsSnapshot.docs.forEach((doc) => {
        batch.delete(doc.ref);
      });

      // 2. Delete user profile document
      const userRef = db.collection('users').doc(uid);
      batch.delete(userRef);

      // 3. Delete subscription record
      const subRef = db.collection('subscriptions').doc(uid);
      batch.delete(subRef);

      await batch.commit();

      // 4. Delete Storage files (avatars & ad photos)
      try {
        const bucket = storage.bucket();
        await bucket.deleteFiles({ prefix: `users/${uid}/` });
        await bucket.deleteFiles({ prefix: `ads/${uid}/` });
      } catch (storageErr) {
        functions.logger.warn(`Storage deletion skipped or empty for ${uid}`, storageErr);
      }

      // 5. Delete Firebase Auth user
      await admin.auth().deleteUser(uid);

      // 6. Record non-PII audit log
      await db.collection('auditLogs').add({
        action: 'USER_ACCOUNT_DELETED',
        deletedUid: uid,
        timestamp: admin.firestore.FieldValue.serverTimestamp(),
      });

      return {
        success: true,
        message: 'Hesabınız ve tüm ilişkili verileriniz kalıcı olarak silindi.',
      };
    } catch (err: any) {
      functions.logger.error('Account deletion error:', err);
      throw new functions.https.HttpsError(
        'internal',
        'Hesap silme işlemi sırasında bir hata oluştu: ' + err.message
      );
    }
  });

/**
 * Scheduled Cron Function: autoExpireAds
 * Automatically archives ads older than 24 hours.
 * Runs every 30 minutes in Europe/Istanbul timezone.
 */
export const autoExpireAds = functions
  .region(REGION)
  .pubsub.schedule('every 30 minutes')
  .timeZone('Europe/Istanbul')
  .onRun(async () => {
    const db = admin.firestore();
    const now = admin.firestore.Timestamp.now();

    const expiredQuery = await db
      .collection('ads')
      .where('isExpired', '==', false)
      .where('expiresAt', '<=', now)
      .limit(100)
      .get();

    if (expiredQuery.empty) {
      functions.logger.info('No expired ads found.');
      return null;
    }

    const batch = db.batch();
    expiredQuery.docs.forEach((doc) => {
      batch.update(doc.ref, {
        isExpired: true,
        expiredAt: now,
      });
    });

    await batch.commit();
    functions.logger.info(`Expired ${expiredQuery.size} ads automatically.`);
    return null;
  });
