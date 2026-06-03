import 'package:cloud_firestore/cloud_firestore.dart';

/// Credit history transaction type.
enum CreditType {
  deposit,
  purchase,
  gift,
  redeem,
  commission,
  refund,
  subscription,
  starlinkOrder,
  redeemShared;

  static CreditType fromString(String value) {
    switch (value.toLowerCase()) {
      case 'deposit':
        return CreditType.deposit;
      case 'purchase':
        return CreditType.purchase;
      case 'gift':
        return CreditType.gift;
      case 'redeem':
        return CreditType.redeem;
      case 'redeem_shared':
        return CreditType.redeemShared;
      case 'commission':
        return CreditType.commission;
      case 'refund':
        return CreditType.refund;
      case 'subscription':
        return CreditType.subscription;
      case 'starlink_order':
        return CreditType.starlinkOrder;
      default:
        return CreditType.deposit;
    }
  }

  String toMap() => name;
}

/// Parse a DateTime from various Firebase formats.
/// Supports: int (RTDB milliseconds), Timestamp (Firestore), DateTime.
DateTime _parseDateTime(dynamic value, {DateTime? defaultValue}) {
  if (value is Timestamp) return value.toDate();
  if (value is int) return DateTime.fromMillisecondsSinceEpoch(value);
  if (value is DateTime) return value;
  return defaultValue ?? DateTime(1970);
}

/// Represents a credit/balance history entry.
class CreditHistory {
  final String id;
  final CreditType type;
  final double amount;
  final String description;
  final DateTime date;

  CreditHistory({
    required this.id,
    this.type = CreditType.deposit,
    this.amount = 0.0,
    this.description = '',
    DateTime? date,
  }) : date = date ?? DateTime(1970);

  /// Create from Firebase document map.
  /// Supports both RTDB (int timestamps in 'createdAt') and Firestore (Timestamp).
  factory CreditHistory.fromMap(Map<String, dynamic> map, {String? documentId}) {
    return CreditHistory(
      id: documentId ?? map['id'] as String? ?? '',
      type: map['type'] is String
          ? CreditType.fromString(map['type'] as String)
          : CreditType.deposit,
      amount: (map['amount'] as num?)?.toDouble() ?? 0.0,
      description: map['description'] as String? ?? '',
      date: _parseDateTime(map['date'] ?? map['createdAt']),
    );
  }

  /// Convert to Firebase-compatible map.
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'type': type.toMap(),
      'amount': amount,
      'description': description,
      'createdAt': FieldValue.serverTimestamp(),
    };
  }

  /// Create a copy with optional field overrides.
  CreditHistory copyWith({
    String? id,
    CreditType? type,
    double? amount,
    String? description,
    DateTime? date,
  }) {
    return CreditHistory(
      id: id ?? this.id,
      type: type ?? this.type,
      amount: amount ?? this.amount,
      description: description ?? this.description,
      date: date ?? this.date,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CreditHistory && runtimeType == other.runtimeType && id == other.id;

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() =>
      'CreditHistory(id: $id, type: $type, amount: $amount)';
}
