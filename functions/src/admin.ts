import * as functions from 'firebase-functions/v1';
import * as admin from 'firebase-admin';

const REGION = 'europe-west1';
const SUPER_ADMIN_EMAIL = 'mustafadogruer68@gmail.com';

function checkAdmin(context: functions.https.CallableContext): void {
  if (!context.auth) {
    throw new functions.https.HttpsError(
      'unauthenticated',
      'Bu işlem için giriş yapmalısınız.'
    );
  }

  const email = context.auth.token.email || '';
  const role = context.auth.token.role || '';

  if (role !== 'admin' && email !== SUPER_ADMIN_EMAIL) {
    throw new functions.https.HttpsError(
      'permission-denied',
      'Bu işlem için yönetici yetkisi gereklidir.'
    );
  }
}

/**
 * Callable Function: assignVerifiedBadge (Admin Only)
 * Manually assign or revoke the verified badge for transporters.
 */
export const assignVerifiedBadge = functions
  .region(REGION)
  .https.onCall(async (data, context) => {
    checkAdmin(context);

    const { targetUserId, verified } = data;
    if (!targetUserId || typeof verified !== 'boolean') {
      throw new functions.https.HttpsError(
        'invalid-argument',
        'targetUserId ve verified (boolean) alanları zorunludur.'
      );
    }

    const db = admin.firestore();
    const adminUid = context.auth!.uid;

    await db.runTransaction(async (transaction) => {
      const userRef = db.collection('users').doc(targetUserId);
      const userSnap = await transaction.get(userRef);

      if (!userSnap.exists) {
        throw new functions.https.HttpsError('not-found', 'Kullanıcı bulunamadı.');
      }

      transaction.update(userRef, {
        verifiedBadge: verified,
        updatedAt: admin.firestore.FieldValue.serverTimestamp(),
      });

      // Audit log entry
      const auditRef = db.collection('auditLogs').doc();
      transaction.set(auditRef, {
        id: auditRef.id,
        action: verified ? 'GRANT_VERIFIED_BADGE' : 'REVOKE_VERIFIED_BADGE',
        performedBy: adminUid,
        targetUserId: targetUserId,
        timestamp: admin.firestore.FieldValue.serverTimestamp(),
      });
    });

    return {
      success: true,
      message: `Doğrulanmış rozet durumu ${verified ? 'verildi' : 'kaldırıldı'}.`,
    };
  });

/**
 * Callable Function: requestPhoneTakeover
 * Submits a session transfer/takeover request for a registered phone number.
 */
export const requestPhoneTakeover = functions
  .region(REGION)
  .https.onCall(async (data, context) => {
    if (!context.auth) {
      throw new functions.https.HttpsError(
        'unauthenticated',
        'Giriş yapmalısınız.'
      );
    }

    const { phoneNumber } = data;
    if (!phoneNumber) {
      throw new functions.https.HttpsError(
        'invalid-argument',
        'phoneNumber zorunludur.'
      );
    }

    const db = admin.firestore();
    const uid = context.auth.uid;

    // Check existing owner
    const existingSnap = await db
      .collection('users')
      .where('phoneNumber', '==', phoneNumber)
      .limit(1)
      .get();

    const previousUid = existingSnap.empty ? null : existingSnap.docs[0].id;

    const requestRef = db.collection('takeoverRequests').doc();
    await requestRef.set({
      id: requestRef.id,
      phoneNumber: phoneNumber,
      requesterUid: uid,
      previousUid: previousUid,
      status: 'pending',
      requestedAt: admin.firestore.FieldValue.serverTimestamp(),
    });

    return {
      success: true,
      requestId: requestRef.id,
      message: 'Numara devralma talebiniz yönetici onayına sunuldu.',
    };
  });

/**
 * Callable Function: resolvePhoneTakeover (Admin Only)
 * Resolves phone takeover requests.
 */
export const resolvePhoneTakeover = functions
  .region(REGION)
  .https.onCall(async (data, context) => {
    checkAdmin(context);

    const { requestId, approve } = data;
    if (!requestId || typeof approve !== 'boolean') {
      throw new functions.https.HttpsError(
        'invalid-argument',
        'requestId ve approve zorunludur.'
      );
    }

    const db = admin.firestore();
    const reqRef = db.collection('takeoverRequests').doc(requestId);

    await db.runTransaction(async (transaction) => {
      const snap = await transaction.get(reqRef);
      if (!snap.exists) {
        throw new functions.https.HttpsError('not-found', 'Talep bulunamadı.');
      }

      const reqData = snap.data()!;
      if (reqData.status !== 'pending') {
        throw new functions.https.HttpsError(
          'failed-precondition',
          'Bu talep zaten sonuçlandırılmış.'
        );
      }

      transaction.update(reqRef, {
        status: approve ? 'approved' : 'rejected',
        resolvedBy: context.auth!.uid,
        resolvedAt: admin.firestore.FieldValue.serverTimestamp(),
      });

      if (approve) {
        // Transfer phone number to new requester
        if (reqData.previousUid) {
          transaction.update(db.collection('users').doc(reqData.previousUid), {
            phoneNumber: '',
            updatedAt: admin.firestore.FieldValue.serverTimestamp(),
          });
        }
        transaction.update(db.collection('users').doc(reqData.requesterUid), {
          phoneNumber: reqData.phoneNumber,
          updatedAt: admin.firestore.FieldValue.serverTimestamp(),
        });
      }
    });

    return { success: true, approved: approve };
  });
