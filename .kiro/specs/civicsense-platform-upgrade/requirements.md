# Requirements Document

## Introduction

CivicSense (HygieneHero) is a Flutter + Firebase smart sanitation management platform serving three roles: citizens, municipal admins, and field drivers. The current app is functional but lacks the polish, depth, and scalability expected of a production-grade civic-tech product. This upgrade transforms the existing codebase into a modern 2026 smart-city application — without replacing it — by adding a complete UI/UX overhaul, enriched citizen and driver workflows, a powerful admin operations dashboard, smart analytics and AI modules, a production-grade notification system, enhanced maps, a scalable Firebase backend, performance optimizations, and demo-ready presentation features.

All changes extend the existing `lib/civicflow/` architecture, `lib/services/firebase_service.dart`, and `functions/src/index.js`. No new project is created.

---

## Glossary

- **App**: The CivicSense / HygieneHero Flutter application.
- **Citizen**: An end-user who submits garbage reports and tracks cleanup progress.
- **Admin**: A municipal operator who manages reports, assigns drivers, and monitors city-wide sanitation.
- **Driver**: A field worker who receives assigned tasks, updates status, and uploads proof of cleaning.
- **Report**: A garbage complaint submitted by a Citizen, stored in the `reports` Firestore collection.
- **Special_Request**: A bulk or non-standard pickup request stored in the `special_requests` collection.
- **Notification_Center**: The in-app screen displaying all notifications for the current user with read/unread state.
- **Reward_System**: The points and badge mechanism that incentivises Citizen engagement.
- **Ward**: A geographic administrative subdivision of the city used for cleanliness scoring and heatmap overlays.
- **SLA**: Service Level Agreement — the maximum time allowed between report submission and completion.
- **Heatmap**: A map overlay visualising complaint density by geographic area.
- **Hotspot**: A geographic cluster of three or more open Reports within a 500-metre radius.
- **Triage_Engine**: The server-side function that assigns `aiPriority` and `aiRecommendation` to each Report.
- **Theme_Controller**: The Flutter provider that manages light/dark mode and persists the user's preference.
- **Shimmer**: A skeleton-loading animation displayed while data is being fetched.
- **Audit_Log**: A Firestore document recording every status transition of a Report.
- **FCM**: Firebase Cloud Messaging — the push notification delivery service.
- **Proof_Photo**: An image uploaded by a Driver upon completing a cleanup task.
- **Before_After_Gallery**: A side-by-side view of the original complaint photo and the Proof_Photo.
- **Escalation**: Automatic promotion of a Report's priority when its SLA deadline is exceeded.
- **Pagination_Cursor**: A Firestore document snapshot used as the starting point for the next page of query results.
- **Seed_Script**: A Node.js script that populates Firestore with realistic demo data.
- **Onboarding_Flow**: A multi-step introductory screen sequence shown to first-time users.

---

## Requirements

### Requirement 1: UI/UX Modernisation — Material 3 Design System

**User Story:** As a user of any role, I want the app to look and feel like a modern 2026 civic-tech product, so that I trust the platform and find it easy to use.

#### Acceptance Criteria

1. THE App SHALL apply a Material 3 `ColorScheme` derived from the seed colour `#147A4D` (CivicColors.green) across all screens.
2. THE Theme_Controller SHALL expose a light theme and a dark theme, both compliant with Material 3 contrast ratios: minimum 4.5:1 for body, label, and caption text styles; minimum 3:1 for headline and display text styles, in both themes.
3. WHEN a user toggles the theme preference, THE Theme_Controller SHALL persist the selection to `SharedPreferences` and apply the new theme within 300 ms without a restart.
4. IF the `SharedPreferences` write for the theme preference fails, THEN THE Theme_Controller SHALL retain the in-memory theme for the current session and display a non-blocking snackbar informing the user that the preference could not be saved.
5. WHILE data is loading from Firestore, THE App SHALL display Shimmer skeleton placeholders whose width, height, and border-radius match those of the target content widget.
6. WHEN a screen transition occurs, THE App SHALL use a shared-axis or fade-through animation with a duration between 200 ms and 350 ms.
7. THE App SHALL use `google_fonts` to apply the `Inter` typeface as the primary font family across all text styles.
8. THE App SHALL replace all plain `CircularProgressIndicator` loading states with Shimmer skeletons on list and detail screens, and with Lottie animations on action-confirmation screens.
9. THE App SHALL display a bottom navigation bar with `NavigationBar` (Material 3) for all role home screens, with icon transition animations between 200 ms and 300 ms on tab selection.
10. WHERE a list contains more than 10 items, THE App SHALL render items using `ListView.builder` with lazy loading rather than a fixed `Column`.
11. THE App SHALL support both portrait and landscape orientations without layout overflow on screens with a minimum width of 360 dp.

