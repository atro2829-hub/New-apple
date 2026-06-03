import 'package:cloud_firestore/cloud_firestore.dart';

/// Represents a redeemable credit code.
class RedeemCode {
  final String id;
  final String code;
  final double amount;
  final bool isUsed;
  final String usedBy;
  final String usedByName;
  final DateTime? usedAt;
  final DateTime createdAt;
  final String createdBy;

  RedeemCode({
    required this.id,
    this.code = '',
    this.amount = 0.0,
    this.isUsed = false,
    this.usedBy = '',
    this.usedByName = '',
    this.usedAt,
    DateTime? createdAt,
    this.createdBy = '',
  }) : createdAt = createdAt ?? DateTime(1970);

  /// Create from Firebase document map.
  factory RedeemCode.fromMap(Map<String, dynamic> map, {String? documentId}) {
    return RedeemCode(
      id: documentId ?? map['id'] as String? ?? '',
      code: map['code'] as String? ?? '',
      amount: (map['amount'] as num?)?.toDouble() ?? 0.0,
      isUsed: map['isUsed'] as bool? ?? false,
      usedBy: map['usedBy'] as String? ?? '',
      usedByName: map['usedByName'] as String? ?? '',
      usedAt: map['usedAt'] is Timestamp
          ? (map['usedAt'] as Timestamp).toDate()
          : map['usedAt'] is DateTime
              ? map['usedAt'] as DateTime
              : null,
      createdAt: map['createdAt'] is Timestamp
          ? (map['createdAt'] as Timestamp).toDate()
          : map['createdAt'] is DateTime
              ? map['createdAt'] as DateTime
              : DateTime(1970),
      createdBy: map['createdBy'] as String? ?? '',
    );
  }

  /// Convert to Firebase-compatible map.
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'code': code,
      'amount': amount,
      'isUsed': isUsed,
      'usedBy': usedBy,
      'usedByName': usedByName,
      'usedAt': usedAt != null ? FieldValue.serverTimestamp() : null,
      'createdAt': FieldValue.serverTimestamp(),
      'createdBy': createdBy,
    };
  }

  /// Create a copy with optional field overrides.
  RedeemCode copyWith({
    String? id,
    String? code,
    double? amount,
    bool? isUsed,
    String? usedBy,
    String? usedByName,
    DateTime? usedAt,
    DateTime? createdAt,
    String? createdBy,
  }) {
    return RedeemCode(
      id: id ?? this.id,
      code: code ?? this.code,
      amount: amount ?? this.amount,
      isUsed: isUsed ?? this.isUsed,
      usedBy: usedBy ?? this.usedBy,
      usedByName: usedByName ?? this.usedByName,
      usedAt: usedAt ?? this.usedAt,
      createdAt: createdAt ?? this.createdAt,
      createdBy: createdBy ?? this.createdBy,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is RedeemCode && runtimeType == other.runtimeType && id == other.id;

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() => 'RedeemCode(id: $id, code: $code, amount: $amount)';
}
