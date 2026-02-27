import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:coffee_app_flutter/screens/main_screen.dart';
import 'package:coffee_app_flutter/screens/auth/login_screen.dart';
// Lưu ý: Sửa 'coffee_app_flutter' nếu tên project của bạn khác

/// (AuthWrapper)
/// Widget này sẽ kiểm tra trạng thái đăng nhập của người dùng
/// và tự động điều hướng họ đến màn hình Login hoặc màn hình Home.
class AuthWrapper extends StatelessWidget {
  const AuthWrapper({super.key});

  @override
  Widget build(BuildContext context) {
    // Dùng StreamBuilder để lắng nghe sự thay đổi trạng thái auth
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        // Đang chờ kết nối...
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
              body: Center(child: CircularProgressIndicator()));
        }

        // Đã đăng nhập
        if (snapshot.hasData) {
          // Nếu user đã đăng nhập, chuyển đến Màn hình chính
          return  MainScreen();
        } else {
          // Nếu chưa, chuyển đến Màn hình Đăng nhập
          return const LoginScreen();
        }
      },
    );
  }
}