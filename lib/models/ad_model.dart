import 'package:cloud_firestore/cloud_firestore.dart';

class AdModel {
  final String id;
  final String userId;
  final String authorName;
  final String authorPhone;
  final String? companyName;
  final String? authorPhotoUrl;
  final bool isAuthorVerified;
  final String content;
  final String origin;
  final String destination;
  final bool isPinned;
  final bool isExpired;
  final bool isGiven;
  final bool isDemo;
  final int reportCount;
  final DateTime createdAt;
  final DateTime expiresAt;

  AdModel({
    required this.id,
    required this.userId,
    required this.authorName,
    required this.authorPhone,
    this.companyName,
    this.authorPhotoUrl,
    this.isAuthorVerified = false,
    required this.content,
    required this.origin,
    required this.destination,
    this.isPinned = false,
    this.isExpired = false,
    this.isGiven = false,
    this.isDemo = false,
    this.reportCount = 0,
    required this.createdAt,
    required this.expiresAt,
  });

  bool get isActive {
    if (isGiven) return false;
    if (isExpired) return false;
    return DateTime.now().isBefore(expiresAt);
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'userId': userId,
      'authorName': authorName,
      'authorPhone': authorPhone,
      'companyName': companyName,
      'authorPhotoUrl': authorPhotoUrl,
      'isAuthorVerified': isAuthorVerified,
      'content': content,
      'origin': origin,
      'destination': destination,
      'isPinned': isPinned,
      'isExpired': isExpired,
      'isGiven': isGiven,
      'isDemo': isDemo,
      'reportCount': reportCount,
      'createdAt': Timestamp.fromDate(createdAt),
      'expiresAt': Timestamp.fromDate(expiresAt),
    };
  }

  factory AdModel.fromMap(Map<String, dynamic> map, String docId) {
    final created = map['createdAt'] is Timestamp
        ? (map['createdAt'] as Timestamp).toDate()
        : DateTime.now();
    final expires = map['expiresAt'] is Timestamp
        ? (map['expiresAt'] as Timestamp).toDate()
        : created.add(const Duration(hours: 24));

    return AdModel(
      id: docId,
      userId: map['userId'] as String? ?? '',
      authorName: map['authorName'] as String? ?? 'Nakliyeci',
      authorPhone: map['authorPhone'] as String? ?? '',
      companyName: map['companyName'] as String?,
      authorPhotoUrl: map['authorPhotoUrl'] as String?,
      isAuthorVerified: map['isAuthorVerified'] as bool? ?? false,
      content: map['content'] as String? ?? '',
      origin: map['origin'] as String? ?? 'Aksaray',
      destination: map['destination'] as String? ?? 'Türkiye Geneli',
      isPinned: map['isPinned'] as bool? ?? false,
      isExpired: map['isExpired'] as bool? ?? false,
      isGiven: map['isGiven'] as bool? ?? false,
      isDemo: map['isDemo'] as bool? ?? false,
      reportCount: map['reportCount'] as int? ?? 0,
      createdAt: created,
      expiresAt: expires,
    );
  }
}
