import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:intl/intl.dart';

import '../services/notification_service.dart';

class RewardsScreen extends StatefulWidget {
  const RewardsScreen({Key? key}) : super(key: key);

  @override
  State<RewardsScreen> createState() => _RewardsScreenState();
}

class _RewardsScreenState extends State<RewardsScreen> {
  final User? user = FirebaseAuth.instance.currentUser;

  // Màu chủ đạo
  final Color primaryColor = const Color(0xFF372D24);
  final Color accentColor = const Color(0xFFD97706);
  final Color backgroundColor = const Color(0xFFFFF7ED);

  // Biến lưu trữ
  int _totalEarnedPoints = 0; // Tổng điểm kiếm được từ đơn hàng
  int _spentPoints = 0;       // Điểm đã tiêu
  int get _availablePoints => _totalEarnedPoints - _spentPoints; // Điểm khả dụng

  @override
  void initState() {
    super.initState();
    _fetchUserData();
  }

  // --- 1. TÍNH TOÁN ĐIỂM KHẢ DỤNG ---
  Future<void> _fetchUserData() async {
    if (user == null) return;
    final db = FirebaseDatabase.instance.ref();

    // A. Lấy tổng tiền từ đơn hàng (như logic Profile)
    final ordersSnapshot = await db.child('orders').orderByChild('userId').equalTo(user!.uid).get();
    double totalSpentMoney = 0.0;
    if (ordersSnapshot.exists) {
      final data = Map<dynamic, dynamic>.from(ordersSnapshot.value as Map);
      data.forEach((key, value) {
        if (value['status'] == 'completed') {
          totalSpentMoney += double.tryParse(value['totalAmount'].toString()) ?? 0;
        }
      });
    }

    // B. Lấy số điểm đã tiêu (spent_points)
    final spentSnapshot = await db.child('users/${user!.uid}/spent_points').get();
    int spent = 0;
    if (spentSnapshot.exists) {
      spent = int.tryParse(spentSnapshot.value.toString()) ?? 0;
    }

    if (mounted) {
      setState(() {
        _totalEarnedPoints = (totalSpentMoney / 10000).floor(); // 10k = 1 KAT
        _spentPoints = spent;
      });
    }
  }

  // --- 2. XỬ LÝ ĐỔI QUÀ ---
  Future<void> _redeemReward(Map<String, dynamic> reward) async {
    int cost = int.parse(reward['cost'].toString());

    // Kiểm tra đủ điểm không
    if (_availablePoints < cost) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Bạn không đủ điểm KAT để đổi quà này!")));
      return;
    }

