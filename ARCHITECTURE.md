## Hygiene Hero – Architecture Overview

This document describes the high-level architecture of the **Hygiene Hero** Flutter application and is designed to be exported as a PDF (see the end of this file for export options).

---

## Quick architecture diagram

One-page view: entry, auth, role-based shells, and Firebase.

```mermaid
flowchart TB
  subgraph App["Hygiene Hero App"]
    Main[main.dart]
    Splash[SplashScreen]
    Gate[RouterGate\nAuth + getUserRole]
    
    Main --> Splash
    Splash --> Gate
    
    Gate -->|not signed in| Landing[LandingScreen\nLogin / Register / Guest]
    Gate -->|citizen| Citizen[CitizenShellScreen]
    Gate -->|driver| Driver[DriverDashboardScreen]
    Gate -->|admin| Admin[AdminDashboardScreen]
    
    Citizen --> Home[Home]
    Citizen --> Map[Map]
    Citizen --> Track[Track Requests]
    Citizen --> Contact[Contact]
    
    Home --> Report[Report Garbage]
    Home --> Special[Special Pickup]
  end
  
  subgraph Firebase["Firebase"]
    Auth[Authentication]
    Firestore[(Firestore\nusers, reports,\nspecial_requests,\ndrivers/location)]
    Storage[(Storage\nreport_images,\nspecial_request_images)]
  end
  
  Landing --> Auth
  Citizen --> Firestore
  Driver --> Firestore
  Admin --> Firestore
  Report --> Storage
  Report --> Firestore
  Special --> Storage
  Special --> Firestore
```

- **Entry:** `main.dart` → splash → `RouterGate` (auth + role from Firestore).
- **Roles:** Citizen (shell: Home, Map, Track, Contact), Driver (assigned tasks, map, mark complete), Admin (users, reports, special requests, drivers, map).
- **Data:** Auth for login; Firestore for users, reports, special_requests, driver location; Storage for report/special-request images.

---

## 1. Layered Architecture

The app follows a simple, layered architecture:

- **Presentation layer**: Flutter `screens` and reusable `widgets` that render UI and handle user input.
- **Domain layer**: `models` that represent users, reports, and special pickup requests.
- **Infrastructure / Services layer**: `services` that talk to Firebase, location APIs, and (stubbed) on‑device ML.
- **Configuration**: Theming, strings, and layout constants in `config`.

High-level structure:

```mermaid
flowchart TD
  User((Citizen/Admin/Driver)) -->|Mobile/Web UI| UI[Flutter UI\n(screens & widgets)]

  subgraph Presentation
    UI
    Config[Theming & Config\n(app_theme, colors, sizes)]
  end

  subgraph Domain
    Models[Domain Models\n(user_model, report_model)]
  end

  subgraph Infrastructure
    Services[Services\n(Firebase, Location, TFLite)]
    Firebase[(Firebase Auth &\nCloud Firestore)]
    Maps[(Google Maps\nPlatform)]
    Device[(Device APIs\nCamera, GPS)]
  end

  UI --> Models
  UI -->|Calls| Services
  Services -->|Auth & Data| Firebase
  Services -->|Geo & Maps| Maps
  Services -->|Location & Camera| Device
```

### Key Dart modules

- **Entry & app shell**
  - `main.dart`: Initializes Firebase via `FirebaseService.initialize()` and boots `HygieneHeroApp`.
  - `app.dart`: Defines `HygieneHeroApp` `MaterialApp`, global theme, routes, and the `_RouterGate` that decides which dashboard/home to show.
- **Screens**
  - `landing_screen.dart`, `login_screen.dart`, `register_screen.dart`
  - `home_screen.dart` (citizen dashboard)
  - `admin_dashboard_screen.dart`
  - `driver_dashboard_screen.dart`
  - Feature flows: `report_garbage_screen.dart`, `special_pickup_screen.dart`, `map_screen.dart`, `track_requests_screen.dart`, `contact_screen.dart`, `location_picker_screen.dart`
- **Widgets**
  - Reusable components like `AnimatedCard`, `RoundedCard`, `PrimaryButton`, `DonationStrip`, etc.
- **Services**
  - `firebase_service.dart`: Authentication, user profiles & roles, reports, special requests, notifications, driver assignments.
  - `location_service.dart`: Location permission & current position.
  - `tflite_waste_classifier.dart`: Stub for AI waste classification.
- **Models**
  - `user_model.dart`, `report_model.dart` plus inline data classes in `firebase_service.dart` (e.g. `GarbageReport`, `SpecialPickupRequest`, `TruckLocation`).

---

## 2. Navigation & Role-Based Routing

The app uses `MultiProvider` and Firebase Auth streams to decide which experience to show (citizen, admin, driver).

```mermaid
flowchart LR
  Main[main.dart\nrunZonedGuarded] --> Init[FirebaseService.initialize()]
  Init --> App[HygieneHeroApp\n(app.dart)]

  App --> RouterGate[_RouterGate]
  RouterGate -->|User == null| Landing[LandingScreen]
  RouterGate -->|role == citizen or null| Home[HomeScreen]
  RouterGate -->|role == admin| Admin[AdminDashboardScreen]
  RouterGate -->|role == driver| DriverGate[_DriverDashboardGate]
  DriverGate --> Driver[DriverDashboardScreen]

  RouterGate -->|invalid role| Error[Error Scaffold\nwith sign-out]
```

### Navigation highlights

