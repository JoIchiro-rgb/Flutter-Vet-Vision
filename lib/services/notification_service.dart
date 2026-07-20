import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:vet_vision/models/notification_model.dart';
import 'package:vet_vision/services/firestore_service.dart';

class NotificationService {
  final FirebaseMessaging _fcm = FirebaseMessaging.instance;
  final FirestoreService _firestore = FirestoreService();

  Future<void> initNotifications() async {
    NotificationSettings settings = await _fcm.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );

    if (settings.authorizationStatus != AuthorizationStatus.authorized) {
      print('User declined or has not granted permission');
      return;
    }

    String? token = await _fcm.getToken();
    if (token != null) {
      print('FCM Token: $token');
      await _saveTokenToFirestore(token);
    }

    _fcm.onTokenRefresh.listen((newToken) {
      print('FCM Token refreshed: $newToken');
      _saveTokenToFirestore(newToken);
    });

    FirebaseMessaging.onMessage.listen((RemoteMessage message) {
      print('Got a message whilst in foreground!');
      if (message.notification != null) {
        _storeNotificationFromMessage(message);
      }
    });

    FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);
  }

  Future<void> _saveTokenToFirestore(String token) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .update({
            'fcmTokens': FieldValue.arrayUnion([token]),
          })
          .catchError((e) {
            print('Error saving token: $e');
          });
    }
  }

  Future<void> _storeNotificationFromMessage(RemoteMessage message) async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) return;

      final notificationData = message.data;
      final notification = NotificationModel(
        notificationId: FirebaseFirestore.instance
            .collection('notification')
            .doc()
            .id,
        userId: user.uid,
        notificationType: notificationData['type'] ?? 'announcement',
        title:
            message.notification?.title ??
            notificationData['title'] ??
            'New Notification',
        message: message.notification?.body ?? notificationData['body'] ?? '',
        status: 'unread',
        createdAt: DateTime.now(),
        data: notificationData,
      );

      await _firestore.addNotification(notification);
    } catch (e) {
      print('Error storing notification: $e');
    }
  }

  // ✅ Fixed: Removed .orderBy() to avoid index requirement
  Stream<int> getUnreadCount(String userId) {
    return FirebaseFirestore.instance
        .collection('notification')
        .where('userId', isEqualTo: userId)
        .where('status', isEqualTo: 'unread')
        .snapshots()
        .map((snapshot) => snapshot.docs.length);
  }

  // ✅ Fixed: Removed .orderBy() to avoid index requirement
  // Sort in memory instead
  Stream<List<NotificationModel>> getNotifications(String userId) {
    return FirebaseFirestore.instance
        .collection('notification')
        .where('userId', isEqualTo: userId)
        .snapshots()
        .map((snapshot) {
          final notifications = snapshot.docs
              .map(
                (doc) => NotificationModel.fromMap(
                  doc.id,
                  doc.data() as Map<String, dynamic>,
                ),
              )
              .toList();
          // Sort in memory by createdAt (newest first)
          notifications.sort((a, b) => b.createdAt.compareTo(a.createdAt));
          return notifications;
        });
  }

  Future<void> markAsRead(String notificationId) async {
    await FirebaseFirestore.instance
        .collection('notification')
        .doc(notificationId)
        .update({'status': 'read'});
  }

  Future<void> markAllAsRead(String userId) async {
    final snapshot = await FirebaseFirestore.instance
        .collection('notification')
        .where('userId', isEqualTo: userId)
        .where('status', isEqualTo: 'unread')
        .get();
    for (var doc in snapshot.docs) {
      await doc.reference.update({'status': 'read'});
    }
  }

  Future<void> sendNotification({
    required String userId,
    required String title,
    required String body,
    String? type,
    Map<String, dynamic>? data,
  }) async {
    try {
      final notification = NotificationModel(
        notificationId: FirebaseFirestore.instance
            .collection('notification')
            .doc()
            .id,
        userId: userId,
        notificationType: type ?? 'announcement',
        title: title,
        message: body,
        status: 'unread',
        createdAt: DateTime.now(),
        data: data,
      );
      await _firestore.addNotification(notification);
    } catch (e) {
      print('Error sending notification: $e');
    }
  }

  Future<void> sendToAllCustomers({
    required String title,
    required String body,
    String? type,
  }) async {
    try {
      final customersSnapshot = await FirebaseFirestore.instance
          .collection('users')
          .where('role', isEqualTo: 'customer')
          .get();

      for (var doc in customersSnapshot.docs) {
        final userId = doc.id;
        await sendNotification(
          userId: userId,
          title: title,
          body: body,
          type: type,
        );
      }
    } catch (e) {
      print('Error sending to all customers: $e');
    }
  }
}

@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  print('Handling a background message: ${message.messageId}');
  try {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      final notificationData = message.data;
      final notif = {
        'userId': user.uid,
        'notificationType': notificationData['type'] ?? 'announcement',
        'title':
            message.notification?.title ??
            notificationData['title'] ??
            'New Notification',
        'message': message.notification?.body ?? notificationData['body'] ?? '',
        'status': 'unread',
        'createdAt': FieldValue.serverTimestamp(),
        'data': notificationData,
      };
      await FirebaseFirestore.instance.collection('notification').add(notif);
    }
  } catch (e) {
    print('Background notification store error: $e');
  }
}
