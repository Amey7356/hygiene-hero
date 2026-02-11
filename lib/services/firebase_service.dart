import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

import '../firebase_options.dart';
import '../models/report_model.dart';
import '../models/user_model.dart';

class FirebaseService {
  FirebaseService._();

  static final FirebaseService instance = FirebaseService._();

  static bool _initialized = false;
  static bool get isInitialized => _initialized;

  /// Simple in-memory cache for the current user's role to avoid
  /// repeated Firestore lookups during a session.
  String? _cachedRole;

  static Future<void> initialize() async {
    if (_initialized) return;
    try {
      // Use firebase_options.dart if available (created via flutterfire configure or manually)
      // If the file doesn't exist, this will cause a compile error - that's intentional
      // to guide users to set up Firebase properly
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
      _initialized = true;
      debugPrint('Firebase initialized successfully');
    } catch (e) {
      // If Firebase isn't configured, we'll still allow the app to run
      // but auth features won't work. This is useful for development.
      debugPrint('Firebase initialization failed: $e');
      debugPrint('App will continue in demo mode. Authentication features will not work.');
      debugPrint('To enable Firebase: See SETUP_INSTRUCTIONS.md for manual setup or run "flutterfire configure"');
      _initialized = false;
    }
  }

  FirebaseAuth? get _auth {
    try {
      return FirebaseAuth.instance;
    } catch (e) {
      debugPrint('FirebaseAuth not available: $e');
      return null;
    }
  }

  FirebaseFirestore? get _firestore {
    try {
      return FirebaseFirestore.instance;
    } catch (e) {
      debugPrint('Firestore not available: $e');
      return null;
    }
  }

  User? get currentUser {
    try {
      return _auth?.currentUser;
    } catch (e) {
      debugPrint('Error getting current user: $e');
      return null;
    }
  }

  Stream<User?> authStateChanges() {
    try {
      return _auth?.authStateChanges() ?? Stream.value(null);
    } catch (e) {
      debugPrint('Error getting auth state changes: $e');
      return Stream.value(null);
    }
  }

  Future<UserCredential> signInWithEmail({
    required String email,
    required String password,
  }) async {
    final auth = _auth;
    if (auth == null || !_initialized) {
      throw _FirebaseNotConfiguredException();
    }
    return auth.signInWithEmailAndPassword(email: email, password: password);
  }

  Future<UserCredential> registerWithEmail({
    required String email,
    required String password,
    required String displayName,
    required String phone,
    LatLng? homeLocation,
    String role = 'citizen',
  }) async {
    final auth = _auth;
    if (auth == null || !_initialized) {
      throw _FirebaseNotConfiguredException();
    }
    final credential = await auth.createUserWithEmailAndPassword(
      email: email,
      password: password,
    );

    await credential.user?.updateDisplayName(displayName);

    await saveUserProfile(
      uid: credential.user!.uid,
      name: displayName,
      email: email,
      phone: phone,
      homeLocation: homeLocation,
      role: role,
    );

    return credential;
  }

  Future<void> saveUserProfile({
    required String uid,
    required String name,
    required String email,
    required String phone,
    LatLng? homeLocation,
    String role = 'citizen',
    bool isActive = true,
  }) async {
    final firestore = _firestore;
    if (firestore == null || !_initialized) {
      throw _FirebaseNotConfiguredException();
    }
    final payload = {
      'name': name,
      'email': email,
      'phone': phone,
      'role': role,
      'isActive': isActive,
      'updatedAt': FieldValue.serverTimestamp(),
      'createdAt': FieldValue.serverTimestamp(),
    };

    if (homeLocation != null) {
      payload['homeLocation'] = GeoPoint(homeLocation.latitude, homeLocation.longitude);
    }

    await firestore.collection('users').doc(uid).set(
          payload,
          SetOptions(merge: true),
        );
  }

  Future<void> saveHomeLocation(LatLng homeLocation) async {
    final firestore = _firestore;
    if (firestore == null || !_initialized) {
      throw _FirebaseNotConfiguredException();
    }
    final uid = currentUser?.uid;
    if (uid == null) return;

    await firestore.collection('users').doc(uid).set(
      {
        'homeLocation': GeoPoint(homeLocation.latitude, homeLocation.longitude),
        'homeLocationUpdatedAt': FieldValue.serverTimestamp(),
      },
      SetOptions(merge: true),
    );
  }

