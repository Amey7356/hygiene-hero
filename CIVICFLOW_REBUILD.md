# CivicFlow Clean Rebuild

This repo now contains a fresh mobile rebuild under:

- `lib/civicflow/main.dart`
- `lib/civicflow/screens.dart`
- `lib/civicflow/civic_service.dart`
- `lib/civicflow/models.dart`
- `lib/civicflow/theme.dart`

## What it does

This rebuild follows the required mobile workflow:

1. Citizen reports garbage
   - captures photo
   - captures current GPS location automatically
   - saves report to Firestore

2. Admin sees report
   - views all reports in dashboard
   - sees map and report priority
   - assigns a driver

3. Driver gets task
   - sees assigned reports
   - opens location in Google Maps
   - starts work
   - marks cleanup as completed

4. Citizen gets notified
   - sees status updates
   - gets notification when driver is assigned
   - gets notification when cleanup starts
   - gets notification when cleanup is completed

## Extra useful modules

- Smart priority triage
- Driver directory
- Operations analytics
- Notifications center
- Route/map view

## Run the new mobile app

```bash
flutter run -t lib/civicflow/main.dart
```

## Backend and API

A Firebase Functions backend is added in:

- `functions/src/index.js`

Main API routes:

- `GET /health`
- `GET /analytics/overview`
- `GET /drivers`
- `GET /reports`
- `POST /reports`
- `POST /reports/:id/assign`
- `POST /reports/:id/start`
- `POST /reports/:id/complete`
- `GET /notifications`

## Functions setup

```bash
cd functions
npm install
firebase deploy --only functions
```

## Firestore collections used

- `users`
- `reports`
- `notifications`
- `audit_logs`
