import 'package:flutter/material.dart';

// --- IMPORT CÁC MÀN HÌNH ---
import 'home_screen.dart';
import 'category_products_screen.dart';
import 'qr_code_screen.dart';
import 'store_list_screen.dart';
import 'profile_screen.dart';

class MainScreen extends StatefulWidget {
  // 1. [QUAN TRỌNG] Tạo GlobalKey để truy cập từ nơi khác
  static final GlobalKey<MainScreenState> globalKey = GlobalKey<MainScreenState>();

  // 2. Gán key vào constructor
  MainScreen({Key? key}) : super(key: globalKey);

  @override
  State<MainScreen> createState() => MainScreenState();
}

// 3. Đổi tên State thành Public (Bỏ dấu gạch dưới _)
class MainScreenState extends State<MainScreen> {
  int _selectedIndex = 0;

  // Hàm chuyển tab (Public)
  void switchTab(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  final Color primaryColor = const Color(0xFF372D24);
  final Color activeColor = const Color(0xFFD97706);

  @override
  Widget build(BuildContext context) {
    final List<Widget> screens = [
      HomeScreen(onSwitchTab: switchTab),  // Tab 0: Home
      const CategoryProductsScreen(),      // Tab 1: Menu
      const QrCodeScreen(),                // Tab 2: QR
      const StoreListScreen(),             // Tab 3: Cửa hàng
      const ProfileScreen(),               // Tab 4: Tài khoản
    ];

    return Scaffold(
      body: screens[_selectedIndex],
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          boxShadow: [
            BoxShadow(color: Colors.black12, blurRadius: 10, offset: const Offset(0, -2))
          ],
        ),
        child: BottomNavigationBar(
          currentIndex: _selectedIndex,
          onTap: switchTab,
          type: BottomNavigationBarType.fixed,
          backgroundColor: Colors.white,
          selectedItemColor: activeColor,
          unselectedItemColor: Colors.grey,
          selectedLabelStyle: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold),
          unselectedLabelStyle: const TextStyle(fontSize: 10),
          items: [
            const BottomNavigationBarItem(icon: Icon(Icons.home_outlined), activeIcon: Icon(Icons.home), label: 'Trang chủ'),
            const BottomNavigationBarItem(icon: Icon(Icons.coffee_outlined), activeIcon: Icon(Icons.coffee), label: 'Đặt nước'),
            BottomNavigationBarItem(
              icon: Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(color: primaryColor.withOpacity(0.1), shape: BoxShape.circle),
                child: Icon(Icons.qr_code_scanner, color: primaryColor),
              ),
              label: 'QR Code',
            ),
            const BottomNavigationBarItem(icon: Icon(Icons.storefront_outlined), activeIcon: Icon(Icons.storefront), label: 'Cửa hàng'),
            const BottomNavigationBarItem(icon: Icon(Icons.person_outline), activeIcon: Icon(Icons.person), label: 'Tài khoản'),
          ],
        ),
      ),
    );
  }
}