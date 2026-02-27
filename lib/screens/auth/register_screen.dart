import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';

/// (RegisterScreen)
/// Giao diện Đăng ký (Đã cập nhật theo cấu trúc Data mới)
class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  // Controllers
  final _fullNameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  final _phoneController = TextEditingController();
  bool _isLoading = false;

  /// --- LOGIC ĐĂNG KÝ ---
  Future<void> _createAccountWithEmailAndPassword() async {
    if (!mounted) return;

    // Chuẩn hóa dữ liệu đầu vào (xóa khoảng trắng thừa)
    final String fullName = _fullNameController.text.trim();
    final String email = _emailController.text.trim();
    final String phone = _phoneController.text.trim();
    final String password = _passwordController.text.trim();
    final String confirmPassword = _confirmPasswordController.text.trim();

    // 1. Kiểm tra đầu vào (Validation)
    if (fullName.isEmpty || email.isEmpty || phone.isEmpty || password.isEmpty) {
      _showErrorSnackBar('Vui lòng điền đầy đủ thông tin!');
      return;
    }

    if (password != confirmPassword) {
      _showErrorSnackBar('Mật khẩu không khớp!');
      return;
    }

    if (password.length < 6) {
      _showErrorSnackBar('Mật khẩu phải có ít nhất 6 ký tự!');
      return;
    }

    // Kiểm tra số điện thoại (10 số)
    if (phone.length != 10) {
      _showErrorSnackBar('Số điện thoại phải có đúng 10 số!');
      return;
    }

    // 2. Bắt đầu loading
    setState(() => _isLoading = true);

    try {
      // 3. Gọi Firebase Auth để tạo user (Authentication)
      UserCredential userCredential =
      await FirebaseAuth.instance.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );

      // 4. LẤY UID CỦA USER VỪA TẠO
      String? uid = userCredential.user?.uid;

      if (uid != null) {
        // Cập nhật DisplayName cho Auth User (để hiện tên ngay cả khi chưa load DB)
        await userCredential.user?.updateDisplayName(fullName);

        // 5. LƯU THÔNG TIN CHI TIẾT VÀO REALTIME DATABASE
        // Thay 'https://...' bằng link bạn vừa copy ở Bước 1
        DatabaseReference userRef = FirebaseDatabase.instanceFor(
            app: Firebase.app(),
            databaseURL: 'https://app-coffee-flutter-default-rtdb.firebaseio.com/' // <--- Dán link vào đây
        ).ref('users/$uid');

        await userRef.set({
          'full_name': fullName,
          'email': email,
          'phone': phone,
          'avatar': '',       // Khởi tạo rỗng để khớp data
          'role': 'user',     // Mặc định là user thường
          'created_at': DateTime.now().toIso8601String(),
        });
      }

      // 6. Đăng ký thành công, quay lại màn hình Login
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Tạo tài khoản thành công! Vui lòng đăng nhập.'),
            backgroundColor: Colors.green,
            behavior: SnackBarBehavior.floating,
          ),
        );
        Navigator.of(context).pop(); // Quay lại LoginScreen
      }

    } on FirebaseAuthException catch (e) {
      // 7. Xử lý lỗi từ Firebase
      String message = 'Đã xảy ra lỗi';
      if (e.code == 'weak-password') {
        message = 'Mật khẩu quá yếu.';
      } else if (e.code == 'email-already-in-use') {
        message = 'Email này đã được đăng ký.';
      } else if (e.code == 'invalid-email') {
        message = 'Định dạng email không hợp lệ.';
      }
      _showErrorSnackBar(message);
    } catch (e) {
      _showErrorSnackBar('Đã xảy ra lỗi: $e');
    }

    // 8. Dừng loading
    if (mounted) {
      setState(() => _isLoading = false);
    }
  }

  // Hàm helper hiển thị lỗi
  void _showErrorSnackBar(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).hideCurrentSnackBar(); // Ẩn snackbar cũ nếu có
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  void dispose() {
    _fullNameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // AppBar trong suốt để nút Back đẹp hơn
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: BackButton(color: Colors.grey[800]),
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 32.0, vertical: 16.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Logo
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF3E9DC),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Icon(
                    Icons.coffee,
                    size: 60,
                    color: Color(0xFFD97706),
                  ),
                ),
                const SizedBox(height: 24),
                // Tiêu đề
                const Text(
                  'Join Bean & Brew',
                  style: TextStyle(
                    fontSize: 32,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF372D24),
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Create your account and start your coffee journey',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 16, color: Colors.grey),
                ),
                const SizedBox(height: 40),

                // Ô nhập Full Name
                TextField(
                  controller: _fullNameController,
                  textCapitalization: TextCapitalization.words, // Tự động viết hoa chữ cái đầu
                  decoration: const InputDecoration(
                    labelText: 'Full Name',
                    prefixIcon: Icon(Icons.person_outline),
                    border: OutlineInputBorder(), // Thêm viền cho đẹp
                  ),
                ),
                const SizedBox(height: 16),

                // Ô nhập Email
                TextField(
                  controller: _emailController,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(
                    labelText: 'Email',
                    prefixIcon: Icon(Icons.mail_outline),
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 16),

                // Ô nhập Phone
                TextField(
                  controller: _phoneController,
                  keyboardType: TextInputType.phone, // SỬA LẠI: Bàn phím số
                  decoration: const InputDecoration(
                    labelText: 'Phone',
                    prefixIcon: Icon(Icons.phone),
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 16),

                // Ô nhập Password
                TextField(
                  controller: _passwordController,
                  obscureText: true,
                  decoration: const InputDecoration(
                    labelText: 'Password',
                    prefixIcon: Icon(Icons.lock_outline),
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 16),

                // Ô nhập Confirm Password
                TextField(
                  controller: _confirmPasswordController,
                  obscureText: true,
                  decoration: const InputDecoration(
                    labelText: 'Confirm Password',
                    prefixIcon: Icon(Icons.lock_outline),
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 32),

                // Nút Create Account
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton(
                    onPressed: _isLoading ? null : _createAccountWithEmailAndPassword,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFD97706), // Màu cam chủ đạo
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    child: _isLoading
                        ? const SizedBox(
                      width: 24,
                      height: 24,
                      child: CircularProgressIndicator(
                        color: Colors.white,
                        strokeWidth: 3,
                      ),
                    )
                        : const Text(
                      'Create Account',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
                const SizedBox(height: 24),

                // Điều hướng qua Đăng nhập
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Text("Already have an account?"),
                    TextButton(
                      onPressed: () {
                        Navigator.of(context).pop(); // Quay lại màn login
                      },
                      child: const Text(
                        'Sign in',
                        style: TextStyle(
                          color: Color(0xFFD97706),
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}