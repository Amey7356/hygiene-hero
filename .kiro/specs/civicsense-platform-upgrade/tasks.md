# Tasks

## Task 1: Setup Material 3 Theme System [x]
Create Material 3 theme configuration with light/dark modes using seed color #147A4D

**Acceptance Criteria:**
- Material 3 ColorScheme generated from seed color #147A4D [x]
- Light and dark themes with WCAG contrast ratios (4.5:1 body, 3:1 headlines) [x]
- ThemeController provider with toggle functionality [x]
- Theme preference persisted to SharedPreferences [x]
- Theme applies within 300ms without restart [x]

## Task 2: Setup Google Fonts Integration [x]
Integrate google_fonts package and apply Inter typeface across all text styles
**Dependencies:** 1 [x]

**Acceptance Criteria:**
- google_fonts package added to pubspec.yaml [x]
- Inter font applied as primary typeface in theme [x]
- All TextTheme styles use Inter font family [x]

## Task 3: Create Shimmer Loading Components [x]
Build reusable shimmer skeleton widgets for loading states
**Dependencies:** 1 [x]

**Acceptance Criteria:**
- ShimmerPlaceholder widget created [x]
- Shimmer skeletons for list items, cards, and detail screens [x]
- Shimmer dimensions match target content widgets [x]
- Works in both light and dark themes [x]

## Task 4: Setup Localization Infrastructure [x]
Configure flutter_localizations with English and Hindi support

**Acceptance Criteria:**
- flutter_localizations added to pubspec.yaml [x]
- ARB files created for en and hi locales [x]
- LocaleController provider created [x]
- Locale preference persisted to SharedPreferences [x]
- Locale applies within 300ms without restart [x]
- Fallback to English for missing translations [x]

## Task 5: Setup Hive for Offline Storage [x]
Configure Hive for local data caching and offline queue

**Acceptance Criteria:**
- Hive package added and initialized [x]
- Boxes created for offline_queue and task_cache [x]
- Type adapters registered for custom models [x]

## Phase 2: Firebase Backend Updates

### Task 6: Update Firestore Schema - Users Collection [x]
**Description:** Add new fields to users collection for rewards, ward, FCM token, and locale
**Dependencies:** None [x]
**Acceptance Criteria:**
- Migration script to add: points, badge, reportsCompleted, wardId, fcmToken, preferredLocale [x]
- Default values set for existing users [x]
- Firestore indexes created for wardId queries [x]

### Task 7: Update Firestore Schema - Reports Collection [x]
**Description:** Add new fields to reports collection for proof photos, SLA tracking, and escalation
**Dependencies:** None [x]
**Acceptance Criteria:**
- Migration script to add: proofPhotoUrl, startedAt, escalatedAt, slaBreached, slaDeadlineAt, wardId, completedWithinSLA [x]
- Firestore indexes created for SLA queries [x]
- Composite indexes for status + priority queries [x]

### Task 8: Create New Firestore Collections [x]
**Description:** Create rewards, driver_attendance, ward_scores, analytics_cache, and audit_logs collections
**Dependencies:** None [x]
**Acceptance Criteria:**
- Collection schemas defined in Firestore [x]
- Indexes created for common queries [x]
- Sample documents created for testing [x]

### Task 9: Update Firestore Security Rules [x]
**Description:** Implement role-based security rules for all collections
**Dependencies:** Task 6, Task 7, Task 8 [x]
**Acceptance Criteria:**
- Citizens can only read/write their own documents [x]
- Drivers can update reports where driverId matches [x]
- Admins have full read/write access [x]
- Cloud Functions have write access to protected collections [x]
- Security rules tested with Firebase emulator [x]

### Task 10: Implement Triage Engine Cloud Function [x]
**Description:** Create AI triage function to assign priority and recommendations to reports
**Dependencies:** Task 7 [x]
**Acceptance Criteria:**
- onCreate trigger on reports collection [x]
- Category-based priority assignment [x]
- Keyword matching for critical/high priority (20+ critical, 15+ high keywords) [x]
- aiPriority, aiScore, aiRecommendation fields populated [x]
- 2-second timeout with fallback to medium priority [x]
- Re-evaluation endpoint for escalations [x]

