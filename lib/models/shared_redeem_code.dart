import 'package:cloud_firestore/cloud_firestore.dart';

/// Represents a shared redeemable code that multiple users can use.
class SharedRedeemCode {
  final String id;
  final String code;
  final double amount;
  final int maxRedemptions;
  final int currentRedemptions;
  final String description;
  final bool isActive;
  final DateTime createdAt;
  final String createdBy;
  final Map<String, dynamic> redeemedBy;

  SharedRedeemCode({
    required this.id,
    this.code = '',
    this.amount = 0.0,
    this.maxRedemptions = 1,
    this.currentRedemptions = 0,
    this.description = '',
    this.isActive = true,
    DateTime? createdAt,
    this.createdBy = '',
    this.redeemedBy = const {},
  }) : createdAt = createdAt ?? DateTime(1970);

  /// Create from Firebase document map.
  factory SharedRedeemCode.fromMap(Map<String, dynamic> map, {String? documentId}) {
    return SharedRedeemCode(
      id: documentId ?? map['id'] as String? ?? '',
      code: map['code'] as String? ?? '',
      amount: (map['amount'] as num?)?.toDouble() ?? 0.0,
      maxRedemptions: (map['maxRedemptions'] as num?)?.toInt() ?? 1,
      currentRedemptions: (map['currentRedemptions'] as num?)?.toInt() ?? 0,
      description: map['description'] as String? ?? '',
      isActive: map['isActive'] as bool? ?? true,
      createdAt: map['createdAt'] is Timestamp
          ? (map['createdAt'] as Timestamp).toDate()
          : map['createdAt'] is DateTime
              ? map['createdAt'] as DateTime
              : DateTime(1970),
      createdBy: map['createdBy'] as String? ?? '',
      redeemedBy: map['redeemedBy'] is Map
          ? Map<String, dynamic>.from(map['redeemedBy'] as Map)
          : const {},
    );
  }

  /// Convert to Firebase-compatible map.
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'code': code,
      'amount': amount,
      'maxRedemptions': maxRedemptions,
      'currentRedemptions': currentRedemptions,
      'description': description,
      'isActive': isActive,
      'createdAt': FieldValue.serverTimestamp(),
      'createdBy': createdBy,
      'redeemedBy': redeemedBy,
    };
  }

  /// Create a copy with optional field overrides.
  SharedRedeemCode copyWith({
    String? id,
    String? code,
    double? amount,
    int? maxRedemptions,
    int? currentRedemptions,
    String? description,
    bool? isActive,
    DateTime? createdAt,
    String? createdBy,
    Map<String, dynamic>? redeemedBy,
  }) {
    return SharedRedeemCode(
      id: id ?? this.id,
      code: code ?? this.code,
      amount: amount ?? this.amount,
      maxRedemptions: maxRedemptions ?? this.maxRedemptions,
      currentRedemptions: currentRedemptions ?? this.currentRedemptions,
      description: description ?? this.description,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt ?? this.createdAt,
      createdBy: createdBy ?? this.createdBy,
      redeemedBy: redeemedBy ?? this.redeemedBy,
    );
  }

  /// Whether the code can still be redeemed.
  bool get canRedeem => isActive && currentRedemptions < maxRedemptions;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SharedRedeemCode &&
          runtimeType == other.runtimeType &&
          id == other.id;

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() =>
      'SharedRedeemCode(id: $id, code: $code, amount: $amount, redemptions: $currentRedemptions/$maxRedemptions)';
}
