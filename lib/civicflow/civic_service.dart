import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:connectivity_plus/connectivity_plus.dart';

import '../firebase_options.dart';
import 'models.dart';

class CivicService {
  CivicService._();

  static final CivicService instance = CivicService._();

  FirebaseAuth get _auth => FirebaseAuth.instance;
  FirebaseFirestore get _db => FirebaseFirestore.instance;
  FirebaseStorage get _storage => FirebaseStorage.instance;

  User? get currentUser => _auth.currentUser;

  Future<void> initialize() async {
    if (Firebase.apps.isNotEmpty) return;
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    _initializeOfflineSync();
  }

  void _initializeOfflineSync() {
    Connectivity().onConnectivityChanged.listen((results) {
      if (results.contains(ConnectivityResult.mobile) ||
          results.contains(ConnectivityResult.wifi)) {
        _syncOfflineQueue();
        _syncPendingOperations();
      }
    });
  }

  Future<void> _syncOfflineQueue() async {
    final box = Hive.box('offline_queue');
    if (box.isEmpty) return;

    debugPrint('Syncing ${box.length} offline reports...');
    final keys = List.from(box.keys);
    for (final key in keys) {
      final report = box.get(key) as CivicReport;
      try {
        await _db.collection('reports').doc(report.id).set({
          'citizenId': report.citizenId,
          'citizenName': report.citizenName,
          'driverId': null,
          'driverName': null,
          'photoUrl': report.photoUrl,
          'location': GeoPoint(
            report.location.latitude,
            report.location.longitude,
          ),
          'address': report.address,
          'category': report.category,
          'description': report.description,
          'status': CivicReportStatus.reported,
          'aiPriority': report.aiPriority,
          'aiRecommendation': report.aiRecommendation,
          'createdAt': report.createdAt,
          'updatedAt': FieldValue.serverTimestamp(),
        });
        await box.delete(key);
        debugPrint('Synced report ${report.id}');
      } catch (e) {
        debugPrint('Failed to sync report ${report.id}: $e');
      }
    }
  }

  Future<void> _syncPendingOperations() async {
    final box = Hive.box('pending_operations');
    if (box.isEmpty) return;

    debugPrint('Syncing ${box.length} pending operations...');
    final keys = List.from(box.keys);
    for (final key in keys) {
      final op = box.get(key) as Map;
      try {
        final type = op['type'];
        final reportId = op['reportId'];

        if (type == 'start') {
          await _db.collection('reports').doc(reportId).update({
            'status': CivicReportStatus.inProgress,
            'updatedAt': FieldValue.serverTimestamp(),
          });
        } else if (type == 'complete') {
          final proofPath = op['proofPath'];
          String? proofUrl;
          if (proofPath != null) {
            proofUrl = await _uploadReportPhoto('${reportId}_proof', proofPath);
          }
          await _db.collection('reports').doc(reportId).update({
            'status': CivicReportStatus.completed,
            'proofPhotoUrl': proofUrl,
            'completedAt': FieldValue.serverTimestamp(),
            'updatedAt': FieldValue.serverTimestamp(),
          });
        }
        await box.delete(key);
      } catch (e) {
        debugPrint('Failed to sync operation: $e');
      }
    }
  }

  Stream<User?> authStateChanges() => _auth.idTokenChanges();

  Future<void> signOut() => _auth.signOut();

  Future<CivicUser?> currentProfile() async {
    final uid = currentUser?.uid;
    if (uid == null) return null;
    final doc = await _db.collection('users').doc(uid).get();
    if (!doc.exists) {
      await _ensureCurrentUserProfile();
      final createdDoc = await _db.collection('users').doc(uid).get();
      return createdDoc.exists ? CivicUser.fromDoc(createdDoc) : null;
    }
    return CivicUser.fromDoc(doc);
  }

  Stream<CivicUser?> profileStream() {
    final uid = currentUser?.uid;
    if (uid == null) return Stream.value(null);
    return _db
        .collection('users')
        .doc(uid)
        .snapshots()
        .map((doc) => doc.exists ? CivicUser.fromDoc(doc) : null);
  }