---

### Requirement 2: Onboarding and Splash Flow

**User Story:** As a first-time user, I want a welcoming onboarding experience, so that I understand the app's value before I register.

#### Acceptance Criteria

1. WHEN the App is launched for the first time (no stored auth token), THE App SHALL display an animated splash screen for a minimum of 1 500 ms and a maximum of 3 000 ms before transitioning to the Onboarding_Flow.
2. THE Onboarding_Flow SHALL consist of exactly three pages: (1) "Report Waste Instantly", (2) "Track Cleanup in Real Time", (3) "Earn Rewards for Clean Cities".
3. WHEN a user reaches page 3 of the Onboarding_Flow, THE App SHALL display a "Get Started" button (replacing the Skip button) that navigates to the registration screen.
4. WHEN a user taps "Skip" on Onboarding_Flow pages 1 or 2, THE App SHALL navigate directly to the login screen.
5. WHEN the App is launched by a returning authenticated user, THE App SHALL skip the Onboarding_Flow and navigate directly to the role-appropriate home screen: Citizen → waste reporting home; Admin → operations dashboard; Driver → task dashboard.
6. WHEN a user taps "Get Started" or "Skip", THE App SHALL set the boolean flag `onboarding_complete` to `true` in `SharedPreferences`.
7. WHEN a user is on any Onboarding_Flow page, THE App SHALL NOT allow back-navigation to the splash screen.

---

### Requirement 3: Citizen Module — Enhanced Reporting

**User Story:** As a Citizen, I want a fast, guided report submission flow with offline support, so that I can report garbage even when connectivity is poor.

#### Acceptance Criteria

1. WHEN a Citizen submits a Report, THE App SHALL require at minimum one photo (maximum 5), a category selection, and a GPS location before enabling the submit button.
2. WHEN a Citizen captures a photo, THE App SHALL display a thumbnail preview with an option to retake before submission.
3. WHEN GPS location capture takes longer than 5 seconds, THE App SHALL display a progress indicator and allow the Citizen to manually enter an address as a fallback.
4. WHEN a Citizen submits a Report and the device has no internet connection, THE App SHALL queue the Report in local storage (Hive or SharedPreferences) and display a "Will submit when online" confirmation.
5. WHEN internet connectivity is restored, THE App SHALL automatically retry queued Reports in submission order, with a maximum of 3 retry attempts per Report at 30-second intervals, and notify the Citizen of each successful upload.
6. IF a queued Report fails all 3 retry attempts, THEN THE App SHALL mark it as "Failed — tap to retry manually" and preserve it in the queue.
7. THE App SHALL support the following report categories: Mixed Waste, Plastic, Wet Waste, Drain Blockage, Medical Waste, Dead Animal, Sewage Overflow, Other.
8. WHEN a Citizen submits a Report, THE Triage_Engine SHALL assign `aiPriority` (critical / high / medium) and `aiRecommendation` within 2 seconds of document creation; IF the Triage_Engine does not respond within 2 seconds, THEN THE App SHALL default to `aiPriority: 'medium'` and `aiRecommendation: 'Queue for regular cleanup.'`.
9. WHEN a Report's status changes, THE App SHALL display a real-time status update on the Citizen's report detail screen within 5 seconds without requiring a manual refresh.

---

### Requirement 4: Citizen Module — Reward and Points System

**User Story:** As a Citizen, I want to earn points and badges for reporting garbage, so that I am motivated to keep my neighbourhood clean.

#### Acceptance Criteria

