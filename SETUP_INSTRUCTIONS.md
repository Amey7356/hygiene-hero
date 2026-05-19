# Firebase Setup Instructions

Since you've logged into Firebase, follow these steps to configure your Flutter app:

## Step 1: Create/Select Firebase Project

1. Go to [Firebase Console](https://console.firebase.google.com)
2. Click "Add project" or select an existing project
3. Follow the setup wizard

## Step 2: Add Android App

1. In Firebase Console, click the Android icon (or "Add app" → Android)
2. **Package name:** `com.example.hygiene_hero`
   - (You can find this in `android/app/build.gradle.kts` under `applicationId`)
3. **App nickname:** Hygiene Hero (optional)
4. **Debug signing certificate SHA-1:** (Optional for now, needed for Google Sign-In later)
5. Click "Register app"
6. **Download `google-services.json`**
7. Place it in: `android/app/google-services.json`

## Step 3: Add iOS App (if needed)

1. In Firebase Console, click "Add app" → iOS
2. **Bundle ID:** Check `ios/Runner.xcodeproj` or use `com.example.hygieneHero`
3. Click "Register app"
4. **Download `GoogleService-Info.plist`**
5. Place it in: `ios/Runner/GoogleService-Info.plist`

## Step 4: Create firebase_options.dart

Create `lib/firebase_options.dart` with this template (replace with your actual values from Firebase Console):

```dart
import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      throw UnsupportedError(
        'DefaultFirebaseOptions have not been configured for web - '
        'you can reconfigure this by running the FlutterFire CLI again.',
      );
    }
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      case TargetPlatform.iOS:
        return ios;
      default:
        throw UnsupportedError(
          'DefaultFirebaseOptions are not supported for this platform.',
        );
    }
  }

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'YOUR_ANDROID_API_KEY',
    appId: 'YOUR_ANDROID_APP_ID',
    messagingSenderId: 'YOUR_MESSAGING_SENDER_ID',
    projectId: 'YOUR_PROJECT_ID',
    storageBucket: 'YOUR_STORAGE_BUCKET',
  );

  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'YOUR_IOS_API_KEY',
    appId: 'YOUR_IOS_APP_ID',
    messagingSenderId: 'YOUR_MESSAGING_SENDER_ID',
    projectId: 'YOUR_PROJECT_ID',
    storageBucket: 'YOUR_STORAGE_BUCKET',
    iosBundleId: 'com.example.hygieneHero',
  );
}
```

**To get your values:**
- Go to Firebase Console → Project Settings → Your apps
- Click on Android/iOS app
- Copy the values from the config snippet

## Step 5: Update build.gradle files

### android/build.gradle.kts
Add this at the top:
```kotlin
buildscript {
    dependencies {
        classpath("com.google.gms:google-services:4.4.0")
    }
}
```

### android/app/build.gradle.kts
Add at the bottom:
```kotlin
plugins {
    // ... existing plugins
    id("com.google.gms.google-services")
}
```

## Step 6: Enable Firebase Services

1. **Authentication:**
   - Firebase Console → Authentication → Get Started
   - Enable "Email/Password" sign-in method

2. **Firestore Database:**
   - Firebase Console → Firestore Database → Create database
   - Start in **test mode** (for development)
   - Choose a location

## Step 7: Update Code

The code is already set up to use `firebase_options.dart`. Just make sure the file exists with your values.

## Step 8: Test

```bash
flutter clean
flutter pub get
flutter run
```

## Quick Alternative: Use FlutterFire CLI (if git is installed)

If you can install git, then:
```bash
dart pub global activate flutterfire_cli
flutterfire configure
```

This will automatically generate `firebase_options.dart` and configure everything!