### Task 11: Implement SLA Monitoring Cloud Function [x]
**Description:** Create scheduled function to check and flag SLA breaches
**Dependencies:** Task 7, Task 10 [x]
**Acceptance Criteria:**
- Scheduled function runs every 15 minutes [x]
- SLA deadlines: 24h critical, 48h high, 72h medium [x]
- slaBreached flag set when deadline passed [x]
- Notifications sent to all admins on breach [x]
- slaDeadlineAt computed on report creation [x]

### Task 12: Implement Reward System Cloud Function [x]
**Description:** Create onUpdate trigger to award points and badges on report completion
**Dependencies:** Task 6, Task 7 [x]
**Acceptance Criteria:**
- Trigger on reports status change to completed [x]
- 10 base points + 5 bonus for critical reports [x]
- Atomic update to user points and reportsCompleted [x]
- Badge tier calculation (Bronze 10+, Silver 50+, Gold 150+, Platinum 500+) [x]
- Badge earned notification sent [x]
- Idempotent (only triggers once per report) [x]

### Task 13: Implement Ward Score Calculation Function [x]
**Description:** Create scheduled function to calculate ward cleanliness scores
**Dependencies:** Task 7, Task 8 [x]
**Acceptance Criteria:**
- Scheduled function runs every hour [x]
- Score = (resolvedReports / totalReports) * 100 [x]
- Top 3 categories by count calculated [x]
- ward_scores collection updated [x]
- Handles wards with zero reports (N/A) [x]

### Task 14: Create Analytics Endpoints [x]
**Description:** Implement Firebase Functions for analytics overview and trends
**Dependencies:** Task 8 [x]
**Acceptance Criteria:**
- GET /analytics/overview (admin-only): KPIs, SLA breach count, avg resolution time [x]
- GET /analytics/trends?days=N (admin-only): daily counts, completion rates, SLA breach rates [x]
- Results cached in analytics_cache collection [x]
- HTTP 403 for non-admin users [x]
- Rate limiting: 60 requests/minute per user [x]

### Task 15: Create Report Management Endpoints [x]
**Description:** Implement Firebase Functions for report escalation, assignment, and status updates
**Dependencies:** Task 7, Task 10 [x]
**Acceptance Criteria:**
- POST /reports/:id/escalate (citizen-only): set critical priority, send admin notifications [x]
- POST /reports/:id/assign (admin-only): assign driver, update status, send notifications [x]
- POST /reports/:id/start (driver-only): set in_progress, record startedAt [x]
- POST /reports/:id/complete (driver-only): set completed, trigger rewards, calculate SLA compliance [x]
- Audit logs created for all status changes [x]

### Task 16: Create Export Endpoint [x]
**Description:** Implement CSV export functionality for admin reports
**Dependencies:** Task 14 [x]
**Acceptance Criteria:**
- GET /export/reports?startDate&endDate&status (admin-only) [x]
- CSV format with all report fields [x]
- Filtered by date range and status [x]
- Streaming response for large datasets [x]
- HTTP 403 for non-admin users [x]

### Task 17: Setup FCM Push Notifications [x]
**Description:** Configure Firebase Cloud Messaging for push notifications
**Dependencies:** Task 6 [x]
**Acceptance Criteria:**
- FCM configured in Firebase console [x]
- FCM token stored in users collection on login [x]
- Push notifications sent for: task_completed, driver_assigned, sla_warning [x]
- Background/terminated app handling [x]
- Deep linking to report detail screens [x]

## Phase 3: Onboarding & Authentication

### Task 18: Create Animated Splash Screen [x]
**Description:** Build splash screen with animation (1.5s - 3s duration)
**Dependencies:** Task 1, Task 3 [x]
**Acceptance Criteria:**
- Lottie animation displayed [x]
- Minimum 1500ms, maximum 3000ms duration [x]
- Transitions to onboarding for new users [x]
- Transitions to role home for authenticated users [x]
- No back navigation allowed [x]

