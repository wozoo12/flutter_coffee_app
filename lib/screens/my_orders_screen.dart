import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:intl/intl.dart';
import 'order_detail_screen.dart'; // Import trang chi tiết

class MyOrdersScreen extends StatefulWidget {
  const MyOrdersScreen({Key? key}) : super(key: key);

  @override
  State<MyOrdersScreen> createState() => _MyOrdersScreenState();
}

class _MyOrdersScreenState extends State<MyOrdersScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final User? user = FirebaseAuth.instance.currentUser;

  // Rút gọn còn 2 danh sách
  List<Map<dynamic, dynamic>> _activeOrders = [];   // Đang thực hiện (Pending, Processing, Shipping)
  List<Map<dynamic, dynamic>> _historyOrders = [];  // Lịch sử (Completed, Cancelled)

  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    // Sửa length thành 2 Tab
    _tabController = TabController(length: 2, vsync: this);
    _fetchOrders();
  }

  Future<void> _fetchOrders() async {
    if (user == null) return;

    try {
      final ref = FirebaseDatabase.instance.ref('orders');
      final snapshot = await ref.get();

      if (snapshot.exists) {
        final data = Map<dynamic, dynamic>.from(snapshot.value as Map);

        List<Map<dynamic, dynamic>> active = [];
        List<Map<dynamic, dynamic>> history = [];

        data.forEach((key, value) {
          final order = Map<dynamic, dynamic>.from(value);
          order['key'] = key;

          if (order['userId'] == user!.uid) {
            String status = order['status'] ?? 'pending';

            // --- LOGIC PHÂN LOẠI MỚI ---
            if (status == 'completed' || status == 'cancelled') {
              // Đã xong -> Vào Lịch sử
              history.add(order);
            } else {
              // Còn lại (pending, paid, processing, shipping) -> Vào Đang thực hiện
              active.add(order);
            }
          }
        });

        // Hàm sắp xếp ngày giảm dần
        int sortFunc(a, b) {
          try {
            return DateTime.parse(b['orderDate']).compareTo(DateTime.parse(a['orderDate']));
          } catch (e) { return 0; }
        }

        active.sort(sortFunc);
        history.sort(sortFunc);

        if (mounted) {
          setState(() {
            _activeOrders = active;
            _historyOrders = history;
            _isLoading = false;
          });
        }
      } else {
        if (mounted) setState(() => _isLoading = false);
      }
    } catch (e) {
      print("Lỗi tải đơn hàng: $e");
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.orange[50],
      appBar: AppBar(
        title: const Text('Đơn hàng của tôi', style: TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF372D24))),
        backgroundColor: Colors.white,
        elevation: 0,
        iconTheme: const IconThemeData(color: Color(0xFF372D24)),
        bottom: TabBar(
          controller: _tabController,
          labelColor: const Color(0xFFD97706),
          unselectedLabelColor: Colors.grey,
          indicatorColor: const Color(0xFFD97706),
          indicatorWeight: 3,
          labelStyle: const TextStyle(fontWeight: FontWeight.bold),
          tabs: const [
            Tab(text: "Đang thực hiện"), // Gom tất cả đơn đang chạy vào đây
            Tab(text: "Lịch sử"),        // Đơn đã xong/hủy
          ],
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: Color(0xFFD97706)))
          : TabBarView(
        controller: _tabController,
        children: [
          _buildOrderList(_activeOrders, "Bạn không có đơn hàng nào đang thực hiện"),
          _buildOrderList(_historyOrders, "Bạn chưa có lịch sử đơn hàng"),
        ],
      ),
    );
  }

  Widget _buildOrderList(List<Map<dynamic, dynamic>> orders, String emptyMessage) {
    if (orders.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.assignment_outlined, size: 60, color: Colors.grey[300]),
            const SizedBox(height: 16),
            Text(emptyMessage, style: TextStyle(color: Colors.grey[500])),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _fetchOrders,
      color: const Color(0xFFD97706),
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: orders.length,
        itemBuilder: (context, index) {
          return _buildOrderCard(orders[index]);
        },
      ),
    );
  }

  Widget _buildOrderCard(Map<dynamic, dynamic> order) {
    final currencyFormatter = NumberFormat.currency(locale: 'vi_VN', symbol: 'đ');
    final items = order['items'] as List<dynamic>? ?? [];
    final firstItem = items.isNotEmpty ? items[0] : {};
    final int otherItemsCount = items.length - 1;
    final double totalAmount = double.parse((order['totalAmount'] ?? 0).toString());
    final String status = order['status'] ?? 'pending';

    // Màu sắc trạng thái
    Color statusColor;
    String statusText;
    switch (status) {
      case 'pending': statusColor = Colors.orange; statusText = 'Chờ xác nhận'; break;
      case 'processing': statusColor = Colors.orange; statusText = 'Đang chuẩn bị'; break;
      case 'shipping': statusColor = Colors.blue; statusText = 'Đang giao hàng'; break; // Vẫn hiện màu xanh nhưng nằm trong tab Đang thực hiện
      case 'completed': statusColor = Colors.green; statusText = 'Giao thành công'; break;
      case 'cancelled': statusColor = Colors.red; statusText = 'Đã hủy'; break;
      default: statusColor = Colors.grey; statusText = 'Đang xử lý';
    }

    return Card(
      elevation: 2,
      margin: const EdgeInsets.only(bottom: 16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => OrderDetailScreen(orderData: order),
            ),
          ).then((_) => _fetchOrders());
        },
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(color: statusColor.withOpacity(0.1), borderRadius: BorderRadius.circular(4)),
                    child: Text(statusText, style: TextStyle(color: statusColor, fontWeight: FontWeight.bold, fontSize: 12)),
                  ),
                  Text(
                    DateFormat('dd/MM HH:mm').format(DateTime.parse(order['orderDate'])),
                    style: TextStyle(color: Colors.grey[500], fontSize: 12),
                  ),
                ],
              ),
              const Divider(height: 24),

              // Body
              Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: Image.network(
                      firstItem['imageUrl'] ?? '',
                      width: 60, height: 60, fit: BoxFit.cover,
                      errorBuilder: (c,e,s)=>Container(width:60,height:60,color:Colors.grey[200], child: const Icon(Icons.fastfood, color: Colors.grey)),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(firstItem['name'] ?? 'Sản phẩm', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                        const SizedBox(height: 4),
                        Text(
                          otherItemsCount > 0 ? "Và $otherItemsCount món khác" : "Số lượng: ${firstItem['quantity']}",
                          style: TextStyle(color: Colors.grey[600], fontSize: 13),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // Footer
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  const Text("Tổng thanh toán: ", style: TextStyle(fontSize: 13)),
                  Text(currencyFormatter.format(totalAmount), style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFFD97706), fontSize: 16)),
                ],
              )
            ],
          ),
        ),
      ),
    );
  }
}