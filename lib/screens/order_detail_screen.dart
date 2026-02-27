import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:qr_flutter/qr_flutter.dart';

// IMPORT MỚI
import 'electronic_invoice_screen.dart';
import 'rate_product_screen.dart';

class OrderDetailScreen extends StatefulWidget {
  final Map<dynamic, dynamic> orderData;

  const OrderDetailScreen({Key? key, required this.orderData}) : super(key: key);

  @override
  State<OrderDetailScreen> createState() => _OrderDetailScreenState();
}

class _OrderDetailScreenState extends State<OrderDetailScreen> {
  late String _currentStatus;
  bool _isUpdating = false;
  late Map<dynamic, dynamic> _localOrderData;

  final Color primaryColor = const Color(0xFF372D24);
  final Color accentColor = const Color(0xFFD97706);
  final Color activeStepColor = Colors.green;
  final Color inactiveStepColor = Colors.grey[300]!;

  @override
  void initState() {
    super.initState();
    _localOrderData = widget.orderData;
    _currentStatus = _localOrderData['status'] ?? 'pending';
  }

  Future<void> _refreshOrderData() async {
    if (_localOrderData['key'] == null) return;
    final ref = FirebaseDatabase.instance.ref('orders/${_localOrderData['key']}');
    final snapshot = await ref.get();
    if (snapshot.exists) {
      setState(() {
        _localOrderData = Map<dynamic, dynamic>.from(snapshot.value as Map);
        _localOrderData['key'] = snapshot.key;
        _currentStatus = _localOrderData['status'] ?? 'pending';
      });
    }
  }