    // Hiện hộp thoại xác nhận
    bool? confirm = await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("Xác nhận đổi quà"),
        content: Text("Bạn muốn dùng $cost KAT để đổi lấy '${reward['name']}'?"),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text("Hủy")),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: primaryColor),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text("Đổi ngay", style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );

    if (confirm == true) {
      try {
        final db = FirebaseDatabase.instance.ref();

        // A. Cập nhật điểm đã tiêu (Transaction để an toàn)
        await db.child('users/${user!.uid}/spent_points').runTransaction((mutableData) {
          int currentSpent = (mutableData as int?) ?? 0;
          return Transaction.success(currentSpent + cost);
        });

        // B. Lưu Voucher vào ví của User (users/{uid}/my_vouchers)
        // Tạo mã unique để người dùng có thể sở hữu nhiều voucher cùng loại
        String uniqueCode = "${reward['code']}_${DateTime.now().millisecondsSinceEpoch}";

        await db.child('users/${user!.uid}/my_vouchers/$uniqueCode').set({
          'code': reward['code'], // Mã gốc để logic Cart nhận diện
          'name': reward['name'],
          'description': reward['description'],
          'value': reward['value'],
          'type': reward['type'],
          'minOrder': reward['minOrder'],
          'maxDiscount': reward['maxDiscount'],
          'redeemedAt': DateTime.now().toIso8601String(),
          'isUsed': false,
        });

        // C. Cập nhật lại UI
        await _fetchUserData();

        if (mounted) {
          showDialog(context: context, builder: (_) => AlertDialog(
            title: const Icon(Icons.check_circle, color: Colors.green, size: 50),
            content: const Text("Đổi quà thành công!\nVoucher đã được thêm vào ví của bạn.", textAlign: TextAlign.center),
            actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text("Đóng"))],
          ));
        }
        await NotificationService.sendNotification(
          title: "Đổi quà thành công",
          body: "Bạn đã nhận được voucher '${reward['name']}'. Hãy kiểm tra ví ưu đãi nhé!",
          type: "voucher",
          relatedId: uniqueCode,
        );

      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Lỗi: $e")));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: backgroundColor,
      appBar: AppBar(
        title: const Text("Đổi Quà", style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: backgroundColor,
        foregroundColor: primaryColor,
        elevation: 0,
      ),
      body: Column(
        children: [
          // --- HEADER: ĐIỂM CỦA TÔI ---
          Container(
            margin: const EdgeInsets.all(16),
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: const LinearGradient(colors: [Color(0xFF372D24), Color(0xFF5D4037)]),
              borderRadius: BorderRadius.circular(16),
              boxShadow: [BoxShadow(color: Colors.black26, blurRadius: 10, offset: const Offset(0, 4))],
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text("Điểm khả dụng", style: TextStyle(color: Colors.white70, fontSize: 14)),
                    const SizedBox(height: 4),
                    Text("$_availablePoints KAT", style: const TextStyle(color: Colors.white, fontSize: 32, fontWeight: FontWeight.bold)),
                  ],
                ),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(color: Colors.white.withOpacity(0.2), shape: BoxShape.circle),
                  child: const Icon(Icons.card_giftcard, color: Colors.white, size: 30),
                )
              ],
            ),
          ),

          const SizedBox(height: 10),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Align(alignment: Alignment.centerLeft, child: Text("Danh sách quà tặng", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: primaryColor))),
          ),
          const SizedBox(height: 10),

          // --- LIST QUÀ TẶNG ---
          Expanded(
            child: StreamBuilder(
              stream: FirebaseDatabase.instance.ref('reward_shop').onValue,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) return Center(child: CircularProgressIndicator(color: accentColor));
                if (!snapshot.hasData || snapshot.data?.snapshot.value == null) return const Center(child: Text("Chưa có quà tặng nào."));

                // Parse Data
                final List<dynamic> rawList = snapshot.data!.snapshot.value as List<dynamic>;
                final List<Map<String, dynamic>> rewards = [];
                for (var item in rawList) {
                  if (item != null) rewards.add(Map<String, dynamic>.from(item));
                }

                return GridView.builder(
                  padding: const EdgeInsets.all(16),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    childAspectRatio: 0.75, // Tỉ lệ khung hình
                    crossAxisSpacing: 16,
                    mainAxisSpacing: 16,
                  ),
                  itemCount: rewards.length,
                  itemBuilder: (context, index) {
                    final item = rewards[index];
                    return _buildRewardCard(item);
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRewardCard(Map<String, dynamic> item) {
    int cost = int.parse(item['cost'].toString());
    bool canRedeem = _availablePoints >= cost;

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 5, offset: const Offset(0, 2))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Ảnh (Placeholder hoặc Network)
          Expanded(
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.grey[50],
                borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
              ),
              child: item['image'] != null
                  ? Image.network(item['image'], fit: BoxFit.contain)
                  : Icon(Icons.confirmation_number, size: 50, color: accentColor),
            ),
          ),

          // Thông tin
          Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(item['name'], style: TextStyle(fontWeight: FontWeight.bold, color: primaryColor), maxLines: 1, overflow: TextOverflow.ellipsis),
                const SizedBox(height: 4),
                Text(item['description'], style: const TextStyle(fontSize: 10, color: Colors.grey), maxLines: 2, overflow: TextOverflow.ellipsis),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text("$cost KAT", style: TextStyle(color: accentColor, fontWeight: FontWeight.bold, fontSize: 16)),
                    InkWell(
                      onTap: () => _redeemReward(item),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                          color: canRedeem ? primaryColor : Colors.grey[300],
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          "Đổi",
                          style: TextStyle(color: canRedeem ? Colors.white : Colors.grey[600], fontSize: 12, fontWeight: FontWeight.bold),
                        ),
                      ),
                    )
                  ],
                )
              ],
            ),
          ),
        ],
      ),
    );
  }
}