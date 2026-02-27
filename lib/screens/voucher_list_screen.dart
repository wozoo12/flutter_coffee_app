import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:intl/intl.dart';
import 'main_screen.dart'; // Import MainScreen để chuyển trang khi bấm Dùng ngay

class VoucherListScreen extends StatefulWidget {
  final bool isSelectionMode; // True: Mở từ Giỏ hàng, False: Mở từ Profile

  const VoucherListScreen({super.key, this.isSelectionMode = false});

  @override
  State<VoucherListScreen> createState() => _VoucherListScreenState();
}

class _VoucherListScreenState extends State<VoucherListScreen> {
  final User? _user = FirebaseAuth.instance.currentUser;
  bool _isLoading = true;
  List<Map<String, dynamic>> _allVouchers = [];

  @override
  void initState() {
    super.initState();
    _fetchVouchers();
  }

  Future<void> _fetchVouchers() async {
    if (_user == null) return;
    try {
      final db = FirebaseDatabase.instance.ref();
      List<Map<String, dynamic>> tempList = [];

      // 1. Voucher cá nhân
      final mySnap = await db.child('users/${_user!.uid}/my_vouchers').get();
      if (mySnap.exists && mySnap.value != null) {
        final data = Map<String, dynamic>.from(mySnap.value as Map);
        data.forEach((key, value) {
          final v = Map<String, dynamic>.from(value);
          v['code'] = v['code'] ?? 'CODE';
          v['firebaseId'] = key;
          v['source'] = 'personal';
          tempList.add(v);
        });
      }

      // 2. Voucher hệ thống
      final sysSnap = await db.child('vouchers').get();
      if (sysSnap.exists && sysSnap.value != null) {
        final data = Map<String, dynamic>.from(sysSnap.value as Map);
        data.forEach((key, value) {
          final v = Map<String, dynamic>.from(value);
          v['code'] = key;
          v['firebaseId'] = key;
          v['source'] = 'system';

          // Kiểm tra xem user đã dùng voucher hệ thống này chưa
          bool isUsed = false;
          if (v['usedBy'] != null) {
            final usedBy = Map<String, dynamic>.from(v['usedBy'] as Map);
            if (usedBy.containsKey(_user!.uid)) isUsed = true;
          }
          v['isUsed'] = isUsed; // Gán trạng thái đã dùng

          if (v['isActive'] == true) {
            tempList.add(v);
          }
        });
      }

      // Sắp xếp: Chưa dùng lên trước, Đã dùng xuống dưới
      tempList.sort((a, b) {
        bool usedA = a['isUsed'] == true;
        bool usedB = b['isUsed'] == true;
        if (usedA && !usedB) return 1;
        if (!usedA && usedB) return -1;
        return 0;
      });

      if (mounted) setState(() { _allVouchers = tempList; _isLoading = false; });
    } catch (e) {
      print("Lỗi: $e");
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Widget _buildVoucherCard(Map<String, dynamic> voucher) {
    final currencyFormatter = NumberFormat.currency(locale: 'vi_VN', symbol: 'đ');
    final String type = voucher['type'] ?? 'fixed';
    final double value = double.tryParse(voucher['value'].toString()) ?? 0;
    final double minOrder = double.tryParse(voucher['minOrder'].toString()) ?? 0;
    final bool isPersonal = voucher['source'] == 'personal';
    final bool isUsed = voucher['isUsed'] == true;

    String title = type == 'percent' ? "Giảm ${value.toStringAsFixed(0)}%" : (type == 'shipping' ? "Freeship" : "Giảm ${currencyFormatter.format(value)}");

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: isUsed ? Colors.grey[200] : Colors.white, // Nền xám nếu đã dùng
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isUsed ? Colors.grey : (isPersonal ? Colors.blue.withOpacity(0.5) : Colors.orange.withOpacity(0.3)),
        ),
        boxShadow: [if (!isUsed) BoxShadow(color: Colors.orange.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, 4))],
      ),
      child: Row(
        children: [
          // Icon bên trái
          Container(
            width: 90, height: 100,
            decoration: BoxDecoration(
              color: isUsed ? Colors.grey[400] : (isPersonal ? Colors.blue[50] : Colors.orange[50]),
              borderRadius: const BorderRadius.horizontal(left: Radius.circular(11)),
            ),
            child: Icon(
                type == 'shipping' ? Icons.local_shipping_rounded : Icons.confirmation_number_rounded,
                color: isUsed ? Colors.white : (isPersonal ? Colors.blue : Colors.orange), size: 32
            ),
          ),
          // Thông tin bên phải
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(12.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(title, style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: isUsed ? Colors.grey : Colors.black87)),
                      if (isPersonal && !isUsed)
                        Container(padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2), decoration: BoxDecoration(color: Colors.blue, borderRadius: BorderRadius.circular(4)), child: const Text("Của tôi", style: TextStyle(fontSize: 10, color: Colors.white, fontWeight: FontWeight.bold)))
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text("Đơn tối thiểu: ${currencyFormatter.format(minOrder)}", style: TextStyle(fontSize: 12, color: Colors.grey[600])),
                  const SizedBox(height: 12),

                  // --- NÚT BẤM (LOGIC QUAN TRỌNG) ---
                  SizedBox(
                    width: double.infinity,
                    height: 35,
                    child: ElevatedButton(
                      onPressed: isUsed ? null : () { // Nếu đã dùng thì disable nút
                        if (widget.isSelectionMode) {
                          // 1. Đang chọn từ giỏ hàng -> Chọn luôn
                          Navigator.pop(context, voucher);
                        } else {
                          // 2. Đang xem từ Profile -> Chuyển sang trang đặt hàng
                          // Hoặc copy mã nếu muốn
                          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Hãy vào giỏ hàng để sử dụng mã này!")));
                          Navigator.of(context).popUntil((route) => route.isFirst);
                          // Nếu bạn có GlobalKey cho MainScreen để chuyển tab, gọi ở đây
                          // MainScreen.globalKey.currentState?.switchTab(1);
                        }
                      },
                      style: ElevatedButton.styleFrom(
                        // Màu nút: Xám nếu đã dùng, Xanh/Cam nếu chưa dùng
                        backgroundColor: isUsed ? Colors.grey : (isPersonal ? Colors.blue : const Color(0xFFD97706)),
                        disabledBackgroundColor: Colors.grey[300], // Màu khi bị disable
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                        padding: EdgeInsets.zero,
                      ),
                      child: Text(
                        isUsed ? "Đã sử dụng" : "Dùng ngay",
                        style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: isUsed ? Colors.grey[600] : Colors.white),
                      ),
                    ),
                  )
                ],
              ),
            ),
          )
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Kho Voucher", style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
        backgroundColor: Colors.white,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.black),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: Colors.orange))
          : _allVouchers.isEmpty
          ? const Center(child: Text("Bạn chưa có voucher nào"))
          : ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: _allVouchers.length,
        itemBuilder: (c, i) => _buildVoucherCard(_allVouchers[i]),
      ),
    );
  }
}