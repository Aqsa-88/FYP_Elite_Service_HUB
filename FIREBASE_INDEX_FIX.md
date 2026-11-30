# Firebase Composite Indexes (`elite-services-hub-60f68`)

All application queries (`getMyChats`, `getFeedbacks`, `getNotificationsSorted`, `getTransactions`, `hasActiveBooking`, `completeBookingPayment`, `getProviderComplaints`, and `isTimeSlotTaken`) use **single-field equality queries or document lookups + in-memory filtering/sorting**.

- **Result**: **Zero custom composite indexes are required** to run this project on the Firebase Spark Plan.
- If you ever add server-side multi-field `.where().orderBy()` queries later, open **Firebase Console → Project `elite-services-hub-60f68` → Firestore Database → Indexes** or click the direct index-creation link logged in DevTools.