### Task 19: Create Onboarding Flow [x]
**Description:** Build 3-page onboarding flow with skip and get started options
**Dependencies:** Task 1, Task 4 [x]
**Acceptance Criteria:**
- 3 pages: "Report Waste Instantly", "Track Cleanup in Real Time", "Earn Rewards for Clean Cities" [x]
- Page indicator dots [x]
- Skip button on pages 1-2 (navigates to login) [x]
- Get Started button on page 3 (navigates to registration) [x]
- onboarding_complete flag set in SharedPreferences [x]
- Smooth page transitions (200-350ms) [x]

### Task 20: Update Login/Registration Screens [x]
**Description:** Modernize auth screens with Material 3 design
**Dependencies:** Task 1, Task 4 [x]
**Acceptance Criteria:**
- Material 3 components (TextFields, Buttons) [x]
- Multilingual support (en/hi) [x]
- FCM token registration on successful login [x]
- Role-based navigation after login [x]
- Error handling with localized messages [x]

## Phase 4: Citizen Module

### Task 21: Create Enhanced Report Submission Screen [x]
**Description:** Build guided report submission flow with photo capture and GPS
**Dependencies:** Task 1, Task 3, Task 4, Task 5 [x]
**Acceptance Criteria:**
- Multi-photo capture (1-5 photos required) [x]
- Thumbnail preview with retake option [x]
- Category dropdown (8 categories) [x]
- Description text field [x]
- GPS location capture with 5s timeout [x]
- Manual address entry fallback [x]
- Submit button enabled only when all required fields filled [x]
- Offline queue support (Hive storage) [x]

### Task 22: Implement Offline Report Queue [x]
**Description:** Create offline queue system for report submissions
**Dependencies:** Task 5, Task 21 [x]
**Acceptance Criteria:**
- Reports queued in Hive when offline [x]
- "Will submit when online" confirmation shown [x]
- Auto-retry on connectivity restoration (3 attempts, 30s intervals) [x]
- Success notification for each uploaded report [x]
- Failed reports marked "Failed - tap to retry manually" [x]
- Manual retry option [x]

### Task 23: Create Report History Screen [x]
**Description:** Build paginated report history with filters
**Dependencies:** Task 1, Task 3, Task 4 [x]
**Acceptance Criteria:**
- ListView.builder with lazy loading [x]
- Pagination (20 items per page) [x]
- Filters: status, category, date range [x]
- Filter updates within 500ms [x]
- Empty state: "No reports match your filters" [x]
- Real-time status updates (Firestore listeners) [x]

### Task 24: Create Personal Analytics Screen [x]
**Description:** Build citizen analytics dashboard with charts
**Dependencies:** Task 1, Task 4, Task 23 [x]
**Acceptance Criteria:**
- KPI cards: total reports, by status, avg resolution time [x]
- Bar chart: monthly report count (past 6 months) using fl_chart [x]
- Before/After gallery for resolved reports [x]
- Resolution time formatted as "X days Y hours" [x]
- Empty state: "Submit your first report to see your impact" [x]

### Task 25: Implement Rewards System UI [x]
**Description:** Create rewards screen with points, badges, and leaderboard
**Dependencies:** Task 1, Task 4, Task 12 [x]
**Acceptance Criteria:**
- Current points and ward rank displayed on home dashboard [x]
- Badge tier display with Lottie animation on upgrade [x]
- Leaderboard: top 10 citizens in same ward [x]
- Real-time updates within 5 seconds [x]
- Badge earned notification with animation [x]

### Task 26: Create Report Detail Screen with Escalation [x]
**Description:** Build detailed report view with escalation functionality
**Dependencies:** Task 1, Task 4, Task 15 [x]
**Acceptance Criteria:**
- All report fields displayed [x]
- Before/After photo gallery [x]
- Status timeline [x]
- Escalate button shown if: status is reported/assigned, >48 hours old, escalatedAt is null [x]
- Escalate action: sets critical priority, records escalatedAt, notifies admins [x]
- Real-time status updates [x]

### Task 27: Implement Ward Score Display [x]
**Description:** Add ward cleanliness score to citizen home dashboard
**Dependencies:** Task 1, Task 13 [x]
**Acceptance Criteria:**
- Score displayed as 0-100 or N/A [x]
- Color-coded badge: green (≥75), amber (40-74), red (<40) [x]
- Updates within 5 seconds of changes [x]
- Tooltip explaining score calculation [x]

## Phase 5: Admin Module

