# Firebase Security Rules Guide (`elite-services-hub-60f68`)

Replace your Firestore Security Rules in [Firebase Console](https://console.firebase.google.com/) → **Project `elite-services-hub-60f68`** → **Firestore Database** → **Rules** with the role- and ownership-scoped rules from `firestore.rules`.

## Key Protections Included
- **Users**: Users can read signed-in profiles and edit only their own `name`/`phone`/`profileImage` (cannot self-promote `role` to `'Admin'`).
- **Services**: Providers can create and edit their own services, but only an `'Admin'` can change `approved_status`.
- **Bookings & Transactions**: Scoped to the Customer (`userId`), Provider (`providerId`), or `Admin`.
- **Feedbacks, Chats, Notifications**: Scoped to signed-in participants and recipients.

> Copy the full contents of [`firestore.rules`](firestore.rules) into Firebase Console → Firestore → Rules and click **Publish**.
