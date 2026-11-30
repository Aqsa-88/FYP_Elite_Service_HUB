# Elite Services HUB

A full-stack multi-role local services marketplace (Customer App, Provider Portal, and Web Admin Dashboard) built with **Flutter**, **Vite (Vanilla JS)**, and **Firebase Spark Free Plan (Auth + Cloud Firestore)**.

## Key Features
- **Customers**: Browse & search approved services by category, city, price, or rating; save favorites; book fixed hourly future slots with atomic slot locking (`booked_slots`); pay via Card (Luhn-validated) or Mobile Wallet simulation; live 1-on-1 chat with online presence; file complaints/disputes; submit & edit verified reviews.
- **Service Providers**: Create/edit service listings with availability date & working hours; track pending/approved/rejected listings and boost expiration dates; purchase optional Ad Boost plans (`7 / 15 / 30` days); manage incoming bookings & net earnings; reply to customer reviews and view disputes.
- **Web Admin Portal**: Separate repository ([Web_Elite_Service_HUB](https://aqsa-88.github.io/Web_Elite_Service_HUB/)) for service approval/rejection with reasons, user suspension & role management, booking lifecycle overrides & slot release, dispute resolution with optional refund issuance, feedback moderation with automatic average rating recalculation, and live support chat.

## Architecture & Security
- **100% Firebase Spark Free Plan**: Uses only Firebase Authentication and Cloud Firestore (Base64 bounded media `<= 700 KB` so no paid Firebase Storage or Cloud Functions are needed).
- **Security Rules**: See [`firestore.rules`](firestore.rules) and [`FIREBASE_RULES_FIX.md`](FIREBASE_RULES_FIX.md) for deployment instructions.

## Live URLs
- **Flutter Customer & Provider Web App**: https://aqsa-88.github.io/FYP_Elite_Service_HUB/
- **Web Admin Portal**: https://aqsa-88.github.io/Web_Elite_Service_HUB/

## Development & Verification
```bash
flutter pub get
flutter analyze --no-fatal-infos
flutter test
flutter build web --release --base-href "/FYP_Elite_Service_HUB/"
```
