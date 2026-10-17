import 'package:cloud_firestore/cloud_firestore.dart';

class ReportModel {
  final String id;
  final String reporterId;
  final String targetAdId;
  final String targetUserId;
  final String reason;
  final String? note;
  final String status; // 'pending', 'resolved', 'dismissed'
  final DateTime createdAt;

  ReportModel({
    required this.id,
    required this.reporterId,
    required this.targetAdId,
    required this.targetUserId,
    required this.reason,
    this.note,
    this.status = 'pending',
    required this.createdAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'reporterId': reporterId,
      'targetAdId': targetAdId,
      'targetUserId': targetUserId,
      'reason': reason,
      'note': note,
      'status': status,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }

  factory ReportModel.fromMap(Map<String, dynamic> map, String docId) {
    return ReportModel(
      id: docId,
      reporterId: map['reporterId'] as String? ?? '',
      targetAdId: map['targetAdId'] as String? ?? '',
      targetUserId: map['targetUserId'] as String? ?? '',
      reason: map['reason'] as String? ?? 'Diger',
      note: map['note'] as String?,
      status: map['status'] as String? ?? 'pending',
      createdAt: map['createdAt'] is Timestamp
          ? (map['createdAt'] as Timestamp).toDate()
          : DateTime.now(),
    );
  }
}
