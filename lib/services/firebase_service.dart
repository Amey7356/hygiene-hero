import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

import '../firebase_options.dart';
import '../models/report_model.dart';
import '../models/user_model.dart';
import '../models/shift_model.dart';

class FirebaseService {
  FirebaseService._();

  static final FirebaseService instance = FirebaseService._();

  static bool _initialized = false;
  static bool get isInitialized => _initialized;

  String? _cachedRole;
  String? _cachedRoleUid;

  static Future<void> initialize() async {
    if (_initialized) return;
    try {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
      _initialized = true;
      debugPrint('Firebase initialized successfully');
    } catch (e) {
      debugPrint('Firebase initialization failed: $e');
      _initialized = false;
    }
  }

  FirebaseAuth? get _auth {
    try {
      return FirebaseAuth.instance;
    } catch (e) {
      return null;
    }
  }

  FirebaseFirestore? get _firestore {
    try {
      return FirebaseFirestore.instance;
    } catch (e) {
      return null;
    }
  }

  FirebaseStorage? get _storage {
    try {
      return FirebaseStorage.instance;
    } catch (e) {
      return null;
    }
  }

  Future<String?> uploadImageAndGetUrl({
    required String localPath,
    required String storageFolder,
  }) async {
    final storage = _storage;
    final uid = currentUser?.uid;
    if (storage == null || uid == null || !_initialized) return null;

    final file = File(localPath);
    if (!await file.exists()) return null;

    final ext = localPath.toLowerCase().endsWith('.png') ? 'png' : 'jpg';
    final ref = storage.ref().child(
          '$storageFolder/$uid/${DateTime.now().millisecondsSinceEpoch}.$ext',
        );

    try {
      await ref.putFile(file);
      return await ref.getDownloadURL();
    } catch (e) {
      return null;
    }
  }

  User? get currentUser => _auth?.currentUser;

  Stream<User?> authStateChanges() => _auth?.authStateChanges() ?? Stream.value(null);

  Future<UserCredential> signInWithEmail({
    required String email,
    required String password,
  }) async {
    final auth = _auth;
    if (auth == null || !_initialized) throw _FirebaseNotConfiguredException();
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
    if (auth == null || !_initialized) throw _FirebaseNotConfiguredException();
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
    if (firestore == null || !_initialized) throw _FirebaseNotConfiguredException();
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

    await firestore.collection('users').doc(uid).set(payload, SetOptions(merge: true));
  }

  Future<void> saveHomeLocation(LatLng homeLocation) async {
    final uid = currentUser?.uid;
    if (uid == null) return;
    await _firestore?.collection('users').doc(uid).set(
      {
        'homeLocation': GeoPoint(homeLocation.latitude, homeLocation.longitude),
        'homeLocationUpdatedAt': FieldValue.serverTimestamp(),
      },
      SetOptions(merge: true),
    );
  }

  Future<String?> getUserRole() async {
    final firestore = _firestore;
    if (firestore == null || !_initialized) return null;
    final uid = currentUser?.uid;
    if (uid == null) return null;
    if (_cachedRole != null && _cachedRoleUid == uid) return _cachedRole;

    try {
      final doc = await firestore.collection('users').doc(uid).get();
      if (!doc.exists) {
        await ensureUserProfileIfMissing(role: 'citizen');
        return 'citizen';
      }
      final role = doc.data()?['role'] as String?;
      _cachedRole = role;
      _cachedRoleUid = uid;
      return role;
    } catch (e) {
      return null;
    }
  }

  void clearCachedRole() {
    _cachedRole = null;
    _cachedRoleUid = null;
  }

