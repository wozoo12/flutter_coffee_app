import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';
import '../services/vnpay_service.dart'; // Nhớ import service vừa tạo

class VnpayScreen extends StatefulWidget {
  final double amount;
  final String orderInfo;

  const VnpayScreen({super.key, required this.amount, required this.orderInfo});

  @override
  State<VnpayScreen> createState() => _VnpayScreenState();
}

class _VnpayScreenState extends State<VnpayScreen> {
  late final WebViewController _controller;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();

    // 1. Tạo mã đơn hàng duy nhất (Dùng timestamp)
    final String orderId = DateTime.now().millisecondsSinceEpoch.toString();

    // 2. Tạo URL thanh toán từ Service
    final vnpayService = VnpayService();
    final String paymentUrl = vnpayService.generatePaymentUrl(
      orderId: orderId,
      amount: widget.amount,
      orderInfo: widget.orderInfo,
    );

    // --- THÊM DÒNG NÀY ĐỂ DEBUG ---
    print("VNPAY URL: $paymentUrl");
    // -----------------------------

    // 3. Cấu hình WebView
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageStarted: (String url) {
            setState(() => _isLoading = true);
          },
          onPageFinished: (String url) {
            setState(() => _isLoading = false);
          },
          // QUAN TRỌNG: Bắt sự kiện khi VNPAY trả kết quả về
          onNavigationRequest: (NavigationRequest request) {
            if (request.url.startsWith(VnpayService.vnpReturnUrl)) {
              // Đây là URL trả về (vnpay_return)
              _handlePaymentResult(request.url);
              return NavigationDecision.prevent; // Chặn không cho load trang localhost lỗi
            }
            return NavigationDecision.navigate;
          },
        ),
      )
      ..loadRequest(Uri.parse(paymentUrl));
  }

  // Xử lý kết quả trả về từ URL
  void _handlePaymentResult(String url) {
    final Uri uri = Uri.parse(url);
    final String? vnpResponseCode = uri.queryParameters['vnp_ResponseCode'];

    // Mã '00' là thành công, các mã khác là thất bại
    if (vnpResponseCode == '00') {
      Navigator.pop(context, true); // Trả về TRUE (Thành công)
    } else {
      Navigator.pop(context, false); // Trả về FALSE (Thất bại)
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Thanh toán VNPAY", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        backgroundColor: const Color(0xFF005BAA),
        leading: IconButton(
          icon: const Icon(Icons.close, color: Colors.white),
          onPressed: () {
            // Người dùng chủ động đóng -> Hủy
            Navigator.pop(context, false);
          },
        ),
      ),
      body: Stack(
        children: [
          WebViewWidget(controller: _controller),
          if (_isLoading)
            const Center(
              child: CircularProgressIndicator(color: Color(0xFF005BAA)),
            ),
        ],
      ),
    );
  }
}