import 'package:cloud_firestore/cloud_firestore.dart';

/// Starlink order status.
enum StarlinkOrderStatus {
  pending,
  confirmed,
  shipped,
  delivered,
  cancelled;

  static StarlinkOrderStatus fromString(String value) {
    switch (value.toLowerCase()) {
      case 'confirmed':
        return StarlinkOrderStatus.confirmed;
      case 'shipped':
        return StarlinkOrderStatus.shipped;
      case 'delivered':
        return StarlinkOrderStatus.delivered;
      case 'cancelled':
        return StarlinkOrderStatus.cancelled;
      case 'pending':
      default:
        return StarlinkOrderStatus.pending;
    }
  }

  String toMap() => name;
}

/// Represents a Starlink product order.
class StarlinkOrder {
  final String id;
  final String userId;
  final String userName;
  final String userEmail;
  final String userPhone;
  final String productId;
  final String productName;
  final double priceUSD;
  final StarlinkOrderStatus status;
  final DateTime createdAt;
  final String notes;

  StarlinkOrder({
    required this.id,
    this.userId = '',
    this.userName = '',
    this.userEmail = '',
    this.userPhone = '',
    this.productId = '',
    this.productName = '',
    this.priceUSD = 0.0,
    this.status = StarlinkOrderStatus.pending,
    DateTime? createdAt,
    this.notes = '',
  }) : createdAt = createdAt ?? DateTime(1970);

  /// Create from Firebase document map.
  factory StarlinkOrder.fromMap(Map<String, dynamic> map, {String? documentId}) {
    return StarlinkOrder(
      id: documentId ?? map['id'] as String? ?? '',
      userId: map['userId'] as String? ?? '',
      userName: map['userName'] as String? ?? '',
      userEmail: map['userEmail'] as String? ?? '',
      userPhone: map['userPhone'] as String? ?? '',
      productId: map['productId'] as String? ?? '',
      productName: map['productName'] as String? ?? '',
      priceUSD: (map['priceUSD'] as num?)?.toDouble() ?? 0.0,
      status: map['status'] is String
          ? StarlinkOrderStatus.fromString(map['status'] as String)
          : StarlinkOrderStatus.pending,
      createdAt: map['createdAt'] is Timestamp
          ? (map['createdAt'] as Timestamp).toDate()
          : map['createdAt'] is DateTime
              ? map['createdAt'] as DateTime
              : DateTime(1970),
      notes: map['notes'] as String? ?? '',
    );
  }

  /// Convert to Firebase-compatible map.
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'userId': userId,
      'userName': userName,
      'userEmail': userEmail,
      'userPhone': userPhone,
      'productId': productId,
      'productName': productName,
      'priceUSD': priceUSD,
      'status': status.toMap(),
      'createdAt': FieldValue.serverTimestamp(),
      'notes': notes,
    };
  }

  /// Create a copy with optional field overrides.
  StarlinkOrder copyWith({
    String? id,
    String? userId,
    String? userName,
    String? userEmail,
    String? userPhone,
    String? productId,
    String? productName,
    double? priceUSD,
    StarlinkOrderStatus? status,
    DateTime? createdAt,
    String? notes,
  }) {
    return StarlinkOrder(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      userName: userName ?? this.userName,
      userEmail: userEmail ?? this.userEmail,
      userPhone: userPhone ?? this.userPhone,
      productId: productId ?? this.productId,
      productName: productName ?? this.productName,
      priceUSD: priceUSD ?? this.priceUSD,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
      notes: notes ?? this.notes,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is StarlinkOrder && runtimeType == other.runtimeType && id == other.id;

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() =>
      'StarlinkOrder(id: $id, productName: $productName, status: $status)';
}