  Future<void> _confirmOrderReceived() async {
    setState(() => _isUpdating = true);
    try {
      String? orderKey = _localOrderData['key'];
      if (orderKey != null) {
        await FirebaseDatabase.instance.ref('orders/$orderKey').update({
          'status': 'completed',
        });
        await _refreshOrderData();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Đơn hàng hoàn tất!"), backgroundColor: Colors.green));
          setState(() => _isUpdating = false);
        }
      }
    } catch (e) {
      if (mounted) setState(() => _isUpdating = false);
    }
  }

  int _getCurrentStepIndex() {
    switch (_currentStatus) {
      case 'completed': return 3;
      case 'cancelled': return -1;
      case 'shipping':
      case 'processing':
      case 'paid':
      case 'pending': return 2;
      default: return 2;
    }
  }

  @override
  Widget build(BuildContext context) {
    final currencyFormatter = NumberFormat.currency(locale: 'vi_VN', symbol: 'đ');
    final dateFormatter = DateFormat('dd/MM/yyyy HH:mm');

    final String orderType = _localOrderData['orderType'] ?? 'delivery';
    final shippingInfo = Map<String, dynamic>.from(_localOrderData['shippingInfo'] ?? {});
    final List<dynamic> rawItems = _localOrderData['items'] ?? [];
    final List<Map<String, dynamic>> items = rawItems.map((e) => Map<String, dynamic>.from(e)).toList();

    final double totalAmount = double.parse((_localOrderData['totalAmount'] ?? 0).toString());
    final double subTotal = double.parse((_localOrderData['subTotal'] ?? totalAmount).toString());
    final double shippingFee = double.parse((_localOrderData['shippingFee'] ?? 0).toString());
    final double discountAmount = double.parse((_localOrderData['discountAmount'] ?? 0).toString());
    final String voucherCode = _localOrderData['voucherCode'] ?? '';
    final DateTime orderDate = DateTime.parse(_localOrderData['orderDate']);
    final String displayId = _localOrderData['orderId'] ?? orderDate.millisecondsSinceEpoch.toString().substring(8);

    final String qrData = _localOrderData['key'] ?? displayId;

    final String userEmail = _localOrderData['userEmail'] ?? shippingInfo['name'] ?? 'Khách hàng';
    String nameValue = orderType == 'delivery' ? userEmail : "$userEmail\n(Bạn đến lấy trực tiếp)";
    String addressValue = orderType == 'delivery' ? (shippingInfo['address'] ?? 'N/A') : "CN: ${shippingInfo['branchName'] ?? ''}\n(${shippingInfo['branchAddress'] ?? ''})";

    return Scaffold(
      backgroundColor: Colors.orange[50],
      appBar: AppBar(
        title: Text('Đơn hàng #$displayId', style: TextStyle(color: primaryColor, fontWeight: FontWeight.bold, fontSize: 18)),
        backgroundColor: Colors.orange[50],
        elevation: 0,
        centerTitle: true,
        iconTheme: IconThemeData(color: primaryColor),
        actions: [
          if (_currentStatus == 'completed')
            IconButton(
              icon: const Icon(Icons.receipt_long_rounded),
              tooltip: "Xuất hóa đơn",
              onPressed: () {
                Navigator.push(context, MaterialPageRoute(builder: (context) => ElectronicInvoiceScreen(orderData: _localOrderData)));
              },
            )
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (_currentStatus == 'cancelled')
              Container(width: double.infinity, padding: const EdgeInsets.all(16), decoration: BoxDecoration(color: Colors.red[50], borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.red)), child: const Center(child: Text("Đơn hàng đã bị hủy", style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold))))
            else if (orderType == 'pickup' && _currentStatus != 'completed')
              _buildPickupQRCode(qrData, displayId)
            else
              _buildSmartTrackingBar(orderType),

            const SizedBox(height: 20),

            _buildSectionCard(
                child: Column(children: [
                  _buildRowInfo('Ngày đặt hàng:', dateFormatter.format(orderDate)),
                  const SizedBox(height: 8),
                  Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [const Text('Loại đơn:', style: TextStyle(color: Colors.grey)),
                    Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4), decoration: BoxDecoration(color: orderType == 'delivery' ? Colors.blue[50] : Colors.orange[50], borderRadius: BorderRadius.circular(4), border: Border.all(color: orderType == 'delivery' ? Colors.blue : Colors.orange)), child: Text(orderType == 'delivery' ? "GIAO HÀNG TẬN NƠI" : "TỰ ĐẾN LẤY (PICKUP)", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: orderType == 'delivery' ? Colors.blue : Colors.orange)))])
                ])
            ),
            const SizedBox(height: 20),

            const Text("Thông tin nhận hàng", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            _buildSectionCard(
                child: Column(children: [
                  _buildInfoRowWithIcon(Icons.person, orderType == 'delivery' ? "Người nhận" : "Người lấy", nameValue),
                  const Divider(),
                  _buildInfoRowWithIcon(Icons.phone, 'Số điện thoại', shippingInfo['customerPhone'] ?? shippingInfo['phone'] ?? 'N/A'),
                  const Divider(),
                  _buildInfoRowWithIcon(orderType == 'delivery' ? Icons.location_on : Icons.store, orderType == 'delivery' ? "Giao đến" : "Tại chi nhánh", addressValue),
                ])
            ),
            const SizedBox(height: 20),

            const Text("Chi tiết sản phẩm", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            _buildSectionCard(
              padding: EdgeInsets.zero,
              child: ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: items.length,
                separatorBuilder: (ctx, i) => const Divider(height: 1),
                itemBuilder: (ctx, index) {
                  final item = items[index];
                  bool isReviewed = item['isReviewed'] == true;

                  return Column(
                    children: [
                      ListTile(
                        leading: ClipRRect(borderRadius: BorderRadius.circular(8), child: Image.network(item['imageUrl'] ?? '', width: 50, height: 50, fit: BoxFit.cover, errorBuilder: (c,e,s) => Container(width:50,height:50,color:Colors.grey[200]))),
                        title: Text(item['name'] ?? '', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: primaryColor)),
                        subtitle: Text("Size ${item['size']} x${item['quantity']}", style: const TextStyle(fontSize: 12)),
                        trailing: Text(currencyFormatter.format(item['total']), style: TextStyle(fontWeight: FontWeight.bold, color: accentColor)),
                      ),
                      if (_currentStatus == 'completed')
                        Padding(
                          padding: const EdgeInsets.only(right: 16, bottom: 8, left: 16),
                          child: Align(
                            alignment: Alignment.centerRight,
                            child: isReviewed
                                ? const Text("Đã đánh giá ✓", style: TextStyle(color: Colors.green, fontWeight: FontWeight.bold, fontSize: 12))
                                : SizedBox(height: 30, child: OutlinedButton.icon(icon: const Icon(Icons.star_rate_rounded, size: 16, color: Colors.orange), label: const Text("Đánh giá", style: TextStyle(fontSize: 12, color: Colors.orange)), style: OutlinedButton.styleFrom(side: const BorderSide(color: Colors.orange)), onPressed: () async {
                              final result = await Navigator.push(context, MaterialPageRoute(builder: (context) => RateProductScreen(productItem: item, orderKey: _localOrderData['key'], itemIndex: index)));
                              if (result == true) _refreshOrderData();
                            })),
                          ),
                        )
                    ],
                  );
                },
              ),
            ),
            const SizedBox(height: 20),

            _buildSectionCard(
                child: Column(children: [
                  _buildSummaryRow("Tạm tính", currencyFormatter.format(subTotal)),
                  _buildSummaryRow("Phí vận chuyển", shippingFee > 0 ? currencyFormatter.format(shippingFee) : "Miễn phí", valueColor: shippingFee == 0 ? Colors.green : null),
                  if (discountAmount > 0) _buildSummaryRow("Voucher ($voucherCode)", "-${currencyFormatter.format(discountAmount)}", valueColor: Colors.green),
                  const Divider(),
                  Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [const Text("Thành tiền", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)), Text(currencyFormatter.format(totalAmount), style: TextStyle(fontWeight: FontWeight.w900, fontSize: 20, color: accentColor))]),
                ])
            ),
            const SizedBox(height: 100),
          ],
        ),
      ),

      bottomNavigationBar: _currentStatus != 'completed' && _currentStatus != 'cancelled'
          ? Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(color: Colors.white, boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, -5))]),
        child: SafeArea(
          child: ElevatedButton(
            onPressed: _isUpdating ? null : _confirmOrderReceived,
            style: ElevatedButton.styleFrom(backgroundColor: primaryColor, padding: const EdgeInsets.symmetric(vertical: 15), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
            child: _isUpdating
                ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 3))
                : Text(orderType == 'delivery' ? "ĐÃ NHẬN ĐƯỢC HÀNG" : "XÁC NHẬN ĐÃ LẤY HÀNG", style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white)),
          ),
        ),
      )
          : null,
    );
  }

  Widget _buildPickupQRCode(String data, String displayId) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 10, offset: const Offset(0, 5))]),
      child: Column(
        children: [
          const Text("MÃ NHẬN HÀNG", style: TextStyle(color: Colors.grey, letterSpacing: 1.2, fontWeight: FontWeight.bold)),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(border: Border.all(color: Colors.black12), borderRadius: BorderRadius.circular(12)),
            child: QrImageView(
              data: data,
              version: QrVersions.auto,
              size: 200.0,
              backgroundColor: Colors.white,
            ),
          ),
          const SizedBox(height: 10),
          Text("#$displayId", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: primaryColor)),
          const SizedBox(height: 8),
          const Text("Vui lòng đưa mã này cho nhân viên", style: TextStyle(color: Colors.grey, fontSize: 12)),
        ],
      ),
    );
  }

  Widget _buildSmartTrackingBar(String orderType) {
    int currentStep = _getCurrentStepIndex();
    List<String> steps = ["Thanh toán", "Đang xử lý", "Đang giao", "Hoàn thành"];
    List<IconData> icons = [Icons.payment, Icons.soup_kitchen, Icons.local_shipping, Icons.check_circle];

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 10),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
      child: Row(children: List.generate(steps.length, (index) {
        bool isActive = index <= currentStep;
        return Expanded(child: Column(children: [Row(children: [Expanded(child: Container(height: 3, color: index == 0 ? Colors.transparent : (index <= currentStep ? activeStepColor : inactiveStepColor))), Container(width: 32, height: 32, decoration: BoxDecoration(color: isActive ? activeStepColor : Colors.white, shape: BoxShape.circle, border: Border.all(color: isActive ? activeStepColor : inactiveStepColor, width: 2)), child: Icon(icons[index], size: 16, color: isActive ? Colors.white : Colors.grey)), Expanded(child: Container(height: 3, color: index == steps.length - 1 ? Colors.transparent : (index < currentStep ? activeStepColor : inactiveStepColor)))]), const SizedBox(height: 8), Text(steps[index], textAlign: TextAlign.center, style: TextStyle(fontSize: 10, fontWeight: isActive ? FontWeight.bold : FontWeight.normal, color: isActive ? Colors.black87 : Colors.grey))]));
      })),
    );
  }

  Widget _buildSectionCard({required Widget child, EdgeInsetsGeometry? padding}) => Container(width: double.infinity, padding: padding ?? const EdgeInsets.all(16), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12)), child: child);
  Widget _buildRowInfo(String l, String v) => Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [Text(l, style: const TextStyle(color: Colors.grey)), Text(v, style: const TextStyle(fontWeight: FontWeight.bold))]);
  Widget _buildInfoRowWithIcon(IconData i, String l, String v) => Padding(padding: const EdgeInsets.symmetric(vertical: 8), child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [Icon(i, size: 22, color: Colors.grey[400]), const SizedBox(width: 12), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(l, style: const TextStyle(fontSize: 12, color: Colors.grey)), const SizedBox(height: 2), Text(v, style: TextStyle(fontWeight: FontWeight.w600, fontSize: 15, color: primaryColor))]))]));
  Widget _buildSummaryRow(String l, String v, {Color? valueColor}) => Padding(padding: const EdgeInsets.symmetric(vertical: 6), child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [Text(l, style: const TextStyle(color: Colors.grey)), Text(v, style: TextStyle(fontWeight: FontWeight.bold, color: valueColor ?? Colors.black87))]));
}