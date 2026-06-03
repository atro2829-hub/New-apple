import 'package:cloud_firestore/cloud_firestore.dart';

/// Starlink product specifications.
class StarlinkSpecs {
  final String downloadSpeed;
  final String uploadSpeed;
  final String latency;
  final String coverage;

  const StarlinkSpecs({
    this.downloadSpeed = '',
    this.uploadSpeed = '',
    this.latency = '',
    this.coverage = '',
  });

  factory StarlinkSpecs.fromMap(Map<String, dynamic> map) {
    return StarlinkSpecs(
      downloadSpeed: map['downloadSpeed'] as String? ?? '',
      uploadSpeed: map['uploadSpeed'] as String? ?? '',
      latency: map['latency'] as String? ?? '',
      coverage: map['coverage'] as String? ?? '',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'downloadSpeed': downloadSpeed,
      'uploadSpeed': uploadSpeed,
      'latency': latency,
      'coverage': coverage,
    };
  }

  StarlinkSpecs copyWith({
    String? downloadSpeed,
    String? uploadSpeed,
    String? latency,
    String? coverage,
  }) {
    return StarlinkSpecs(
      downloadSpeed: downloadSpeed ?? this.downloadSpeed,
      uploadSpeed: uploadSpeed ?? this.uploadSpeed,
      latency: latency ?? this.latency,
      coverage: coverage ?? this.coverage,
    );
  }
}

/// Represents a Starlink product for sale.
class StarlinkProduct {
  final String id;
  final String name;
  final String description;
  final double priceUSD;
  final int quantity;
  final String imageUrl;
  final String imageBase64;
  final StarlinkSpecs specs;
  final bool isActive;
  final DateTime createdAt;

  StarlinkProduct({
    required this.id,
    this.name = '',
    this.description = '',
    this.priceUSD = 0.0,
    this.quantity = 0,
    this.imageUrl = '',
    this.imageBase64 = '',
    this.specs = const StarlinkSpecs(),
    this.isActive = true,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime(1970);

  /// Create from Firebase document map.
  factory StarlinkProduct.fromMap(Map<String, dynamic> map, {String? documentId}) {
    return StarlinkProduct(
      id: documentId ?? map['id'] as String? ?? '',
      name: map['name'] as String? ?? '',
      description: map['description'] as String? ?? '',
      priceUSD: (map['priceUSD'] as num?)?.toDouble() ?? 0.0,
      quantity: (map['quantity'] as num?)?.toInt() ?? 0,
      imageUrl: map['imageUrl'] as String? ?? '',
      imageBase64: map['imageBase64'] as String? ?? '',
      specs: map['specs'] is Map<String, dynamic>
          ? StarlinkSpecs.fromMap(map['specs'] as Map<String, dynamic>)
          : const StarlinkSpecs(),
      isActive: map['isActive'] as bool? ?? true,
      createdAt: map['createdAt'] is Timestamp
          ? (map['createdAt'] as Timestamp).toDate()
          : map['createdAt'] is DateTime
              ? map['createdAt'] as DateTime
              : DateTime(1970),
    );
  }

  /// Convert to Firebase-compatible map.
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'description': description,
      'priceUSD': priceUSD,
      'quantity': quantity,
      'imageUrl': imageUrl,
      'imageBase64': imageBase64,
      'specs': specs.toMap(),
      'isActive': isActive,
      'createdAt': FieldValue.serverTimestamp(),
    };
  }

  /// Create a copy with optional field overrides.
  StarlinkProduct copyWith({
    String? id,
    String? name,
    String? description,
    double? priceUSD,
    int? quantity,
    String? imageUrl,
    String? imageBase64,
    StarlinkSpecs? specs,
    bool? isActive,
    DateTime? createdAt,
  }) {
    return StarlinkProduct(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      priceUSD: priceUSD ?? this.priceUSD,
      quantity: quantity ?? this.quantity,
      imageUrl: imageUrl ?? this.imageUrl,
      imageBase64: imageBase64 ?? this.imageBase64,
      specs: specs ?? this.specs,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is StarlinkProduct && runtimeType == other.runtimeType && id == other.id;

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() => 'StarlinkProduct(id: $id, name: $name, priceUSD: $priceUSD)';
}
