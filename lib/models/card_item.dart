import 'package:cloud_firestore/cloud_firestore.dart';

/// Represents a recharge/internet card item.
class CardItem {
  final String id;
  final String code;
  final double price;
  final String data;
  final String duration;
  final bool isUsed;
  final String usedBy;
  final DateTime? usedAt;
  final String tier;
  final String network;
  final DateTime createdAt;

  CardItem({
    required this.id,
    required this.code,
    this.price = 0.0,
    this.data = '',
    this.duration = '',
    this.isUsed = false,
    this.usedBy = '',
    this.usedAt,
    this.tier = '',
    this.network = '',
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime(1970);

  /// Create from Firebase document map.
  factory CardItem.fromMap(Map<String, dynamic> map, {String? documentId}) {
    return CardItem(
      id: documentId ?? map['id'] as String? ?? '',
      code: map['code'] as String? ?? '',
      price: (map['price'] as num?)?.toDouble() ?? 0.0,
      data: map['data'] as String? ?? '',
      duration: map['duration'] as String? ?? '',
      isUsed: map['isUsed'] as bool? ?? false,
      usedBy: map['usedBy'] as String? ?? '',
      usedAt: map['usedAt'] is Timestamp
          ? (map['usedAt'] as Timestamp).toDate()
          : map['usedAt'] is DateTime
              ? map['usedAt'] as DateTime
              : null,
      tier: map['tier'] as String? ?? '',
      network: map['network'] as String? ?? '',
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
      'code': code,
      'price': price,
      'data': data,
      'duration': duration,
      'isUsed': isUsed,
      'usedBy': usedBy,
      'usedAt': usedAt != null ? FieldValue.serverTimestamp() : null,
      'tier': tier,
      'network': network,
      'createdAt': FieldValue.serverTimestamp(),
    };
  }

  /// Create a copy with optional field overrides.
  CardItem copyWith({
    String? id,
    String? code,
    double? price,
    String? data,
    String? duration,
    bool? isUsed,
    String? usedBy,
    DateTime? usedAt,
    String? tier,
    String? network,
    DateTime? createdAt,
  }) {
    return CardItem(
      id: id ?? this.id,
      code: code ?? this.code,
      price: price ?? this.price,
      data: data ?? this.data,
      duration: duration ?? this.duration,
      isUsed: isUsed ?? this.isUsed,
      usedBy: usedBy ?? this.usedBy,
      usedAt: usedAt ?? this.usedAt,
      tier: tier ?? this.tier,
      network: network ?? this.network,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CardItem && runtimeType == other.runtimeType && id == other.id;

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() =>
      'CardItem(id: $id, code: $code, price: $price, tier: $tier, network: $network)';
}
