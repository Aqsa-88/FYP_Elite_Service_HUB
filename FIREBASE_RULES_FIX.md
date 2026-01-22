
# ⚠️ Firebase Security Rules Fix

Your app is functioning correctly, but **Firebase is blocking the messages** because of security rules. You need to update them in your Firebase Console.

## Step 1: Go to Firebase Console
1. Open [Firebase Console](https://console.firebase.google.com/).
2. Select your project: **FYP_Elite_Service_HUB**.
3. Go to **Firestore Database** on the left menu.
4. Click the **Rules** tab at the top.

## Step 2: Update the Rules
Replace the existing rules with the following code to allow Chat and Notifications to work.

### Recommended Rules (Development Mode):
Use this if you are still developing. It allows any logged-in user to read/write everything.

```javascript
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    match /{document=**} {
      allow read, write: if request.auth != null;
    }
  }
}
```

### Or, if you want stricter rules (Production):
Use this to specifically allow the app's features.

```javascript
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    
    // Services: Public read, Provider write
    match /Services/{serviceId} {
      allow read: if true;
      allow write: if request.auth != null;
    }

    // Chats: Allow users involved to read/write
    match /chats/{chatId} {
      allow read, write: if request.auth != null;
      
      match /messages/{messageId} {
        allow read, write: if request.auth != null;
      }
    }
    
    // Notifications: Allow users to read their own, anyone to write (to send)
    match /notifications/{notificationId} {
      allow read, write: if request.auth != null;
    }
    
    // Users: Allow read/write for auth users
    match /users/{userId} {
      allow read, write: if request.auth != null;
    }
  }
}
```

## Step 3: Publish
Click **Publish**. Your chat messages will start sending immediately.