1. WHEN a Report submitted by a Citizen transitions to `completed` status, THE Reward_System SHALL credit the Citizen's account with exactly 10 points and increment `reportsCompleted` by 1, exactly once per Report regardless of subsequent status changes.
2. WHEN a Report with `aiPriority: 'critical'` submitted by a Citizen transitions to `completed` status, THE Reward_System SHALL credit an additional 5 bonus points, exactly once per Report.
3. THE App SHALL display the Citizen's current point total and Ward rank on the citizen home dashboard, updated within 5 seconds of any point change persisted to Firestore.
4. THE Reward_System SHALL define the following badge tiers: Bronze (≥ 10 points), Silver (≥ 50 points), Gold (≥ 150 points), Platinum (≥ 500 points).
5. WHEN a Citizen's points cross a badge tier threshold for the first time, THE Reward_System SHALL update the `badge` field in the `users` collection, THE App SHALL display a congratulatory Lottie animation, and THE App SHALL send an in-app notification of type `badge_earned`.
6. THE App SHALL display a leaderboard of the top 10 Citizens by points within the same Ward, updated within 5 seconds of any point change persisted to Firestore.
7. THE Reward_System SHALL store `points`, `badge`, and `reportsCompleted` as an atomic write to the `users` Firestore document to prevent partial state.

---

### Requirement 5: Citizen Module — Complaint History and Analytics

**User Story:** As a Citizen, I want to see analytics about my own reports, so that I can understand my contribution to civic cleanliness.

#### Acceptance Criteria

1. THE App SHALL display a personal analytics screen for each Citizen showing: total reports submitted, reports by status (pending / in_progress / resolved), and average resolution time in days computed only over resolved reports; IF no resolved reports exist, THEN display "N/A" for average resolution time.
2. THE App SHALL render a bar chart of the Citizen's monthly report count for the past 6 months using the `fl_chart` package.
3. THE App SHALL display a Before_After_Gallery for each resolved Report that has both an `imagePath` and a `proofPhotoUrl`; IF only one image is available, THEN display that image with a "Before only" or "After only" label.
4. WHEN a Citizen views a resolved Report, THE App SHALL show the resolution time formatted as "X days Y hours"; IF `completedAt` is null, THEN display "In progress" instead.
5. WHEN a Citizen applies a filter (status, category, or date range) on the report history screen, THE App SHALL update the displayed list within 500 ms; IF no reports match the filter, THEN display an empty-state message "No reports match your filters."
6. WHEN a Citizen opens the analytics screen and has no reports, THE App SHALL display an empty-state illustration with the message "Submit your first report to see your impact."

---

### Requirement 6: Citizen Module — Escalation and Ward Score

**User Story:** As a Citizen, I want to escalate overdue reports and see my ward's cleanliness score, so that I can hold the municipality accountable.

#### Acceptance Criteria

1. WHEN a Report has been in `reported` or `assigned` status for more than 48 hours AND `escalatedAt` is null, THE App SHALL display an "Escalate" button on the report detail screen.
2. WHEN a Citizen taps "Escalate", THE App SHALL update the Report's `aiPriority` to `critical`, set an `escalatedAt` timestamp, and notify the Admin via an in-app notification.
3. WHEN the citizen home dashboard loads, THE App SHALL display a Ward Cleanliness Score (0–100) calculated as `(resolvedReports / totalReports) * 100` for the Citizen's ward; IF `totalReports = 0`, THEN display "N/A".
4. WHEN the Ward Cleanliness Score changes, THE App SHALL update the score display within 5 seconds of the change occurring.
5. IF the Ward Cleanliness Score is ≥ 75, THEN THE App SHALL display a green badge; IF the score is between 40 and 74 inclusive, THEN display an amber badge; IF the score is < 40, THEN display a red badge; IF the score is N/A, THEN display no badge.
6. IF `escalatedAt` is not null on a Report, THEN THE App SHALL NOT display the "Escalate" button for that Report.

---

### Requirement 7: Citizen Module — Multilingual Support

**User Story:** As a Citizen who speaks a regional language, I want the app to be available in my language, so that I can use it without a language barrier.

#### Acceptance Criteria

