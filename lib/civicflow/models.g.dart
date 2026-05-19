// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'models.dart';

// **************************************************************************
// TypeAdapterGenerator
// **************************************************************************

class CivicUserAdapter extends TypeAdapter<CivicUser> {
  @override
  final int typeId = 0;

  @override
  CivicUser read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return CivicUser(
      id: fields[0] as String,
      name: fields[1] as String,
      email: fields[2] as String,
      role: fields[3] as String,
      phone: fields[4] as String,
      isActive: fields[5] as bool,
      points: fields[6] as int,
      badge: fields[7] as String,
      reportsCompleted: fields[8] as int,
    );
  }

  @override
  void write(BinaryWriter writer, CivicUser obj) {
    writer
      ..writeByte(9)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.name)
      ..writeByte(2)
      ..write(obj.email)
      ..writeByte(3)
      ..write(obj.role)
      ..writeByte(4)
      ..write(obj.phone)
      ..writeByte(5)
      ..write(obj.isActive)
      ..writeByte(6)
      ..write(obj.points)
      ..writeByte(7)
      ..write(obj.badge)
      ..writeByte(8)
      ..write(obj.reportsCompleted);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CivicUserAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}

class CivicReportAdapter extends TypeAdapter<CivicReport> {
  @override
  final int typeId = 1;

  @override
  CivicReport read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return CivicReport(
      id: fields[0] as String,
      citizenId: fields[1] as String,
      citizenName: fields[2] as String,
      status: fields[3] as String,
      location: fields[8] as LatLng,
      createdAt: fields[14] as DateTime,
      driverId: fields[4] as String?,
      driverName: fields[5] as String?,
      photoUrl: fields[6] as String?,
      localPhotoPath: fields[7] as String?,
      address: fields[9] as String?,
      category: fields[10] as String?,
      description: fields[11] as String?,
      aiPriority: fields[12] as String,
      aiRecommendation: fields[13] as String,
      updatedAt: fields[15] as DateTime?,
      completedAt: fields[16] as DateTime?,
      slaBreached: fields[17] as bool,
    );
  }

  @override
  void write(BinaryWriter writer, CivicReport obj) {
    writer
      ..writeByte(18)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.citizenId)
      ..writeByte(2)
      ..write(obj.citizenName)
      ..writeByte(3)
      ..write(obj.status)
      ..writeByte(4)
      ..write(obj.driverId)
      ..writeByte(5)
      ..write(obj.driverName)
      ..writeByte(6)
      ..write(obj.photoUrl)
      ..writeByte(7)
      ..write(obj.localPhotoPath)
      ..writeByte(8)
      ..write(obj.location)
      ..writeByte(9)
      ..write(obj.address)
      ..writeByte(10)
      ..write(obj.category)
      ..writeByte(11)
      ..write(obj.description)
      ..writeByte(12)
      ..write(obj.aiPriority)
      ..writeByte(13)
      ..write(obj.aiRecommendation)
      ..writeByte(14)
      ..write(obj.createdAt)
      ..writeByte(15)
      ..write(obj.updatedAt)
      ..writeByte(16)
      ..write(obj.completedAt)
      ..writeByte(17)
      ..write(obj.slaBreached);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CivicReportAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}

class CivicNotificationAdapter extends TypeAdapter<CivicNotification> {
  @override
  final int typeId = 2;

  @override
  CivicNotification read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return CivicNotification(
      id: fields[0] as String,
      title: fields[1] as String,
      body: fields[2] as String,
      createdAt: fields[5] as DateTime,
      reportId: fields[3] as String?,
      read: fields[4] as bool,
    );
  }

  @override
  void write(BinaryWriter writer, CivicNotification obj) {
    writer
      ..writeByte(6)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.title)
      ..writeByte(2)
      ..write(obj.body)
      ..writeByte(3)
      ..write(obj.reportId)
      ..writeByte(4)
      ..write(obj.read)
      ..writeByte(5)
      ..write(obj.createdAt);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CivicNotificationAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}
