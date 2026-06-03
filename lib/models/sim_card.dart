/// Represents a SIM card product for sale.
class SimCard {
  final String id;
  final String name;
  final double price;
  final String description;
  final String imageUrl;
  final bool isAvailable;

  const SimCard({
    required this.id,
    this.name = '',
    this.price = 0.0,
    this.description = '',
    this.imageUrl = '',
    this.isAvailable = true,
  });

  /// Create from Firebase document map.
  factory SimCard.fromMap(Map<String, dynamic> map, {String? documentId}) {
    return SimCard(
      id: documentId ?? map['id'] as String? ?? '',
      name: map['name'] as String? ?? '',
      price: (map['price'] as num?)?.toDouble() ?? 0.0,
      description: map['description'] as String? ?? '',
      imageUrl: map['imageUrl'] as String? ?? '',
      isAvailable: map['isAvailable'] as bool? ?? true,
    );
  }

  /// Convert to Firebase-compatible map.
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'price': price,
      'description': description,
      'imageUrl': imageUrl,
      'isAvailable': isAvailable,
    };
  }

  /// Create a copy with optional field overrides.
  SimCard copyWith({
    String? id,
    String? name,
    double? price,
    String? description,
    String? imageUrl,
    bool? isAvailable,
  }) {
    return SimCard(
      id: id ?? this.id,
      name: name ?? this.name,
      price: price ?? this.price,
      description: description ?? this.description,
      imageUrl: imageUrl ?? this.imageUrl,
      isAvailable: isAvailable ?? this.isAvailable,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SimCard && runtimeType == other.runtimeType && id == other.id;

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() => 'SimCard(id: $id, name: $name, price: $price)';
}