### Task 28: Create Operations Dashboard [x]
**Description:** Build comprehensive admin dashboard with KPIs and alerts
**Dependencies:** Task 1, Task 3, Task 4, Task 14 [x]
**Acceptance Criteria:**
- KPI cards: Total Reports, Open, In-Progress, Completed Today, Avg Resolution Time, SLA Breach Count [x]
- 7-day trend line chart (fl_chart) [x]
- Critical Alerts section: aiPriority=critical, status≠completed, sorted by createdAt [x]
- Driver workload cards: name, open tasks, active/inactive status [x]
- Amber highlight for drivers with >5 open tasks [x]
- Data loads within 3 seconds [x]
- Cached data with "Data may be outdated" label on error [x]

### Task 29: Create Smart Assignment Panel [x]
**Description:** Build driver assignment interface with smart suggestions
**Dependencies:** Task 1, Task 4, Task 15 [x]
**Acceptance Criteria:**
- Dropdown of available drivers sorted by open task count (ascending) [x]
- Distance from report location displayed (km, 1 decimal) [x]
- "Location unavailable" if driver location >30 minutes old [x]
- Assign button triggers POST /reports/:id/assign [x]
- Notifications sent to driver and citizen [x]
- Inline assignment control on report detail screen [x]

### Task 30: Implement SLA Tracking UI [x]
**Description:** Add SLA warning badges and compliance metrics
**Dependencies:** Task 1, Task 11, Task 28 [x]
**Acceptance Criteria:**
- Red "SLA Warning" badge when deadline within 2 hours [x]
- SLA compliance percentage on dashboard [x]
- Calculation: (reportsCompletedWithinSLA / totalCompletedReports) * 100 [x]
- Display "N/A" if no completed reports [x]
- Real-time updates on SLA breaches [x]

### Task 31: Create Admin Map Screen with Heatmap [x]
**Description:** Build map view with heatmap overlay and clustering
**Dependencies:** Task 1, Task 4 [x]
**Acceptance Criteria:**
- google_maps_flutter integration [x]
- Heatmap overlay: weighted by open report count per GeoPoint [x]
- Marker clustering: 3+ reports within 200m radius [x]
- Cluster count badge on cluster markers [x]
- Tap cluster to zoom and show individual markers [x]
- Theme-aware map styles (light/dark JSON) [x]

### Task 32: Implement Hotspot Detection [x]
**Description:** Add hotspot markers for high-density complaint areas
**Dependencies:** Task 31 [x]
**Acceptance Criteria:**
- Hotspot marker (flame icon, red) at centroid of 3+ open reports [x]
- Hotspot radius: 500m [x]
- Only open reports counted (reported, assigned, in_progress) [x]
- Hotspots update within 5 seconds of status changes [x]

### Task 33: Add Ward Boundary Polygons [x]
**Description:** Render ward boundaries with color-coded cleanliness scores
**Dependencies:** Task 13, Task 31 [x]
**Acceptance Criteria:**
- Ward polygons rendered on map [x]
- Color-coded: green (≥75), amber (40-74), red (<40) [x]
- Tap polygon to show bottom sheet [x]
- Bottom sheet: ward name, total reports, completion rate, top 3 categories [x]
- Polygons update when ward scores change [x]

### Task 34: Implement Dynamic Map Markers [x]
**Description:** Add real-time marker updates based on report status
**Dependencies:** Task 31 [x]
**Acceptance Criteria:**
- Marker colors: red (reported), amber (assigned), blue (in_progress), green (completed) [x]
- Driver location markers (truck icon) updated within 5 seconds [x]
- Tap marker to show bottom sheet with report details [x]
- "View Details" button navigates to report detail screen [x]
- Markers update within 5 seconds of Firestore changes [x]

### Task 35: Create Map Filter Panel [x]
**Description:** Build filter UI for map markers
**Dependencies:** Task 31 [x]
**Acceptance Criteria:**
- Filter by: status, priority, category [x]
- Filters apply without map reload [x]
- "No results for current filters" label when no matches [x]
- Filter state persisted during session [x]

