import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:firebase_database/firebase_database.dart';

import '../../providers/cart_provider.dart';
import '../../providers/favorite_provider.dart';
import '../main_screen.dart';
import '../cart_screen.dart';

class ProductDetailScreen extends StatefulWidget {
  final Map<dynamic, dynamic> product;

  const ProductDetailScreen({super.key, required this.product});

  @override
  State<ProductDetailScreen> createState() => _ProductDetailScreenState();
}

class _ProductDetailScreenState extends State<ProductDetailScreen> {
  int _quantity = 1;
  String _selectedSize = 'M';
  final List<int> _selectedToppings = [];
  List<Map<String, dynamic>> _firebaseToppings = [];
  Map<String, int> _sizePrices = {};
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadAllData();
  }

  Future<void> _loadAllData() async {
    try {
      await Future.wait([_fetchToppingsFromFirebase(), _fetchSizesFromFirebase()]);
    } catch (e) {
      print("Lỗi tải dữ liệu: $e");
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _fetchToppingsFromFirebase() async {
    final ref = FirebaseDatabase.instance.ref('toppings');
    final snapshot = await ref.get();
    if (snapshot.exists && snapshot.value != null) {
      final List<dynamic> rawData = snapshot.value as List<dynamic>;
      for (var item in rawData) {
        if (item != null) _firebaseToppings.add(Map<String, dynamic>.from(item));
      }
    }
  }

  Future<void> _fetchSizesFromFirebase() async {
    final ref = FirebaseDatabase.instance.ref('product_sizes');
    final snapshot = await ref.get();
    if (snapshot.exists && snapshot.value != null) {
      final data = Map<String, dynamic>.from(snapshot.value as Map);
      data.forEach((key, value) {
        if (key != 'default') _sizePrices[key] = (value as num).toInt();
      });
    }
  }

  double get _unitPrice {
    double basePrice = 0;
    if (widget.product['base_price'] is num) {
      basePrice = (widget.product['base_price'] as num).toDouble();
    } else {
      basePrice = double.tryParse(widget.product['base_price']?.toString() ?? '0') ?? 0.0;
    }
    int sizePrice = _sizePrices[_selectedSize] ?? 0;
    int toppingPrice = 0;
    for (var t in _firebaseToppings) {
      if (_selectedToppings.contains(t['id'])) toppingPrice += (t['price'] as num).toInt();
    }
    return basePrice + sizePrice + toppingPrice;
  }

  @override
  Widget build(BuildContext context) {
    final product = widget.product;
    final String productId = product["id"]?.toString() ?? product["product_id"]?.toString() ?? "";
    final String name = product["name"]?.toString() ?? "Chưa có tên!";
    final String imageUrl = product["image_url"]?.toString() ?? "";
    final String description = product["description"]?.toString() ?? "Chưa có mô tả.";
    final double rating = (product["rating"] as num?)?.toDouble() ?? 4.5;
    final List<dynamic> supportedToppingIds = product['toppings_available'] ?? [];
    final List<dynamic> availableSizes = product['sizes_available'] ?? ['S', 'M', 'L'];

    if (!availableSizes.contains(_selectedSize) && availableSizes.isNotEmpty) {
      _selectedSize = availableSizes.first.toString();
    }

    return Scaffold(
      backgroundColor: Colors.white,
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: Color(0xFFD97706)))
          : Stack(
        children: [
          SingleChildScrollView(
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Stack(
                      children: [
                        Container(
                          height: MediaQuery.of(context).size.height * 0.45,
                          width: double.infinity,
                          decoration: BoxDecoration(
                            color: Colors.grey[200],
                            image: (imageUrl.isNotEmpty) ? DecorationImage(image: NetworkImage(imageUrl), fit: BoxFit.cover) : null,
                          ),
                          child: (imageUrl.isEmpty) ? const Icon(Icons.image_not_supported, size: 64, color: Colors.grey) : null,
                        ),
                        // Nút Back
                        Positioned(
                          top: 40, left: 16,
                          child: InkWell(
                            onTap: () => Navigator.pop(context),
                            child: Container(padding: const EdgeInsets.all(8), decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle), child: const Icon(Icons.arrow_back_ios_new, size: 20, color: Colors.black)),
                          ),
                        ),
                        // Nút Phải: Tim + Giỏ hàng
                        Positioned(
                          top: 40, right: 16,
                          child: Row(
                            children: [
                              Consumer<FavoriteProvider>(
                                  builder: (context, favProvider, child) {
                                    final isFav = favProvider.isFavorite(productId);
                                    return InkWell(
                                      onTap: () => favProvider.toggleFavorite(productId),
                                      child: Container(
                                        padding: const EdgeInsets.all(8),
                                        decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                                        child: Icon(isFav ? Icons.favorite_rounded : Icons.favorite_border_rounded, color: isFav ? Colors.red : Colors.grey),
                                      ),
                                    );
                                  }
                              ),
                              const SizedBox(width: 10),
                              // ICON GIỎ HÀNG (ĐÃ SỬA LỖI TÊN BIẾN)
                              Consumer<CartProvider>(
                                builder: (context, cart, child) => InkWell(
                                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const CartScreen())),
                                  child: Stack(
                                    clipBehavior: Clip.none,
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.all(8),
                                        decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                                        child: const Icon(Icons.shopping_bag_outlined, color: Colors.black),
                                      ),
                                      // SỬA: itemCount -> totalItemQuantity
                                      if (cart.totalItemQuantity > 0)
                                        Positioned(
                                          top: -5, right: -5,
                                          child: Container(
                                            padding: const EdgeInsets.all(4),
                                            decoration: const BoxDecoration(color: Colors.red, shape: BoxShape.circle),
                                            child: Text('${cart.totalItemQuantity}', style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)),
                                          ),
                                        )
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ]
                  ),

                  // Nội dung chi tiết (Giữ nguyên)
                  Padding(
                    padding: const EdgeInsets.all(24.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(name, style: const TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: Color(0xFF372D24))),
                        const SizedBox(height: 8),
                        Row(children: [const Icon(Icons.star_rounded, color: Colors.amber, size: 20), const SizedBox(width: 4), Text(rating.toString(), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.grey))]),
                        const SizedBox(height: 16),
                        Text(NumberFormat.currency(locale: 'vi_VN', symbol: 'đ').format(_unitPrice), style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w900, color: Color(0xFFD97706))),
                        const SizedBox(height: 24), const Divider(),

                        const Text("Chọn Size", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF372D24))), const SizedBox(height: 12),
                        Row(children: availableSizes.map((sizeKey) {
                          final String size = sizeKey.toString();
                          final bool isSelected = _selectedSize == size;
                          final int extraPrice = _sizePrices[size] ?? 0;
                          return GestureDetector(
                            onTap: () => setState(() => _selectedSize = size),
                            child: Container(
                              margin: const EdgeInsets.only(right: 16), padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                              decoration: BoxDecoration(color: isSelected ? const Color(0xFF372D24) : Colors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: isSelected ? const Color(0xFF372D24) : Colors.grey[300]!)),
                              child: Column(children: [Text(size, style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: isSelected ? Colors.white : Colors.black)), if (extraPrice > 0) Text('+${extraPrice ~/ 1000}k', style: TextStyle(fontSize: 12, color: isSelected ? Colors.white70 : Colors.grey))]),
                            ),
                          );
                        }).toList()),
                        const SizedBox(height: 24),

                        const Text("Topping (Tùy chọn)", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF372D24))), const SizedBox(height: 8),
                        _firebaseToppings.isEmpty ? const Text("Không có topping khả dụng", style: TextStyle(color: Colors.grey)) : Column(children: _firebaseToppings.where((t) { if (supportedToppingIds.isEmpty) return true; return supportedToppingIds.contains(t['id']); }).map((topping) {
                          int tId = topping['id'];
                          bool isSelected = _selectedToppings.contains(tId);
                          return CheckboxListTile(contentPadding: EdgeInsets.zero, activeColor: const Color(0xFFD97706), title: Text(topping['name'], style: const TextStyle(fontWeight: FontWeight.w500)), subtitle: Text('+${NumberFormat.currency(locale: 'vi_VN', symbol: 'đ').format(topping['price'])}', style: TextStyle(color: Colors.grey[600])), value: isSelected, onChanged: (bool? value) { setState(() { if (value == true) { _selectedToppings.add(tId); } else { _selectedToppings.remove(tId); } }); });
                        }).toList()),
                        const SizedBox(height: 24), const Divider(),

                        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [const Text("Số lượng", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF372D24))), Container(decoration: BoxDecoration(color: Colors.grey[100], borderRadius: BorderRadius.circular(10)), child: Row(children: [IconButton(icon: const Icon(Icons.remove), onPressed: () { if (_quantity > 1) setState(() => _quantity--); }), Text(_quantity.toString(), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)), IconButton(icon: const Icon(Icons.add), onPressed: () { setState(() => _quantity++); })]))]),
                        const SizedBox(height: 24),
                        const Text("Mô tả", style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Color(0xFF372D24))), const SizedBox(height: 12), Text(description, style: TextStyle(fontSize: 16, color: Colors.grey[700], height: 1.5)),
                        const SizedBox(height: 120),
                      ],
                    ),
                  ),
                ]
            ),
          ),

          // Thanh Bottom (Giữ nguyên)
          Positioned(
            bottom: 0, left: 0, right: 0,
            child: Container(
              padding: const EdgeInsets.all(24.0),
              decoration: const BoxDecoration(color: Colors.white, borderRadius: BorderRadius.vertical(top: Radius.circular(30.0)), boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 10.0, offset: Offset(0, -5))]),
              child: Row(
                children: [
                  Column(crossAxisAlignment: CrossAxisAlignment.start, children: [const Text("Tổng cộng", style: TextStyle(color: Colors.grey)), Text(NumberFormat.currency(locale: 'vi_VN', symbol: 'đ').format(_unitPrice * _quantity), style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Color(0xFFD97706)))]),
                  const SizedBox(width: 20),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () {
                        Map<String, dynamic> cartItem = Map<String, dynamic>.from(product);
                        cartItem['price'] = _unitPrice;
                        cartItem['selected_size'] = _selectedSize;
                        List<String> toppingNames = _firebaseToppings.where((t) => _selectedToppings.contains(t['id'])).map((t) => t['name'].toString()).toList();
                        cartItem['selected_toppings_names'] = toppingNames;

                        context.read<CartProvider>().addItem(cartItem, _quantity);

                        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Đã thêm vào giỏ"), backgroundColor: Colors.green, duration: const Duration(milliseconds: 800)));

                        MainScreen.globalKey.currentState?.switchTab(1); // Chuyển Tab 1
                        Navigator.of(context).popUntil((route) => route.isFirst);
                      },
                      style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF372D24), padding: const EdgeInsets.symmetric(vertical: 16), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
                      child: const Text("Thêm vào giỏ", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white)),
                    ),
                  ),
                ],
              ),
            ),
          )
        ],
      ),
    );
  }
}