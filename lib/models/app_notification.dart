import 'package:cloud_firestore/cloud_firestore.dart';

/// Notification type enum.
enum NotificationType {
  info,
  warning,
  success,
  error,
  promotion,
  system;

  static NotificationType fromString(String value) {
    switch (value.toLowerCase()) {
      case 'warning':
        return NotificationType.warning;
      case 'success':
        return NotificationType.success;
      case 'error':
        return NotificationType.error;
      case 'promotion':
        return NotificationType.promotion;
      case 'system':
        return NotificationType.system;
      case 'info':
      default:
        return NotificationType.info;
    }
  }

  String toMap() => name;
}

/// Represents an in-app notification.
class AppNotification {
  final String id;
  final NotificationType type;
  final String title;
  final String message;
  final bool isRead;
  final DateTime createdAt;
  final String relatedId;

  AppNotification({
    required this.id,
    this.type = NotificationType.info,
    this.title = '',
    this.message = '',
    this.isRead = false,
    DateTime? createdAt,
    this.relatedId = '',
  }) : createdAt = createdAt ?? DateTime(1970);

  /// Create from Firebase document map.
  factory AppNotification.fromMap(Map<String, dynamic> map, {String? documentId}) {
    return AppNotification(
      id: documentId ?? map['id'] as String? ?? '',
      type: map['type'] is String
          ? NotificationType.fromString(map['type'] as String)
          : NotificationType.info,
      title: map['title'] as String? ?? '',
      message: map['message'] as String? ?? '',
      isRead: map['isRead'] as bool? ?? false,
      createdAt: map['createdAt'] is Timestamp
          ? (map['createdAt'] as Timestamp).toDate()
          : map['createdAt'] is DateTime
              ? map['createdAt'] as DateTime
              : DateTime(1970),
      relatedId: map['relatedId'] as String? ?? '',
    );
  }

  /// Convert to Firebase-compatible map.
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'type': type.toMap(),
      'title': title,
      'message': message,
      'isRead': isRead,
      'createdAt': FieldValue.serverTimestamp(),
      'relatedId': relatedId,
    };
  }

  /// Create a copy with optional field overrides.
  AppNotification copyWith({
    String? id,
    NotificationType? type,
    String? title,
    String? message,
    bool? isRead,
    DateTime? createdAt,
    String? relatedId,
  }) {
    return AppNotification(
      id: id ?? this.id,
      type: type ?? this.type,
      title: title ?? this.title,
      message: message ?? this.message,
      isRead: isRead ?? this.isRead,
      createdAt: createdAt ?? this.createdAt,
      relatedId: relatedId ?? this.relatedId,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AppNotification && runtimeType == other.runtimeType && id == other.id;

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() =>
      'AppNotification(id: $id, title: $title, type: $type, isRead: $isRead)';
}
