# Hygiene Hero (CivicFlow)

Smart Waste Management companion app for citizens and municipal teams.

## Features

- **Citizen Module**: Report waste with photo/GPS, track resolution, and earn rewards.
- **Admin Module**: Operational dashboard, real-time map with clustering, and smart driver assignment.
- **Driver Module**: Task queue, navigation, proof-of-completion upload, and attendance tracking.
- **Notification System**: Real-time in-app updates and push notifications.
- **Offline Mode**: Hive-based caching and pending operations queue for low-connectivity areas.
- **Material 3**: Modern UI with light/dark modes and English/Hindi support.

## Getting Started

### Prerequisites

- Flutter SDK (^3.9.2)
- Firebase Project with Firestore, Storage, and Functions enabled.
- Google Maps API Key.

### Setup

1.  **Clone the repo**.
2.  **Install dependencies**:
    ```bash
    flutter pub get
    ```
3.  **Firebase Setup**:
    - Add `google-services.json` (Android) and `GoogleService-Info.plist` (iOS).
    - Deploy Firestore rules: `firebase deploy --only firestore:rules`.
    - Deploy Cloud Functions: `cd functions && npm install && firebase deploy --only functions`.
4.  **Run the app**:
    ```bash
    flutter run -t lib/civicflow/main.dart
    ```

### Seed Demo Data

To populate the app with realistic demo data, run the migration script:
```bash
cd functions
node src/migration.js
```

## Architecture

Built using a **Service-Oriented Architecture**:
- `lib/civicflow/civic_service.dart`: Centralized logic for Firestore, Auth, and Storage.
- `lib/civicflow/models.dart`: Type-safe Hive-compatible data models.
- `lib/civicflow/screens.dart`: Feature-rich UI components using Material 3.
- `lib/civicflow/bootstrap.dart`: App initialization and provider setup.

## Testing

Run unit tests:
```bash
flutter test test/civic_service_test.dart
```
