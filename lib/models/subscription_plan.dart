import 'package:cloud_firestore/cloud_firestore.dart';

/// Parse a DateTime from various Firebase formats.
DateTime _parseDateTime(dynamic value, {DateTime? defaultValue}) {
  if (value is Timestamp) return value.toDate();
  if (value is int) return DateTime.fromMillisecondsSinceEpoch(value);
  if (value is DateTime) return value;
  return defaultValue ?? DateTime(1970);
}

/// Represents a subscription plan available for purchase.
class SubscriptionPlan {
  final String id;
  final String name;
  final double price;
  final String description;
  final int durationDays;
  final bool isActive;
  final DateTime createdAt;

  SubscriptionPlan({
    required this.id,
    this.name = '',
    this.price = 0.0,
    this.description = '',
    this.durationDays = 30,
    this.isActive = true,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime(1970);

  /// Create from Firebase document map.
  factory SubscriptionPlan.fromMap(Map<String, dynamic> map, {String? documentId}) {
    return SubscriptionPlan(
      id: documentId ?? map['id'] as String? ?? '',
      name: map['name'] as String? ?? '',
      price: (map['price'] as num?)?.toDouble() ?? 0.0,
      description: map['description'] as String? ?? '',
      durationDays: (map['durationDays'] as num?)?.toInt() ?? 30,
      isActive: map['isActive'] as bool? ?? true,
      createdAt: _parseDateTime(map['createdAt']),
    );
  }

  /// Convert to Firebase-compatible map.
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'price': price,
      'description': description,
      'durationDays': durationDays,
      'isActive': isActive,
      'createdAt': FieldValue.serverTimestamp(),
    };
  }

  /// Create a copy with optional field overrides.
  SubscriptionPlan copyWith({
    String? id,
    String? name,
    double? price,
    String? description,
    int? durationDays,
    bool? isActive,
    DateTime? createdAt,
  }) {
    return SubscriptionPlan(
      id: id ?? this.id,
      name: name ?? this.name,
      price: price ?? this.price,
      description: description ?? this.description,
      durationDays: durationDays ?? this.durationDays,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SubscriptionPlan && runtimeType == other.runtimeType && id == other.id;

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() =>
      'SubscriptionPlan(id: $id, name: $name, price: $price, durationDays: $durationDays)';
}
