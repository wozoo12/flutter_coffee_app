import 'package:flutter/material.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:firebase_auth/firebase_auth.dart';

class CartItem {
  final String id;
  final String name;
  final int quantity;
  final double price;
  final String imageUrl;
  final String selectedSize;
  final List<String> selectedToppings;

  CartItem({required this.id, required this.name, required this.quantity, required this.price, required this.imageUrl, this.selectedSize = '', this.selectedToppings = const []});
}

class CartProvider with ChangeNotifier {
  Map<String, CartItem> _items = {};
  Map<String, CartItem> get items => {..._items};

  String _orderType = 'delivery';
  Map<String, dynamic>? _selectedBranch;
  DateTime? _pickupTime;

  double _discountAmount = 0.0;
  String _appliedVoucherCode = '';
  String _voucherType = '';
  String _voucherSource = '';
  String _voucherFirebaseId = '';

  final double _standardShippingFee = 30000.0;

  String get orderType => _orderType;
  Map<String, dynamic>? get selectedBranch => _selectedBranch;
  DateTime? get pickupTime => _pickupTime;
  double get discountAmount => _discountAmount;
  String get appliedVoucherCode => _appliedVoucherCode;

  int get itemCount => totalItemQuantity;
  double get totalAmount => totalPrice;

  int get totalItemQuantity {
    int total = 0;
    _items.forEach((key, item) => total += item.quantity);
    return total;
  }

  double get subTotal {
    double total = 0.0;
    _items.forEach((key, item) => total += item.price * item.quantity);
    return total;
  }

  double get shippingFee {
    if (_orderType == 'pickup') return 0.0;
    return _standardShippingFee;
  }

  double get totalPrice {
    double finalPrice = (subTotal + shippingFee) - _discountAmount;
    return finalPrice < 0 ? 0 : finalPrice;
  }

  // --- SỬA LỖI NULL Ở ĐÂY ---
  Future<String> applyVoucher(dynamic voucherData) async {
    _discountAmount = 0.0;
    _appliedVoucherCode = '';
    _voucherSource = '';
    _voucherFirebaseId = '';

    String code = '';
    Map<String, dynamic>? data;
    String source = 'system';
    String firebaseId = '';

    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return "Vui lòng đăng nhập.";

    try {
      final db = FirebaseDatabase.instance.ref();

      if (voucherData is Map) {
        code = voucherData['code'] ?? '';
        data = Map<String, dynamic>.from(voucherData);
        source = voucherData['source'] ?? 'system';
        firebaseId = voucherData['firebaseId'] ?? code;
      } else {
        code = voucherData.toString().trim();
        final myQuery = await db.child('users/${user.uid}/my_vouchers').orderByChild('code').equalTo(code).get();

        if (myQuery.exists && myQuery.value != null) {
          final val = Map<String, dynamic>.from(myQuery.value as Map);
          for (var entry in val.entries) {
            final vMap = Map<String, dynamic>.from(entry.value);
            if (vMap['isUsed'] == false) {
              data = vMap;
              source = 'personal';
              firebaseId = entry.key;
              break;
            }
          }
        }

        if (data == null) {
          final sysSnap = await db.child('vouchers/$code').get();
          if (sysSnap.exists && sysSnap.value != null) {
            data = Map<String, dynamic>.from(sysSnap.value as Map);
            source = 'system';
            firebaseId = code;
          }
        }
      }

      if (data == null) return "Mã giảm giá không tồn tại.";

      // SỬA LỖI: Dùng '!' hoặc kiểm tra null trước khi truy cập []
      if (source == 'personal') {
        if (data!['isUsed'] == true) return "Mã này đã được sử dụng.";
      } else {
        if (data!['isActive'] == false) return "Mã này đã hết hạn.";
        if (data!['usedBy'] != null) {
          final usedBy = Map<String, dynamic>.from(data!['usedBy'] as Map);
          if (usedBy.containsKey(user.uid)) return "Bạn đã dùng mã này rồi.";
        }
      }

      double minOrder = double.tryParse(data!['minOrder'].toString()) ?? 0.0;
      if (subTotal < minOrder) {
        return "Đơn hàng phải từ ${minOrder.toStringAsFixed(0)}đ.";
      }

      String type = data!['type'] ?? 'fixed';
      double value = double.tryParse(data!['value'].toString()) ?? 0.0;
      double calculatedDiscount = 0.0;

      if (type == 'fixed') {
        calculatedDiscount = value;
      } else if (type == 'percent') {
        calculatedDiscount = subTotal * (value / 100);
        if (data!['maxDiscount'] != null) {
          double maxD = double.tryParse(data!['maxDiscount'].toString()) ?? 0.0;
          if (calculatedDiscount > maxD) calculatedDiscount = maxD;
        }
      } else if (type == 'shipping') {
        if (_orderType == 'pickup') return "Mã Freeship không áp dụng cho Mang đi.";
        calculatedDiscount = (value > shippingFee) ? shippingFee : value;
      }

      _discountAmount = calculatedDiscount;
      _appliedVoucherCode = code;
      _voucherType = type;
      _voucherSource = source;
      _voucherFirebaseId = firebaseId;

      notifyListeners();
      return "SUCCESS";

    } catch (e) {
      return "Lỗi: $e";
    }
  }

