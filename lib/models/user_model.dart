import 'package:cloud_firestore/cloud_firestore.dart';

class UserModel {
  final String id;
  final String phoneNumber;
  final String displayName;
  final String? companyName;
  final String? photoUrl;
  final String role; // 'user' or 'admin'
  final bool verifiedBadge;
  final bool isDemo;
  final bool kvkkAccepted;
  final DateTime kvkkAcceptedAt;
  final bool termsAccepted;
  final bool phoneShareAccepted;
  final bool isSubscribed;
  final DateTime? subscriptionExpiresAt;
  final bool isAccountClosed;
  final DateTime createdAt;
  final DateTime updatedAt;

  UserModel({
    required this.id,
    required this.phoneNumber,
    required this.displayName,
    this.companyName,
    this.photoUrl,
    this.role = 'user',
    this.verifiedBadge = false,
    this.isDemo = false,
    required this.kvkkAccepted,
    required this.kvkkAcceptedAt,
    required this.termsAccepted,
    required this.phoneShareAccepted,
    this.isSubscribed = false,
    this.subscriptionExpiresAt,
    this.isAccountClosed = false,
    required this.createdAt,
    required this.updatedAt,
  });

  bool get isAdmin => role == 'admin';

  UserModel copyWith({
    String? id,
    String? phoneNumber,
    String? displayName,
    String? companyName,
    String? photoUrl,
    String? role,
    bool? verifiedBadge,
    bool? isDemo,
    bool? kvkkAccepted,
    DateTime? kvkkAcceptedAt,
    bool? termsAccepted,
    bool? phoneShareAccepted,
    bool? isSubscribed,
    DateTime? subscriptionExpiresAt,
    bool? isAccountClosed,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return UserModel(
      id: id ?? this.id,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      displayName: displayName ?? this.displayName,
      companyName: companyName ?? this.companyName,
      photoUrl: photoUrl ?? this.photoUrl,
      role: role ?? this.role,
      verifiedBadge: verifiedBadge ?? this.verifiedBadge,
      isDemo: isDemo ?? this.isDemo,
      kvkkAccepted: kvkkAccepted ?? this.kvkkAccepted,
      kvkkAcceptedAt: kvkkAcceptedAt ?? this.kvkkAcceptedAt,
      termsAccepted: termsAccepted ?? this.termsAccepted,
      phoneShareAccepted: phoneShareAccepted ?? this.phoneShareAccepted,
      isSubscribed: isSubscribed ?? this.isSubscribed,
      subscriptionExpiresAt: subscriptionExpiresAt ?? this.subscriptionExpiresAt,
      isAccountClosed: isAccountClosed ?? this.isAccountClosed,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'phoneNumber': phoneNumber,
      'displayName': displayName,
      'companyName': companyName,
      'photoUrl': photoUrl,
      'role': role,
      'verifiedBadge': verifiedBadge,
      'isDemo': isDemo,
      'kvkkAccepted': kvkkAccepted,
      'kvkkAcceptedAt': Timestamp.fromDate(kvkkAcceptedAt),
      'termsAccepted': termsAccepted,
      'phoneShareAccepted': phoneShareAccepted,
      'isSubscribed': isSubscribed,
      'subscriptionExpiresAt': subscriptionExpiresAt != null
          ? Timestamp.fromDate(subscriptionExpiresAt!)
          : null,
      'isAccountClosed': isAccountClosed,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
    };
  }

  factory UserModel.fromMap(Map<String, dynamic> map, String docId) {
    return UserModel(
      id: docId,
      phoneNumber: map['phoneNumber'] as String? ?? '',
      displayName: map['displayName'] as String? ?? 'Kullanıcı',
      companyName: map['companyName'] as String?,
      photoUrl: map['photoUrl'] as String?,
      role: map['role'] as String? ?? 'user',
      verifiedBadge: map['verifiedBadge'] as bool? ?? false,
      isDemo: map['isDemo'] as bool? ?? false,
      kvkkAccepted: map['kvkkAccepted'] as bool? ?? false,
      kvkkAcceptedAt: map['kvkkAcceptedAt'] is Timestamp
          ? (map['kvkkAcceptedAt'] as Timestamp).toDate()
          : DateTime.now(),
      termsAccepted: map['termsAccepted'] as bool? ?? false,
      phoneShareAccepted: map['phoneShareAccepted'] as bool? ?? false,
      isSubscribed: map['isSubscribed'] as bool? ?? false,
      subscriptionExpiresAt: map['subscriptionExpiresAt'] is Timestamp
          ? (map['subscriptionExpiresAt'] as Timestamp).toDate()
          : null,
      isAccountClosed: map['isAccountClosed'] as bool? ?? false,
      createdAt: map['createdAt'] is Timestamp
          ? (map['createdAt'] as Timestamp).toDate()
          : DateTime.now(),
      updatedAt: map['updatedAt'] is Timestamp
          ? (map['updatedAt'] as Timestamp).toDate()
          : DateTime.now(),
    );
  }
}
