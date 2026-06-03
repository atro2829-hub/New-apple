import 'package:cloud_firestore/cloud_firestore.dart';

/// Network submission status.
enum SubmissionStatus {
  pending,
  approved,
  rejected;

  static SubmissionStatus fromString(String value) {
    switch (value.toLowerCase()) {
      case 'approved':
        return SubmissionStatus.approved;
      case 'rejected':
        return SubmissionStatus.rejected;
      case 'pending':
      default:
        return SubmissionStatus.pending;
    }
  }

  String toMap() => name;
}

/// Represents a user-submitted network for review.
class NetworkSubmission {
  final String id;
  final String userId;
  final String userName;
  final String userEmail;
  final String userPhone;
  final String networkName;
  final String provinceId;
  final String provinceName;
  final String district;
  final String exactLocation;
  final String networkType;
  final String description;
  final String coverage;
  final String speed;
  final SubmissionStatus status;
  final DateTime createdAt;
  final DateTime? reviewedAt;
  final String reviewedBy;
  final String rejectionReason;
  final String assignedNetworkId;
  final String imageBase64;

  NetworkSubmission({
    required this.id,
    this.userId = '',
    this.userName = '',
    this.userEmail = '',
    this.userPhone = '',
    this.networkName = '',
    this.provinceId = '',
    this.provinceName = '',
    this.district = '',
    this.exactLocation = '',
    this.networkType = '',
    this.description = '',
    this.coverage = '',
    this.speed = '',
    this.status = SubmissionStatus.pending,
    DateTime? createdAt,
    this.reviewedAt,
    this.reviewedBy = '',
    this.rejectionReason = '',
    this.assignedNetworkId = '',
    this.imageBase64 = '',
  }) : createdAt = createdAt ?? DateTime(1970);

  /// Create from Firebase document map.
  factory NetworkSubmission.fromMap(Map<String, dynamic> map, {String? documentId}) {
    return NetworkSubmission(
      id: documentId ?? map['id'] as String? ?? '',
      userId: map['userId'] as String? ?? '',
      userName: map['userName'] as String? ?? '',
      userEmail: map['userEmail'] as String? ?? '',
      userPhone: map['userPhone'] as String? ?? '',
      networkName: map['networkName'] as String? ?? '',
      provinceId: map['provinceId'] as String? ?? '',
      provinceName: map['provinceName'] as String? ?? '',
      district: map['district'] as String? ?? '',
      exactLocation: map['exactLocation'] as String? ?? '',
      networkType: map['networkType'] as String? ?? '',
      description: map['description'] as String? ?? '',
      coverage: map['coverage'] as String? ?? '',
      speed: map['speed'] as String? ?? '',
      status: map['status'] is String
          ? SubmissionStatus.fromString(map['status'] as String)
          : SubmissionStatus.pending,
      createdAt: map['createdAt'] is Timestamp
          ? (map['createdAt'] as Timestamp).toDate()
          : map['createdAt'] is DateTime
              ? map['createdAt'] as DateTime
              : DateTime(1970),
      reviewedAt: map['reviewedAt'] is Timestamp
          ? (map['reviewedAt'] as Timestamp).toDate()
          : map['reviewedAt'] is DateTime
              ? map['reviewedAt'] as DateTime
              : null,
      reviewedBy: map['reviewedBy'] as String? ?? '',
      rejectionReason: map['rejectionReason'] as String? ?? '',
      assignedNetworkId: map['assignedNetworkId'] as String? ?? '',
      imageBase64: map['imageBase64'] as String? ?? '',
    );
  }

  /// Convert to Firebase-compatible map.
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'userId': userId,
      'userName': userName,
      'userEmail': userEmail,
      'userPhone': userPhone,
      'networkName': networkName,
      'provinceId': provinceId,
      'provinceName': provinceName,
      'district': district,
      'exactLocation': exactLocation,
      'networkType': networkType,
      'description': description,
      'coverage': coverage,
      'speed': speed,
      'status': status.toMap(),
      'createdAt': FieldValue.serverTimestamp(),
      'reviewedAt': reviewedAt != null ? FieldValue.serverTimestamp() : null,
      'reviewedBy': reviewedBy,
      'rejectionReason': rejectionReason,
      'assignedNetworkId': assignedNetworkId,
      'imageBase64': imageBase64,
    };
  }

  /// Create a copy with optional field overrides.
  NetworkSubmission copyWith({
    String? id,
    String? userId,
    String? userName,
    String? userEmail,
    String? userPhone,
    String? networkName,
    String? provinceId,
    String? provinceName,
    String? district,
    String? exactLocation,
    String? networkType,
    String? description,
    String? coverage,
    String? speed,
    SubmissionStatus? status,
    DateTime? createdAt,
    DateTime? reviewedAt,
    String? reviewedBy,
    String? rejectionReason,
    String? assignedNetworkId,
    String? imageBase64,
  }) {
    return NetworkSubmission(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      userName: userName ?? this.userName,
      userEmail: userEmail ?? this.userEmail,
      userPhone: userPhone ?? this.userPhone,
      networkName: networkName ?? this.networkName,
      provinceId: provinceId ?? this.provinceId,
      provinceName: provinceName ?? this.provinceName,
      district: district ?? this.district,
      exactLocation: exactLocation ?? this.exactLocation,
      networkType: networkType ?? this.networkType,
      description: description ?? this.description,
      coverage: coverage ?? this.coverage,
      speed: speed ?? this.speed,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
      reviewedAt: reviewedAt ?? this.reviewedAt,
      reviewedBy: reviewedBy ?? this.reviewedBy,
      rejectionReason: rejectionReason ?? this.rejectionReason,
      assignedNetworkId: assignedNetworkId ?? this.assignedNetworkId,
      imageBase64: imageBase64 ?? this.imageBase64,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is NetworkSubmission && runtimeType == other.runtimeType && id == other.id;

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() =>
      'NetworkSubmission(id: $id, networkName: $networkName, status: $status)';
}
