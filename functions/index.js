const crypto = require('crypto');
const admin = require('firebase-admin');
const { onDocumentWritten, onDocumentCreated } = require('firebase-functions/v2/firestore');
const { onRequest, onCall, HttpsError } = require('firebase-functions/v2/https');

admin.initializeApp();
const db = admin.firestore();

/**
 * 1. Admin JWT Custom Claims Sync (#40)
 * Mirrors `users/{uid}.role == 'Admin'` into Firebase Auth custom claims so Web Admin
 * verification can check `request.auth.token.admin == true` without extra Firestore reads.
 */
exports.syncAdminCustomClaim = onDocumentWritten('users/{userId}', async (event) => {
  const after = event.data?.after?.data();
  const uid = event.params.userId;
  if (!after) return;

  const isAdmin = String(after.role || '').trim().toLowerCase() === 'admin';
  const userRecord = await admin.auth().getUser(uid);
  const currentClaim = Boolean(userRecord.customClaims?.admin);
  if (currentClaim !== isAdmin) {
    await admin.auth().setCustomUserClaims(uid, {
      ...(userRecord.customClaims || {}),
      admin: isAdmin,
    });
  }
});

/**
 * 2. Background Push Notifications via FCM (#42)
 * Whenever a document is created in `notifications`, dispatches push alerts to all registered
 * device tokens under `users/{recipientId}/device_tokens`.
 */
exports.onNotificationCreated = onDocumentCreated('notifications/{notifId}', async (event) => {
  const data = event.data?.data();
  const targetUid = data?.recipientId || data?.userId;
  if (!data || !targetUid) return;

  const tokenSnap = await db
    .collection('users')
    .doc(String(targetUid))
    .collection('device_tokens')
    .limit(10)
    .get();

  const tokens = tokenSnap.docs.map((d) => d.data().token).filter(Boolean);
  if (tokens.length === 0) return;

  await admin.messaging().sendEachForMulticast({
    tokens,
    notification: {
      title: String(data.title || 'Elite Services Hub'),
      body: String(data.body || ''),
    },
    data: {
      type: String(data.type || 'general'),
      bookingId: String(data.bookingId || ''),
    },
  });
});

/**
 * 3. Trusted 500K-Scale Search Keyword Tokenizer (#48)
 * Precomputes lowercase prefix `searchKeywords` on `Services` writes so `array-contains`
 * queries scale globally without full-collection scans.
 */
exports.onServiceWriteIndex = onDocumentWritten('Services/{serviceId}', async (event) => {
  const after = event.data?.after?.data();
  if (!after) return;

  const combined = `${after.title || ''} ${after.category_id || ''} ${after.location || ''}`.toLowerCase();
  const words = combined.split(/[^a-z0-9]+/).filter((w) => w.length >= 2);
  const tokens = new Set();
  for (const w of words) {
    tokens.add(w);
    for (let len = 3; len <= w.length && len <= 12; len++) {
      tokens.add(w.substring(0, len));
    }
  }
  const nextKeywords = Array.from(tokens).slice(0, 30);
  const prevKeywords = Array.isArray(after.searchKeywords) ? after.searchKeywords : [];
  if (JSON.stringify(nextKeywords) === JSON.stringify(prevKeywords)) return;

  await event.data.after.ref.update({ searchKeywords: nextKeywords });
});

/**
 * 4. Authoritative Server Commission & Admin Wallet Reconciliation (#49)
 * Audits new payment transactions on the server and maintains an immutable `admin_commissions` ledger.
 */
exports.onTransactionCreated = onDocumentCreated('transactions/{txId}', async (event) => {
  const tx = event.data?.data();
  if (!tx || tx.status !== 'Completed') return;
  if (tx.isTip === true) return; // Tips are 0% platform fee, 100% provider share

  const gross = Number(tx.grossAmount || tx.amount || 0);
  if (!Number.isFinite(gross) || gross <= 0) return;

  const commissionFee = Number((gross * 0.1).toFixed(2));
  const providerNet = Number((gross - commissionFee).toFixed(2));
  const isExtra = String(tx.transactionRef || '').startsWith('EXTRA-');
  const entryId = tx.bookingId ? (isExtra ? `${tx.bookingId}_extra` : tx.bookingId) : event.params.txId;

  await db.collection('admin_commissions').doc(entryId).set(
    {
      transactionId: event.params.txId,
      bookingId: tx.bookingId || null,
      customerId: tx.userId || null,
      providerId: tx.providerId || null,
      grossAmount: gross,
      commissionRate: 0.1,
      platformFee: commissionFee,
      providerEarning: providerNet,
      status: 'Credited',
      verifiedByServer: true,
      createdAt: admin.firestore.FieldValue.serverTimestamp(),
    },
    { merge: true }
  );
});

/**
 * 5. Payment Gateway Webhook Endpoint (#37)
 * Verifies HMAC signature from JazzCash / EasyPaisa / Stripe and marks booking Paid/Active server-side.
 */
exports.paymentWebhook = onRequest(async (req, res) => {
  if (req.method !== 'POST') {
    res.status(405).send('Method Not Allowed');
    return;
  }

  const secret = process.env.PAYMENT_WEBHOOK_SECRET || '';
  const signature = req.get('x-gateway-signature') || '';
  if (!secret || !signature) {
    res.status(401).json({ error: 'Missing webhook configuration or signature' });
    return;
  }

  const expected = crypto
    .createHmac('sha256', secret)
    .update(JSON.stringify(req.body || {}))
    .digest('hex');

  if (signature !== expected) {
    res.status(403).json({ error: 'Invalid webhook signature' });
    return;
  }

  const { bookingId, transactionRef, gateway, status } = req.body || {};
  if (!bookingId || status !== 'PAID') {
    res.status(400).json({ error: 'Invalid payment payload' });
    return;
  }

  await db.collection('bookings').doc(String(bookingId)).update({
    bookingStatus: 'Active',
    paymentStatus: 'Paid',
    gatewayVerified: true,
    gatewayName: String(gateway || 'VerifiedGateway'),
    transactionRef: String(transactionRef || ''),
    paidAt: admin.firestore.FieldValue.serverTimestamp(),
  });

  res.status(200).json({ ok: true });
});

/**
 * 6. App-Check Protected Referral Claim Callable (#36 / #49)
 */
exports.claimReferralBonus = onCall({ enforceAppCheck: true }, async (request) => {
  if (!request.auth) {
    throw new HttpsError('unauthenticated', 'Sign in required.');
  }
  const uid = request.auth.uid;
  const rawCode = String(request.data?.referralCode || '').trim().toUpperCase();
  if (!/^ELITE-[A-Z0-9]{4,12}$/.test(rawCode)) {
    throw new HttpsError('invalid-argument', 'Invalid referral code format.');
  }
  if (uid.length >= 6 && rawCode === `ELITE-${uid.slice(0, 6).toUpperCase()}`) {
    throw new HttpsError('failed-precondition', 'Self-referral is not allowed.');
  }

  await db.runTransaction(async (t) => {
    const ref = db.collection('users').doc(uid);
    const snap = await t.get(ref);
    if (snap.data()?.referralClaimed === true) {
      throw new HttpsError('already-exists', 'Referral bonus already claimed.');
    }
    t.update(ref, {
      referralClaimed: true,
      referredByCode: rawCode,
      walletBalance: admin.firestore.FieldValue.increment(200),
    });
  });

  return { credited: 200 };
});
