import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

class ReportStatus {
  static const String pending = 'pending';
  static const String inProgress = 'in_progress';
  static const String resolved = 'resolved';
}

class GarbageReportModel {
  const GarbageReportModel({
    required this.id,
    required this.userId,
    this.assignedDriverId,
    this.location,
    this.category,
    this.description,
    this.status,
    this.createdAt,
    this.updatedAt,
    this.completedAt,
    this.imagePath,
    this.feedback,
  });

  final String id;
  final String userId;
  final String? assignedDriverId;
  final LatLng? location;
  final String? category;
  final String? description;
  final String? status;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final DateTime? completedAt;
  final String? imagePath;
  final Map<String, dynamic>? feedback;

  factory GarbageReportModel.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data() ?? <String, dynamic>{};
    final geoPoint = data['location'] as GeoPoint?;
    return GarbageReportModel(
      id: doc.id,
      userId: data['userId'] as String? ?? '',
      assignedDriverId: data['assignedDriverId'] as String?,
      location: geoPoint != null
          ? LatLng(geoPoint.latitude, geoPoint.longitude)
          : null,
      category: data['category'] as String?,
      description: data['description'] as String?,
      status: data['status'] as String? ?? ReportStatus.pending,
      createdAt: (data['createdAt'] as Timestamp?)?.toDate(),
      updatedAt: (data['updatedAt'] as Timestamp?)?.toDate(),
      completedAt: (data['completedAt'] as Timestamp?)?.toDate(),
      imagePath: data['imagePath'] as String?,
      feedback: data['feedback'] as Map<String, dynamic>?,
    );
  }

  Map<String, dynamic> toFirestore() {
    return <String, dynamic>{
      'userId': userId,
      'assignedDriverId': assignedDriverId,
      'location': location != null
          ? GeoPoint(location!.latitude, location!.longitude)
          : null,
      'category': category,
      'description': description,
      'status': status ?? ReportStatus.pending,
      'createdAt': createdAt != null ? Timestamp.fromDate(createdAt!) : null,
      'updatedAt': updatedAt != null ? Timestamp.fromDate(updatedAt!) : null,
      'completedAt':
          completedAt != null ? Timestamp.fromDate(completedAt!) : null,
      'imagePath': imagePath,
      'feedback': feedback,
    }..removeWhere((key, value) => value == null);
  }
}

class SpecialRequestModel {
  const SpecialRequestModel({
    required this.id,
    required this.userId,
    required this.type,
    this.assignedDriverId,
    this.location,
    required this.description,
    this.status,
    this.createdAt,
    this.updatedAt,
    this.completedAt,
    this.imagePath,
    this.feedback,
  });

  final String id;
  final String userId;
  final String type;
  final String? assignedDriverId;
  final LatLng? location;
  final String description;
  final String? status;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final DateTime? completedAt;
  final String? imagePath;
  final Map<String, dynamic>? feedback;

  factory SpecialRequestModel.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data() ?? <String, dynamic>{};
    final geoPoint = data['location'] as GeoPoint?;
    return SpecialRequestModel(
      id: doc.id,
      userId: data['userId'] as String? ?? '',
      type: data['type'] as String? ?? data['pickupType'] as String? ?? '',
      assignedDriverId: data['assignedDriverId'] as String?,
      location: geoPoint != null
          ? LatLng(geoPoint.latitude, geoPoint.longitude)
          : null,
      description: data['description'] as String? ?? '',
      status: data['status'] as String? ?? ReportStatus.pending,
      createdAt: (data['createdAt'] as Timestamp?)?.toDate(),
      updatedAt: (data['updatedAt'] as Timestamp?)?.toDate(),
      completedAt: (data['completedAt'] as Timestamp?)?.toDate(),
      imagePath: data['imagePath'] as String?,
      feedback: data['feedback'] as Map<String, dynamic>?,
    );
  }

  Map<String, dynamic> toFirestore() {
    return <String, dynamic>{
      'userId': userId,
      'type': type,
      'assignedDriverId': assignedDriverId,
      'location': location != null
          ? GeoPoint(location!.latitude, location!.longitude)
          : null,
      'description': description,
      'status': status ?? ReportStatus.pending,
      'createdAt': createdAt != null ? Timestamp.fromDate(createdAt!) : null,
      'updatedAt': updatedAt != null ? Timestamp.fromDate(updatedAt!) : null,
      'completedAt':
          completedAt != null ? Timestamp.fromDate(completedAt!) : null,
      'imagePath': imagePath,
      'feedback': feedback,
    }..removeWhere((key, value) => value == null);
  }
}


