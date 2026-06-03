/// Represents an advertisement/banner content.
class Advertisement {
  final String id;
  final String title;
  final String description;
  final String imageUrl;
  final bool isActive;

  const Advertisement({
    required this.id,
    this.title = '',
    this.description = '',
    this.imageUrl = '',
    this.isActive = true,
  });

  /// Create from Firebase document map.
  factory Advertisement.fromMap(Map<String, dynamic> map, {String? documentId}) {
    return Advertisement(
      id: documentId ?? map['id'] as String? ?? '',
      title: map['title'] as String? ?? '',
      description: map['description'] as String? ?? '',
      imageUrl: map['imageUrl'] as String? ?? '',
      isActive: map['isActive'] as bool? ?? true,
    );
  }

  /// Convert to Firebase-compatible map.
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'description': description,
      'imageUrl': imageUrl,
      'isActive': isActive,
    };
  }

  /// Create a copy with optional field overrides.
  Advertisement copyWith({
    String? id,
    String? title,
    String? description,
    String? imageUrl,
    bool? isActive,
  }) {
    return Advertisement(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      imageUrl: imageUrl ?? this.imageUrl,
      isActive: isActive ?? this.isActive,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Advertisement && runtimeType == other.runtimeType && id == other.id;

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() => 'Advertisement(id: $id, title: $title)';
}
