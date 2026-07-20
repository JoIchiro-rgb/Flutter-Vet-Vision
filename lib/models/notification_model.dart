import 'package:cloud_firestore/cloud_firestore.dart';

class NotificationModel {
  final String notificationId;
  final String userId;
  final String notificationType;
  final String title;
  final String message;
  final String status;
  final DateTime createdAt;
  final Map<String, dynamic>? data;

  NotificationModel({
    required this.notificationId,
    required this.userId,
    required this.notificationType,
    required this.title,
    required this.message,
    required this.status,
    required this.createdAt,
    this.data,
  });

  Map<String, dynamic> toMap() {
    return {
      'notificationId': notificationId,
      'userId': userId,
      'notificationType': notificationType,
      'title': title,
      'message': message,
      'status': status,
      'createdAt': createdAt.toIso8601String(),
      'data': data,
    };
  }

  static DateTime _parseDateTime(dynamic value) {
    if (value is Timestamp) return value.toDate();
    if (value is String) return DateTime.parse(value);
    return DateTime.now();
  }

  factory NotificationModel.fromMap(String id, Map<String, dynamic> map) {
    return NotificationModel(
      notificationId: id,
      userId: map['userId'] ?? '',
      notificationType: map['notificationType'] ?? 'announcement',
      title: map['title'] ?? '',
      message: map['message'] ?? '',
      status: map['status'] ?? 'unread',
      createdAt: _parseDateTime(map['createdAt']),
      data: map['data'],
    );
  }
}