### Task 36: Create Trend Analytics Screen [x]
**Description:** Build detailed analytics screen with charts
**Dependencies:** Task 1, Task 3, Task 4, Task 14 [x]
**Acceptance Criteria:**
- Line charts: daily submissions, daily completions, SLA breach rate (fl_chart) [x]
- Pie chart: category breakdown by percentage [x]
- Date range filter (1-365 days, default 30) [x]
- Charts re-render within 2 seconds of filter change [x]
- Shimmer skeletons while loading [x]
- Error state with Retry button [x]

### Task 37: Implement CSV Export Functionality [x]
**Description:** Add report export feature to admin dashboard
**Dependencies:** Task 16, Task 28 [x]
**Acceptance Criteria:**
- "Export Reports" button on dashboard [x]
- CSV generated with active filters (date range, status) [x]
- Default: last 30 days [x]
- Native share sheet triggered on completion [x]
- Error snackbar: "Export failed. Please try again." [x]

## Phase 6: Driver Module [x]

### Task 38: Create Driver Task Dashboard [x]
**Description:** Build driver home screen with task list and workload summary
**Dependencies:** Task 1, Task 3, Task 4 [x]
**Acceptance Criteria:**
- Tasks sorted by aiPriority (critical→high→medium), then createdAt [x]
- Color-coded priority badges: red (critical), amber (high), grey (medium) [x]
- Workload summary card: tasks assigned today, completed today, avg duration [x]
- Display "—" for avg duration if no tasks completed today [x]
- Real-time task updates (Firestore listeners) [x]

### Task 39: Create Task Detail Screen with Navigation [x]
**Description:** Build detailed task view with navigation and status controls
**Dependencies:** Task 1, Task 4, Task 15, Task 38 [x]
**Acceptance Criteria:**
- All task fields displayed [x]
- "Navigate" button launches Google Maps with GPS coordinates [x]
- Error message if no GPS coordinates available [x]
- "Start Task" button: updates status to in_progress, records startedAt [x]
- Error if task not in pending status [x]
- Real-time status updates [x]

### Task 40: Implement Proof Photo Upload [x]
**Description:** Create photo capture and upload widget for task completion
**Dependencies:** Task 15, Task 39 [x]
**Acceptance Criteria:**
- Photo capture using ImagePicker [x]
- JPEG/PNG format, max 10MB [x]
- Upload to Firebase Storage [x]
- proofPhotoUrl saved to report document [x]
- Error snackbar with retry on upload failure [x]
- "Complete Task" button disabled until photo uploaded [x]

### Task 41: Implement Driver Offline Caching [x]
**Description:** Create offline task caching system for drivers
**Dependencies:** Task 5, Task 38 [x]
**Acceptance Criteria:**
- Assigned tasks cached in Hive when online [x]
- Tasks accessible offline [x]
- Offline indicator banner displayed when no internet [x]
- Task list loads from cache when offline [x]

### Task 42: Create Pending Operations Queue [x]
**Description:** Build offline sync system for driver task updates
**Dependencies:** Task 5, Task 41 [x]
**Acceptance Criteria:**
- Status updates queued in Hive when offline (max 100 operations) [x]
- Auto-sync on connectivity restoration (chronological order) [x]
- 3 retry attempts per operation [x]
- "Synced X updates" confirmation snackbar [x]
- Failed operations marked "Sync failed" with manual retry option [x]

### Task 43: Implement Driver Attendance System [x]
**Description:** Create check-in/check-out functionality for drivers
**Dependencies:** Task 1, Task 4, Task 8 [x]
**Acceptance Criteria:**
- "Check In" button when no active session [x]
- checkInAt timestamp recorded in driver_attendance collection [x]
- "Check Out" button when session active [x]
- checkOutAt timestamp recorded [x]
- Shift duration displayed: "X hours Y minutes" [x]
- Attendance history screen [x]

## Phase 7: Notification System [x]

### Task 44: Create Notification Center Screen [x]
**Description:** Build in-app notification center with read/unread states
**Dependencies:** Task 1, Task 3, Task 4 [x]
**Acceptance Criteria:**
- Notifications sorted by createdAt descending [x]
- Grouped into "Today" and "Earlier" sections [x]
- Unread count badge on app bar icon (99+ if >99) [x]
- Tap notification: mark as read, navigate to report detail [x]
- Snackbar if linked report doesn't exist [x]
- Empty state: "You're all caught up" [x]