  Future<void> ensureUserProfileIfMissing({required String role}) async {
    final user = currentUser;
    if (user == null || !_initialized) return;
    final doc = await _firestore?.collection('users').doc(user.uid).get();
    if (doc?.exists == true) return;

    await _firestore?.collection('users').doc(user.uid).set({
      'name': user.displayName ?? 'User',
      'email': user.email ?? '',
      'role': role,
      'isActive': true,
      'createdAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<void> updateUserRole({required String userId, required String role}) async {
    await _firestore?.collection('users').doc(userId).update({
      'role': role,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<UserCredential> createUserWithRole({
    required String email,
    required String password,
    required String displayName,
    required String phone,
    required String role,
  }) async {
    return registerWithEmail(
      email: email,
      password: password,
      displayName: displayName,
      phone: phone,
      role: role,
    );
  }

  Future<void> updateDriverLocation(LatLng position) async {
    final uid = currentUser?.uid;
    if (uid == null) return;
    await _firestore?.collection('drivers').doc(uid).collection('location').doc('current').set({
      'position': GeoPoint(position.latitude, position.longitude),
      'updatedAt': FieldValue.serverTimestamp(),
      'driverName': currentUser?.displayName ?? 'Driver',
    });
  }

  Stream<List<TruckLocation>> truckLocationsStream() {
    return _firestore?.collectionGroup('location').snapshots().map((snapshot) {
          return snapshot.docs.map((doc) {
            final geo = doc.data()['position'] as GeoPoint?;
            return TruckLocation(
              truckId: doc.reference.parent.parent?.id ?? 'unknown',
              position: geo != null ? LatLng(geo.latitude, geo.longitude) : null,
              updatedAt: (doc.data()['updatedAt'] as Timestamp?)?.toDate(),
              driverName: doc.data()['driverName'] as String?,
            );
          }).toList();
        }) ??
        Stream.value([]);
  }

  Future<void> submitGarbageReport({
    required String imagePath,
    required LatLng location,
    String? category,
    String? description,
  }) async {
    final uid = currentUser?.uid;
    if (uid == null) return;
    String? imageUrl = await uploadImageAndGetUrl(localPath: imagePath, storageFolder: 'reports');
    await _firestore?.collection('reports').add({
      'userId': uid,
      'location': GeoPoint(location.latitude, location.longitude),
      'category': category,
      'description': description,
      'status': ReportStatus.pending,
      'imagePath': imageUrl ?? imagePath,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  Stream<List<GarbageReport>> garbageReportsStream() {
    return _firestore?.collection('reports').orderBy('createdAt', descending: true).snapshots().map((s) => s.docs.map((doc) {
              final geo = doc.data()['location'] as GeoPoint?;
              return GarbageReport(
                id: doc.id,
                userId: doc.data()['userId'] ?? '',
                location: geo != null ? LatLng(geo.latitude, geo.longitude) : null,
                category: doc.data()['category'],
                status: doc.data()['status'] ?? ReportStatus.pending,
                imagePath: doc.data()['imagePath'],
                description: doc.data()['description'],
                createdAt: (doc.data()['createdAt'] as Timestamp?)?.toDate(),
                feedback: doc.data()['feedback'] as Map<String, dynamic>?,
              );
            }).toList()) ??
        Stream.value([]);
  }

  Future<void> submitSpecialPickupRequest({
    required String pickupType,
    required LatLng location,
    required String description,
    String? imagePath,
  }) async {
    final uid = currentUser?.uid;
    if (uid == null) return;
    String? imageUrl;
    if (imagePath != null) {
      imageUrl = await uploadImageAndGetUrl(localPath: imagePath, storageFolder: 'special_requests');
    }
    await _firestore?.collection('special_requests').add({
      'userId': uid,
      'pickupType': pickupType,
      'location': GeoPoint(location.latitude, location.longitude),
      'description': description,
      'status': ReportStatus.pending,
      'imagePath': imageUrl ?? imagePath,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  Stream<List<SpecialPickupRequest>> specialPickupRequestsStream() {
    return _firestore?.collection('special_requests').orderBy('createdAt', descending: true).snapshots().map((s) => s.docs.map((doc) {
              final geo = doc.data()['location'] as GeoPoint?;
              return SpecialPickupRequest(
                id: doc.id,
                userId: doc.data()['userId'] ?? '',
                pickupType: doc.data()['pickupType'] ?? 'General',
                location: geo != null ? LatLng(geo.latitude, geo.longitude) : null,
                description: doc.data()['description'] ?? '',
                status: doc.data()['status'] ?? ReportStatus.pending,
                imagePath: doc.data()['imagePath'],
                createdAt: (doc.data()['createdAt'] as Timestamp?)?.toDate(),
                feedback: doc.data()['feedback'] as Map<String, dynamic>?,
              );
            }).toList()) ??
        Stream.value([]);
  }

  Stream<List<GarbageReport>> getUserGarbageReports() {
    final uid = currentUser?.uid;
    if (uid == null) return Stream.value([]);
    return _firestore?.collection('reports')
        .where('userId', isEqualTo: uid)
        .snapshots()
        .map((s) => s.docs.map((doc) {
              final geo = doc.data()['location'] as GeoPoint?;
              return GarbageReport(
                id: doc.id,
                userId: doc.data()['userId'] ?? '',
                location: geo != null ? LatLng(geo.latitude, geo.longitude) : null,
                category: doc.data()['category'],
                status: doc.data()['status'] ?? ReportStatus.pending,
                imagePath: doc.data()['imagePath'],
                description: doc.data()['description'],
                createdAt: (doc.data()['createdAt'] as Timestamp?)?.toDate(),
                feedback: doc.data()['feedback'] as Map<String, dynamic>?,
              );
            }).toList()) ?? Stream.value([]);
  }

  Stream<List<SpecialPickupRequest>> getUserSpecialPickupRequests() {
    final uid = currentUser?.uid;
    if (uid == null) return Stream.value([]);
    return _firestore?.collection('special_requests')
        .where('userId', isEqualTo: uid)
        .snapshots()
        .map((s) => s.docs.map((doc) {
              final geo = doc.data()['location'] as GeoPoint?;
              return SpecialPickupRequest(
                id: doc.id,
                userId: doc.data()['userId'] ?? '',
                pickupType: doc.data()['pickupType'] ?? 'General',
                location: geo != null ? LatLng(geo.latitude, geo.longitude) : null,
                description: doc.data()['description'] ?? '',
                status: doc.data()['status'] ?? ReportStatus.pending,
                imagePath: doc.data()['imagePath'],
                createdAt: (doc.data()['createdAt'] as Timestamp?)?.toDate(),
                feedback: doc.data()['feedback'] as Map<String, dynamic>?,
              );
            }).toList()) ?? Stream.value([]);
  }

  Future<void> submitFeedback({
    required String requestId,
    required String requestType,
    required int rating,
    required String comment,
  }) async {
    final collection = requestType == 'garbage_report' ? 'reports' : 'special_requests';
    await _firestore?.collection(collection).doc(requestId).update({
      'feedback': {
        'rating': rating,
        'comment': comment,
        'submittedAt': FieldValue.serverTimestamp(),
      }
    });
  }

  Future<void> reportNonCollection(String requestId, String requestType) async {
    final collection = requestType == 'garbage' ? 'reports' : 'special_requests';
    await _firestore?.collection(collection).doc(requestId).update({
      'isDelayed': true,
      'delayedReportedAt': FieldValue.serverTimestamp(),
    });
  }

  // --- Shift Management ---
  Future<void> startShift(LatLng loc) async {
    final user = currentUser;
    if (user == null) return;
    await _firestore?.collection('shifts').add({
      'driverId': user.uid,
      'driverName': user.displayName ?? 'Driver',
      'startTime': FieldValue.serverTimestamp(),
      'status': ShiftStatus.active,
      'tasksCompleted': 0,
      'startLocation': GeoPoint(loc.latitude, loc.longitude),
    });
    await _firestore?.collection('users').doc(user.uid).update({'isActive': true});
  }

  Future<void> endShift(String id, LatLng loc) async {
    await _firestore?.collection('shifts').doc(id).update({
      'endTime': FieldValue.serverTimestamp(),
      'status': ShiftStatus.completed,
      'endLocation': GeoPoint(loc.latitude, loc.longitude),
    });
    await _firestore?.collection('users').doc(currentUser!.uid).update({'isActive': false});
  }

  Stream<ShiftModel?> currentShiftStream() {
    final uid = currentUser?.uid;
    if (uid == null) return Stream.value(null);
    return _firestore
            ?.collection('shifts')
            .where('driverId', isEqualTo: uid)
            .where('status', isEqualTo: ShiftStatus.active)
            .limit(1)
            .snapshots()
            .map((s) => s.docs.isEmpty ? null : ShiftModel.fromFirestore(s.docs.first)) ??
        Stream.value(null);
  }

  Stream<List<ShiftModel>> allShiftsStream() {
    return _firestore?.collection('shifts').orderBy('startTime', descending: true).snapshots().map((s) => s.docs.map((d) => ShiftModel.fromFirestore(d)).toList()) ?? Stream.value([]);
  }

  Future<void> incrementShiftTaskCount(String id) async {
    await _firestore?.collection('shifts').doc(id).update({'tasksCompleted': FieldValue.increment(1)});
  }

  // --- Admin Dashboard Streams ---
  Stream<List<AppUser>> usersStream() => _firestore?.collection('users').snapshots().map((s) => s.docs.map((d) => AppUser.fromFirestore(d)).toList()) ?? Stream.value([]);
  Stream<List<AppUser>> driversStream() => _firestore?.collection('users').where('role', isEqualTo: 'driver').snapshots().map((s) => s.docs.map((d) => AppUser.fromFirestore(d)).toList()) ?? Stream.value([]);
  Stream<List<GarbageReportModel>> allReportsStream() => _firestore?.collection('reports').orderBy('createdAt', descending: true).snapshots().map((s) => s.docs.map((d) => GarbageReportModel.fromFirestore(d)).toList()) ?? Stream.value([]);
  Stream<List<SpecialRequestModel>> allSpecialRequestsStream() => _firestore?.collection('special_requests').orderBy('createdAt', descending: true).snapshots().map((s) => s.docs.map((d) => SpecialRequestModel.fromFirestore(d)).toList()) ?? Stream.value([]);

  Future<void> assignDriverToReport({required String reportId, required String driverId}) async {
    await _firestore?.collection('reports').doc(reportId).update({
      'assignedDriverId': driverId,
      'status': ReportStatus.inProgress,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> updateReportStatus({required String reportId, required String status}) async {
    await _firestore?.collection('reports').doc(reportId).update({
      'status': status,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Stream<List<GarbageReportModel>> driverAssignedReportsStream() {
    final uid = currentUser?.uid;
    if (uid == null) return Stream.value([]);
    return _firestore
            ?.collection('reports')
            .where('assignedDriverId', isEqualTo: uid)
            .where('status', whereIn: [ReportStatus.pending, ReportStatus.inProgress])
            .snapshots()
            .map((s) => s.docs.map((d) => GarbageReportModel.fromFirestore(d)).toList()) ??
        Stream.value([]);
  }

  Future<void> completeDriverTask({required GarbageReportModel report}) async {
    await updateReportStatus(reportId: report.id, status: ReportStatus.resolved);
    final shift = await _firestore?.collection('shifts').where('driverId', isEqualTo: currentUser?.uid).where('status', isEqualTo: ShiftStatus.active).limit(1).get();
    if (shift != null && shift.docs.isNotEmpty) {
      await incrementShiftTaskCount(shift.docs.first.id);
    }
  }

  Future<void> notifyTaskCompleted({required String userId, required String reportId, String? adminId}) async {
    await _firestore?.collection('notifications').add({
      'userId': userId,
      'reportId': reportId,
      'type': 'task_completed',
      'title': 'Task completed',
      'body': 'Your garbage cleanup is complete!',
      'createdAt': FieldValue.serverTimestamp(),
    });
  }
}

class TruckLocation {
  const TruckLocation({required this.truckId, this.position, this.updatedAt, this.driverName});
  final String truckId;
  final LatLng? position;
  final DateTime? updatedAt;
  final String? driverName;
}

class GarbageReport {
  const GarbageReport({required this.id, required this.userId, this.location, this.category, this.status, this.createdAt, this.imagePath, this.description, this.feedback});
  final String id;
  final String userId;
  final LatLng? location;
  final String? category;
  final String? status;
  final DateTime? createdAt;
  final String? imagePath;
  final String? description;
  final Map<String, dynamic>? feedback;

  bool get hasFeedback => feedback != null;
  int? get rating => feedback?['rating'] as int?;
  String? get feedbackComment => feedback?['comment'] as String?;
}

class SpecialPickupRequest {
  const SpecialPickupRequest({required this.id, required this.userId, required this.pickupType, this.location, required this.description, this.status, this.createdAt, this.imagePath, this.feedback});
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
}

class _FirebaseNotConfiguredException implements Exception {}
