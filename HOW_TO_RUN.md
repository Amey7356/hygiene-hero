# How to Run Hygiene Hero App

## Prerequisites

1. **Flutter SDK** installed (version 3.9.2 or higher)
   - Check: `flutter --version`
   - Download: https://flutter.dev/docs/get-started/install

2. **Android Studio** or **VS Code** with Flutter extensions
   - Android Studio: https://developer.android.com/studio
   - VS Code: Install "Flutter" and "Dart" extensions

3. **Android Device or Emulator**
   - Physical device: Enable USB debugging
   - Emulator: Create via Android Studio AVD Manager

4. **Command Line Tools**
   - Windows: PowerShell or Command Prompt
   - Mac/Linux: Terminal

---

## Step-by-Step Instructions

### 1. **Open Terminal/Command Prompt**
   - Navigate to project directory:
     ```bash
     cd C:\Users\ameyb\OneDrive\hygiene_hero
     ```

### 2. **Check Flutter Setup**
   ```bash
   flutter doctor
   ```
   - This checks if Flutter is properly configured
   - Fix any issues shown (usually Android licenses)

### 3. **Get Dependencies**
   ```bash
   flutter pub get
   ```
   - Downloads all required packages
   - Run this whenever you add new dependencies

### 4. **Check Connected Devices**
   ```bash
   flutter devices
   ```
   - Lists all available devices/emulators
   - Make sure at least one device is shown

### 5. **Run the App**
   ```bash
   flutter run
   ```
   - Builds and launches the app on connected device
   - First build may take 2-5 minutes
   - Subsequent builds are faster

---

## Alternative: Run on Specific Device

If you have multiple devices:

```bash
# List devices
flutter devices

# Run on specific device (use device ID from list)
flutter run -d <device-id>

# Example:
flutter run -d emulator-5554
```

---

## Common Commands

### **Hot Reload** (While app is running)
- Press `r` in terminal, or
- Press `Ctrl+S` (Windows) / `Cmd+S` (Mac) in your code editor

### **Hot Restart** (While app is running)
- Press `R` in terminal

### **Stop the App**
- Press `q` in terminal, or
- Close the app on device

### **Clean Build** (If you encounter issues)
```bash
flutter clean
flutter pub get
flutter run
```

### **Build Release APK** (For testing)
```bash
flutter build apk --release
```
- APK will be in: `build/app/outputs/flutter-apk/app-release.apk`

---

## Troubleshooting

### **Issue: "No devices found"**
**Solution:**
1. Connect Android device via USB
2. Enable USB debugging in Developer Options
3. Or start an Android emulator from Android Studio

### **Issue: "Gradle build failed"**
**Solution:**
```bash
cd android
./gradlew clean
cd ..
flutter clean
flutter pub get
flutter run
```

### **Issue: "Firebase not initialized"**
**Solution:**
- This is normal! App runs in demo mode
- See `FIREBASE_SETUP.md` to configure Firebase (optional)

### **Issue: "Map doesn't load"**
**Solution:**
- Add Google Maps API key to `android/gradle.properties`:
  ```
  MAPS_API_KEY=your_api_key_here
  ```
- Or app will show helpful error message (still works)

### **Issue: "Package not found"**
**Solution:**
```bash
flutter pub get
flutter pub upgrade
```

---

## Quick Start (All Commands)

```bash
# 1. Navigate to project
cd C:\Users\ameyb\OneDrive\hygiene_hero

# 2. Get dependencies
flutter pub get

# 3. Check devices
flutter devices

# 4. Run the app
flutter run
```

---

## Running on Different Platforms

### **Android (Current Setup)**
```bash
flutter run
```

### **iOS (Mac only)**
```bash
flutter run -d ios
```

### **Web**
```bash
flutter run -d chrome
```

### **Windows Desktop**
```bash
flutter run -d windows
```

---

## First Time Setup

If this is your first time running Flutter:

1. **Accept Android Licenses:**
   ```bash
   flutter doctor --android-licenses
   ```
   - Press `y` to accept all licenses

2. **Verify Setup:**
   ```bash
   flutter doctor -v
   ```
   - Should show mostly green checkmarks

3. **Create Emulator (if needed):**
   - Open Android Studio
   - Tools → Device Manager → Create Device
   - Select a device (e.g., Pixel 5)
   - Download and select a system image
   - Finish and start emulator

---

## Expected Output

When you run `flutter run`, you should see:

```
Launching lib\main.dart on SM M127G in debug mode...
Running Gradle task 'assembleDebug'...
✓ Built build\app\outputs\flutter-apk\app-debug.apk (XX.XMB).
Installing build\app\outputs\flutter-apk\app.apk...
Flutter run key commands:
r Hot reload. 🔥🔥🔥
R Hot restart.
h List all available interactive commands.
d Detach (terminate "flutter run" but leave application running).
c Clear the screen
q Quit (terminate the application on the device).
```

The app should launch on your device! 🎉

---

## Need Help?

- **Flutter Docs**: https://flutter.dev/docs
- **Flutter Issues**: Check terminal output for error messages
- **Common Errors**: See Troubleshooting section above











