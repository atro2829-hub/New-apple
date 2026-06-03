import 'package:cloud_firestore/cloud_firestore.dart';

/// Represents a commission entry for a network manager.
class CommissionEntry {
  final String id;
  final String managerUid;
  final String managerName;
  final String networkId;
  final String networkName;
  final String cardId;
  final String cardTier;
  final double cardPrice;
  final double commissionRate;
  final double commissionAmount;
  final String provinceId;
  final String provinceName;
  final String district;
  final DateTime soldAt;
  final String month;
  final bool isPaid;
  final DateTime? paidAt;

  CommissionEntry({
    required this.id,
    this.managerUid = '',
    this.managerName = '',
    this.networkId = '',
    this.networkName = '',
    this.cardId = '',
    this.cardTier = '',
    this.cardPrice = 0.0,
    this.commissionRate = 0.0,
    this.commissionAmount = 0.0,
    this.provinceId = '',
    this.provinceName = '',
    this.district = '',
    DateTime? soldAt,
    this.month = '',
    this.isPaid = false,
    this.paidAt,
  }) : soldAt = soldAt ?? DateTime(1970);

  /// Create from Firebase document map.
  factory CommissionEntry.fromMap(Map<String, dynamic> map, {String? documentId}) {
    return CommissionEntry(
      id: documentId ?? map['id'] as String? ?? '',
      managerUid: map['managerUid'] as String? ?? '',
      managerName: map['managerName'] as String? ?? '',
      networkId: map['networkId'] as String? ?? '',
      networkName: map['networkName'] as String? ?? '',
      cardId: map['cardId'] as String? ?? '',
      cardTier: map['cardTier'] as String? ?? '',
      cardPrice: (map['cardPrice'] as num?)?.toDouble() ?? 0.0,
      commissionRate: (map['commissionRate'] as num?)?.toDouble() ?? 0.0,
      commissionAmount: (map['commissionAmount'] as num?)?.toDouble() ?? 0.0,
      provinceId: map['provinceId'] as String? ?? '',
      provinceName: map['provinceName'] as String? ?? '',
      district: map['district'] as String? ?? '',
      soldAt: map['soldAt'] is Timestamp
          ? (map['soldAt'] as Timestamp).toDate()
          : map['soldAt'] is DateTime
              ? map['soldAt'] as DateTime
              : DateTime(1970),
      month: map['month'] as String? ?? '',
      isPaid: map['isPaid'] as bool? ?? false,
      paidAt: map['paidAt'] is Timestamp
          ? (map['paidAt'] as Timestamp).toDate()
          : map['paidAt'] is DateTime
              ? map['paidAt'] as DateTime
              : null,
    );
  }

  /// Convert to Firebase-compatible map.
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'managerUid': managerUid,
      'managerName': managerName,
      'networkId': networkId,
      'networkName': networkName,
      'cardId': cardId,
      'cardTier': cardTier,
      'cardPrice': cardPrice,
      'commissionRate': commissionRate,
      'commissionAmount': commissionAmount,
      'provinceId': provinceId,
      'provinceName': provinceName,
      'district': district,
      'soldAt': FieldValue.serverTimestamp(),
      'month': month,
      'isPaid': isPaid,
      'paidAt': paidAt != null ? FieldValue.serverTimestamp() : null,
    };
  }

  /// Create a copy with optional field overrides.
  CommissionEntry copyWith({
    String? id,
    String? managerUid,
    String? managerName,
    String? networkId,
    String? networkName,
    String? cardId,
    String? cardTier,
    double? cardPrice,
    double? commissionRate,
    double? commissionAmount,
    String? provinceId,
    String? provinceName,
    String? district,
    DateTime? soldAt,
    String? month,
    bool? isPaid,
    DateTime? paidAt,
  }) {
    return CommissionEntry(
      id: id ?? this.id,
      managerUid: managerUid ?? this.managerUid,
      managerName: managerName ?? this.managerName,
      networkId: networkId ?? this.networkId,
      networkName: networkName ?? this.networkName,
      cardId: cardId ?? this.cardId,
      cardTier: cardTier ?? this.cardTier,
      cardPrice: cardPrice ?? this.cardPrice,
      commissionRate: commissionRate ?? this.commissionRate,
      commissionAmount: commissionAmount ?? this.commissionAmount,
      provinceId: provinceId ?? this.provinceId,
      provinceName: provinceName ?? this.provinceName,
      district: district ?? this.district,
      soldAt: soldAt ?? this.soldAt,
      month: month ?? this.month,
      isPaid: isPaid ?? this.isPaid,
      paidAt: paidAt ?? this.paidAt,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CommissionEntry && runtimeType == other.runtimeType && id == other.id;

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() =>
      'CommissionEntry(id: $id, managerName: $managerName, amount: $commissionAmount, isPaid: $isPaid)';
}
