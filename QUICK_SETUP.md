# Quick Firebase Setup Guide

## ✅ What You've Done
- ✅ Installed Firebase
- ✅ Logged into Firebase Console

## 📋 Next Steps (5 minutes)

### Step 1: Get Your Firebase Config Values

1. Go to [Firebase Console](https://console.firebase.google.com)
2. Select your project (or create a new one)
3. Click the **⚙️ Settings icon** → **Project settings**
4. Scroll down to **Your apps** section

### Step 2: Add Android App

1. Click **Add app** → **Android** (or the Android icon)
2. **Package name:** `com.example.hygiene_hero`
3. **App nickname:** Hygiene Hero (optional)
4. Click **Register app**
5. **Download `google-services.json`**
6. **Place the file here:** `android/app/google-services.json`

### Step 3: Copy Config Values

In Firebase Console, under **Your apps** → Android app, you'll see a config snippet like:

```javascript
apiKey: "AIza..."
authDomain: "..."
projectId: "..."
storageBucket: "..."
messagingSenderId: "..."
appId: "..."
```

### Step 4: Update firebase_options.dart

Open `lib/firebase_options.dart` and replace the placeholder values:

```dart
static const FirebaseOptions android = FirebaseOptions(
  apiKey: 'PASTE_YOUR_API_KEY_HERE',           // From config snippet
  appId: 'PASTE_YOUR_APP_ID_HERE',             // From config snippet
  messagingSenderId: 'PASTE_SENDER_ID_HERE',   // From config snippet
  projectId: 'PASTE_PROJECT_ID_HERE',          // From config snippet
  storageBucket: 'PASTE_STORAGE_BUCKET_HERE',  // From config snippet
);
```

### Step 5: Enable Firebase Services

1. **Authentication:**
   - Firebase Console → **Authentication** → **Get started**
   - Click **Email/Password** → Enable it → **Save**

2. **Firestore Database:**
   - Firebase Console → **Firestore Database** → **Create database**
   - Choose **Start in test mode** (for development)
   - Select a location → **Enable**

### Step 6: Test It!

```bash
flutter clean
flutter pub get
flutter run
```

## 🎉 Done!

Your app should now:
- ✅ Connect to Firebase
- ✅ Allow user registration/login
- ✅ Save user profiles to Firestore
- ✅ Track truck locations

## ❓ Troubleshooting

**Error: "google-services.json not found"**
- Make sure `google-services.json` is in `android/app/` folder

**Error: "Firebase not initialized"**
- Check that all values in `firebase_options.dart` are filled in (no placeholders)
- Make sure `google-services.json` is in the correct location

**Authentication not working**
- Verify Email/Password is enabled in Firebase Console → Authentication

---

**Need help?** Check `SETUP_INSTRUCTIONS.md` for detailed manual setup.











