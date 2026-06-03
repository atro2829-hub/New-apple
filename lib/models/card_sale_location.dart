import 'package:cloud_firestore/cloud_firestore.dart';

/// Represents a physical card sale location.
class CardSaleLocation {
  final String id;
  final String networkId;
  final String networkName;
  final String name;
  final String provinceId;
  final String provinceName;
  final String district;
  final String exactLocation;
  final String phone;
  final bool isActive;
  final DateTime createdAt;

  CardSaleLocation({
    required this.id,
    this.networkId = '',
    this.networkName = '',
    this.name = '',
    this.provinceId = '',
    this.provinceName = '',
    this.district = '',
    this.exactLocation = '',
    this.phone = '',
    this.isActive = true,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime(1970);

  /// Create from Firebase document map.
  factory CardSaleLocation.fromMap(Map<String, dynamic> map, {String? documentId}) {
    return CardSaleLocation(
      id: documentId ?? map['id'] as String? ?? '',
      networkId: map['networkId'] as String? ?? '',
      networkName: map['networkName'] as String? ?? '',
      name: map['name'] as String? ?? '',
      provinceId: map['provinceId'] as String? ?? '',
      provinceName: map['provinceName'] as String? ?? '',
      district: map['district'] as String? ?? '',
      exactLocation: map['exactLocation'] as String? ?? '',
      phone: map['phone'] as String? ?? '',
      isActive: map['isActive'] as bool? ?? true,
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
      'networkId': networkId,
      'networkName': networkName,
      'name': name,
      'provinceId': provinceId,
      'provinceName': provinceName,
      'district': district,
      'exactLocation': exactLocation,
      'phone': phone,
      'isActive': isActive,
      'createdAt': FieldValue.serverTimestamp(),
    };
  }

  /// Create a copy with optional field overrides.
  CardSaleLocation copyWith({
    String? id,
    String? networkId,
    String? networkName,
    String? name,
    String? provinceId,
    String? provinceName,
    String? district,
    String? exactLocation,
    String? phone,
    bool? isActive,
    DateTime? createdAt,
  }) {
    return CardSaleLocation(
      id: id ?? this.id,
      networkId: networkId ?? this.networkId,
      networkName: networkName ?? this.networkName,
      name: name ?? this.name,
      provinceId: provinceId ?? this.provinceId,
      provinceName: provinceName ?? this.provinceName,
      district: district ?? this.district,
      exactLocation: exactLocation ?? this.exactLocation,
      phone: phone ?? this.phone,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CardSaleLocation && runtimeType == other.runtimeType && id == other.id;

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() => 'CardSaleLocation(id: $id, name: $name, networkName: $networkName)';
}
