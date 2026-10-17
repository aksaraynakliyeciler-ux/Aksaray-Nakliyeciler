import * as admin from 'firebase-admin';

// Initialize Firebase Admin once at top level
if (!admin.apps.length) {
  admin.initializeApp();
}

// Export all modules
export { verifySubscription, handleGooglePlayRtdn } from './subscriptions';
export { createAdWithRateLimit, submitReport } from './ads';
export { assignVerifiedBadge, requestPhoneTakeover, resolvePhoneTakeover } from './admin';
export { deleteUserAccount, autoExpireAds } from './cleanup';
export { routesApiProxy } from './routes';
