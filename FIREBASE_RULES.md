# Firebase Security Rules

Use these rules so the app can read and write data correctly. Paste them in the Firebase Console.

## Firestore Database Rules

1. Open [Firebase Console](https://console.firebase.google.com) → your project → **Firestore Database** → **Rules**.
2. Replace the rules with the following, then click **Publish**.

```javascript
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    // Helper: true if current user is admin (requires reading users collection)
    function isAdmin() {
      return request.auth != null && get(/databases/$(database)/documents/users/$(request.auth.uid)).data.role == 'admin';
    }

    // Users: own doc read/write; admins can read all and write (for create driver, update role, delete)
    match /users/{userId} {
      allow read, write: if request.auth != null && (request.auth.uid == userId || isAdmin());
    }

    // Garbage reports: any authenticated user can create; read/write for app (admin/driver need update)
    match /reports/{reportId} {
      allow create: if request.auth != null;
      allow read, update: if request.auth != null;
      allow delete: if request.auth != null;
    }

    // Special requests: same as reports
    match /special_requests/{requestId} {
      allow create: if request.auth != null;
      allow read, update: if request.auth != null;
      allow delete: if request.auth != null;
    }

    // Drivers subcollection not used; driver list is from users where role=='driver'
    // Driver location: only that driver can write; anyone authenticated can read (for map)
    match /drivers/{driverId}/location/current {
      allow read: if request.auth != null;
      allow write: if request.auth != null && request.auth.uid == driverId;
    }
  }
}
```

## Storage Rules

1. In Firebase Console go to **Storage** → **Rules**.
2. Replace the rules with the following, then click **Publish**.

```javascript
rules_version = '2';
service firebase.storage {
  match /b/{bucket}/o {
    // Report and special request images: any authenticated user can read; upload allowed when authenticated
    match /report_images/{allPaths=**} {
      allow read: if request.auth != null;
      allow write: if request.auth != null;
    }
    match /special_request_images/{allPaths=**} {
      allow read: if request.auth != null;
      allow write: if request.auth != null;
    }
  }
}
```

## What This Enables

- **Database gets data:** Firestore allows the app to read/write `users`, `reports`, `special_requests`, and `drivers/{uid}/location/current` so that citizens, drivers, and admins can use all features.
- **Storage:** Uploaded photos (report and special request images) are stored and their URLs are saved in Firestore; the app can load images from these URLs.
- **Admin control:** Admins can read/write user documents (add/remove users, create drivers, update roles).
- **Maps:** Driver locations are written by drivers and read by the app for the citizen and admin maps.

For production, you may want to tighten rules (e.g. restrict delete, or use custom claims for admin instead of a role field). For development and demo, the rules above are sufficient.
