import 'package:cloud_firestore/cloud_firestore.dart';

/// Parse a DateTime from various Firebase formats.
DateTime _parseDateTime(dynamic value, {DateTime? defaultValue}) {
  if (value is Timestamp) return value.toDate();
  if (value is int) return DateTime.fromMillisecondsSinceEpoch(value);
  if (value is DateTime) return value;
  return defaultValue ?? DateTime(1970);
}

/// Deposit request status.
enum DepositStatus {
  pending,
  approved,
  rejected;

  static DepositStatus fromString(String value) {
    switch (value.toLowerCase()) {
      case 'approved':
        return DepositStatus.approved;
      case 'rejected':
        return DepositStatus.rejected;
      case 'pending':
      default:
        return DepositStatus.pending;
    }
  }

  String toMap() => name;
}

/// Represents a user deposit/top-up request.
class DepositRequest {
  final String id;
  final String userId;
  final String userName;
  final String userEmail;
  final String bankId;
  final String bankName;
  final double amount;
  final String referenceNumber;
  final DepositStatus status;
  final DateTime createdAt;
  final String rejectionReason;
  final String receiptImageBase64;

  DepositRequest({
    required this.id,
    this.userId = '',
    this.userName = '',
    this.userEmail = '',
    this.bankId = '',
    this.bankName = '',
    this.amount = 0.0,
    this.referenceNumber = '',
    this.status = DepositStatus.pending,
    DateTime? createdAt,
    this.rejectionReason = '',
    this.receiptImageBase64 = '',
  }) : createdAt = createdAt ?? DateTime(1970);

  /// Create from Firebase document map.
  factory DepositRequest.fromMap(Map<String, dynamic> map, {String? documentId}) {
    return DepositRequest(
      id: documentId ?? map['id'] as String? ?? '',
      userId: map['userId'] as String? ?? '',
      userName: map['userName'] as String? ?? '',
      userEmail: map['userEmail'] as String? ?? '',
      bankId: map['bankId'] as String? ?? '',
      bankName: map['bankName'] as String? ?? '',
      amount: (map['amount'] as num?)?.toDouble() ?? 0.0,
      referenceNumber: map['referenceNumber'] as String? ?? '',
      status: map['status'] is String
          ? DepositStatus.fromString(map['status'] as String)
          : DepositStatus.pending,
      createdAt: _parseDateTime(map['createdAt']),
      rejectionReason: map['rejectionReason'] as String? ?? '',
      receiptImageBase64: map['receiptImageBase64'] as String? ?? '',
    );
  }

  /// Convert to Firebase-compatible map.
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'userId': userId,
      'userName': userName,
      'userEmail': userEmail,
      'bankId': bankId,
      'bankName': bankName,
      'amount': amount,
      'referenceNumber': referenceNumber,
      'status': status.toMap(),
      'createdAt': FieldValue.serverTimestamp(),
      'rejectionReason': rejectionReason,
      'receiptImageBase64': receiptImageBase64,
    };
  }

  /// Create a copy with optional field overrides.
  DepositRequest copyWith({
    String? id,
    String? userId,
    String? userName,
    String? userEmail,
    String? bankId,
    String? bankName,
    double? amount,
    String? referenceNumber,
    DepositStatus? status,
    DateTime? createdAt,
    String? rejectionReason,
    String? receiptImageBase64,
  }) {
    return DepositRequest(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      userName: userName ?? this.userName,
      userEmail: userEmail ?? this.userEmail,
      bankId: bankId ?? this.bankId,
      bankName: bankName ?? this.bankName,
      amount: amount ?? this.amount,
      referenceNumber: referenceNumber ?? this.referenceNumber,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
      rejectionReason: rejectionReason ?? this.rejectionReason,
      receiptImageBase64: receiptImageBase64 ?? this.receiptImageBase64,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is DepositRequest && runtimeType == other.runtimeType && id == other.id;

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() =>
      'DepositRequest(id: $id, userId: $userId, amount: $amount, status: $status)';
}
