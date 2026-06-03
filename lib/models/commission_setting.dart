import 'package:cloud_firestore/cloud_firestore.dart';

/// Represents commission rate settings for a network manager.
class CommissionSetting {
  final String id;
  final String managerUid;
  final String managerName;
  final String networkId;
  final String networkName;
  final double defaultRate;
  final Map<String, dynamic> provinceRates;
  final Map<String, dynamic> districtRates;
  final Map<String, dynamic> tierRates;
  final DateTime updatedAt;
  final String updatedBy;

  CommissionSetting({
    required this.id,
    this.managerUid = '',
    this.managerName = '',
    this.networkId = '',
    this.networkName = '',
    this.defaultRate = 0.0,
    this.provinceRates = const {},
    this.districtRates = const {},
    this.tierRates = const {},
    DateTime? updatedAt,
    this.updatedBy = '',
  }) : updatedAt = updatedAt ?? DateTime(1970);

  /// Create from Firebase document map.
  factory CommissionSetting.fromMap(Map<String, dynamic> map, {String? documentId}) {
    return CommissionSetting(
      id: documentId ?? map['id'] as String? ?? '',
      managerUid: map['managerUid'] as String? ?? '',
      managerName: map['managerName'] as String? ?? '',
      networkId: map['networkId'] as String? ?? '',
      networkName: map['networkName'] as String? ?? '',
      defaultRate: (map['defaultRate'] as num?)?.toDouble() ?? 0.0,
      provinceRates: map['provinceRates'] is Map
          ? Map<String, dynamic>.from(map['provinceRates'] as Map)
          : const {},
      districtRates: map['districtRates'] is Map
          ? Map<String, dynamic>.from(map['districtRates'] as Map)
          : const {},
      tierRates: map['tierRates'] is Map
          ? Map<String, dynamic>.from(map['tierRates'] as Map)
          : const {},
      updatedAt: map['updatedAt'] is Timestamp
          ? (map['updatedAt'] as Timestamp).toDate()
          : map['updatedAt'] is DateTime
              ? map['updatedAt'] as DateTime
              : DateTime(1970),
      updatedBy: map['updatedBy'] as String? ?? '',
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
      'defaultRate': defaultRate,
      'provinceRates': provinceRates,
      'districtRates': districtRates,
      'tierRates': tierRates,
      'updatedAt': FieldValue.serverTimestamp(),
      'updatedBy': updatedBy,
    };
  }

  /// Create a copy with optional field overrides.
  CommissionSetting copyWith({
    String? id,
    String? managerUid,
    String? managerName,
    String? networkId,
    String? networkName,
    double? defaultRate,
    Map<String, dynamic>? provinceRates,
    Map<String, dynamic>? districtRates,
    Map<String, dynamic>? tierRates,
    DateTime? updatedAt,
    String? updatedBy,
  }) {
    return CommissionSetting(
      id: id ?? this.id,
      managerUid: managerUid ?? this.managerUid,
      managerName: managerName ?? this.managerName,
      networkId: networkId ?? this.networkId,
      networkName: networkName ?? this.networkName,
      defaultRate: defaultRate ?? this.defaultRate,
      provinceRates: provinceRates ?? this.provinceRates,
      districtRates: districtRates ?? this.districtRates,
      tierRates: tierRates ?? this.tierRates,
      updatedAt: updatedAt ?? this.updatedAt,
      updatedBy: updatedBy ?? this.updatedBy,
    );
  }

  /// Get the commission rate for a specific province, falling back to default.
  double rateForProvince(String provinceId) {
    final rate = provinceRates[provinceId];
    return rate is num ? rate.toDouble() : defaultRate;
  }

  /// Get the commission rate for a specific district, falling back to province then default.
  double rateForDistrict(String districtId, {String? provinceId}) {
    final rate = districtRates[districtId];
    if (rate is num) return rate.toDouble();
    if (provinceId != null) return rateForProvince(provinceId);
    return defaultRate;
  }

  /// Get the commission rate for a specific tier, falling back to default.
  double rateForTier(String tierId) {
    final rate = tierRates[tierId];
    return rate is num ? rate.toDouble() : defaultRate;
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CommissionSetting && runtimeType == other.runtimeType && id == other.id;

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() =>
      'CommissionSetting(id: $id, managerName: $managerName, defaultRate: $defaultRate)';
}