  /// Returns the role for the currently logged-in user, or null if missing.
  Future<String?> getUserRole() async {
    final firestore = _firestore;
    if (firestore == null || !_initialized) {
      throw _FirebaseNotConfiguredException();
    }
    if (_cachedRole != null) return _cachedRole;

    final uid = currentUser?.uid;
    if (uid == null) return null;

    final doc = await firestore.collection('users').doc(uid).get();
    final data = doc.data();
    final role = data?['role'] as String?;
    _cachedRole = role;
    return role;
  }

  /// Updates a user's role. Intended to be used from the admin dashboard.
  Future<void> updateUserRole({
    required String userId,
    required String role,
  }) async {
    final firestore = _firestore;
    if (firestore == null || !_initialized) {
      throw _FirebaseNotConfiguredException();
    }
    await firestore.collection('users').doc(userId).set(
      {
        'role': role,
        'updatedAt': FieldValue.serverTimestamp(),
      },
      SetOptions(merge: true),
    );
    if (currentUser?.uid == userId) {
      _cachedRole = role;
    }
  }

  /// Creates a new user with the provided role.
  /// Used by admins to create driver/admin accounts.
  Future<UserCredential> createUserWithRole({
    required String email,
    required String password,
    required String displayName,
    required String phone,
    required String role,
  }) async {
    final credential = await registerWithEmail(
      email: email,
      password: password,
      displayName: displayName,
      phone: phone,
      homeLocation: null,
      role: role,
    );
    return credential;
  }

  Stream<List<TruckLocation>> truckLocationsStream() {
    final firestore = _firestore;
    if (firestore == null) {
      return Stream.value([]);
    }
    return firestore.collectionGroup('location').snapshots().map(
      (snapshot) {
        return snapshot.docs.map(
          (doc) {
            final data = doc.data();
            final parentId = doc.reference.parent.parent?.id ?? 'unknown';
            final geoPoint = data['position'] as GeoPoint?;
            return TruckLocation(
              truckId: parentId,
              position: geoPoint != null
                  ? LatLng(geoPoint.latitude, geoPoint.longitude)
                  : null,
              updatedAt: (data['updatedAt'] as Timestamp?)?.toDate(),
            );
          },
        ).toList();
      },
    );
  }

  Future<void> submitGarbageReport({
    required String imagePath,
    required LatLng location,
    String? category,
    String? description,
  }) async {
    final firestore = _firestore;
    if (firestore == null || !_initialized) {
      throw _FirebaseNotConfiguredException();
    }
    final uid = currentUser?.uid;
    if (uid == null) {
      throw Exception('User must be logged in to submit reports');
    }

    // Create report document
    final reportData = {
      'userId': uid,
      'assignedDriverId': null,
      'location': GeoPoint(location.latitude, location.longitude),
      'category': category,
      'description': description,
      'status': ReportStatus.pending,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    };

    // Add image path (in production, you'd upload to Firebase Storage first)
    reportData['imagePath'] = imagePath;

    await firestore.collection('reports').add(reportData);
  }

  Stream<List<GarbageReport>> garbageReportsStream() {
    final firestore = _firestore;
    if (firestore == null) {
      return Stream.value([]);
    }
    return firestore
        .collection('reports')
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map(
      (snapshot) {
        return snapshot.docs
            .map(
              (doc) {
                final data = doc.data();
                final geoPoint = data['location'] as GeoPoint?;
                return GarbageReport(
                  id: doc.id,
                  userId: data['userId'] as String? ?? '',
                  location: geoPoint != null
                      ? LatLng(geoPoint.latitude, geoPoint.longitude)
                      : null,
                  category: data['category'] as String?,
                  description: data['description'] as String?,
                  status: data['status'] as String? ?? ReportStatus.pending,
                  createdAt: (data['createdAt'] as Timestamp?)?.toDate(),
                  imagePath: data['imagePath'] as String?,
                  feedback: data['feedback'] as Map<String, dynamic>?,
                );
              },
            )
            .where((report) => report.status != 'completed')
            .toList();
      },
    );
  }

