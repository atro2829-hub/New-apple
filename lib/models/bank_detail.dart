/// Represents a bank detail for deposit.
class BankDetail {
  final String id;
  final String bankName;
  final String accountName;
  final String accountNumber;
  final bool isActive;

  const BankDetail({
    required this.id,
    this.bankName = '',
    this.accountName = '',
    this.accountNumber = '',
    this.isActive = true,
  });

  /// Create from Firebase document map.
  factory BankDetail.fromMap(Map<String, dynamic> map, {String? documentId}) {
    return BankDetail(
      id: documentId ?? map['id'] as String? ?? '',
      bankName: map['bankName'] as String? ?? '',
      accountName: map['accountName'] as String? ?? '',
      accountNumber: map['accountNumber'] as String? ?? '',
      isActive: map['isActive'] as bool? ?? true,
    );
  }

  /// Convert to Firebase-compatible map.
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'bankName': bankName,
      'accountName': accountName,
      'accountNumber': accountNumber,
      'isActive': isActive,
    };
  }

  /// Create a copy with optional field overrides.
  BankDetail copyWith({
    String? id,
    String? bankName,
    String? accountName,
    String? accountNumber,
    bool? isActive,
  }) {
    return BankDetail(
      id: id ?? this.id,
      bankName: bankName ?? this.bankName,
      accountName: accountName ?? this.accountName,
      accountNumber: accountNumber ?? this.accountNumber,
      isActive: isActive ?? this.isActive,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is BankDetail && runtimeType == other.runtimeType && id == other.id;

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() => 'BankDetail(id: $id, bankName: $bankName)';
}