1. THE App SHALL support English (en) and Hindi (hi) as the initial two locales using Flutter's `flutter_localizations` and ARB files; on first launch, THE App SHALL default to the device's system locale if it is `en` or `hi`, otherwise default to `en`.
2. WHEN a user selects a language from the settings screen, THE App SHALL apply the selected locale within 300 ms without a restart.
3. THE App SHALL persist the selected locale in `SharedPreferences` and restore it on next launch; IF the stored locale value is invalid or missing, THEN THE App SHALL fall back to `en`.
4. THE App SHALL provide translated strings for all user-facing labels, button text, error messages, and notification bodies in both supported locales.
5. IF a translation key is missing for the selected locale, THEN THE App SHALL fall back to the English string.

---

### Requirement 8: Admin Module — Operations Dashboard

**User Story:** As an Admin, I want a comprehensive operations dashboard, so that I can monitor city-wide sanitation status at a glance.

#### Acceptance Criteria

1. THE App SHALL display an admin dashboard with the following KPI cards: Total Reports, Open Reports, In-Progress Reports, Completed Today (reports with `completedAt` on the current calendar day), Average Resolution Time in hours (mean of `completedAt − createdAt` for all resolved reports), and SLA Breach Count.
2. WHEN the admin dashboard loads, THE App SHALL fetch KPI data from the `/analytics/overview` Firebase Function endpoint and display it within 3 seconds; IF the endpoint returns an error or times out, THEN THE App SHALL display the last cached KPI values with a "Data may be outdated" label.
3. THE App SHALL render a 7-day trend line chart of daily report submissions and completions using the `fl_chart` package.
4. THE App SHALL display a "Critical Alerts" section listing all Reports with `aiPriority == 'critical'` and `status != 'completed'`, sorted by `createdAt` ascending; IF no such reports exist, THEN display "No critical alerts — all clear."
5. WHEN an Admin taps a Report in the Critical Alerts section, THE App SHALL navigate to the report detail screen which includes an inline driver assignment control (a dropdown of available drivers with an "Assign" button).
6. THE App SHALL display driver workload cards showing each Driver's name, number of open assigned tasks, and active/inactive status.
7. WHEN a Driver has more than 5 open assigned tasks, THE App SHALL highlight that Driver's workload card with an amber background.

---

### Requirement 9: Admin Module — Smart Assignment and SLA Tracking

**User Story:** As an Admin, I want smart driver assignment suggestions and SLA tracking, so that I can dispatch efficiently and avoid breaches.

#### Acceptance Criteria

1. WHEN an Admin opens the assignment panel for a Report, THE App SHALL display drivers sorted by ascending open task count (fewest tasks first).
2. THE App SHALL display each Driver's current open task count and last known location distance from the Report's location (in km, rounded to 1 decimal place) in the assignment panel; IF the Driver's last known location is more than 30 minutes old, THEN display "Location unavailable" instead of a distance.
3. THE App SHALL define SLA deadlines as follows: 24 hours for `critical` Reports, 48 hours for `high` Reports, and 72 hours for `medium` Reports, measured from `createdAt`; Reports with no `aiPriority` or `aiPriority: 'low'` SHALL NOT have an SLA deadline.
4. WHILE a Report's SLA deadline is within 2 hours of expiry and the Report is not `completed`, THE App SHALL display a persistent red "SLA Warning" badge on the report tile.
5. WHEN a scheduled time-based check determines that a Report's `slaDeadlineAt` has passed and the Report is not `completed`, THE Firebase Function SHALL set `slaBreached: true` on the Report document and send an in-app notification to all Admin users.
6. THE App SHALL display an SLA compliance percentage on the admin dashboard, calculated as `(reportsCompletedWithinSLA / totalCompletedReports) * 100`; IF `totalCompletedReports = 0`, THEN display "N/A".
7. WHEN an Admin applies a filter on the assignments screen, THE App SHALL update the displayed list within 500 ms without a full screen reload.

---

### Requirement 10: Admin Module — Heatmap and Complaint Clustering

**User Story:** As an Admin, I want a heatmap and clustered map view, so that I can identify problem areas and allocate resources effectively.

#### Acceptance Criteria

