# Production Deployment & External Keys Checklist

The application codebase, security rules, and Cloud Functions suite are production-ready. Follow these console/external steps when moving from Free/Sandbox to live commercial scale:

## 1. Firebase Blaze Plan + Cloud Functions (`functions/`)
- Upgrade project `elite-services-hub-60f68` to Firebase Blaze (pay-as-you-go).
- Set webhook secret and deploy functions:
  ```bash
  cd functions && npm install
  firebase functions:secrets:set PAYMENT_WEBHOOK_SECRET
  firebase deploy --only functions,firestore:rules
  ```
- This activates:
  - `syncAdminCustomClaim` (JWT `admin: true` claim)
  - `onNotificationCreated` (FCM background push delivery)
  - `onServiceWriteIndex` (tokenized `searchKeywords` for 500K-scale discovery)
  - `onTransactionCreated` (authoritative server `admin_commissions` ledger)
  - `paymentWebhook` (JazzCash / EasyPaisa / Stripe HMAC-verified callbacks)
  - `claimReferralBonus` (App Check protected callable)

## 2. Mobile Client Plugins (When Enabling External SDKs)
- **FCM Push (`#42`):** Add `firebase_messaging` + `flutter_local_notifications` and upload iOS APNs key in Firebase Console.
- **Firebase Storage (`#43`):** Enable Firebase Storage bucket in Firebase Console and add `firebase_storage` to offload images from Base64 docs.
- **Google Maps / Live GPS (`#41`):** Add Google Maps Android/iOS API keys to `AndroidManifest.xml` / `AppDelegate.swift`. (Haversine distance filtering already works locally in `InfraReadinessService`.)
- **Phone OTP & Google Sign-In (`#47`):** Add SHA-1 / SHA-256 fingerprints in Firebase Project Settings and enable Phone & Google providers.
- **App Check (`#49`):** Register Play Integrity (Android), App Attest (iOS), and reCAPTCHA v3 (Web) in Firebase App Check.
- **Live Voice Audio (`#38`):** Connect an Agora RTC App ID or WebRTC TURN signaling server inside `ChatScreen.dart`.

## 3. Signed Google Play `.aab` Build (`#50`)
1. Generate keystore: `keytool -genkey -v -keystore elite-upload-keystore.jks -keyalg RSA -keysize 2048 -validity 10000 -alias upload`
2. Copy `android/key.properties.example` to `android/key.properties` with your passwords.
3. Build release bundle: `flutter build appbundle --release`
4. Use Web Admin -> **Platform Ops & Release** to control `minVersion`, `forceUpdate`, and `maintenanceMode` live.