  Future<void> registerFcmToken(String token) async {
    final uid = currentUser?.uid;
    if (uid == null) return;
    await _db.collection('users').doc(uid).set({
      'fcmToken': token,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<void> login({required String email, required String password}) async {
    final credential = await _auth.signInWithEmailAndPassword(
      email: email,
      password: password,
    );
    final user = credential.user;
    if (user == null) return;

    final profile = await _db.collection('users').doc(user.uid).get();
    if (!profile.exists) {
      await _ensureCurrentUserProfile(emailFallback: email);
    }
  }

  Future<void> _ensureCurrentUserProfile({String? emailFallback}) async {
    final user = currentUser;
    if (user == null) return;
    await _db.collection('users').doc(user.uid).set({
      'name': user.displayName ?? user.email?.split('@').first ?? 'Citizen',
      'email': user.email ?? emailFallback ?? '',
      'phone': '',
      'role': CivicRoles.citizen,
      'isActive': true,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<void> register({
    required String name,
    required String email,
    required String password,
    required String role,
    String phone = '',
  }) async {
    final credential = await _auth.createUserWithEmailAndPassword(
      email: email,
      password: password,
    );
    await credential.user?.updateDisplayName(name);
    await _db.collection('users').doc(credential.user!.uid).set({
      'name': name,
      'email': email,
      'phone': phone,
      'role': role,
      'isActive': true,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<LatLng> captureCurrentLocation() async {
    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      throw Exception('Please enable location services.');
    }

    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever) {
      throw Exception('Location permission is required to submit a report.');
    }

    final position = await Geolocator.getCurrentPosition(
      desiredAccuracy: LocationAccuracy.high,
    );
    return LatLng(position.latitude, position.longitude);
  }

  Future<String> addressFor(LatLng location) async {
    try {
      final placemarks = await placemarkFromCoordinates(
        location.latitude,
        location.longitude,
      );
      if (placemarks.isEmpty) {
        return _coordinateLabel(location);
      }
      final p = placemarks.first;
      final parts =
          [p.name, p.street, p.subLocality, p.locality, p.administrativeArea]
              .where((value) => value != null && value.trim().isNotEmpty)
              .cast<String>();
      return parts.take(4).join(', ');
    } catch (_) {
      return _coordinateLabel(location);
    }
  }

  String _coordinateLabel(LatLng location) {
    return '${location.latitude.toStringAsFixed(5)}, ${location.longitude.toStringAsFixed(5)}';
  }

  Future<void> submitCitizenReport({
    required String photoPath,
    required LatLng location,
    required String address,
    required String category,
    required String description,
  }) async {
    final user = currentUser;
    if (user == null) throw Exception('Please login first.');

    final reportId = _db.collection('reports').doc().id;
    final triage = _triage(category: category, description: description);

    final connectivity = await Connectivity().checkConnectivity();
    final isOnline =
        connectivity.contains(ConnectivityResult.mobile) ||
        connectivity.contains(ConnectivityResult.wifi);

    if (isOnline) {
      final photoUrl = await _uploadReportPhoto(reportId, photoPath);
      await _db.collection('reports').doc(reportId).set({
        'citizenId': user.uid,
        'citizenName': user.displayName ?? user.email ?? 'Citizen',
        'driverId': null,
        'driverName': null,
        'photoUrl': photoUrl,
        'localPhotoPath': photoUrl == null ? photoPath : null,
        'location': GeoPoint(location.latitude, location.longitude),
        'address': address,
        'category': category,
        'description': description,
        'status': CivicReportStatus.reported,
        'aiPriority': triage.priority,
        'aiRecommendation': triage.recommendation,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } else {
      final report = CivicReport(
        id: reportId,
        citizenId: user.uid,
        citizenName: user.displayName ?? user.email ?? 'Citizen',
        status: CivicReportStatus.reported,
        location: location,
        address: address,
        category: category,
        description: description,
        aiPriority: triage.priority,
        aiRecommendation: triage.recommendation,
        createdAt: DateTime.now(),
        localPhotoPath: photoPath,
      );
      await Hive.box('offline_queue').add(report);
    }

    await _createNotification(
      userId: user.uid,
      reportId: reportId,
      title: 'Report submitted',
      body: isOnline
          ? 'Your garbage report was sent successfully.'
          : 'You are offline. Report queued for sync.',
    );
    await _notifyRole(
      role: CivicRoles.admin,
      reportId: reportId,
      title: 'New citizen report',
      body:
          '${user.displayName ?? user.email ?? 'A citizen'} submitted a $category report.',
    );
    await _notifyRole(
      role: CivicRoles.driver,
      reportId: reportId,
      title: 'New cleanup request',
      body: 'A new $category report is waiting for assignment.',
    );
  }

  Future<String?> _uploadReportPhoto(String reportId, String path) async {
    try {
      final file = File(path);
      if (!await file.exists()) return null;
      final ref = _storage.ref('report_photos/$reportId.jpg');
      await ref.putFile(file);
      return ref.getDownloadURL();
    } catch (error) {
      debugPrint('Photo upload failed: $error');
      return null;
    }
  }

  _Triage _triage({required String category, required String description}) {
    final text = '$category $description'.toLowerCase();
    final critical = ['medical', 'hospital', 'school', 'sewage', 'dead animal'];
    final high = ['smell', 'overflow', 'blocked', 'mosquito', 'urgent'];
    if (critical.any(text.contains)) {
      return const _Triage(
        priority: 'critical',
        recommendation:
            'Assign immediately and request completion proof from driver.',
      );
    }
    if (high.any(text.contains)) {
      return const _Triage(
        priority: 'high',
        recommendation: 'Assign to nearest driver within the current shift.',
      );
    }
    return const _Triage(
      priority: 'medium',
      recommendation: 'Queue for regular pickup and monitor status.',
    );
  }

  Stream<List<CivicReport>> citizenReports({DocumentSnapshot? startAfter}) {
    final uid = currentUser?.uid;
    if (uid == null) return Stream.value([]);
    final query = _db.collection('reports').where('citizenId', isEqualTo: uid);

    return query.snapshots().map(_reportsFromSnapshot);
  }

  Stream<List<CivicReport>> allReports({DocumentSnapshot? startAfter}) {
    return _db.collection('reports').snapshots().map(_reportsFromSnapshot);
  }

  Stream<List<CivicReport>> driverReports({DocumentSnapshot? startAfter}) {
    final uid = currentUser?.uid;
    if (uid == null) return Stream.value([]);

    final box = Hive.box('task_cache');

    return _db.collection('reports').snapshots().map((snapshot) {
      final reports = _reportsFromSnapshot(snapshot)
          .where(
            (report) =>
                report.driverId == uid ||
                (report.driverId == null &&
                    report.status == CivicReportStatus.reported),
          )
          .toList();
      if (startAfter == null) {
        box.put('driver_reports', reports);
      }
      return reports;
    });
  }

  Future<void> checkIn() async {
    final uid = currentUser?.uid;
    if (uid == null) return;
    await _db.collection('driver_attendance').add({
      'driverId': uid,
      'driverName': currentUser?.displayName ?? 'Driver',
      'checkInAt': FieldValue.serverTimestamp(),
      'status': 'active',
    });
  }

  Future<void> checkOut(String attendanceId) async {
    await _db.collection('driver_attendance').doc(attendanceId).set({
      'checkOutAt': FieldValue.serverTimestamp(),
      'status': 'completed',
    }, SetOptions(merge: true));
  }

  Stream<List<Map<String, dynamic>>> attendanceHistory() {
    final uid = currentUser?.uid;
    if (uid == null) return Stream.value([]);
    return _db
        .collection('driver_attendance')
        .where('driverId', isEqualTo: uid)
        .orderBy('checkInAt', descending: true)
        .snapshots()
        .map((s) => s.docs.map((d) => {'id': d.id, ...d.data()}).toList());
  }

  List<CivicReport> _reportsFromSnapshot(
    QuerySnapshot<Map<String, dynamic>> snapshot,
  ) {
    final reports = snapshot.docs.map(CivicReport.fromDoc).toList();
    reports.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return reports;
  }

  Stream<List<CivicUser>> drivers() {
    return _db
        .collection('users')
        .where('role', isEqualTo: CivicRoles.driver)
        .snapshots()
        .map((snapshot) => snapshot.docs.map(CivicUser.fromDoc).toList());
  }

  Future<void> assignDriver({
    required CivicReport report,
    required CivicUser driver,
  }) async {
    await _db.collection('reports').doc(report.id).set({
      'driverId': driver.id,
      'driverName': driver.name,
      'status': CivicReportStatus.assigned,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));

    await _createNotification(
      userId: driver.id,
      reportId: report.id,
      title: 'New cleanup task',
      body:
          'Admin assigned you a ${report.category ?? 'garbage'} cleanup task.',
    );
    await _createNotification(
      userId: report.citizenId,
      reportId: report.id,
      title: 'Driver assigned',
      body: '${driver.name} has been assigned to clean your reported location.',
    );
  }

  Future<void> escalateReport(CivicReport report) async {
    await _db.collection('reports').doc(report.id).set({
      'aiPriority': 'critical',
      'escalatedAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));

    final admins = await _db
        .collection('users')
        .where('role', isEqualTo: CivicRoles.admin)
        .get();
    for (final doc in admins.docs) {
      await _createNotification(
        userId: doc.id,
        reportId: report.id,
        title: 'Report Escalated',
        body:
            'A report has been escalated by the citizen and marked as CRITICAL.',
      );
    }
  }

  Future<void> startDriverTask(CivicReport report) async {
    final connectivity = await Connectivity().checkConnectivity();
    final isOnline =
        connectivity.contains(ConnectivityResult.mobile) ||
        connectivity.contains(ConnectivityResult.wifi);
    final user = currentUser;
    final driverName = user?.displayName ?? user?.email ?? 'Driver';

    if (isOnline) {
      await _db.collection('reports').doc(report.id).set({
        if (user != null && report.driverId == null) 'driverId': user.uid,
        if (user != null && report.driverName == null) 'driverName': driverName,
        'status': CivicReportStatus.inProgress,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } else {
      await Hive.box('pending_operations').add({
        'type': 'start',
        'reportId': report.id,
        'timestamp': DateTime.now().toIso8601String(),
      });
    }

    await _createNotification(
      userId: report.citizenId,
      reportId: report.id,
      title: 'Cleanup started',
      body: '${report.driverName ?? driverName} started work on your report.',
    );
  }

  Future<void> completeDriverTask(
    CivicReport report, {
    String? proofPath,
  }) async {
    final connectivity = await Connectivity().checkConnectivity();
    final isOnline =
        connectivity.contains(ConnectivityResult.mobile) ||
        connectivity.contains(ConnectivityResult.wifi);

    if (isOnline) {
      String? proofUrl;
      if (proofPath != null) {
        proofUrl = await _uploadReportPhoto('${report.id}_proof', proofPath);
      }

      await _db.collection('reports').doc(report.id).set({
        'status': CivicReportStatus.completed,
        'proofPhotoUrl': proofUrl,
        'completedAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } else {
      await Hive.box('pending_operations').add({
        'type': 'complete',
        'reportId': report.id,
        'proofPath': proofPath,
        'timestamp': DateTime.now().toIso8601String(),
      });
    }

    await _createNotification(
      userId: report.citizenId,
      reportId: report.id,
      title: 'Garbage cleaned',
      body: 'Your reported location has been marked as cleaned.',
    );
  }

  Future<CivicReport?> getReport(String id) async {
    final doc = await _db.collection('reports').doc(id).get();
    if (!doc.exists) return null;
    return CivicReport.fromDoc(doc);
  }

  Stream<List<CivicNotification>> notifications() {
    final uid = currentUser?.uid;
    if (uid == null) return Stream.value([]);
    return _db
        .collection('notifications')
        .where('userId', isEqualTo: uid)
        .snapshots()
        .map((snapshot) {
          final items = snapshot.docs.map(CivicNotification.fromDoc).toList();
          items.sort((a, b) => b.createdAt.compareTo(a.createdAt));
          return items;
        });
  }

  Future<void> markNotificationRead(String id) {
    return _db.collection('notifications').doc(id).set({
      'read': true,
      'readAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<void> markAllNotificationsRead() async {
    final uid = currentUser?.uid;
    if (uid == null) return;

    final unread = await _db
        .collection('notifications')
        .where('userId', isEqualTo: uid)
        .where('read', isEqualTo: false)
        .get();

    if (unread.docs.isEmpty) return;

    final batch = _db.batch();
    for (final doc in unread.docs) {
      batch.set(doc.reference, {
        'read': true,
        'readAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    }
    await batch.commit();
  }

  Future<void> _createNotification({
    required String userId,
    required String reportId,
    required String title,
    required String body,
  }) {
    return _db.collection('notifications').add({
      'userId': userId,
      'reportId': reportId,
      'title': title,
      'body': body,
      'read': false,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> _notifyRole({
    required String role,
    required String reportId,
    required String title,
    required String body,
  }) async {
    final users = await _db
        .collection('users')
        .where('role', isEqualTo: role)
        .get();
    for (final user in users.docs) {
      await _createNotification(
        userId: user.id,
        reportId: reportId,
        title: title,
        body: body,
      );
    }
  }
}

class _Triage {
  const _Triage({required this.priority, required this.recommendation});

  final String priority;
  final String recommendation;
}
