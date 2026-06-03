import 'package:cloud_firestore/cloud_firestore.dart';

/// Parse a DateTime from various Firebase formats.
DateTime _parseDateTime(dynamic value, {DateTime? defaultValue}) {
  if (value is Timestamp) return value.toDate();
  if (value is int) return DateTime.fromMillisecondsSinceEpoch(value);
  if (value is DateTime) return value;
  return defaultValue ?? DateTime(1970);
}

DateTime? _parseDateTimeOrNull(dynamic value) {
  if (value == null) return null;
  if (value is Timestamp) return value.toDate();
  if (value is int) return DateTime.fromMillisecondsSinceEpoch(value);
  if (value is DateTime) return value;
  return null;
}

/// Represents a user's active subscription.
class UserSubscription {
  final String id;
  final String planId;
  final String planName;
  final double price;
  final int durationDays;
  final DateTime activatedAt;
  final DateTime expiresAt;
  final bool isActive;
  final bool autoRenew;
  final String uid;

  UserSubscription({
    required this.id,
    this.planId = '',
    this.planName = '',
    this.price = 0.0,
    this.durationDays = 30,
    DateTime? activatedAt,
    DateTime? expiresAt,
    this.isActive = true,
    this.autoRenew = false,
    this.uid = '',
  })  : activatedAt = activatedAt ?? DateTime(1970),
        expiresAt = expiresAt ?? DateTime(1970);

  /// Create from Firebase document map.
  factory UserSubscription.fromMap(Map<String, dynamic> map, {String? documentId}) {
    final activated = _parseDateTime(map['activatedAt'] ?? map['startDate']);
    final durationDays = (map['durationDays'] as num?)?.toInt() ?? 30;
    // Compute expiresAt: if stored value is invalid (equal to activatedAt or epoch),
    // compute from activatedAt + durationDays
    final storedExpires = _parseDateTimeOrNull(map['expiresAt'] ?? map['endDate']);
    final computedExpires = activated.add(Duration(days: durationDays));
    final effectiveExpires = (storedExpires != null &&
            storedExpires.isAfter(activated) &&
            storedExpires.isBefore(computedExpires.add(const Duration(days: 1))))
        ? storedExpires
        : computedExpires;

    return UserSubscription(
      id: documentId ?? map['id'] as String? ?? '',
      planId: map['planId'] as String? ?? '',
      planName: map['planName'] as String? ?? '',
      price: (map['price'] as num?)?.toDouble() ?? 0.0,
      durationDays: durationDays,
      activatedAt: activated,
      expiresAt: effectiveExpires,
      isActive: map['isActive'] as bool? ?? true,
      autoRenew: map['autoRenew'] as bool? ?? false,
      uid: map['uid'] as String? ?? '',
    );
  }

  /// Convert to Firebase-compatible map.
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'planId': planId,
      'planName': planName,
      'price': price,
      'durationDays': durationDays,
      'activatedAt': FieldValue.serverTimestamp(),
      'expiresAt': FieldValue.serverTimestamp(),
      'isActive': isActive,
      'autoRenew': autoRenew,
      'uid': uid,
    };
  }

  /// Create a copy with optional field overrides.
  UserSubscription copyWith({
    String? id,
    String? planId,
    String? planName,
    double? price,
    int? durationDays,
    DateTime? activatedAt,
    DateTime? expiresAt,
    bool? isActive,
    bool? autoRenew,
    String? uid,
  }) {
    return UserSubscription(
      id: id ?? this.id,
      planId: planId ?? this.planId,
      planName: planName ?? this.planName,
      price: price ?? this.price,
      durationDays: durationDays ?? this.durationDays,
      activatedAt: activatedAt ?? this.activatedAt,
      expiresAt: expiresAt ?? this.expiresAt,
      isActive: isActive ?? this.isActive,
      autoRenew: autoRenew ?? this.autoRenew,
      uid: uid ?? this.uid,
    );
  }

  /// Whether the subscription has expired.
  bool get isExpired => DateTime.now().isAfter(expiresAt);

  /// Remaining days before expiration.
  int get remainingDays {
    final diff = expiresAt.difference(DateTime.now()).inDays;
    return diff < 0 ? 0 : diff;
  }

  /// Remaining time as Duration.
  Duration get remainingTime {
    final diff = expiresAt.difference(DateTime.now());
    return diff.isNegative ? Duration.zero : diff;
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is UserSubscription && runtimeType == other.runtimeType && id == other.id;

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() =>
      'UserSubscription(id: $id, planName: $planName, isActive: $isActive)';
}
