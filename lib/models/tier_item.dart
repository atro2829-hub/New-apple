import 'package:cloud_firestore/cloud_firestore.dart';

/// Represents a pricing tier for a network.
class TierItem {
  final String id;
  final String tier;
  final double price;
  final String data;
  final String duration;
  final String icon;
  final DateTime createdAt;
  final String? networkId;

  TierItem({
    required this.id,
    required this.tier,
    this.price = 0.0,
    this.data = '',
    this.duration = '',
    this.icon = '',
    DateTime? createdAt,
    this.networkId,
  }) : createdAt = createdAt ?? DateTime(1970);

  /// Create from Firebase document map.
  factory TierItem.fromMap(Map<String, dynamic> map, {String? documentId}) {
    return TierItem(
      id: documentId ?? map['id'] as String? ?? '',
      tier: map['tier'] as String? ?? '',
      price: (map['price'] as num?)?.toDouble() ?? 0.0,
      data: map['data'] as String? ?? '',
      duration: map['duration'] as String? ?? '',
      icon: map['icon'] as String? ?? '',
      createdAt: map['createdAt'] is Timestamp
          ? (map['createdAt'] as Timestamp).toDate()
          : map['createdAt'] is DateTime
              ? map['createdAt'] as DateTime
              : DateTime(1970),
      networkId: map['networkId'] as String?,
    );
  }

  /// Convert to Firebase-compatible map.
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'tier': tier,
      'price': price,
      'data': data,
      'duration': duration,
      'icon': icon,
      'createdAt': FieldValue.serverTimestamp(),
      'networkId': networkId,
    };
  }

  /// Create a copy with optional field overrides.
  TierItem copyWith({
    String? id,
    String? tier,
    double? price,
    String? data,
    String? duration,
    String? icon,
    DateTime? createdAt,
    String? networkId,
  }) {
    return TierItem(
      id: id ?? this.id,
      tier: tier ?? this.tier,
      price: price ?? this.price,
      data: data ?? this.data,
      duration: duration ?? this.duration,
      icon: icon ?? this.icon,
      createdAt: createdAt ?? this.createdAt,
      networkId: networkId ?? this.networkId,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is TierItem && runtimeType == other.runtimeType && id == other.id;

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() => 'TierItem(id: $id, tier: $tier, price: $price)';
}