1. WHEN the admin map screen loads, THE App SHALL render a heatmap overlay using weighted GeoPoints from all open Reports, with colour intensity proportional to complaint density (weight = open Report count per GeoPoint).
2. THE App SHALL cluster map markers when 3 or more Reports are within a 200-metre radius, displaying the cluster count as a badge on the cluster marker.
3. WHEN an Admin taps a cluster marker, THE App SHALL zoom the map to the bounds of the cluster and display individual Report markers.
4. THE App SHALL display Hotspot markers (flame icon, red) at the centroid of any cluster containing 3 or more open Reports (status `reported`, `assigned`, or `in_progress`).
5. THE App SHALL render ward boundary polygons on the admin map, colour-coded by Ward Cleanliness Score (green / amber / red).
6. WHEN an Admin taps a ward boundary polygon, THE App SHALL display a bottom sheet with the ward's name, total reports, completion rate, and top 3 complaint categories ranked by Report count descending.
7. WHEN a Report's status changes in Firestore, THE App SHALL update the corresponding map marker colour within 5 seconds: red (reported), amber (assigned), blue (in_progress), green (completed).
8. IF the map data fails to load, THEN THE App SHALL display an error banner with a "Retry" button and retain the last successfully rendered map state.

---

### Requirement 11: Admin Module — Export and Trend Analytics

**User Story:** As an Admin, I want to export reports and view trend analytics, so that I can produce municipal performance reports.

#### Acceptance Criteria

1. WHEN an Admin taps "Export Reports" on the admin dashboard, THE App SHALL generate a CSV file containing all Reports filtered by the currently active date range (default: last 30 calendar days) and status filters.
2. WHEN the CSV export is complete, THE App SHALL trigger the device's native share sheet; IF the export fails, THEN THE App SHALL display an error snackbar with the message "Export failed. Please try again."
3. THE Firebase Function SHALL expose a `GET /analytics/trends` endpoint (admin-only, returning HTTP 403 for non-admin callers) that accepts a `days` query parameter (integer, 1–365, default 30) and returns daily report counts, completion rates, and average resolution times.
4. WHEN an Admin opens the trend analytics screen, THE App SHALL display line charts for: daily submissions, daily completions, and SLA breach rate over the selected period; WHILE data is loading, THE App SHALL display Shimmer skeletons.
5. WHEN an Admin opens the trend analytics screen, THE App SHALL display a category breakdown pie chart showing the percentage distribution of Reports by category for the selected date range.
6. WHEN an Admin selects a date range filter, THE App SHALL re-fetch analytics data and re-render all charts within 2 seconds of the filter being confirmed; IF the fetch fails, THEN THE App SHALL display an error state with a "Retry" button.

---

### Requirement 12: Driver Module — Enhanced Task Workflow

**User Story:** As a Driver, I want a clear task list with priority indicators and navigation support, so that I can complete cleanups efficiently.

#### Acceptance Criteria

1. THE App SHALL display the Driver's assigned tasks sorted by `aiPriority` descending (critical → high → medium) and then by `createdAt` ascending.
2. THE App SHALL display a colour-coded priority badge on each task tile: red (critical), amber (high), grey (medium).
3. WHEN a Driver taps "Navigate" on a task, THE App SHALL launch Google Maps (or the default maps app) with the Report's GPS coordinates as the destination; IF the Report has no GPS coordinates, THEN THE App SHALL display an error message "Location not available for this task."
4. WHEN a Driver taps "Start Task" on a task with `status: 'pending'`, THE App SHALL update the Report status to `in_progress` and record a `startedAt` timestamp on the Report document.
5. IF a Driver attempts to tap "Start Task" on a task that is not in `pending` status, THEN THE App SHALL display an error message "This task has already been started or completed."
6. WHEN a Driver taps "Complete Task", THE App SHALL require the Driver to upload a Proof_Photo (JPEG or PNG, maximum 10 MB) before the completion is accepted; IF no photo is uploaded, THEN THE App SHALL display the message "Please upload a proof photo to complete this task."
7. WHEN a Driver uploads a Proof_Photo, THE App SHALL store it in Firebase Storage and save the download URL as `proofPhotoUrl` on the Report document; IF the upload fails, THEN THE App SHALL display an error snackbar and allow the Driver to retry.
8. THE App SHALL display a workload summary card on the Driver home screen showing: tasks assigned today, tasks completed today, and average task duration (mean of `completedAt − startedAt` for tasks completed today); IF no tasks have been completed today, THEN display "—" for average duration.

