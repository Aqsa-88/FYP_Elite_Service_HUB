# Firebase Composite Indexes (`elite-services-hub-60f68`)

Most list queries (`getMyChats`, `getFeedbacks`, `getNotifications`, `getTransactions`) now sort in-memory so they work without composite indexes.

If you ever enable server-side `orderBy` queries on `elite-services-hub-60f68`:
1. Open **Firebase Console** → **Project `elite-services-hub-60f68`** → **Firestore Database** → **Indexes**.
2. Create any index requested by the browser console link if prompted.
