import 'package:cloud_firestore/cloud_firestore.dart';

/// User role enum
enum UserRole {
  user,
  admin,
  networkManager;

  static UserRole fromString(String value) {
    switch (value.toLowerCase()) {
      case 'admin':
        return UserRole.admin;
      case 'networkmanager':
      case 'network_manager':
        return UserRole.networkManager;
      case 'user':
      default:
        return UserRole.user;
    }
  }

  String toMap() => name;
}

/// Represents an application user.
class AppUser {
  final String uid;
  final String email;
  final String displayName;
  final String phone;
  final UserRole role;
  final String managedNetwork;
  final double balance;
  final DateTime createdAt;
  final bool isActive;
  final String provinceId;
  final String provinceName;
  final String district;
  final String photoURL;

  AppUser({
    required this.uid,
    required this.email,
    this.displayName = '',
    this.phone = '',
    this.role = UserRole.user,
    this.managedNetwork = '',
    this.balance = 0.0,
    DateTime? createdAt,
    this.isActive = true,
    this.provinceId = '',
    this.provinceName = '',
    this.district = '',
    this.photoURL = '',
  }) : createdAt = createdAt ?? DateTime(1970);

  /// Create from Firebase document map.
  factory AppUser.fromMap(Map<String, dynamic> map, {String? documentId}) {
    return AppUser(
      uid: documentId ?? map['uid'] as String? ?? '',
      email: map['email'] as String? ?? '',
      displayName: map['displayName'] as String? ?? '',
      phone: map['phone'] as String? ?? '',
      role: map['role'] is String
          ? UserRole.fromString(map['role'] as String)
          : UserRole.user,
      managedNetwork: map['managedNetwork'] as String? ?? '',
      balance: (map['balance'] as num?)?.toDouble() ?? 0.0,
      createdAt: map['createdAt'] is Timestamp
          ? (map['createdAt'] as Timestamp).toDate()
          : map['createdAt'] is DateTime
              ? map['createdAt'] as DateTime
              : DateTime(1970),
      isActive: map['isActive'] as bool? ?? true,
      provinceId: map['provinceId'] as String? ?? '',
      provinceName: map['provinceName'] as String? ?? '',
      district: map['district'] as String? ?? '',
      photoURL: map['photoURL'] as String? ?? '',
    );
  }

  /// Convert to Firebase-compatible map.
  Map<String, dynamic> toMap() {
    return {
      'uid': uid,
      'email': email,
      'displayName': displayName,
      'phone': phone,
      'role': role.toMap(),
      'managedNetwork': managedNetwork,
      'balance': balance,
      'createdAt': FieldValue.serverTimestamp(),
      'isActive': isActive,
      'provinceId': provinceId,
      'provinceName': provinceName,
      'district': district,
      'photoURL': photoURL,
    };
  }

  /// Create a copy with optional field overrides.
  AppUser copyWith({
    String? uid,
    String? email,
    String? displayName,
    String? phone,
    UserRole? role,
    String? managedNetwork,
    double? balance,
    DateTime? createdAt,
    bool? isActive,
    String? provinceId,
    String? provinceName,
    String? district,
    String? photoURL,
  }) {
    return AppUser(
      uid: uid ?? this.uid,
      email: email ?? this.email,
      displayName: displayName ?? this.displayName,
      phone: phone ?? this.phone,
      role: role ?? this.role,
      managedNetwork: managedNetwork ?? this.managedNetwork,
      balance: balance ?? this.balance,
      createdAt: createdAt ?? this.createdAt,
      isActive: isActive ?? this.isActive,
      provinceId: provinceId ?? this.provinceId,
      provinceName: provinceName ?? this.provinceName,
      district: district ?? this.district,
      photoURL: photoURL ?? this.photoURL,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AppUser &&
          runtimeType == other.runtimeType &&
          uid == other.uid;

  @override
  int get hashCode => uid.hashCode;

  @override
  String toString() => 'AppUser(uid: $uid, email: $email, displayName: $displayName, role: $role)';
}
