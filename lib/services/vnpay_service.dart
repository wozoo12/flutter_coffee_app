import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:intl/intl.dart';

class VnpayService {
  // --- CẤU HÌNH MỚI CHÍNH XÁC ---
  static const String vnpVersion = '2.1.0';
  static const String vnpCommand = 'pay';
  static const String vnpTmnCode = 'SM7LXF99'; // Mã Website

  // --- THAY ĐỔI QUAN TRỌNG Ở ĐÂY ---
  static const String vnpHashSecret = 'TZBP92C5QYBBSPR0HXZFDOUZKR3R89LY'; // Secret Key MỚI
  // --------------------------------

  static const String vnpUrl = 'https://sandbox.vnpayment.vn/paymentv2/vpcpay.html';
  static const String vnpReturnUrl = 'https://localhost/vnpay_return';

  // Hàm tạo URL thanh toán
  String generatePaymentUrl({required String orderId, required double amount, required String orderInfo}) {
    // 1. Lấy giờ Việt Nam hiện tại (GMT+7)
    final DateTime now = DateTime.now().toUtc().add(const Duration(hours: 7));

    // 2. Tạo thời gian hết hạn (Cộng thêm 15 phút) - BẮT BUỘC CHO VNPAY 2.1.0
    final DateTime expire = now.add(const Duration(minutes: 15));

    final String createDate = DateFormat('yyyyMMddHHmmss').format(now);
    final String expireDate = DateFormat('yyyyMMddHHmmss').format(expire);

    // Đơn vị tiền tệ là VND, VNPAY yêu cầu nhân 100
    final int amountVnp = (amount * 100).toInt();

    // 3. Xử lý nội dung thanh toán: Bỏ dấu, bỏ khoảng trắng để tránh lỗi chữ ký
    String safeOrderInfo = "ThanhToanDonHang$orderId";

    // Các tham số gửi đi
    Map<String, String> params = {
      'vnp_Version': vnpVersion,
      'vnp_Command': vnpCommand,
      'vnp_TmnCode': vnpTmnCode,
      'vnp_Amount': amountVnp.toString(),
      'vnp_CurrCode': 'VND',
      'vnp_TxnRef': orderId,
      'vnp_OrderInfo': safeOrderInfo,
      'vnp_OrderType': 'other',
      'vnp_Locale': 'vn',
      'vnp_ReturnUrl': vnpReturnUrl,
      'vnp_IpAddr': '127.0.0.1',
      'vnp_CreateDate': createDate,
      'vnp_ExpireDate': expireDate, // Tham số thời gian hết hạn
    };

    // 4. Sắp xếp tham số (Bắt buộc theo Alphabet)
    var sortedParams = Map.fromEntries(
        params.entries.toList()..sort((e1, e2) => e1.key.compareTo(e2.key)));

    // 5. Tạo chuỗi dữ liệu cần mã hóa
    final queryString = Uri(queryParameters: sortedParams).query;

    // 6. Mã hóa bằng Secret Key MỚI
    var hmac = Hmac(sha512, utf8.encode(vnpHashSecret));
    var bytes = hmac.convert(utf8.encode(queryString)).bytes;
    var vnpSecureHash = "";
    for (var byte in bytes) {
      vnpSecureHash += byte.toRadixString(16).padLeft(2, '0');
    }

    // URL cuối cùng
    String paymentUrl = "$vnpUrl?$queryString&vnp_SecureHash=$vnpSecureHash";
    return paymentUrl;
  }
}