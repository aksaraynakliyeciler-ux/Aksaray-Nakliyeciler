import 'package:cloud_firestore/cloud_firestore.dart';

class TakeoverRequestModel {
  final String id;
  final String phoneNumber;
  final String requesterUid;
  final String? previousUid;
  final String status; // 'pending', 'approved', 'rejected'
  final DateTime requestedAt;
  final DateTime? approvedAt;

  TakeoverRequestModel({
    required this.id,
    required this.phoneNumber,
    required this.requesterUid,
    this.previousUid,
    this.status = 'pending',
    required this.requestedAt,
    this.approvedAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'phoneNumber': phoneNumber,
      'requesterUid': requesterUid,
      'previousUid': previousUid,
      'status': status,
      'requestedAt': Timestamp.fromDate(requestedAt),
      'approvedAt': approvedAt != null ? Timestamp.fromDate(approvedAt!) : null,
    };
  }

  factory TakeoverRequestModel.fromMap(Map<String, dynamic> map, String docId) {
    return TakeoverRequestModel(
      id: docId,
      phoneNumber: map['phoneNumber'] as String? ?? '',
      requesterUid: map['requesterUid'] as String? ?? '',
      previousUid: map['previousUid'] as String?,
      status: map['status'] as String? ?? 'pending',
      requestedAt: map['requestedAt'] is Timestamp
          ? (map['requestedAt'] as Timestamp).toDate()
          : DateTime.now(),
      approvedAt: map['approvedAt'] is Timestamp
          ? (map['approvedAt'] as Timestamp).toDate()
          : null,
    );
  }
}
