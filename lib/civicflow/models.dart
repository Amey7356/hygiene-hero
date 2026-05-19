import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:hive/hive.dart';

part 'models.g.dart';

class CivicRoles {
  static const citizen = 'citizen';
  static const admin = 'admin';
  static const driver = 'driver';
}

class CivicReportStatus {
  static const reported = 'reported';
  static const assigned = 'assigned';
  static const inProgress = 'in_progress';
  static const completed = 'completed';

  static String label(String status) {
    return switch (status) {
      reported => 'Reported',
      assigned => 'Assigned',
      inProgress => 'In progress',
      completed => 'Completed',
      _ => status,
    };
  }
}

@HiveType(typeId: 0)
class CivicUser {
  const CivicUser({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
    this.phone = '',
    this.isActive = true,
    this.points = 0,
    this.badge = 'Bronze',
    this.reportsCompleted = 0,
  });

  @HiveField(0)
  final String id;
  @HiveField(1)
  final String name;
  @HiveField(2)
  final String email;
  @HiveField(3)
  final String role;
  @HiveField(4)
  final String phone;
  @HiveField(5)
  final bool isActive;
  @HiveField(6)
  final int points;
  @HiveField(7)
  final String badge;
  @HiveField(8)
  final int reportsCompleted;

  factory CivicUser.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? <String, dynamic>{};
    return CivicUser(
      id: doc.id,
      name: data['name'] as String? ?? 'User',
      email: data['email'] as String? ?? '',
      role: data['role'] as String? ?? CivicRoles.citizen,
      phone: data['phone'] as String? ?? '',
      isActive: data['isActive'] as bool? ?? true,
      points: data['points'] as int? ?? 0,
      badge: data['badge'] as String? ?? 'Bronze',
      reportsCompleted: data['reportsCompleted'] as int? ?? 0,
    );
  }
}

@HiveType(typeId: 1)
class CivicReport {
  const CivicReport({
    required this.id,
    required this.citizenId,
    required this.citizenName,
    required this.status,
    required this.location,
    required this.createdAt,
    this.driverId,
    this.driverName,
    this.photoUrl,
    this.localPhotoPath,
    this.address,
    this.category,
    this.description,
    this.aiPriority = 'medium',
    this.aiRecommendation = '',
    this.updatedAt,
    this.completedAt,
    this.slaBreached = false,
  });

  @HiveField(0)
  final String id;
  @HiveField(1)
  final String citizenId;
  @HiveField(2)
  final String citizenName;
  @HiveField(3)
  final String status;
  @HiveField(4)
  final String? driverId;
  @HiveField(5)
  final String? driverName;
  @HiveField(6)
  final String? photoUrl;
  @HiveField(7)
  final String? localPhotoPath;
  @HiveField(8)
  final LatLng location;
  @HiveField(9)
  final String? address;
  @HiveField(10)
  final String? category;
  @HiveField(11)
  final String? description;
  @HiveField(12)
  final String aiPriority;
  @HiveField(13)
  final String aiRecommendation;
  @HiveField(14)
  final DateTime createdAt;
  @HiveField(15)
  final DateTime? updatedAt;
  @HiveField(16)
  final DateTime? completedAt;
  @HiveField(17)
  final bool slaBreached;

  factory CivicReport.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? <String, dynamic>{};
    final point = data['location'] as GeoPoint?;
    return CivicReport(
      id: doc.id,
      citizenId: data['citizenId'] as String? ?? '',
      citizenName: data['citizenName'] as String? ?? 'Citizen',
      status: data['status'] as String? ?? CivicReportStatus.reported,
      driverId: data['driverId'] as String?,
      driverName: data['driverName'] as String?,
      photoUrl: data['photoUrl'] as String?,
      localPhotoPath: data['localPhotoPath'] as String?,
      location: point == null
          ? const LatLng(16.7050, 74.2433)
          : LatLng(point.latitude, point.longitude),
      address: data['address'] as String?,
      category: data['category'] as String?,
      description: data['description'] as String?,
      aiPriority: data['aiPriority'] as String? ?? 'medium',
      aiRecommendation: data['aiRecommendation'] as String? ?? '',
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      updatedAt: (data['updatedAt'] as Timestamp?)?.toDate(),
      completedAt: (data['completedAt'] as Timestamp?)?.toDate(),
      slaBreached: data['slaBreached'] as bool? ?? false,
    );
  }
}

@HiveType(typeId: 2)
class CivicNotification {
  const CivicNotification({
    required this.id,
    required this.title,
    required this.body,
    required this.createdAt,
    this.reportId,
    this.read = false,
  });

  @HiveField(0)
  final String id;
  @HiveField(1)
  final String title;
  @HiveField(2)
  final String body;
  @HiveField(3)
  final String? reportId;
  @HiveField(4)
  final bool read;
  @HiveField(5)
  final DateTime createdAt;

  factory CivicNotification.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? <String, dynamic>{};
    return CivicNotification(
      id: doc.id,
      title: data['title'] as String? ?? 'Update',
      body: data['body'] as String? ?? '',
      reportId: data['reportId'] as String?,
      read: data['read'] as bool? ?? false,
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }
}
