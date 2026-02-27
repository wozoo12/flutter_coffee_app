import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';

class NotificationService {
  // Gửi thông báo lên Firebase
  static Future<void> sendNotification({
    required String title,
    required String body,
    String type = 'system', // order, voucher, system
    String? relatedId,      // ID đơn hàng hoặc voucher liên quan
  }) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    try {
      final db = FirebaseDatabase.instance.ref();
      final notiRef = db.child('notifications/${user.uid}').push();

      await notiRef.set({
        'id': notiRef.key,
        'title': title,
        'body': body,
        'type': type,
        'isRead': false,
        'relatedId': relatedId ?? '',
        'createdAt': DateTime.now().toIso8601String(),
      });
    } catch (e) {
      print("Lỗi gửi thông báo: $e");
    }
  }

  // Đánh dấu tất cả là đã đọc
  static Future<void> markAllAsRead() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    final ref = FirebaseDatabase.instance.ref('notifications/${user.uid}');
    final snapshot = await ref.get();

    if (snapshot.exists) {
      final data = Map<String, dynamic>.from(snapshot.value as Map);
      data.forEach((key, value) {
        ref.child(key).update({'isRead': true});
      });
    }
  }

  // Đánh dấu 1 cái là đã đọc
  static Future<void> markAsRead(String notificationId) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    await FirebaseDatabase.instance.ref('notifications/${user.uid}/$notificationId').update({'isRead': true});
  }
}