---

### Requirement 13: Driver Module — Attendance and Offline Caching

**User Story:** As a Driver, I want to check in at the start of my shift and work offline, so that I can operate reliably in areas with poor connectivity.

#### Acceptance Criteria

1. WHEN a Driver opens the app and has no active check-in (no `checkInAt` without a corresponding `checkOutAt` for today), THE App SHALL display a "Check In" button that records a `checkInAt` timestamp in a `driver_attendance` Firestore collection.
2. WHEN a Driver taps "Check Out" and a `checkInAt` exists for the current session, THE App SHALL record a `checkOutAt` timestamp and display the shift duration formatted as "X hours Y minutes".
3. WHEN the Driver's device is online, THE App SHALL cache the Driver's assigned task list locally using Hive so that tasks remain accessible if connectivity is lost.
4. WHEN the Driver is offline and updates a task status, THE App SHALL store the update in a local pending-operations queue with a maximum capacity of 100 operations.
5. WHEN internet connectivity is restored, THE App SHALL flush the pending-operations queue to Firestore in chronological order and display a "Synced X updates" confirmation snackbar.
6. IF a pending operation fails to sync after 3 attempts, THEN THE App SHALL mark it as "Sync failed" and retain it in the queue for manual retry.
7. WHILE the device has no internet connection, THE App SHALL display a persistent offline indicator banner at the top of the Driver home screen.

---

### Requirement 14: Notification System — In-App Notification Center

**User Story:** As any user, I want a notification center with read/unread states, so that I never miss an important update.

#### Acceptance Criteria

1. THE App SHALL display a Notification_Center screen accessible from the app bar notification icon for all roles.
2. THE App SHALL display an unread count badge on the notification icon when the user has one or more unread notifications; IF the unread count exceeds 99, THEN display "99+".
3. WHEN a user opens the Notification_Center, THE App SHALL display notifications sorted by `createdAt` descending, grouped into "Today" (notifications with `createdAt` on the current calendar day) and "Earlier" sections.
4. WHEN a user taps a notification, THE App SHALL mark it as read (set `read: true` in Firestore) and navigate to the relevant Report detail screen; IF the linked Report no longer exists, THEN THE App SHALL display a snackbar "This report is no longer available."
5. WHEN a user taps "Mark all as read", THE App SHALL perform a batch Firestore write to set `read: true` on all unread notifications for that user; IF the batch write fails, THEN THE App SHALL display an error snackbar and leave notification states unchanged.
6. THE App SHALL support the following notification types with distinct icons: `report_submitted` (check-circle), `driver_assigned` (truck), `cleanup_started` (play-circle), `task_completed` (verified), `sla_warning` (warning), `escalation` (arrow-up-circle), `badge_earned` (star).
7. THE Firebase Function SHALL send FCM push notifications for `task_completed`, `driver_assigned`, and `sla_warning` events using the Firebase Admin SDK; IF the FCM token is missing or invalid, THEN THE Function SHALL log the error and continue without throwing.
8. WHEN a push notification is tapped while the app is in the background or terminated, THE App SHALL open to the relevant Report detail screen.
9. WHEN a user opens the Notification_Center and has no notifications, THE App SHALL display an empty-state illustration with the message "You're all caught up."

---

### Requirement 15: Maps Module — Enhanced Map Features

**User Story:** As an Admin or Citizen, I want an enhanced map with clustering, hotspots, and dynamic markers, so that I can understand the geographic distribution of complaints.

#### Acceptance Criteria

1. THE App SHALL use the `google_maps_flutter` package for all map rendering; WHEN the app theme switches between light and dark, THE App SHALL apply the corresponding Google Maps style JSON within 300 ms.
2. THE App SHALL implement marker clustering using a client-side algorithm that groups markers within a configurable pixel radius (default 80 px) at the current zoom level.
3. WHEN the map zoom level changes, THE App SHALL recompute clusters and update markers within 300 ms.
4. THE App SHALL display Hotspot markers (flame icon, red) at the centroid of any cluster containing 3 or more open Reports (status `reported`, `assigned`, or `in_progress`).
5. THE App SHALL display driver location markers (truck icon) on the admin map, updated within 5 seconds of a change to the `drivers/{uid}/location/current` Firestore path; IF Firestore is unavailable, THEN THE App SHALL display the last known driver positions with a "Location data may be outdated" label.
6. WHEN a user taps any map marker, THE App SHALL display a bottom sheet with the Report's category, status, address, and a "View Details" button that navigates to the Report detail screen.
7. THE App SHALL support a map filter panel that allows filtering visible markers by status, priority, and category without reloading the map.
8. WHEN all map filter criteria are active and no markers match, THE App SHALL display a floating "No results for current filters" label on the map.