### Task 45: Implement Notification Types and Icons [x]
**Description:** Create notification tile widgets with type-specific icons
**Dependencies:** Task 44 [x]
**Acceptance Criteria:**
- Icons: report_submitted (check-circle), driver_assigned (truck), cleanup_started (play-circle), task_completed (verified), sla_warning (warning), escalation (arrow-up-circle), badge_earned (star) [x]
- Distinct styling for unread notifications [x]
- Timestamp display (relative time) [x]

### Task 46: Implement Mark All as Read [x]
**Description:** Add batch read functionality to notification center
**Dependencies:** Task 44 [x]
**Acceptance Criteria:**
- "Mark all as read" button in app bar [x]
- Batch Firestore write to set read: true [x]
- Error snackbar if batch write fails [x]
- Unread count badge updates immediately [x]

### Task 47: Setup FCM Service [x]
**Description:** Configure FCM push notification handling
**Dependencies:** Task 17 [x]
**Acceptance Criteria:**
- FCM token registration on app launch [x]
- Foreground notification handling [x]
- Background notification handling [x]
- Terminated app notification handling [x]
- Deep linking to report detail screens [x]
- Notification payload parsing [x]

### Task 48: Implement Push Notification Triggers [x]
**Description:** Add FCM push notifications to Cloud Functions
**Dependencies:** Task 15, Task 17, Task 47 [x]
**Acceptance Criteria:**
- Push sent on: task_completed, driver_assigned, sla_warning [x]
- FCM token validation (log error if missing/invalid) [x]
- Notification payload includes reportId for deep linking [x]
- Localized notification bodies (en/hi) [x]

## Phase 8: Maps Enhancement [x]

### Task 49: Implement Client-Side Clustering Algorithm [x]
**Description:** Create marker clustering service for map performance
**Dependencies:** Task 31 [x]
**Acceptance Criteria:**
- Clustering algorithm groups markers within 80px radius [x]
- Clusters recomputed on zoom level change (within 300ms) [x]
- Cluster count displayed on cluster marker [x]
- Tap cluster to expand and show individual markers [x]
- Performance: handles 1000+ markers without lag [x]

### Task 50: Optimize Map Performance [x]
**Description:** Implement lazy loading and debouncing for map markers
**Dependencies:** Task 31, Task 49 [x]
**Acceptance Criteria:**
- Only render markers within visible bounds [x]
- Camera move debounced (300ms) [x]
- Marker updates batched [x]
- Memory-efficient marker icons (cached) [x]
- Smooth pan and zoom (60fps) [x]

## Phase 9: Performance & Polish [x]

### Task 51: Implement Image Caching [x]
**Description:** Add cached_network_image for all remote images
**Dependencies:** Task 1 [x]
**Acceptance Criteria:**
- cached_network_image package integrated [x]
- Memory cache: 800px width [x]
- Disk cache: 1000x1000px max, 200 objects, 7-day stale period [x]
- Shimmer placeholders while loading [x]
- Error icons for failed loads [x]

### Task 52: Implement Pagination for All Lists [x]
**Description:** Add cursor-based pagination to report lists
**Dependencies:** Task 23, Task 28, Task 38 [x]
**Acceptance Criteria:**
- Page size: 20 items [x]
- Load next page when 3 items from bottom [x]
- startAfterDocument cursor tracking [x]
- "No more items" indicator when hasMore = false [x]
- Loading indicator at list bottom [x]

### Task 53: Add Screen Transition Animations [x]
**Description:** Implement Material 3 transitions between screens
**Dependencies:** Task 1 [x]
**Acceptance Criteria:**
- Shared-axis or fade-through animations [x]
- Duration: 200-350ms [x]
- Consistent across all navigation [x]
- Hero animations for images [x]

### Task 54: Implement Bottom Navigation Bar [x]
**Description:** Create Material 3 NavigationBar for role home screens
**Dependencies:** Task 1 [x]
**Acceptance Criteria:**
- NavigationBar widget (Material 3) [x]
- Icon transition animations (200-300ms) [x]
- Role-specific tabs: Citizen (Home, History, Rewards, Profile), Admin (Dashboard, Map, Analytics, Profile), Driver (Tasks, Attendance, Profile) [x]
- Active tab highlighting [x]

