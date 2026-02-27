import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';

// --- CÁC IMPORT CẦN THIẾT ---
import '../providers/cart_provider.dart';
import '../services/notification_service.dart'; // Import Service thông báo
import 'main_screen.dart';
import 'vnpay_screen.dart';
import 'voucher_list_screen.dart';

class CheckoutScreen extends StatefulWidget {
  const CheckoutScreen({Key? key}) : super(key: key);

  @override
  _CheckoutScreenState createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  final _formKey = GlobalKey<FormState>();
  final _addressController = TextEditingController();
  final _phoneController = TextEditingController();

  bool _isLoading = false;
  String _selectedPaymentMethod = 'COD';
  bool _saveAddress = false;

  final Color primaryColor = const Color(0xFF372D24);
  final Color accentColor = const Color(0xFFD97706);
  final Color backgroundColor = const Color(0xFFFFF7ED);

  @override
  void initState() {
    super.initState();
    _loadSavedShippingInfo();
  }

  Future<void> _loadSavedShippingInfo() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      try {
        final ref = FirebaseDatabase.instance.ref('users/${user.uid}/saved_shipping_info');
        final snapshot = await ref.get();
        if (snapshot.exists) {
          final data = Map<String, dynamic>.from(snapshot.value as Map);
          setState(() {
            _phoneController.text = data['phone'] ?? '';
            _addressController.text = data['address'] ?? '';
            _saveAddress = true;
          });
        }
      } catch (e) {
        print("Lỗi tải thông tin: $e");
      }
    }
  }

  // --- HÀM XỬ LÝ ĐẶT HÀNG (QUAN TRỌNG) ---
  Future<void> _placeOrder(CartProvider cartProvider) async {
    // 1. Validate dữ liệu
    if (cartProvider.orderType == 'delivery') {
      if (!_formKey.currentState!.validate()) return;
    } else {
      if (_phoneController.text.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Vui lòng nhập số điện thoại liên hệ.')));
        return;
      }
    }

    if (cartProvider.items.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Giỏ hàng trống!')));
      return;
    }

    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Vui lòng đăng nhập để đặt hàng.')));
      return;
    }

    // 2. Xử lý thanh toán VNPAY (Nếu chọn)
    if (_selectedPaymentMethod == 'VNPAY') {
      final bool? result = await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => VnpayScreen(
            amount: cartProvider.totalPrice,
            orderInfo: "ThanhToan${DateTime.now().millisecondsSinceEpoch}",
          ),
        ),
      );

      if (result == null || result == false) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Thanh toán thất bại hoặc bị hủy'), backgroundColor: Colors.red));
        return;
      }
    }

    setState(() => _isLoading = true);

    try {
      final timestamp = DateTime.now().toIso8601String();

      // 3. Chuẩn bị dữ liệu món ăn
      final List<Map<String, dynamic>> orderItems = cartProvider.items.values.map((item) {
        return {
          'productId': item.id,
          'name': item.name,
          'quantity': item.quantity,
          'price': item.price,
          'imageUrl': item.imageUrl,
          'total': item.price * item.quantity,
          'size': item.selectedSize,
          'toppings': item.selectedToppings,
        };
      }).toList();

      // 4. Chuẩn bị thông tin giao hàng
      Map<String, dynamic> shippingInfo = {};
      if (cartProvider.orderType == 'delivery') {
        shippingInfo = {
          'type': 'delivery',
          'name': user.displayName ?? 'Khách hàng',
          'phone': _phoneController.text.trim(),
          'address': _addressController.text.trim(),
        };
      } else {
        final branch = cartProvider.selectedBranch;
        final time = cartProvider.pickupTime;
        shippingInfo = {
          'type': 'pickup',
          'branchId': branch?['id'],
          'branchName': branch?['name'],
          'branchAddress': branch?['address'],
          'pickupTime': time?.toIso8601String(),
          'customerPhone': _phoneController.text.trim(),
        };
      }

      // 5. Tổng hợp dữ liệu đơn hàng
      final Map<String, dynamic> orderData = {
        'userId': user.uid,
        'userEmail': user.email,
        'orderDate': timestamp,
        'status': 'pending', // Trạng thái ban đầu
        'paymentStatus': _selectedPaymentMethod == 'VNPAY' ? 'paid' : 'unpaid',
        'shippingInfo': shippingInfo,
        'paymentMethod': _selectedPaymentMethod,
        'totalAmount': cartProvider.totalPrice,
        'subTotal': cartProvider.subTotal,
        'shippingFee': cartProvider.shippingFee,
        'discountAmount': cartProvider.discountAmount,
        'voucherCode': cartProvider.appliedVoucherCode,
        'items': orderItems,
        'orderType': cartProvider.orderType,
      };

      // 6. Gửi lên Firebase (Tạo đơn hàng)
      final newOrderRef = await FirebaseDatabase.instance.ref('orders').push();
      await newOrderRef.set(orderData);

      // --- QUAN TRỌNG: GỌI HÀM "ĐỐT" VOUCHER (Đánh dấu đã dùng) ---
      // Hàm này nằm trong CartProvider mà chúng ta vừa sửa
      await cartProvider.markVoucherAsUsed();
      // -----------------------------------------------------------

      // --- QUAN TRỌNG: GỬI THÔNG BÁO (NOTIFICATION) ---
      await NotificationService.sendNotification(
        title: "Đặt hàng thành công!",
        body: "Đơn hàng của bạn đang được xử lý. Mã đơn: ${newOrderRef.key?.substring(1, 6)}",
        type: "order",
        relatedId: newOrderRef.key,
      );
      // -----------------------------------------------------------

      // 7. Lưu địa chỉ nếu user tick chọn
      if (_saveAddress && cartProvider.orderType == 'delivery') {
        await FirebaseDatabase.instance.ref('users/${user.uid}/saved_shipping_info').set({
          'phone': _phoneController.text.trim(),
          'address': _addressController.text.trim(),
        });
      }

      // 8. Dọn dẹp và chuyển trang
      if (mounted) {
        cartProvider.clearCart();     // Xóa giỏ hàng
        cartProvider.resetOrderType(); // Reset trạng thái

        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Đặt hàng thành công!'), backgroundColor: Colors.green));

        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (context) => MainScreen()), // Quay về màn hình chính
              (Route<dynamic> route) => false,
        );
      }

    } catch (error) {
      print('Lỗi đặt hàng: $error');
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Có lỗi xảy ra, vui lòng thử lại.'), backgroundColor: Colors.red));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // --- CÁC WIDGET GIAO DIỆN PHỤ ---

  InputDecoration _buildInputDecoration(String label, IconData icon) {
    return InputDecoration(
      labelText: label,
      prefixIcon: Icon(icon, color: primaryColor),
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(vertical: 16, horizontal: 16),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey[300]!)),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey[300]!)),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: accentColor, width: 2)),
    );
  }

  Widget _buildPaymentOption({required String value, required String title, required String subtitle, required IconData icon}) {
    final isSelected = _selectedPaymentMethod == value;
    return GestureDetector(
      onTap: () => setState(() => _selectedPaymentMethod = value),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isSelected ? primaryColor.withOpacity(0.05) : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: isSelected ? accentColor : Colors.grey[300]!, width: isSelected ? 2 : 1),
        ),
        child: Row(children: [
          Icon(icon, color: isSelected ? accentColor : Colors.grey, size: 28),
          const SizedBox(width: 16),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(title, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: primaryColor)), Text(subtitle, style: TextStyle(color: Colors.grey[600], fontSize: 13))])),
          if (isSelected) Icon(Icons.check_circle, color: accentColor)
        ]),
      ),
    );
  }

  Widget _buildPriceRow(String label, String value, {bool isBold = false, Color? color}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: TextStyle(color: Colors.grey[700], fontSize: 15)),
          Text(value, style: TextStyle(
              fontWeight: isBold ? FontWeight.bold : FontWeight.normal,
              fontSize: 15,
              color: color ?? Colors.black87
          )),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cart = Provider.of<CartProvider>(context);
    final currencyFormatter = NumberFormat.currency(locale: 'vi_VN', symbol: 'đ');

    return Scaffold(
      backgroundColor: backgroundColor,
      appBar: AppBar(title: const Text('Thanh toán', style: TextStyle(fontWeight: FontWeight.bold)), backgroundColor: backgroundColor, elevation: 0, foregroundColor: primaryColor, centerTitle: true),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20.0),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [

              // 1. CHỌN MÃ KHUYẾN MÃI
              if (cart.appliedVoucherCode.isEmpty)
                InkWell(
                  onTap: () async {
                    final result = await Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const VoucherListScreen(isSelectionMode: true),
                      ),
                    );

                    if (result != null) {
                      // Kết quả trả về có thể là String (code) hoặc Map (voucher data)
                      // Logic trong CartProvider đã xử lý cả 2 trường hợp này
                      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Đang kiểm tra mã..."), duration: Duration(milliseconds: 500)));

                      final applyResult = await cart.applyVoucher(result);

                      if (applyResult == "SUCCESS") {
                        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Áp dụng mã thành công!"), backgroundColor: Colors.green));
                      } else {
                        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(applyResult), backgroundColor: Colors.red));
                        cart.removeVoucher();
                      }
                    }
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.orange.withOpacity(0.5)), boxShadow: [BoxShadow(color: Colors.orange.withOpacity(0.05), blurRadius: 8)]),
                    child: Row(
                      children: [
                        const Icon(Icons.local_offer_rounded, color: Colors.orange),
                        const SizedBox(width: 12),
                        const Expanded(child: Text("Chọn Voucher / Mã khuyến mãi", style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Colors.black87))),
                        Icon(Icons.arrow_forward_ios_rounded, size: 16, color: Colors.grey[400]),
                      ],
                    ),
                  ),
                )
              else
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  decoration: BoxDecoration(color: Colors.green[50], borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.green)),
                  child: Row(
                    children: [
                      const Icon(Icons.check_circle_rounded, color: Colors.green),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text("Mã: ${cart.appliedVoucherCode}", style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.green, fontSize: 16)),
                            Text("Đã giảm: -${currencyFormatter.format(cart.discountAmount)}", style: TextStyle(fontSize: 13, color: Colors.green[800])),
                          ],
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close, color: Colors.grey),
                        onPressed: () {
                          cart.removeVoucher();
                          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Đã hủy mã giảm giá")));
                        },
                      )
                    ],
                  ),
                ),

              const SizedBox(height: 20),

              // 2. CHI TIẾT THANH TOÁN
              Text('Chi tiết thanh toán', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: primaryColor)),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: Colors.grey[200]!), boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, 4))]),
                child: Column(
                  children: [
                    _buildPriceRow('Tổng tiền hàng:', currencyFormatter.format(cart.subTotal), isBold: true),
                    _buildPriceRow(
                        'Phí vận chuyển:',
                        cart.shippingFee > 0 ? currencyFormatter.format(cart.shippingFee) : "Miễn phí",
                        color: cart.shippingFee == 0 ? Colors.green : null
                    ),
                    if (cart.discountAmount > 0)
                      _buildPriceRow(
                          'Voucher giảm giá:',
                          "-${currencyFormatter.format(cart.discountAmount)}",
                          color: Colors.green,
                          isBold: true
                      ),
                    const Padding(padding: EdgeInsets.symmetric(vertical: 12), child: Divider(thickness: 1)),
                    Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('Thành tiền:', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: primaryColor)),
                          Text(currencyFormatter.format(cart.totalPrice), style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: accentColor))
                        ]
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 30),

              // 3. THÔNG TIN GIAO HÀNG
              if (cart.orderType == 'delivery') ...[
                Text('Thông tin giao hàng', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: primaryColor)),
                const SizedBox(height: 16),
                TextFormField(controller: _phoneController, decoration: _buildInputDecoration('Số điện thoại', Icons.phone_rounded), keyboardType: TextInputType.phone, validator: (v) => v!.isEmpty ? 'Vui lòng nhập SĐT' : null),
                const SizedBox(height: 16),
                TextFormField(controller: _addressController, decoration: _buildInputDecoration('Địa chỉ nhận hàng', Icons.location_on_rounded), maxLines: 2, validator: (v) => v!.isEmpty ? 'Vui lòng nhập địa chỉ' : null),
                CheckboxListTile(value: _saveAddress, onChanged: (v) => setState(() => _saveAddress = v!), title: const Text("Lưu thông tin cho lần sau"), controlAffinity: ListTileControlAffinity.leading, contentPadding: EdgeInsets.zero, activeColor: accentColor),
              ] else ...[
                Text('Thông tin nhận tại quán', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: primaryColor)),
                const SizedBox(height: 12),
                Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(color: Colors.blue[50], borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.blue[200]!)),
                    child: Column(children: [
                      Row(children: [const Icon(Icons.store_rounded, color: Colors.blue), const SizedBox(width: 10), Expanded(child: Text("CN: ${cart.selectedBranch?['name'] ?? 'Chưa chọn'}", style: const TextStyle(fontWeight: FontWeight.bold)))]),
                      const SizedBox(height: 8),
                      Row(children: [const Icon(Icons.access_time_filled_rounded, color: Colors.blue), const SizedBox(width: 10), Text("Giờ lấy: ${DateFormat('HH:mm - dd/MM').format(cart.pickupTime ?? DateTime.now())}", style: const TextStyle(fontWeight: FontWeight.bold))])
                    ])
                ),
                const SizedBox(height: 16),
                TextFormField(controller: _phoneController, decoration: _buildInputDecoration('Số điện thoại liên hệ', Icons.phone_rounded), keyboardType: TextInputType.phone, validator: (v) => v!.isEmpty ? 'Vui lòng nhập SĐT' : null),
              ],
              const SizedBox(height: 30),

              // 4. PHƯƠNG THỨC THANH TOÁN
              Text('Phương thức thanh toán', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: primaryColor)),
              const SizedBox(height: 12),
              _buildPaymentOption(value: 'COD', title: 'Thanh toán khi nhận hàng', subtitle: 'Tiền mặt', icon: Icons.local_shipping_rounded),
              _buildPaymentOption(value: 'BANK', title: 'Chuyển khoản Ngân hàng', subtitle: 'VietQR / Mobile Banking', icon: Icons.account_balance_rounded),
              _buildPaymentOption(value: 'VNPAY', title: 'Ví VNPAY', subtitle: 'Quét mã QR / Thẻ ATM', icon: Icons.qr_code_scanner_rounded),

              if (_selectedPaymentMethod == 'BANK')
                Container(padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: Colors.blue[50], borderRadius: BorderRadius.circular(8)), child: const Text("Thông tin STK sẽ hiển thị sau khi tạo đơn.", style: TextStyle(color: Colors.blue, fontSize: 13))),

              const SizedBox(height: 40),
            ],
          ),
        ),
      ),
      bottomNavigationBar: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(color: Colors.white, borderRadius: const BorderRadius.vertical(top: Radius.circular(25)), boxShadow: [BoxShadow(color: primaryColor.withOpacity(0.08), blurRadius: 20, offset: const Offset(0, -5))]),
        child: SafeArea(
          child: SizedBox(
            height: 55,
            child: ElevatedButton(
              onPressed: _isLoading ? null : () => _placeOrder(cart),
              style: ElevatedButton.styleFrom(backgroundColor: primaryColor, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)), elevation: 3),
              child: _isLoading ? const SizedBox(height: 24, width: 24, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 3)) : const Text('Xác nhận đặt hàng', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white)),
            ),
          ),
        ),
      ),
    );
  }
}