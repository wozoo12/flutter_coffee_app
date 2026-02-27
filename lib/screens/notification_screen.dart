import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:intl/intl.dart';
import '../services/notification_service.dart';

class NotificationScreen extends StatefulWidget {
  const NotificationScreen({Key? key}) : super(key: key);

  @override
  State<NotificationScreen> createState() => _NotificationScreenState();
}

class _NotificationScreenState extends State<NotificationScreen> {
  final User? user = FirebaseAuth.instance.currentUser;

  @override
  Widget build(BuildContext context) {
    if (user == null) return const Scaffold(body: Center(child: Text("Vui lòng đăng nhập")));

    return Scaffold(
      backgroundColor: const Color(0xFFFFF7ED),
      appBar: AppBar(
        title: const Text("Thông báo", style: TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF372D24))),
        backgroundColor: Colors.white,
        elevation: 0,
        iconTheme: const IconThemeData(color: Color(0xFF372D24)),
        actions: [
          IconButton(
            icon: const Icon(Icons.done_all),
            tooltip: "Đánh dấu đã đọc tất cả",
            onPressed: () {
              NotificationService.markAllAsRead();
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Đã đánh dấu đã đọc tất cả")));
            },
          )
        ],
      ),
      body: StreamBuilder(
        stream: FirebaseDatabase.instance.ref('notifications/${user!.uid}').orderByChild('createdAt').onValue,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator(color: Color(0xFFD97706)));
          }

          if (!snapshot.hasData || snapshot.data?.snapshot.value == null) {
            return _buildEmptyState();
          }

          // Convert Data & Sort
          final data = Map<dynamic, dynamic>.from(snapshot.data!.snapshot.value as Map);
          List<Map<String, dynamic>> notifications = [];
          data.forEach((key, value) {
            final item = Map<String, dynamic>.from(value);
            item['key'] = key;
            notifications.add(item);
          });

          // Sắp xếp mới nhất lên đầu
          notifications.sort((a, b) => b['createdAt'].compareTo(a['createdAt']));

          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: notifications.length,
            separatorBuilder: (_, __) => const SizedBox(height: 12),
            itemBuilder: (context, index) => _buildNotificationItem(notifications[index]),
          );
        },
      ),
    );
  }

  Widget _buildNotificationItem(Map<String, dynamic> item) {
    bool isRead = item['isRead'] ?? false;
    String type = item['type'] ?? 'system';
    DateTime date = DateTime.tryParse(item['createdAt']) ?? DateTime.now();
    String timeStr = DateFormat('HH:mm dd/MM/yyyy').format(date);

    IconData icon;
    Color iconColor;
    if (type == 'order') {
      icon = Icons.local_shipping;
      iconColor = Colors.blue;
    } else if (type == 'voucher') {
      icon = Icons.confirmation_number;
      iconColor = Colors.orange;
    } else {
      icon = Icons.notifications;
      iconColor = Colors.green;
    }

    return Dismissible(
      key: Key(item['key']),
      background: Container(color: Colors.red, alignment: Alignment.centerRight, padding: const EdgeInsets.only(right: 20), child: const Icon(Icons.delete, color: Colors.white)),
      onDismissed: (direction) {
        FirebaseDatabase.instance.ref('notifications/${user!.uid}/${item['key']}').remove();
      },
      child: InkWell(
        onTap: () {
          if (!isRead) NotificationService.markAsRead(item['key']);
          // Xử lý điều hướng nếu cần (dựa vào relatedId)
        },
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: isRead ? Colors.white : Colors.blue[50], // Chưa đọc thì màu xanh nhạt
            borderRadius: BorderRadius.circular(12),
            boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 5, offset: const Offset(0, 2))],
            border: !isRead ? Border.all(color: Colors.blue.withOpacity(0.3)) : null,
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(color: iconColor.withOpacity(0.1), shape: BoxShape.circle),
                child: Icon(icon, color: iconColor, size: 24),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(item['title'] ?? '', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: const Color(0xFF372D24))),
                    const SizedBox(height: 4),
                    Text(item['body'] ?? '', style: TextStyle(fontSize: 13, color: Colors.grey[700])),
                    const SizedBox(height: 8),
                    Text(timeStr, style: TextStyle(fontSize: 11, color: Colors.grey[400])),
                  ],
                ),
              ),
              if (!isRead)
                Container(width: 10, height: 10, decoration: const BoxDecoration(color: Colors.red, shape: BoxShape.circle))
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.notifications_off_outlined, size: 80, color: Colors.grey[300]),
          const SizedBox(height: 16),
          const Text("Chưa có thông báo nào", style: TextStyle(color: Colors.grey)),
        ],
      ),
    );
  }
}