---

### Requirement 16: Firebase Backend — New Collections and Security Rules

**User Story:** As a system operator, I want a well-structured Firestore schema with enforced security rules, so that data integrity and access control are guaranteed.

#### Acceptance Criteria

1. THE Firebase backend SHALL add the following new Firestore collections: `rewards` (citizen points and badges), `driver_attendance` (shift check-in/out records), `ward_scores` (per-ward cleanliness metrics), `analytics_cache` (pre-aggregated analytics snapshots).
2. THE Firebase backend SHALL add the following new fields to the `reports` collection: `proofPhotoUrl`, `startedAt`, `escalatedAt`, `slaBreached`, `slaDeadlineAt` (computed as `createdAt + SLA hours based on aiPriority`), `wardId`, `completedWithinSLA`.
3. THE Firebase backend SHALL add the following new fields to the `users` collection: `points`, `badge`, `reportsCompleted`, `wardId`, `fcmToken`, `preferredLocale`.
4. THE Firebase backend SHALL enforce Firestore security rules such that: Citizens (role == 'citizen') can only read and write documents where `citizenId == request.auth.uid`; Drivers (role == 'driver') can only update `reports` documents where `driverId == request.auth.uid`; Admins (role == 'admin') have full read/write access to all collections.
5. THE Firebase Function SHALL expose a `POST /reports/:id/escalate` endpoint (citizen-only, returning HTTP 403 for other roles) that sets `aiPriority: 'critical'` and `escalatedAt` on the Report; IF the Report does not belong to the requesting citizen, THEN return HTTP 403.
6. THE Firebase Function SHALL expose a `GET /analytics/trends` endpoint (admin-only) that returns aggregated daily metrics.
7. THE Firebase Function SHALL expose `POST /drivers/:id/checkin` and `POST /drivers/:id/checkout` endpoints (driver-only) that write `checkInAt` and `checkOutAt` respectively to the `driver_attendance` collection.
8. THE Firebase Function SHALL implement rate limiting of 60 requests per minute per authenticated user using a sliding-window in-memory counter, returning HTTP 429 with a `Retry-After` header when the limit is exceeded.

---

### Requirement 17: Firebase Backend — Enhanced Triage Engine

**User Story:** As an Admin, I want the AI triage engine to produce more accurate priority scores, so that critical issues are never missed.

#### Acceptance Criteria

1. THE Triage_Engine SHALL evaluate both `category` and `description` fields using case-insensitive substring matching against an expanded keyword set covering at minimum 20 critical keywords and 15 high-priority keywords; a match in either field counts as a positive signal.
2. THE Triage_Engine SHALL assign `aiPriority: 'critical'` when the Report category is "Medical Waste", "Dead Animal", or "Sewage Overflow", regardless of description content.
3. THE Triage_Engine SHALL compute a numeric `aiScore` (0–100) alongside the text `aiPriority`, where critical ≥ 75, high 40–74, medium 0–39.
4. THE Triage_Engine SHALL store `aiScore` on the Report document at creation time.
5. WHEN a Report is escalated by a Citizen, THE Triage_Engine SHALL re-evaluate the Report (applying the category override from criterion 2) and update `aiPriority`, `aiScore`, and `aiRecommendation` within 5 seconds of receiving the escalation event.
6. IF the Triage_Engine fails to complete re-evaluation within 5 seconds, THEN THE Function SHALL retain the existing `aiPriority`, `aiScore`, and `aiRecommendation` values, set a `triageError: true` flag on the Report document, and log the error.

---

### Requirement 18: Performance Optimisation

**User Story:** As any user, I want the app to load quickly and scroll smoothly, so that I have a frustration-free experience.

#### Acceptance Criteria

