import 'package:cloud_firestore/cloud_firestore.dart';

class ShiftStatus {
  static const String active = 'active';
  static const String inactive = 'inactive';
  static const String completed = 'completed';
}

class ShiftModel {
  const ShiftModel({
    required this.id,
    required this.driverId,
    required this.driverName,
    required this.startTime,
    this.endTime,
    required this.status,
    this.tasksCompleted = 0,
    this.startLocation,
    this.endLocation,
  });

  final String id;
  final String driverId;
  final String driverName;
  final DateTime startTime;
  final DateTime? endTime;
  final String status;
  final int tasksCompleted;
  final GeoPoint? startLocation;
  final GeoPoint? endLocation;

  factory ShiftModel.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? <String, dynamic>{};
    return ShiftModel(
      id: doc.id,
      driverId: data['driverId'] as String? ?? '',
      driverName: data['driverName'] as String? ?? 'Driver',
      startTime: (data['startTime'] as Timestamp).toDate(),
      endTime: (data['endTime'] as Timestamp?)?.toDate(),
      status: data['status'] as String? ?? ShiftStatus.inactive,
      tasksCompleted: data['tasksCompleted'] as int? ?? 0,
      startLocation: data['startLocation'] as GeoPoint?,
      endLocation: data['endLocation'] as GeoPoint?,
    );
  }

  Map<String, dynamic> toFirestore() {
    return <String, dynamic>{
      'driverId': driverId,
      'driverName': driverName,
      'startTime': Timestamp.fromDate(startTime),
      'endTime': endTime != null ? Timestamp.fromDate(endTime!) : null,
      'status': status,
      'tasksCompleted': tasksCompleted,
      'startLocation': startLocation,
      'endLocation': endLocation,
    }..removeWhere((key, value) => value == null);
  }
}
