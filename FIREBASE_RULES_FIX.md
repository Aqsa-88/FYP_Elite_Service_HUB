# Firebase Security Rules Guide (`elite-services-hub-60f68`)

Your project uses **only Firebase Authentication + Cloud Firestore**, both of which run **100% Free on the Firebase Spark Plan** (no Cloud Functions, no paid Firebase Storage, and no billing required).

> **Important**: Copy the full contents of [`firestore.rules`](firestore.rules) into [Firebase Console](https://console.firebase.google.com/) → **Project `elite-services-hub-60f68`** → **Firestore Database** → **Rules** and click **Publish**.

## Security Protections Enforced
- **No Self-Privilege Escalation / No Case-Bypass**: Signup strictly whitelists `Customer` and `ServiceProvider` (blocks `'admin'`, `'Admin'`, etc.), and users cannot modify `role`, `isSuspended`, or `uid`.
- **Server-Side Suspension Block**: `isActiveUser()` blocks suspended accounts from any Firestore writes immediately. Users can delete their own account record cleanly (`deleteAccount`).
- **Service Approval & Rating Integrity**: New services must start as `Pending` and `is_active: false`; Providers cannot self-approve, modify ratings, or activate Ad Boosts until Admin approves the listing (`is_featured == true` gated to `Approved`/`Active` services); Base64 image size is capped at 750 KB.
- **Anti-Fraud Booking, 10% Commission & Transaction Validation**: Bookings validate against real `Services` price, active flag, and provider; slot reservations (`booked_slots`) prevent double booking; payments lock `commissionRate: 0.10` and record an immutable 1-to-1 entry in `admin_commissions` for Admin's default platform wallet (`platform_wallet`).
- **Completed-Only Service Reviews**: Booking reviews require `bookingStatus == 'Completed'` and ownership in Firestore Rules before creation.
- **Private 1-on-1 Chats & Tamper-Proof Messages**: Chat `users` lists are immutable after creation; `senderId` is locked to `request.auth.uid`; message text cannot be edited retroactively.
- **PII & Profile Listing Protection**: `users` collection listing is restricted to Admins (and Admin UID lookup queries), while non-PII display fields (`name`, `profileImage`, `isOnline`) live in `public_profiles` without `email` or `phone`.
- **Anti-Abuse Feedbacks, Complaints & Notifications**: Non-self reviews bounded `1..5`; Customers can edit only their own `rating` and `comment`; Providers can only reply/mark reviewed (`status`, `provider_reply`) without editing ratings/comments.