1. THE App SHALL paginate all Firestore list queries using cursor-based pagination with a page size of 20 documents.
2. WHEN a user scrolls to within 3 items of the end of a paginated list, THE App SHALL automatically fetch the next page; WHEN the last page has been loaded, THE App SHALL display a "No more items" indicator and stop fetching.
3. IF a next-page fetch fails, THEN THE App SHALL display an inline "Failed to load more — tap to retry" message at the bottom of the list.
4. THE App SHALL use `cached_network_image` for all remote image rendering, with a maximum in-memory cache size of 50 MB and a disk cache size of 200 MB.
5. THE App SHALL lazy-load map markers: only markers within the current visible map bounds SHALL be rendered at any given time.
6. THE App SHALL debounce Firestore real-time listeners by 300 ms to prevent excessive UI rebuilds during rapid data changes.
7. WHEN app launch completes and the first frame containing visible app content is rendered, THE App SHALL achieve a first meaningful paint time of under 2 seconds on a Google Pixel 4a device on a 4G connection (≥ 20 Mbps download / ≤ 50 ms latency).
8. WHILE the user is scrolling a list on the Google Pixel 4a reference device, THE App SHALL maintain a frame rate of at least 55 frames per second.

---

### Requirement 19: Demo and Presentation Features

**User Story:** As a developer presenting the app, I want realistic seed data and a polished demo mode, so that the app looks production-ready during demonstrations.

#### Acceptance Criteria

1. THE Firebase backend SHALL include a `seed.js` script that populates Firestore with: 3 admin users, 5 driver users, 20 citizen users, 50 Reports distributed across all 4 statuses and all 3 priority levels, 10 Special_Requests, and 100 notifications; upon completion, THE script SHALL print a summary of documents created.
2. THE Seed_Script SHALL assign GPS coordinates within the bounding box (16.65°N–16.75°N, 74.20°E–74.30°E) corresponding to Kolhapur, Maharashtra, and assign `wardId` values from the range `ward_01` to `ward_10`.
3. IF the Seed_Script is run a second time, THEN THE script SHALL overwrite existing seeded documents using deterministic document IDs (e.g., `seed_report_001`) rather than creating duplicates.
4. WHEN a developer enables Demo Mode from the settings screen, THE App SHALL pre-fill the report submission form with: category "Mixed Waste", description "Large pile of garbage near the main road", and a sample GPS coordinate within the Kolhapur bounding box.
5. WHEN the App launches, THE App SHALL display a branded splash screen for 2–4 seconds showing the CivicSense logo and the tagline "Smart Cities. Clean Streets."
6. WHEN a user opens the settings screen, THE App SHALL display a theme toggle (light/dark) and a language selector; WHEN a user changes either setting, THE App SHALL persist the selection to `SharedPreferences` immediately.

---

### Requirement 20: Accessibility and Code Quality

**User Story:** As a developer and end user, I want the app to be accessible and maintainable, so that it can be extended and used by people with disabilities.

#### Acceptance Criteria

1. THE App SHALL provide non-empty, descriptive `Semantics` labels (or `tooltip` for icon buttons) for all interactive widgets (buttons, icons, form fields) so that screen readers announce a meaningful description of the widget's action or purpose.
2. THE App SHALL ensure all text meets WCAG 2.1 AA contrast ratio requirements: minimum 4.5:1 for text smaller than 18 sp (or 14 sp bold), and minimum 3:1 for text 18 sp or larger (or 14 sp bold or larger), in both light and dark themes.
3. THE App SHALL support dynamic text scaling up to 1.5× the system font size without any `RenderFlex` overflow errors or clipped/truncated text on screens with a minimum width of 360 dp.
4. THE App SHALL not use hardcoded colour values outside of the `CivicColors` class and the Material 3 `ColorScheme`.
5. THE App SHALL organise all new code under the existing `lib/civicflow/` directory structure, with sub-directories: `screens/`, `widgets/`, `services/`, `models/`, `providers/`, `utils/`.
6. THE App SHALL include widget tests for all new reusable widgets defined in `lib/civicflow/widgets/` and unit tests for all new service methods defined in `lib/civicflow/services/`, achieving a minimum of 60% line coverage on new files as measured by `flutter test --coverage`.
```
