import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:qr_flutter/qr_flutter.dart';

class QrCodeScreen extends StatelessWidget {
  const QrCodeScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    // Dùng UID làm mã thành viên
    final String memberCode = user?.uid ?? "GUEST";
    final String userPhone = "098***999"; // Lấy từ Firebase nếu có

    return Scaffold(
      backgroundColor: const Color(0xFF372D24), // Nền tối màu như Katinat
      appBar: AppBar(
        title: const Text("Thẻ thành viên", style: TextStyle(color: Colors.white)),
        backgroundColor: const Color(0xFF372D24),
        elevation: 0,
        automaticallyImplyLeading: false,
        centerTitle: true,
      ),
      body: Center(
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 30),
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text("Đưa mã này cho nhân viên", style: TextStyle(fontSize: 16, color: Colors.grey)),
              const SizedBox(height: 20),
              QrImageView(
                data: memberCode,
                version: QrVersions.auto,
                size: 250.0,
              ),

              const Text("Mã thành viên:", style: TextStyle(fontSize: 14, color: Colors.grey)),
              Text(userPhone, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, letterSpacing: 2)),
              const SizedBox(height: 10),
              const Divider(),
              const SizedBox(height: 10),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: const [
                  Icon(Icons.star, color: Colors.orange),
                  SizedBox(width: 8),
                  Text("1,250 điểm", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.orange)),
                ],
              )
            ],
          ),
        ),
      ),
    );
  }
}