  Future<void> markVoucherAsUsed() async {
    if (_appliedVoucherCode.isEmpty || _voucherFirebaseId.isEmpty) return;
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    final db = FirebaseDatabase.instance.ref();

    try {
      if (_voucherSource == 'personal') {
        await db.child('users/${user.uid}/my_vouchers/$_voucherFirebaseId').update({
          'isUsed': true,
          'usedAt': DateTime.now().toIso8601String()
        });
      } else {
        await db.child('vouchers/$_appliedVoucherCode/usedBy/${user.uid}').set(true);
      }
      removeVoucher();
    } catch (e) {
      print("Lỗi update voucher: $e");
    }
  }

  void removeVoucher() {
    _discountAmount = 0.0;
    _appliedVoucherCode = '';
    _voucherType = '';
    _voucherSource = '';
    _voucherFirebaseId = '';
    notifyListeners();
  }

  // --- SETTERS & CART LOGIC ---
  void setOrderType(String type) { _orderType = type; notifyListeners(); }
  void setPickupInfo(Map<String, dynamic> branch, DateTime time) { _selectedBranch = branch; _pickupTime = time; _orderType = 'pickup'; notifyListeners(); }
  void resetOrderType() { _orderType = 'delivery'; _selectedBranch = null; _pickupTime = null; removeVoucher(); notifyListeners(); }

  void addItem(Map<dynamic, dynamic> product, int quantity) {
    final String productId = product['id']?.toString() ?? product['product_id']?.toString() ?? '';
    final String name = product['name'] ?? '';
    final double price = double.tryParse(product['price'].toString()) ?? 0.0;
    final String imageUrl = product['image_url'] ?? '';
    final String size = product['selected_size'] ?? 'M';
    final List<String> toppings = (product['selected_toppings_names'] as List<dynamic>?)?.cast<String>() ?? [];
    toppings.sort();
    final String cartId = '${productId}_${size}_${toppings.join('-')}';

    if (_items.containsKey(cartId)) {
      _items.update(cartId, (existingItem) => CartItem(id: existingItem.id, name: existingItem.name, quantity: existingItem.quantity + quantity, price: existingItem.price, imageUrl: existingItem.imageUrl, selectedSize: existingItem.selectedSize, selectedToppings: existingItem.selectedToppings));
    } else {
      _items.putIfAbsent(cartId, () => CartItem(id: productId, name: name, quantity: quantity, price: price, imageUrl: imageUrl, selectedSize: size, selectedToppings: toppings));
    }
    notifyListeners();
  }

  void removeItem(String cartId) { _items.remove(cartId); if (_items.isEmpty) removeVoucher(); notifyListeners(); }
  void removeSingleItem(String cartId) {
    if (!_items.containsKey(cartId)) return;
    if (_items[cartId]!.quantity > 1) {
      _items.update(cartId, (existingItem) => CartItem(id: existingItem.id, name: existingItem.name, quantity: existingItem.quantity - 1, price: existingItem.price, imageUrl: existingItem.imageUrl, selectedSize: existingItem.selectedSize, selectedToppings: existingItem.selectedToppings));
    } else { _items.remove(cartId); }
    if (_items.isEmpty) removeVoucher();
    notifyListeners();
  }
  void addSingleItem(String cartId) {
    if (!_items.containsKey(cartId)) return;
    _items.update(cartId, (existingItem) => CartItem(id: existingItem.id, name: existingItem.name, quantity: existingItem.quantity + 1, price: existingItem.price, imageUrl: existingItem.imageUrl, selectedSize: existingItem.selectedSize, selectedToppings: existingItem.selectedToppings));
    notifyListeners();
  }
  void clearCart() { _items = {}; removeVoucher(); notifyListeners(); }
}