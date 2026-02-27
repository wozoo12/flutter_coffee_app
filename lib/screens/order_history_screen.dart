import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:intl/intl.dart'; // Cần package intl để format ngày và tiền
import 'order_detail_screen.dart';

class OrderHistoryScreen extends StatefulWidget {
  const OrderHistoryScreen({Key? key}) : super(key: key);

  @override
  State<OrderHistoryScreen> createState() => _OrderHistoryScreenState();
}

class _OrderHistoryScreenState extends State<OrderHistoryScreen> {
  final user = FirebaseAuth.instance.currentUser;
  // Màu chủ đạo theme mới
  final Color primaryColor = const Color(0xFF372D24);
  final Color accentColor = const Color(0xFFD97706);
  final Color backgroundColor = const Color(0xFFFFF7ED);

  @override
  Widget build(BuildContext context) {
    if (user == null) {
      return const Scaffold(body: Center(child: Text("Vui lòng đăng nhập")));
    }

    final Query ordersQuery = FirebaseDatabase.instance
        .ref('orders')
        .orderByChild('userId')
        .equalTo(user!.uid);

    return Scaffold(
      backgroundColor: backgroundColor,
      // AppBar gốc chỉ để hiển thị tiêu đề và nút back
      appBar: AppBar(
        title: Text('Lịch sử đơn hàng', style: TextStyle(color: primaryColor, fontWeight: FontWeight.bold)),
        backgroundColor: backgroundColor,
        elevation: 0,
        centerTitle: true,
        iconTheme: IconThemeData(color: primaryColor),
      ),
      body: StreamBuilder<DatabaseEvent>(
        stream: ordersQuery.onValue,
        builder: (context, snapshot) {
          // 1. Trạng thái đang tải
          if (snapshot.connectionState == ConnectionState.waiting) {
            return Center(child: CircularProgressIndicator(color: accentColor));
          }

          // 2. Trạng thái có lỗi
          if (snapshot.hasError) {
            return Center(child: Text('Đã có lỗi xảy ra!', style: TextStyle(color: primaryColor)));
          }

          // 3. Trạng thái không có dữ liệu
          if (!snapshot.hasData || snapshot.data!.snapshot.value == null) {
            return _buildEmptyState();
          }

          // 4. Xử lý dữ liệu khi có đơn hàng
          final mapData = snapshot.data!.snapshot.value as Map<dynamic, dynamic>;
          List<Map<String, dynamic>> ordersList = [];

          mapData.forEach((key, value) {
            final order = Map<String, dynamic>.from(value);
            order['orderId'] = key; // Lưu ID để xóa
            ordersList.add(order);
          });

          // Sắp xếp: Mới nhất lên đầu
          ordersList.sort((a, b) {
            DateTime dateA = DateTime.parse(a['orderDate']);
            DateTime dateB = DateTime.parse(b['orderDate']);
            return dateB.compareTo(dateA);
          });

          // --- ĐÃ XÓA BỎ ĐOẠN CODE GÂY LỖI LOOP SETSTATE TẠI ĐÂY ---

          // Sử dụng Scaffold lồng nhau để cập nhật nút xóa trên AppBar
          return Scaffold(
            backgroundColor: Colors.transparent, // Nền trong suốt để thấy nền gốc
            appBar: AppBar(
              backgroundColor: Colors.transparent,
              elevation: 0,
              automaticallyImplyLeading: false, // Không hiện lại nút back
              toolbarHeight: ordersList.isNotEmpty ? kToolbarHeight : 0, // Ẩn toolbar nếu không có nút xóa
              actions: [
                // Chỉ hiện nút xóa tất cả nếu danh sách không rỗng
                if (ordersList.isNotEmpty)
                  IconButton(
                    onPressed: () => _showDeleteAllConfirmDialog(ordersList),
                    icon: const Icon(Icons.delete_sweep_outlined, color: Colors.red),
                    tooltip: 'Xóa tất cả lịch sử',
                  ),
                const SizedBox(width: 16),
              ],
            ),
            body: ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              itemCount: ordersList.length,
              separatorBuilder: (context, index) => const SizedBox(height: 16),
              itemBuilder: (context, index) {
                return _buildOrderItemCard(ordersList[index]);
              },
            ),
          );
        },
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.history_toggle_off_rounded, size: 100, color: Colors.grey[300]),
          const SizedBox(height: 24),
          Text('Chưa có đơn hàng nào', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: primaryColor)),
        ],
      ),
    );
  }

  // --- Hàm phụ: Vẽ thẻ cho từng đơn hàng (Có chức năng vuốt xóa) ---
  Widget _buildOrderItemCard(Map<String, dynamic> orderData) {
    final currencyFormatter = NumberFormat.currency(locale: 'vi_VN', symbol: 'đ');
    final dateFormatter = DateFormat('dd/MM/yyyy HH:mm');

    final DateTime orderDate = DateTime.parse(orderData['orderDate']);
    final String status = orderData['status'] ?? 'pending';
    final double totalAmount = double.parse(orderData['totalAmount'].toString());
    final List<dynamic> items = orderData['items'] ?? [];
    final String orderId = orderData['orderId'];

    return Dismissible(
      key: Key(orderId),
      direction: DismissDirection.endToStart, // Vuốt từ phải sang trái
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        decoration: BoxDecoration(
          color: Colors.red[100],
          borderRadius: BorderRadius.circular(20),
        ),
        child: Icon(Icons.delete_forever_rounded, color: Colors.red[700], size: 32),
      ),
      confirmDismiss: (direction) async {
        return await showDialog(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('Xóa lịch sử đơn này?'),
            content: const Text('Hành động này chỉ xóa khỏi lịch sử thiết bị, không ảnh hưởng đến đơn hàng phía cửa hàng.'),
            actions: [
              TextButton(child: const Text('Hủy'), onPressed: () => Navigator.of(ctx).pop(false)),
              TextButton(
                child: const Text('Xóa', style: TextStyle(color: Colors.red)),
                onPressed: () => Navigator.of(ctx).pop(true),
              ),
            ],
          ),
        );
      },
      onDismissed: (direction) async {
        // Xóa trên Firebase
        await FirebaseDatabase.instance.ref('orders/$orderId').remove();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Đã xóa đơn hàng khỏi lịch sử')),
          );
        }
      },
      child: GestureDetector(
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => OrderDetailScreen(orderData: orderData)),
          );
        },
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            boxShadow: [BoxShadow(color: primaryColor.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, 4))],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Dòng 1: Ngày và Trạng thái
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    dateFormatter.format(orderDate),
                    style: TextStyle(fontSize: 14, color: Colors.grey[600], fontWeight: FontWeight.bold),
                  ),
                  _buildStatusChip(status),
                ],
              ),
              const Divider(height: 24),

              // Dòng 2: Tóm tắt món
              Text('${items.length} món:', style: TextStyle(color: primaryColor, fontWeight: FontWeight.bold)),
              const SizedBox(height: 4),
              Text(
                items.map((item) => "${item['name']} (x${item['quantity']})").join(', '),
                style: TextStyle(color: Colors.grey[800], fontSize: 15),
                maxLines: 2, overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 16),

              // Dòng 3: Tổng tiền
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  const Text('Tổng cộng: ', style: TextStyle(fontSize: 16)),
                  Text(
                    currencyFormatter.format(totalAmount),
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: accentColor),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  // --- Hàm xử lý xóa tất cả ---
  Future<void> _showDeleteAllConfirmDialog(List<Map<String, dynamic>> ordersList) async {
    final shouldDelete = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Xóa TẤT CẢ lịch sử?', style: TextStyle(color: Colors.red)),
        content: Text('Bạn sắp xóa ${ordersList.length} đơn hàng khỏi lịch sử. Hành động này không thể hoàn tác.'),
        actions: [
          TextButton(child: const Text('Hủy'), onPressed: () => Navigator.pop(ctx, false)),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Xóa tất cả'),
          ),
        ],
      ),
    );

    if (shouldDelete == true) {
      try {
        Map<String, Object?> updates = {};
        for (var order in ordersList) {
          updates['orders/${order['orderId']}'] = null;
        }
        await FirebaseDatabase.instance.ref().update(updates);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Đã xóa ${ordersList.length} đơn hàng.')));
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Lỗi khi xóa: $e'), backgroundColor: Colors.red));
        }
      }
    }
  }

  // --- Widget Chip trạng thái (Update UI theme mới) ---
  Widget _buildStatusChip(String status) {
    Color chipColor;
    String statusText;
    switch (status) {
      case 'pending': chipColor = Colors.orange; statusText = 'Chờ xử lý'; break;
      case 'shipping': chipColor = Colors.blue; statusText = 'Đang giao'; break;
      case 'completed': chipColor = Colors.green; statusText = 'Hoàn tất'; break;
      case 'cancelled': chipColor = Colors.red; statusText = 'Đã hủy'; break;
      default: chipColor = Colors.grey; statusText = status;
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: chipColor.withOpacity(0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: chipColor.withOpacity(0.5)),
      ),
      child: Text(statusText, style: TextStyle(color: chipColor, fontWeight: FontWeight.bold, fontSize: 12)),
    );
  }
}