  Future<void> submitSpecialPickupRequest({
    required String pickupType,
    required LatLng location,
    required String description,
    String? imagePath,
  }) async {
    final firestore = _firestore;
    if (firestore == null || !_initialized) {
      throw _FirebaseNotConfiguredException();
    }
    final uid = currentUser?.uid;
    if (uid == null) {
      throw Exception('User must be logged in to submit pickup requests');
    }

    // Create special pickup request document
    final requestData = {
      'userId': uid,
      'pickupType': pickupType,
      'location': GeoPoint(location.latitude, location.longitude),
      'description': description,
      'status': ReportStatus.pending,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    };

    // Add image path if provided (in production, you'd upload to Firebase Storage first)
    if (imagePath != null) {
      requestData['imagePath'] = imagePath;
    }

    await firestore.collection('special_requests').add(requestData);
  }

  Stream<List<SpecialPickupRequest>> specialPickupRequestsStream() {
    final firestore = _firestore;
    if (firestore == null) {
      return Stream.value([]);
    }
    return firestore
        .collection('special_requests')
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map(
      (snapshot) {
        return snapshot.docs
            .map(
              (doc) {
                final data = doc.data();
                final geoPoint = data['location'] as GeoPoint?;
                return SpecialPickupRequest(
                  id: doc.id,
                  userId: data['userId'] as String? ?? '',
                  pickupType: data['pickupType'] as String? ?? '',
                  location: geoPoint != null
                      ? LatLng(geoPoint.latitude, geoPoint.longitude)
                      : null,
                  description: data['description'] as String? ?? '',
                  status: data['status'] as String? ?? ReportStatus.pending,
                  createdAt: (data['createdAt'] as Timestamp?)?.toDate(),
                  imagePath: data['imagePath'] as String?,
                  feedback: data['feedback'] as Map<String, dynamic>?,
                );
              },
            )
            .where((request) => 
                request.status != 'completed' && request.status != 'cancelled')
            .toList();
      },
    );
  }

  Stream<List<GarbageReport>> getUserGarbageReports() {
    final firestore = _firestore;
    if (firestore == null) {
      return Stream.value([]);
    }
    final uid = currentUser?.uid;
    if (uid == null) {
      return Stream.value([]);
    }
    // Query without orderBy to avoid composite index requirement
    // We'll sort in memory instead
    return firestore
        .collection('reports')
        .where('userId', isEqualTo: uid)
        .snapshots()
        .map(
      (snapshot) {
        final reports = snapshot.docs.map(
          (doc) {
            final data = doc.data();
            final geoPoint = data['location'] as GeoPoint?;
            return GarbageReport(
              id: doc.id,
              userId: data['userId'] as String? ?? '',
              location: geoPoint != null
                  ? LatLng(geoPoint.latitude, geoPoint.longitude)
                  : null,
              category: data['category'] as String?,
              description: data['description'] as String?,
              status: data['status'] as String? ?? ReportStatus.pending,
              createdAt: (data['createdAt'] as Timestamp?)?.toDate(),
              imagePath: data['imagePath'] as String?,
              feedback: data['feedback'] as Map<String, dynamic>?,
            );
          },
        ).toList();
        
        // Sort by createdAt descending (newest first)
        reports.sort((a, b) {
          final aDate = a.createdAt ?? DateTime(0);
          final bDate = b.createdAt ?? DateTime(0);
          return bDate.compareTo(aDate);
        });
        
        return reports;
      },
    );
  }

  Stream<List<SpecialPickupRequest>> getUserSpecialPickupRequests() {
    final firestore = _firestore;
    if (firestore == null) {
      return Stream.value([]);
    }
    final uid = currentUser?.uid;
    if (uid == null) {
      return Stream.value([]);
    }
    // Query without orderBy to avoid composite index requirement
    // We'll sort in memory instead
    return firestore
        .collection('special_requests')
        .where('userId', isEqualTo: uid)
        .snapshots()
        .map(
      (snapshot) {
        final requests = snapshot.docs.map(
          (doc) {
            final data = doc.data();
            final geoPoint = data['location'] as GeoPoint?;
            return SpecialPickupRequest(
              id: doc.id,
              userId: data['userId'] as String? ?? '',
              pickupType: data['pickupType'] as String? ?? '',
              location: geoPoint != null
                  ? LatLng(geoPoint.latitude, geoPoint.longitude)
                  : null,
              description: data['description'] as String? ?? '',
              status: data['status'] as String? ?? ReportStatus.pending,
              createdAt: (data['createdAt'] as Timestamp?)?.toDate(),
              imagePath: data['imagePath'] as String?,
              feedback: data['feedback'] as Map<String, dynamic>?,
            );
          },
        ).toList();
        
        // Sort by createdAt descending (newest first)
        requests.sort((a, b) {
          final aDate = a.createdAt ?? DateTime(0);
          final bDate = b.createdAt ?? DateTime(0);
          return bDate.compareTo(aDate);
        });
        
        return requests;
      },
    );
  }

