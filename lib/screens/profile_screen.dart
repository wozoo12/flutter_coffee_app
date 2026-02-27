import 'package:coffee_app_flutter/screens/rewards_screen.dart';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart'; // Import Database
import 'package:intl/intl.dart';

// --- IMPORT CÁC MÀN HÌNH CHỨC NĂNG ---
import 'auth/login_screen.dart';
import 'my_orders_screen.dart';
import 'address_list_screen.dart';
import 'voucher_list_screen.dart';
import 'my_reviews_screen.dart';
import 'favorites_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({Key? key}) : super(key: key);

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  // --- MÀU SẮC THEME ---
  final Color primaryColor = const Color(0xFF372D24);
  final Color accentColor = const Color(0xFFD97706);
  final Color backgroundColor = const Color(0xFFFFF7ED);
  final Color cardColor = Colors.white;

  // --- CẤU HÌNH HẠNG MẶC ĐỊNH (Sẽ được ghi đè bởi Firebase) ---
  List<Map<String, dynamic>> _ranks = [
    {'name': 'NEW MEMBER', 'target': 100, 'color': '0xFF9FA8DA'},
    {'name': 'SILVER', 'target': 500, 'color': '0xFFBDBDBD'},
    {'name': 'GOLD', 'target': 1000, 'color': '0xFFFFD54F'},
    {'name': 'DIAMOND', 'target': 1000000, 'color': '0xFF80DEEA'},
  ];

  @override
  void initState() {
    super.initState();
    _fetchRankConfig();
  }

  // --- TẢI CẤU HÌNH RANK TỪ FIREBASE ---
  Future<void> _fetchRankConfig() async {
    try {
      final ref = FirebaseDatabase.instance.ref('rank_config');
      final snapshot = await ref.get();
      if (snapshot.exists && snapshot.value != null) {
        final List<dynamic> data = snapshot.value as List<dynamic>;
        List<Map<String, dynamic>> loadedRanks = [];
        for (var item in data) {
          if (item != null) loadedRanks.add(Map<String, dynamic>.from(item));
        }
        loadedRanks.sort((a, b) => (int.tryParse(a['target'].toString()) ?? 0).compareTo(int.tryParse(b['target'].toString()) ?? 0));
        if (mounted) setState(() => _ranks = loadedRanks);
      }
    } catch (e) {
      print("Lỗi tải Rank Config: $e");
    }
  }

  Color _parseColor(String? hexString) {
    if (hexString == null || hexString.isEmpty) return Colors.grey;
    try { return Color(int.parse(hexString)); } catch (e) { return Colors.grey; }
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    final displayName = user?.displayName ?? 'Khách hàng';
    final String avatarLetter = displayName.isNotEmpty ? displayName[0].toUpperCase() : 'K';

    if (user == null) {
      return const Scaffold(body: Center(child: Text("Vui lòng đăng nhập")));
    }

    // --- [LOGIC MỚI] LẮNG NGHE ĐƠN HÀNG ĐỂ TÍNH ĐIỂM ---
    // Query: Lấy đơn hàng của User hiện tại
    return StreamBuilder<DatabaseEvent>(
      stream: FirebaseDatabase.instance
          .ref('orders')
          .orderByChild('userId')
          .equalTo(user.uid)
          .onValue,
      builder: (context, snapshot) {
        // --- 1. TÍNH TỔNG TIỀN ĐÃ CHI TIÊU ---
        double totalSpent = 0.0;

        if (snapshot.hasData && snapshot.data!.snapshot.value != null) {
          final ordersMap = Map<dynamic, dynamic>.from(snapshot.data!.snapshot.value as Map);

          ordersMap.forEach((key, value) {
            final order = Map<dynamic, dynamic>.from(value);
            // Chỉ tính điểm cho đơn hàng ĐÃ HOÀN THÀNH (completed)
            if (order['status'] == 'completed') {
              double amount = double.tryParse(order['totalAmount']?.toString() ?? '0') ?? 0.0;
              totalSpent += amount;
            }
          });
        }

        // --- 2. QUY ĐỔI RA ĐIỂM KAT (10.000đ = 1 KAT) ---
        int currentPoints = (totalSpent / 10000).floor();

        // --- 3. TÍNH TOÁN HẠNG (LOGIC CŨ) ---
        Map<String, dynamic> currentRankInfo = _ranks[0];
        Map<String, dynamic> nextRankInfo = _ranks.length > 1 ? _ranks[1] : _ranks[0];
        bool isMaxRank = false;

        for (int i = 0; i < _ranks.length; i++) {
          int target = int.parse(_ranks[i]['target'].toString());
          if (currentPoints < target) {
            if (i == 0) {
              currentRankInfo = _ranks[0];
              nextRankInfo = _ranks.length > 1 ? _ranks[1] : _ranks[0];
            } else {
              currentRankInfo = _ranks[i - 1];
              nextRankInfo = _ranks[i];
            }
            break;
          } else {
            if (i == _ranks.length - 1) {
              currentRankInfo = _ranks[i];
              nextRankInfo = _ranks[i];
              isMaxRank = true;
            }
          }
        }

        return Scaffold(
          backgroundColor: backgroundColor,
          appBar: AppBar(
            backgroundColor: backgroundColor,
            elevation: 0,
            automaticallyImplyLeading: false,
            title: Text(displayName.toUpperCase(), style: TextStyle(color: primaryColor, fontWeight: FontWeight.bold, fontSize: 16)),
            actions: [
              TextButton(
                onPressed: () => _handleLogout(context),
                child: const Text("Đăng xuất", style: TextStyle(color: Colors.grey)),
              )
            ],
          ),
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              children: [
                // Thẻ thành viên
                _buildMembershipCard(displayName, avatarLetter, currentRankInfo, currentPoints),

                const SizedBox(height: 20),

                // Grid Menu
                _buildQuickActionsGrid(context),

                const SizedBox(height: 20),

                // Thanh tiến trình
                _buildLevelProgress(currentPoints, nextRankInfo, currentRankInfo, isMaxRank),

                const SizedBox(height: 20),

                // List Menu
                _buildSettingsList(context),

                const SizedBox(height: 40),
                Text("Phiên bản 1.3.0 (Auto Points)", style: TextStyle(color: Colors.grey[400], fontSize: 12)),
                const SizedBox(height: 20),
              ],
            ),
          ),
        );
      },
    );
  }

  // ... (Các Widget _buildMembershipCard, _buildLevelProgress, _buildQuickActionsGrid, v.v... GIỮ NGUYÊN)
  // Bạn copy lại các hàm widget con từ code trước, chúng không thay đổi logic hiển thị.
  // Để thuận tiện, tôi sẽ paste lại các widget con cần thiết ở dưới đây:

  Widget _buildMembershipCard(String name, String avatarLetter, Map<String, dynamic> rankInfo, int points) {
    Color rankColor = _parseColor(rankInfo['color']);
    List<Color> gradientColors = [rankColor.withOpacity(0.7), rankColor];

    return Container(
      width: double.infinity,
      height: 180,
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: gradientColors, begin: Alignment.topLeft, end: Alignment.bottomRight),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 10, offset: const Offset(0, 5))],
      ),
      child: Stack(
        children: [
          Positioned(right: -20, bottom: -20, child: Icon(Icons.local_drink, size: 150, color: Colors.white.withOpacity(0.3))),
          Padding(
            padding: const EdgeInsets.all(20.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(rankInfo['name'].toString().toUpperCase(), style: TextStyle(color: primaryColor, fontWeight: FontWeight.w900, fontSize: 22, letterSpacing: 1)),
                        const SizedBox(height: 4),
                        Text("$points KAT", style: TextStyle(color: primaryColor.withOpacity(0.7), fontSize: 14, fontWeight: FontWeight.bold)),
                        const SizedBox(height: 2),
                        Text("(KAT khả dụng)", style: TextStyle(color: primaryColor.withOpacity(0.5), fontSize: 10)),
                      ],
                    ),
                    CircleAvatar(
                      backgroundColor: Colors.white,
                      radius: 20,
                      child: Text(avatarLetter, style: TextStyle(fontWeight: FontWeight.bold, color: primaryColor)),
                    )
                  ],
                ),
                Text(name.toUpperCase(), style: TextStyle(color: primaryColor, fontWeight: FontWeight.bold, fontSize: 18, letterSpacing: 1.2)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLevelProgress(int currentPoints, Map<String, dynamic> nextRank, Map<String, dynamic> currentRank, bool isMaxRank) {
    int target = int.parse(nextRank['target'].toString());
    String nextRankName = nextRank['name'].toString();

    if (isMaxRank) {
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(color: cardColor, borderRadius: BorderRadius.circular(16), boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, 2))]),
        child: Row(children: [const Icon(Icons.verified, color: Colors.blueAccent), const SizedBox(width: 10), Expanded(child: Text("Chúc mừng! Bạn đã đạt hạng cao nhất: ${currentRank['name']}!", style: const TextStyle(fontWeight: FontWeight.bold)))]),
      );
    }

    int pointsNeeded = target - currentPoints;
    double progress = (target > 0) ? (currentPoints / target).clamp(0.0, 1.0) : 0.0;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: cardColor, borderRadius: BorderRadius.circular(16), boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, 2))]),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text("$currentPoints KAT", style: TextStyle(fontWeight: FontWeight.w900, fontSize: 20, color: primaryColor)),
              Text(nextRankName, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Colors.grey[400])),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(borderRadius: BorderRadius.circular(4), child: LinearProgressIndicator(value: progress, backgroundColor: Colors.grey[200], color: accentColor, minHeight: 6)),
          const SizedBox(height: 12),
          Text("Cần thêm $pointsNeeded KAT để lên hạng $nextRankName", style: TextStyle(fontSize: 13, color: Colors.grey[600])),
          const SizedBox(height: 8),
          const Divider(height: 1),
          const SizedBox(height: 8),
          Row(children: [Icon(Icons.info_outline, size: 14, color: Colors.grey[500]), const SizedBox(width: 4), Text("* 1 KAT = 10.000VNĐ", style: TextStyle(fontSize: 12, color: Colors.grey[500], fontStyle: FontStyle.italic))]),
        ],
      ),
    );
  }

  Widget _buildQuickActionsGrid(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(color: cardColor, borderRadius: BorderRadius.circular(16), boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, 2))]),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [Text("Thông tin tài khoản", style: TextStyle(fontWeight: FontWeight.bold, color: primaryColor, fontSize: 16)), Icon(Icons.keyboard_arrow_up, color: primaryColor)]),
          const SizedBox(height: 20),
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, crossAxisAlignment: CrossAxisAlignment.start, children: [
            _buildGridIcon(context, Icons.edit_note_rounded, "Chỉnh sửa\ntrang cá nhân", () {}),
            _buildGridIcon(context, Icons.favorite_border_rounded, "Danh sách\nyêu thích", () => Navigator.push(context, MaterialPageRoute(builder: (_) => const FavoritesScreen()))),
            _buildGridIcon(context, Icons.confirmation_number_outlined, "Ưu đãi\ncủa bạn", () => Navigator.push(context, MaterialPageRoute(builder: (_) => const VoucherListScreen()))),
            _buildGridIcon(context, Icons.history_rounded, "Lịch sử\nđặt hàng", () => Navigator.push(context, MaterialPageRoute(builder: (_) => const MyOrdersScreen()))),
          ]),
          const SizedBox(height: 20),
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, crossAxisAlignment: CrossAxisAlignment.start, children: [
            _buildGridIcon(context, Icons.star_outline_rounded, "Đánh giá\nđơn hàng", () => Navigator.push(context, MaterialPageRoute(builder: (_) => const MyReviewsScreen()))),
            _buildGridIcon(context, Icons.location_on_outlined, "Địa chỉ\nđã lưu", () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AddressListScreen()))),
            _buildGridIcon(context, Icons.card_giftcard, "Đổi quà", () {
              Navigator.push(context, MaterialPageRoute(builder: (_) => const RewardsScreen()));
            }),
            _buildGridIcon(context, Icons.headset_mic_outlined, "Trợ giúp\n& Liên hệ", () {}),
          ]),
        ],
      ),
    );
  }

  Widget _buildGridIcon(BuildContext context, IconData icon, String label, VoidCallback onTap) {
    return InkWell(onTap: onTap, child: SizedBox(width: 70, child: Column(children: [Container(padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: primaryColor.withOpacity(0.05), shape: BoxShape.circle), child: Icon(icon, color: primaryColor, size: 24)), const SizedBox(height: 8), Text(label, textAlign: TextAlign.center, style: TextStyle(fontSize: 11, color: primaryColor, height: 1.2))])));
  }

  Widget _buildSettingsList(BuildContext context) {
    return Column(children: [_buildListTileItem(Icons.payment, "Quản lý thẻ ATM/Credit Card", () {}), const SizedBox(height: 12), _buildListTileItem(Icons.info_outline, "Về chúng tôi", () {}), const SizedBox(height: 12), _buildListTileItem(Icons.settings_outlined, "Cài đặt", () {}), const SizedBox(height: 12), _buildListTileItem(Icons.logout, "Đăng xuất", () => _handleLogout(context), isDestructive: true)]);
  }

  Widget _buildListTileItem(IconData icon, String title, VoidCallback onTap, {bool isDestructive = false}) {
    return Container(decoration: BoxDecoration(color: cardColor, borderRadius: BorderRadius.circular(12), boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 5, offset: const Offset(0, 2))]), child: ListTile(leading: Icon(icon, color: isDestructive ? Colors.red : primaryColor), title: Text(title, style: TextStyle(fontWeight: FontWeight.w600, color: isDestructive ? Colors.red : primaryColor, fontSize: 15)), trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 16, color: Colors.grey), onTap: onTap, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))));
  }

  Future<void> _handleLogout(BuildContext context) async {
    final shouldLogout = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(title: const Text('Đăng xuất?'), content: const Text('Bạn có chắc muốn đăng xuất khỏi ứng dụng?'), actions: [TextButton(child: const Text('Hủy'), onPressed: () => Navigator.pop(ctx, false)), TextButton(child: const Text('Đăng xuất', style: TextStyle(color: Colors.red)), onPressed: () => Navigator.pop(ctx, true))]));
    if (shouldLogout == true) { await FirebaseAuth.instance.signOut(); if (context.mounted) Navigator.of(context).pushAndRemoveUntil(MaterialPageRoute(builder: (context) => const LoginScreen()), (Route<dynamic> route) => false); }
  }
}