import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class ElectronicInvoiceScreen extends StatelessWidget {
  final Map<dynamic, dynamic> orderData;

  const ElectronicInvoiceScreen({Key? key, required this.orderData}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final currencyFormatter = NumberFormat.currency(locale: 'vi_VN', symbol: 'đ');
    final dateFormatter = DateFormat('dd/MM/yyyy HH:mm');

    // Parse dữ liệu an toàn
    final DateTime orderDate = DateTime.tryParse(orderData['orderDate'].toString()) ?? DateTime.now();
    // Tạo mã hiển thị ngắn gọn
    final String displayId = orderData['orderId'] ?? orderDate.millisecondsSinceEpoch.toString().substring(8);

    final List<dynamic> rawItems = orderData['items'] ?? [];
    final List<Map<String, dynamic>> items = rawItems.map((e) => Map<String, dynamic>.from(e)).toList();

    final double totalAmount = double.parse((orderData['totalAmount'] ?? 0).toString());
    final double subTotal = double.parse((orderData['subTotal'] ?? 0).toString());
    final double shippingFee = double.parse((orderData['shippingFee'] ?? 0).toString());
    final double discountAmount = double.parse((orderData['discountAmount'] ?? 0).toString());

    // Lấy tên khách hàng
    final shippingInfo = orderData['shippingInfo'] != null ? Map<dynamic, dynamic>.from(orderData['shippingInfo']) : {};
    final String customerName = shippingInfo['name'] ?? 'Khách lẻ';

    return Scaffold(
      backgroundColor: Colors.grey[200],
      appBar: AppBar(
        title: const Text("Hóa đơn điện tử", style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
        backgroundColor: Colors.white,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.black),
        actions: [
          IconButton(
            icon: const Icon(Icons.share),
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Tính năng chia sẻ đang phát triển")));
            },
          )
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            // TỜ HÓA ĐƠN
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(10),
                boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 10, offset: const Offset(0, 5))],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  // 1. Header Hóa Đơn
                  const Icon(Icons.coffee_rounded, size: 50, color: Color(0xFF372D24)),
                  const SizedBox(height: 10),
                  const Text("BEAN & BREW", style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, letterSpacing: 1)),
                  const Text("Hóa đơn thanh toán", style: TextStyle(fontSize: 16, color: Colors.grey)),
                  const SizedBox(height: 20),
                  const Divider(thickness: 2, color: Colors.black),
                  const SizedBox(height: 20),

                  // 2. Thông tin chung
                  _buildRow("Mã đơn hàng:", "#$displayId", isBold: true),
                  _buildRow("Ngày lập:", dateFormatter.format(DateTime.now())),
                  _buildRow("Ngày đặt:", dateFormatter.format(orderDate)),
                  _buildRow("Khách hàng:", customerName),
                  const SizedBox(height: 20),

                  // --- [SỬA LỖI TẠI ĐÂY] ---
                  // Thay vì dashed (lỗi), ta dùng Divider nét liền màu xám
                  const Divider(color: Colors.grey, thickness: 1),
                  // -------------------------

                  const SizedBox(height: 20),

                  // 3. Danh sách món
                  ...items.map((item) {
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12.0),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text("${item['quantity']}x ", style: const TextStyle(fontWeight: FontWeight.bold)),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(item['name'], style: const TextStyle(fontWeight: FontWeight.bold)),
                                if (item['size'] != null && item['size'].toString().isNotEmpty)
                                  Text("Size: ${item['size']}", style: const TextStyle(fontSize: 12, color: Colors.grey)),
                              ],
                            ),
                          ),
                          Text(currencyFormatter.format(item['total'])),
                        ],
                      ),
                    );
                  }).toList(),

                  const SizedBox(height: 20),
                  const Divider(),
                  const SizedBox(height: 10),

                  // 4. Tổng kết tiền
                  _buildRow("Tạm tính:", currencyFormatter.format(subTotal)),
                  _buildRow("Phí vận chuyển:", currencyFormatter.format(shippingFee)),
                  if (discountAmount > 0)
                    _buildRow("Giảm giá:", "-${currencyFormatter.format(discountAmount)}"),

                  const SizedBox(height: 10),
                  const Divider(thickness: 2, color: Colors.black),
                  const SizedBox(height: 10),
                  _buildRow("TỔNG THANH TOÁN:", currencyFormatter.format(totalAmount), isBold: true, fontSize: 18),

                  const SizedBox(height: 40),

                  // 5. Footer
                  const Text("Cảm ơn quý khách!", style: TextStyle(fontStyle: FontStyle.italic)),
                  const SizedBox(height: 5),
                  const Text("Hẹn gặp lại", style: TextStyle(fontWeight: FontWeight.bold)),
                ],
              ),
            ),

            // Hiệu ứng mép giấy rách (Trang trí)
            Container(
              height: 10,
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(bottom: Radius.circular(10)),
              ),
            )
          ],
        ),
      ),
    );
  }

  Widget _buildRow(String label, String value, {bool isBold = false, double fontSize = 14}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: TextStyle(fontSize: fontSize, color: Colors.black54)),
          Text(value, style: TextStyle(fontSize: fontSize, fontWeight: isBold ? FontWeight.bold : FontWeight.normal, color: Colors.black)),
        ],
      ),
    );
  }
}