  Future<void> submitFeedback({
    required String requestId,
    required String requestType, // 'garbage_report' or 'special_pickup'
    required int rating, // 1-5
    required String comment,
  }) async {
    final firestore = _firestore;
    if (firestore == null || !_initialized) {
      throw _FirebaseNotConfiguredException();
    }
    final uid = currentUser?.uid;
    if (uid == null) {
      throw Exception('User must be logged in to submit feedback');
    }

    final feedbackData = {
      'rating': rating,
      'comment': comment,
      'submittedAt': FieldValue.serverTimestamp(),
      'userId': uid,
    };

    final collection = requestType == 'garbage_report' 
        ? 'reports' 
        : 'special_requests';

    await firestore.collection(collection).doc(requestId).update({
      'feedback': feedbackData,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }
  /// Stream of all users for admin user management.
  Stream<List<AppUser>> usersStream() {
    final firestore = _firestore;
    if (firestore == null) {
      return Stream.value([]);
    }
    return firestore.collection('users').snapshots().map(
      (snapshot) {
        return snapshot.docs
            .map((doc) => AppUser.fromFirestore(doc))
            .toList();
      },
    );
  }

  /// Stream of all drivers (users with role == 'driver').
  Stream<List<AppUser>> driversStream() {
    final firestore = _firestore;
    if (firestore == null) {
      return Stream.value([]);
    }
    return firestore
        .collection('users')
        .where('role', isEqualTo: 'driver')
        .snapshots()
        .map(
      (snapshot) {
        return snapshot.docs
            .map((doc) => AppUser.fromFirestore(doc))
            .toList();
      },
    );
  }

  /// Stream of all reports for admin dashboard.
  Stream<List<GarbageReportModel>> allReportsStream() {
    final firestore = _firestore;
    if (firestore == null) {
      return Stream.value([]);
    }
    return firestore
        .collection('reports')
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map(
      (snapshot) {
        return snapshot.docs
            .map((doc) => GarbageReportModel.fromFirestore(doc))
            .toList();
      },
    );
  }

  /// Stream of all special requests for admin dashboard.
  Stream<List<SpecialRequestModel>> allSpecialRequestsStream() {
    final firestore = _firestore;
    if (firestore == null) {
      return Stream.value([]);
    }
    return firestore
        .collection('special_requests')
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map(
      (snapshot) {
        return snapshot.docs
            .map((doc) => SpecialRequestModel.fromFirestore(doc))
            .toList();
      },
    );
  }

  /// Assign a driver to a report.
  Future<void> assignDriverToReport({
    required String reportId,
    required String driverId,
  }) async {
    final firestore = _firestore;
    if (firestore == null || !_initialized) {
      throw _FirebaseNotConfiguredException();
    }
    await firestore.collection('reports').doc(reportId).set(
      {
        'assignedDriverId': driverId,
        'status': ReportStatus.inProgress,
        'updatedAt': FieldValue.serverTimestamp(),
      },
      SetOptions(merge: true),
    );

    await _createNotification(
      userId: driverId,
      reportId: reportId,
      type: 'task_assigned',
      title: 'New assignment',
      body: 'A new garbage report has been assigned to you.',
    );
  }

  /// Update the status of a report, intended for both admin and driver flows.
  Future<void> updateReportStatus({
    required String reportId,
    required String status,
  }) async {
    final firestore = _firestore;
    if (firestore == null || !_initialized) {
      throw _FirebaseNotConfiguredException();
    }
    await firestore.collection('reports').doc(reportId).set(
      {
        'status': status,
        'updatedAt': FieldValue.serverTimestamp(),
        if (status == ReportStatus.resolved)
          'completedAt': FieldValue.serverTimestamp(),
      },
      SetOptions(merge: true),
    );
  }

  /// Returns reports assigned to the current driver.
  Stream<List<GarbageReportModel>> driverAssignedReportsStream() {
    final firestore = _firestore;
    if (firestore == null) {
      return Stream.value([]);
    }
    final uid = currentUser?.uid;
    if (uid == null) {
      return Stream.value([]);
    }
    return firestore
        .collection('reports')
        .where('assignedDriverId', isEqualTo: uid)
        .where('status', whereIn: [
          ReportStatus.pending,
          ReportStatus.inProgress,
        ])
        .snapshots()
        .map(
      (snapshot) {
        return snapshot.docs
            .map((doc) => GarbageReportModel.fromFirestore(doc))
            .toList();
      },
    );
  }

  /// Marks a driver task as completed and emits a notification record
  /// so that both citizen and admin can be notified.
  Future<void> completeDriverTask({
    required GarbageReportModel report,
  }) async {
    final firestore = _firestore;
    if (firestore == null || !_initialized) {
      throw _FirebaseNotConfiguredException();
    }

    // Update report status and completion fields.
    await firestore.collection('reports').doc(report.id).set(
      {
        'status': ReportStatus.resolved,
        'completedAt': FieldValue.serverTimestamp(),
        'completedBy': currentUser?.uid,
        'updatedAt': FieldValue.serverTimestamp(),
      },
      SetOptions(merge: true),
    );

    // Write a notification stub for the citizen.
    await notifyTaskCompleted(
      userId: report.userId,
      reportId: report.id,
      // TODO(admin): Optionally set adminId for attribution.
    );
  }

  /// Stub for task completion notifications.
  ///
  /// For now, this writes a notification document that can later be
  /// picked up by FCM or in-app notification systems.
  Future<void> notifyTaskCompleted({
    required String userId,
    required String reportId,
    String? adminId,
  }) async {
    await _createNotification(
      userId: userId,
      adminId: adminId,
      reportId: reportId,
      type: 'task_completed',
      title: 'Task completed',
      body: 'Your reported garbage cleanup has been marked as completed.',
    );
  }

  Future<void> _createNotification({
    required String userId,
    String? reportId,
    String? specialRequestId,
    required String type,
    required String title,
    required String body,
    String? adminId,
  }) async {
    final firestore = _firestore;
    if (firestore == null || !_initialized) {
      throw _FirebaseNotConfiguredException();
    }
    await firestore.collection('notifications').add({
      'userId': userId,
      'reportId': reportId,
      'specialRequestId': specialRequestId,
      'type': type,
      'title': title,
      'body': body,
      'adminId': adminId,
      'createdAt': FieldValue.serverTimestamp(),
      // TODO(push): Integrate with FCM to deliver real-time push notifications.
    }..removeWhere((key, value) => value == null));
  }
}

class TruckLocation {
  const TruckLocation({
    required this.truckId,
    this.position,
    this.updatedAt,
  });

  final String truckId;
  final LatLng? position;
  final DateTime? updatedAt;

  @override
  String toString() => 'TruckLocation($truckId, $position, $updatedAt)';
}

class GarbageReport {
  const GarbageReport({
    required this.id,
    required this.userId,
    this.location,
    this.category,
    this.description,
    this.status,
    this.createdAt,
    this.imagePath,
    this.feedback,
  });

  final String id;
  final String userId;
  final LatLng? location;
  final String? category;
  final String? description;
  final String? status;
  final DateTime? createdAt;
  final String? imagePath;
  final Map<String, dynamic>? feedback;

  bool get hasFeedback => feedback != null;
  int? get rating => feedback?['rating'] as int?;
  String? get feedbackComment => feedback?['comment'] as String?;

  @override
  String toString() => 'GarbageReport($id, $location, $status)';
}

class SpecialPickupRequest {
  const SpecialPickupRequest({
    required this.id,
    required this.userId,
    required this.pickupType,
    this.location,
    required this.description,
    this.status,
    this.createdAt,
    this.imagePath,
    this.feedback,
  });

  final String id;
  final String userId;
  final String pickupType;
  final LatLng? location;
  final String description;
  final String? status;
  final DateTime? createdAt;
  final String? imagePath;
  final Map<String, dynamic>? feedback;

  bool get hasFeedback => feedback != null;
  int? get rating => feedback?['rating'] as int?;
  String? get feedbackComment => feedback?['comment'] as String?;

  @override
  String toString() => 'SpecialPickupRequest($id, $pickupType, $location, $status)';
}

class _FirebaseNotConfiguredException implements Exception {
  @override
  String toString() {
    return '''Firebase is not configured. 

To set up Firebase:
1. Install FlutterFire CLI: dart pub global activate flutterfire_cli
2. Run: flutterfire configure
3. Select your Firebase project or create a new one
4. Restart the app

For now, the app is running in demo mode without authentication.''';
  }
}

