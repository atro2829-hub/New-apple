import 'package:cloud_firestore/cloud_firestore.dart';

/// Represents a network item (Wi-Fi hotspot / ISP network).
class NetworkItem {
  final String id;
  final String name;
  final String color;
  final String bgColor;
  final String emoji;
  final String ownerId;
  final String ownerName;
  final String ownerPhone;
  final String location;
  final String provinceId;
  final String provinceName;
  final String district;
  final String exactLocation;
  final String connectionIP;
  final String imageBase64;
  final String networkType;
  final String coverage;
  final String speed;
  final DateTime createdAt;

  NetworkItem({
    required this.id,
    required this.name,
    this.color = '#000000',
    this.bgColor = '#FFFFFF',
    this.emoji = '📶',
    this.ownerId = '',
    this.ownerName = '',
    this.ownerPhone = '',
    this.location = '',
    this.provinceId = '',
    this.provinceName = '',
    this.district = '',
    this.exactLocation = '',
    this.connectionIP = '',
    this.imageBase64 = '',
    this.networkType = '',
    this.coverage = '',
    this.speed = '',
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime(1970);

  /// Create from Firebase document map.
  factory NetworkItem.fromMap(Map<String, dynamic> map, {String? documentId}) {
    return NetworkItem(
      id: documentId ?? map['id'] as String? ?? '',
      name: map['name'] as String? ?? '',
      color: map['color'] as String? ?? '#000000',
      bgColor: map['bgColor'] as String? ?? '#FFFFFF',
      emoji: map['emoji'] as String? ?? '📶',
      ownerId: map['ownerId'] as String? ?? '',
      ownerName: map['ownerName'] as String? ?? '',
      ownerPhone: map['ownerPhone'] as String? ?? '',
      location: map['location'] as String? ?? '',
      provinceId: map['provinceId'] as String? ?? '',
      provinceName: map['provinceName'] as String? ?? '',
      district: map['district'] as String? ?? '',
      exactLocation: map['exactLocation'] as String? ?? '',
      connectionIP: map['connectionIP'] as String? ?? '',
      imageBase64: map['imageBase64'] as String? ?? '',
      networkType: map['networkType'] as String? ?? '',
      coverage: map['coverage'] as String? ?? '',
      speed: map['speed'] as String? ?? '',
      createdAt: map['createdAt'] is Timestamp
          ? (map['createdAt'] as Timestamp).toDate()
          : map['createdAt'] is DateTime
              ? map['createdAt'] as DateTime
              : DateTime(1970),
    );
  }

  /// Convert to Firebase-compatible map.
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'color': color,
      'bgColor': bgColor,
      'emoji': emoji,
      'ownerId': ownerId,
      'ownerName': ownerName,
      'ownerPhone': ownerPhone,
      'location': location,
      'provinceId': provinceId,
      'provinceName': provinceName,
      'district': district,
      'exactLocation': exactLocation,
      'connectionIP': connectionIP,
      'imageBase64': imageBase64,
      'networkType': networkType,
      'coverage': coverage,
      'speed': speed,
      'createdAt': FieldValue.serverTimestamp(),
    };
  }

  /// Create a copy with optional field overrides.
  NetworkItem copyWith({
    String? id,
    String? name,
    String? color,
    String? bgColor,
    String? emoji,
    String? ownerId,
    String? ownerName,
    String? ownerPhone,
    String? location,
    String? provinceId,
    String? provinceName,
    String? district,
    String? exactLocation,
    String? connectionIP,
    String? imageBase64,
    String? networkType,
    String? coverage,
    String? speed,
    DateTime? createdAt,
  }) {
    return NetworkItem(
      id: id ?? this.id,
      name: name ?? this.name,
      color: color ?? this.color,
      bgColor: bgColor ?? this.bgColor,
      emoji: emoji ?? this.emoji,
      ownerId: ownerId ?? this.ownerId,
      ownerName: ownerName ?? this.ownerName,
      ownerPhone: ownerPhone ?? this.ownerPhone,
      location: location ?? this.location,
      provinceId: provinceId ?? this.provinceId,
      provinceName: provinceName ?? this.provinceName,
      district: district ?? this.district,
      exactLocation: exactLocation ?? this.exactLocation,
      connectionIP: connectionIP ?? this.connectionIP,
      imageBase64: imageBase64 ?? this.imageBase64,
      networkType: networkType ?? this.networkType,
      coverage: coverage ?? this.coverage,
      speed: speed ?? this.speed,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is NetworkItem && runtimeType == other.runtimeType && id == other.id;

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() => 'NetworkItem(id: $id, name: $name)';
}
