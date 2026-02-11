# Firebase Setup Guide

The app is currently running in **demo mode** without Firebase. To enable authentication and database features, follow these steps:

## Quick Setup (Recommended)

1. **Install FlutterFire CLI:**
   ```bash
   dart pub global activate flutterfire_cli
   ```

2. **Configure Firebase:**
   ```bash
   flutterfire configure
   ```
   
   This will:
   - Ask you to select or create a Firebase project
   - Generate `lib/firebase_options.dart` automatically
   - Configure Android and iOS apps

3. **Update the code:**
   
   After running `flutterfire configure`, update `lib/services/firebase_service.dart`:
   
   ```dart
   import 'firebase_options.dart';
   
   static Future<void> initialize() async {
     if (_initialized) return;
     try {
       await Firebase.initializeApp(
         options: DefaultFirebaseOptions.currentPlatform,
       );
       _initialized = true;
     } catch (e) {
       // ... error handling
     }
   }
   ```

4. **Enable Firebase services in Firebase Console:**
   - Go to [Firebase Console](https://console.firebase.google.com)
   - Select your project
   - Enable **Authentication** → Email/Password
   - Enable **Firestore Database** → Create database in test mode (for development)

5. **Restart the app:**
   ```bash
   flutter run
   ```

## Manual Setup (Alternative)

If you prefer manual setup:

1. Create a Firebase project at https://console.firebase.google.com
2. Add Android app with package name: `com.example.hygiene_hero`
3. Download `google-services.json` and place it in `android/app/`
4. Add iOS app and download `GoogleService-Info.plist` to `ios/Runner/`
5. Create `lib/firebase_options.dart` manually (see Firebase docs)

## Current Status

- ✅ App runs in demo mode
- ✅ UI is fully functional
- ❌ Authentication disabled (shows helpful dialog)
- ❌ Database features disabled
- ❌ Real-time truck tracking disabled

After Firebase setup, all features will be enabled!


