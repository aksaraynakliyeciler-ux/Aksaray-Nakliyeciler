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

  Map<String, dynamic> toJson() {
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
      'createdAt': createdAt.toIso8601String(),
      'expiresAt': expiresAt.toIso8601String(),
    };
  }

  factory AdModel.fromJson(Map<String, dynamic> json) {
    DateTime created = DateTime.now();
    if (json['createdAt'] != null) {
      if (json['createdAt'] is String) {
        created = DateTime.tryParse(json['createdAt'] as String) ?? DateTime.now();
      } else if (json['createdAt'] is int) {
        created = DateTime.fromMillisecondsSinceEpoch(json['createdAt'] as int);
      }
    }

    DateTime expires = created.add(const Duration(hours: 24));
    if (json['expiresAt'] != null) {
      if (json['expiresAt'] is String) {
        expires = DateTime.tryParse(json['expiresAt'] as String) ?? expires;
      } else if (json['expiresAt'] is int) {
        expires = DateTime.fromMillisecondsSinceEpoch(json['expiresAt'] as int);
      }
    }

    return AdModel(
      id: json['id'] as String? ?? '',
      userId: json['userId'] as String? ?? '',
      authorName: json['authorName'] as String? ?? 'Nakliyeci',
      authorPhone: json['authorPhone'] as String? ?? '',
      companyName: json['companyName'] as String?,
      authorPhotoUrl: json['authorPhotoUrl'] as String?,
      isAuthorVerified: json['isAuthorVerified'] as bool? ?? false,
      content: json['content'] as String? ?? '',
      origin: json['origin'] as String? ?? 'Aksaray',
      destination: json['destination'] as String? ?? 'Türkiye Geneli',
      isPinned: json['isPinned'] as bool? ?? false,
      isExpired: json['isExpired'] as bool? ?? false,
      isGiven: json['isGiven'] as bool? ?? false,
      isDemo: json['isDemo'] as bool? ?? false,
      reportCount: json['reportCount'] as int? ?? 0,
      createdAt: created,
      expiresAt: expires,
    );
  }

  factory AdModel.fromMap(Map<String, dynamic> map, String docId) {
    DateTime created = DateTime.now();
    if (map['createdAt'] is Timestamp) {
      created = (map['createdAt'] as Timestamp).toDate();
    } else if (map['createdAt'] is String) {
      created = DateTime.tryParse(map['createdAt'] as String) ?? DateTime.now();
    } else if (map['createdAt'] is int) {
      created = DateTime.fromMillisecondsSinceEpoch(map['createdAt'] as int);
    }

    DateTime expires = created.add(const Duration(hours: 24));
    if (map['expiresAt'] is Timestamp) {
      expires = (map['expiresAt'] as Timestamp).toDate();
    } else if (map['expiresAt'] is String) {
      expires = DateTime.tryParse(map['expiresAt'] as String) ?? expires;
    } else if (map['expiresAt'] is int) {
      expires = DateTime.fromMillisecondsSinceEpoch(map['expiresAt'] as int);
    }

    return AdModel(
      id: docId.isNotEmpty ? docId : (map['id'] as String? ?? ''),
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