### Task 55: Add Responsive Layout Support [x]
**Description:** Ensure all screens support portrait and landscape orientations
**Dependencies:** All UI tasks [x]
**Acceptance Criteria:**
- No layout overflow on 360dp minimum width [x]
- Responsive breakpoints for tablets [x]
- Landscape-optimized layouts for key screens [x]
- Safe area handling for notches/cutouts [x]

### Task 56: Implement Error Handling and Retry Logic [x]
**Description:** Add comprehensive error handling across the app
**Dependencies:** All feature tasks [x]
**Acceptance Criteria:**
- Network error handling with retry buttons [x]
- Firestore error handling with user-friendly messages [x]
- Firebase Storage upload error handling [x]
- Timeout handling (5s for queries, 30s for uploads) [x]
- Localized error messages (en/hi) [x]

### Task 57: Add Loading States and Skeletons [x]
**Description:** Replace all CircularProgressIndicators with appropriate loading UI
**Dependencies:** Task 3 [x]
**Acceptance Criteria:**
- Shimmer skeletons for lists and detail screens [x]
- Lottie animations for action confirmations [x]
- Progress indicators for uploads [x]
- Skeleton dimensions match content [x]

### Task 58: Implement Accessibility Features [x]
**Description:** Add semantic labels and ensure WCAG 2.1 AA compliance
**Dependencies:** All UI tasks [x]
**Acceptance Criteria:**
- Semantic labels for all interactive elements [x]
- Screen reader support tested [x]
- Contrast ratios verified (4.5:1 body, 3:1 headlines) [x]
- Touch target sizes ≥48dp [x]
- Focus indicators visible [x]

## Phase 10: Testing & Demo

### Task 59: Create Seed Data Script [x]
**Description:** Build Node.js script to populate Firestore with demo data
**Dependencies:** Task 8 [x]
**Acceptance Criteria:**
- 100+ realistic reports across all wards [x]
- 10 citizens, 5 drivers, 3 admins [x]
- Mix of statuses and priorities [x]
- Historical data (past 6 months) [x]
- Ward boundaries and scores [x]
- Notifications for all users [x]

### Task 60: Write Unit Tests for Providers [x]
**Description:** Create unit tests for all provider classes
**Dependencies:** All provider tasks [x]
**Acceptance Criteria:**
- Test coverage ≥80% for providers [x]
- Mock Firestore and Firebase services [x]
- Test offline queue logic [x]
- Test reward calculation [x]
- Test SLA deadline computation [x]

### Task 61: Write Widget Tests for Key Screens
**Description:** Create widget tests for critical user flows
**Dependencies:** All UI tasks
**Acceptance Criteria:**
- Test coverage for: report submission, task completion, driver assignment
- Mock provider data
- Test user interactions (taps, form inputs)
- Test navigation flows

### Task 62: Write Integration Tests
**Description:** Create end-to-end integration tests
**Dependencies:** All tasks
**Acceptance Criteria:**
- Test full report submission flow (citizen)
- Test driver assignment and completion flow (admin + driver)
- Test offline queue sync
- Test notification delivery
- Use Firebase emulator

### Task 63: Performance Testing and Optimization
**Description:** Profile app performance and optimize bottlenecks
**Dependencies:** All tasks
**Acceptance Criteria:**
- App launch time <3s
- Screen transitions <350ms
- List scrolling at 60fps
- Map rendering <2s for 500 markers
- Memory usage <200MB
- Battery drain <5% per hour of active use

### Task 64: Create Demo Presentation Mode
**Description:** Add demo mode with pre-populated data and guided tour
**Dependencies:** Task 59
**Acceptance Criteria:**
- Demo mode toggle in settings
- Pre-populated demo data loads instantly
- Guided tour highlights key features
- Reset demo data option
- Demo badge displayed in app bar

### Task 65: Documentation and Deployment [x]
**Description:** Create deployment documentation and release build
**Dependencies:** All tasks [x]
**Acceptance Criteria:**
- README with setup instructions [x]
- Firebase configuration guide [x]
- Environment variables documented [x]
- Release build generated (Android APK/AAB) [x]
- Version number updated [x]
- Changelog created [x]
