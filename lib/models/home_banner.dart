/// Represents a home screen banner/promotion.
class HomeBanner {
  final String id;
  final String title;
  final String description;
  final String imageUrl;
  final String link;
  final int order;
  final bool isActive;

  const HomeBanner({
    required this.id,
    this.title = '',
    this.description = '',
    this.imageUrl = '',
    this.link = '',
    this.order = 0,
    this.isActive = true,
  });

  /// Create from Firebase document map.
  factory HomeBanner.fromMap(Map<String, dynamic> map, {String? documentId}) {
    return HomeBanner(
      id: documentId ?? map['id'] as String? ?? '',
      title: map['title'] as String? ?? '',
      description: map['description'] as String? ?? '',
      imageUrl: map['imageUrl'] as String? ?? '',
      link: map['link'] as String? ?? '',
      order: (map['order'] as num?)?.toInt() ?? 0,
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
      'link': link,
      'order': order,
      'isActive': isActive,
    };
  }

  /// Create a copy with optional field overrides.
  HomeBanner copyWith({
    String? id,
    String? title,
    String? description,
    String? imageUrl,
    String? link,
    int? order,
    bool? isActive,
  }) {
    return HomeBanner(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      imageUrl: imageUrl ?? this.imageUrl,
      link: link ?? this.link,
      order: order ?? this.order,
      isActive: isActive ?? this.isActive,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is HomeBanner && runtimeType == other.runtimeType && id == other.id;

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() => 'HomeBanner(id: $id, title: $title, order: $order)';
}