- **Global auth state**:
  - `MultiProvider` with `StreamProvider<User?>` wraps the app and listens to `FirebaseService.instance.authStateChanges()`.
  - `_RouterGate` watches the `User?` and routes to:
    - `LandingScreen` for logged-out or first-time users.
    - Role-specific dashboards (`HomeScreen`, `AdminDashboardScreen`, `DriverDashboardScreen`).
- **Home tiles** (citizen flow):
  - `HomeScreen` shows action tiles that navigate to:
    - `ReportGarbageScreen` (citizen creates a garbage report).
    - `SpecialPickupScreen` (bulky/special pickup).
    - `MapScreen` (live truck view).
    - `TrackRequestsScreen` (citizen’s own reports/requests).
    - `ContactScreen` (support/contact).

---

## 3. Citizen Report Flow (Garbage Report)

This section shows how the core “report garbage” feature works end‑to‑end.

```mermaid
sequenceDiagram
  participant U as User (Citizen)
  participant R as ReportGarbageScreen
  participant L as LocationService
  participant C as TfliteWasteClassifier
  participant F as FirebaseService
  participant FS as Firestore

  U->>R: Open "Report Garbage"
  U->>R: Capture photo
  R->>C: classify(imagePath)
  C-->>R: Suggested category (optional)

  U->>R: Tap "Use current location"
  R->>L: ensurePermission() & getCurrentPosition()
  L-->>R: LatLng (report location)

  U->>R: Add description & submit
  R->>F: submitGarbageReport(imagePath, location, category, description)
  F->>FS: Add document to "reports" collection
  FS-->>F: Document created
  F-->>R: Success
  R-->>U: Confirmation & navigation back
```

### Data model (simplified)

- **Report data (Firestore `reports` collection)**
  - `userId`, `assignedDriverId`
  - `location` (`GeoPoint`)
  - `category`, `description`
  - `status` (e.g. pending, inProgress, resolved)
  - `imagePath` (local path or future storage URL)
  - `createdAt`, `updatedAt`, `completedAt`
  - `feedback` (rating, comment)

Citizen views their own reports via:

- `FirebaseService.getUserGarbageReports()` → maps Firestore documents into `GarbageReport` domain objects, sorted newest-first.

---

## 4. Admin & Driver Flows (High Level)

Admins and drivers collaborate around the same `reports` and `special_requests` collections in Firestore.

```mermaid
flowchart TD
  subgraph Citizen
    C_Home[HomeScreen\n(citizen)]
    C_Report[ReportGarbageScreen]
    C_Special[SpecialPickupScreen]
    C_Track[TrackRequestsScreen]
  end

  subgraph Admin
    A_Dash[AdminDashboardScreen]
  end

  subgraph Driver
    D_Dash[DriverDashboardScreen]
  end

  subgraph Backend["FirebaseService + Firestore"]
    Reports[(reports)]
    Special[(special_requests)]
    Users[(users)]
    Notifs[(notifications)]
  end

  C_Report --> Reports
  C_Special --> Special
  C_Track --> Reports
  C_Track --> Special

  A_Dash --> Users
  A_Dash --> Reports
  A_Dash --> Special

  D_Dash --> Reports
  D_Dash --> Notifs

  Reports --> Notifs
  Special --> Notifs
```

### Admin capabilities

- Manage users and roles:
  - `FirebaseService.usersStream()` and `driversStream()` to list users.
  - `updateUserRole()` and `createUserWithRole()` to change or create accounts.
- Monitor and assign work:
  - `allReportsStream()` and `allSpecialRequestsStream()` for overview dashboards.
  - `assignDriverToReport()` to route a report to a specific driver.
- Receives and emits notifications through a simple `notifications` collection (stub for future FCM integration).

### Driver capabilities

- See assigned tasks:
  - `driverAssignedReportsStream()` queries `reports` where `assignedDriverId` is the current driver and `status` is active.
- Complete tasks:
  - `completeDriverTask()` updates the report to `resolved` and writes a `notification` entry for the citizen.

---

## 5. Technology Stack

- **Frontend**: Flutter (`lib/`), using:
  - `MaterialApp`, `Navigator`, `SliverAppBar`, and custom widgets.
  - `provider` for injecting the authenticated `User?` via `StreamProvider`.
- **Backend (as-a-service)**:
  - Firebase Authentication (email/password).
  - Cloud Firestore for users, reports, special pickup requests, notifications, and driver locations.
- **Integrations**:
  - Google Maps (`google_maps_flutter`) for live truck map and location selection.
  - `geocoding` and `geolocator` (via `LocationService`) for reverse geocoding and permissions.
  - TFLite model loader (stubbed) for waste classification suggestions.

---

## 6. How to Export This Document to PDF

You can turn this file into a PDF in several ways:

- **Option 1 – Print to PDF from your IDE**
  - Open `ARCHITECTURE.md` in VS Code / Cursor.
  - Use the built‑in “Print” or “Open in Preview” (or install a Markdown preview extension), then **Print → Save as PDF**.
- **Option 2 – Use a Markdown‑to‑PDF tool**
  - Install a CLI like `markdown-pdf` or `pandoc`.
  - From the project root, run (example with `pandoc`):
    - `pandoc ARCHITECTURE.md -o hygiene_hero_architecture.pdf`
- **Option 3 – Online converter**
  - Copy the contents of `ARCHITECTURE.md` into any reliable “Markdown to PDF” online converter and download the resulting PDF.

The Mermaid diagrams can be rendered by Markdown preview tools that support Mermaid. If a tool does not support Mermaid, you can still export the text as PDF or replace diagrams with exported PNGs from a Mermaid editor.







