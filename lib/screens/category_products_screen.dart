import 'package:flutter/material.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

// --- IMPORT ---
import '../providers/cart_provider.dart';
import 'cart_screen.dart';
import 'product_detail/product_detail_screen.dart';

class CategoryProductsScreen extends StatefulWidget {
  final String? initialCategoryId;

  const CategoryProductsScreen({
    Key? key,
    this.initialCategoryId,
  }) : super(key: key);

  @override
  State<CategoryProductsScreen> createState() => _CategoryProductsScreenState();
}

class _CategoryProductsScreenState extends State<CategoryProductsScreen> {
  final Color primaryColor = const Color(0xFF372D24);
  final Color accentColor = const Color(0xFFD97706);

  List<dynamic> _products = [];
  List<Map<String, dynamic>> _categories = [];
  String _selectedCategoryId = "all";
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    if (widget.initialCategoryId != null) {
      _selectedCategoryId = widget.initialCategoryId!;
    }
    _fetchData();
  }

  Future<void> _fetchData() async {
    try {
      final db = FirebaseDatabase.instance.ref();

      // 1. Categories
      final catSnapshot = await db.child('categories').get();
      List<Map<String, dynamic>> loadedCats = [{'id': 'all', 'name': 'Tất cả'}];

      if (catSnapshot.exists) {
        final val = catSnapshot.value;
        if (val is List) {
          for (int i = 0; i < val.length; i++) {
            if (val[i] != null) {
              final item = Map<String, dynamic>.from(val[i] as Map);
              item['id'] = i.toString();
              loadedCats.add(item);
            }
          }
        } else if (val is Map) {
          val.forEach((k, v) {
            final item = Map<String, dynamic>.from(v as Map);
            item['id'] = k.toString();
            loadedCats.add(item);
          });
        }
        loadedCats.sort((a, b) {
          if (a['id'] == 'all') return -1;
          return (a['category_id'] as num? ?? 99).compareTo(b['category_id'] as num? ?? 99);
        });
      }

      // 2. Products
      final prodSnapshot = await db.child('products').get();
      List<dynamic> loadedProds = [];
      if (prodSnapshot.exists) {
        final val = prodSnapshot.value;
        if (val is List) {
          for (int i = 0; i < val.length; i++) {
            if (val[i] != null) {
              final p = Map<String, dynamic>.from(val[i] as Map);
              p['id'] = i.toString();
              loadedProds.add(p);
            }
          }
        } else if (val is Map) {
          val.forEach((k, v) {
            final p = Map<String, dynamic>.from(v as Map);
            p['id'] = k.toString();
            loadedProds.add(p);
          });
        }
      }

      if (mounted) {
        setState(() {
          _categories = loadedCats;
          _products = loadedProds;
          _isLoading = false;
        });
      }
    } catch (e) {
      print("Lỗi Menu: $e");
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final currencyFormatter = NumberFormat.currency(locale: 'vi_VN', symbol: 'đ');

    List<dynamic> displayProducts = _selectedCategoryId == "all"
        ? _products
        : _products.where((p) => p['category_id'].toString() == _selectedCategoryId).toList();

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        title: Text("Thực đơn", style: TextStyle(color: primaryColor, fontWeight: FontWeight.bold)),
        centerTitle: true,
        iconTheme: IconThemeData(color: primaryColor),
        actions: [
          IconButton(icon: const Icon(Icons.search), onPressed: () {})
        ],
      ),
      body: Stack(
        children: [
          _isLoading
              ? Center(child: CircularProgressIndicator(color: accentColor))
              : Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Sidebar
              Container(
                width: 90,
                color: Colors.grey[50],
                child: ListView.builder(
                  itemCount: _categories.length,
                  itemBuilder: (context, index) {
                    final cat = _categories[index];
                    final isSelected = cat['id'] == _selectedCategoryId;
                    return InkWell(
                      onTap: () => setState(() => _selectedCategoryId = cat['id']),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 8),
                        decoration: BoxDecoration(
                          color: isSelected ? Colors.white : Colors.transparent,
                          border: isSelected ? Border(left: BorderSide(color: accentColor, width: 4)) : null,
                        ),
                        child: Column(
                          children: [
                            Icon(
                              _getIcon(cat['name']),
                              color: isSelected ? accentColor : Colors.grey,
                              size: 24,
                            ),
                            const SizedBox(height: 8),
                            Text(
                              cat['name'] ?? '',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                                color: isSelected ? primaryColor : Colors.grey,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
              // List
              Expanded(
                child: Container(
                  color: Colors.white,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: Text(
                          _getCategoryName(_selectedCategoryId).toUpperCase(),
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: primaryColor),
                        ),
                      ),
                      Expanded(
                        child: displayProducts.isEmpty
                            ? Center(child: Text("Chưa có món nào", style: TextStyle(color: Colors.grey[400])))
                            : ListView.separated(
                          padding: const EdgeInsets.only(left: 16, right: 16, bottom: 100),
                          itemCount: displayProducts.length,
                          separatorBuilder: (_,__) => const Divider(height: 30),
                          itemBuilder: (context, index) {
                            return _buildProductItem(displayProducts[index], currencyFormatter);
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),

          // --- THANH GIỎ HÀNG NỔI (ĐÃ SỬA TÊN BIẾN) ---
          Positioned(
            bottom: 20, left: 20, right: 20,
            child: Consumer<CartProvider>(
              builder: (context, cart, child) {
                // SỬA: itemCount -> totalItemQuantity
                if (cart.totalItemQuantity == 0) return const SizedBox.shrink();

                return GestureDetector(
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const CartScreen())),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
                    decoration: BoxDecoration(
                      color: const Color(0xFF0F393B),
                      borderRadius: BorderRadius.circular(30),
                      boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.2), blurRadius: 10, offset: const Offset(0, 5))],
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Stack(
                          clipBehavior: Clip.none,
                          children: [
                            const Icon(Icons.shopping_bag_outlined, color: Colors.white, size: 28),
                            Positioned(
                              right: -5, top: -5,
                              child: Container(
                                padding: const EdgeInsets.all(5),
                                decoration: const BoxDecoration(color: Color(0xFFD97706), shape: BoxShape.circle),
                                // SỬA: itemCount -> totalItemQuantity
                                child: Text('${cart.totalItemQuantity}', style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)),
                              ),
                            )
                          ],
                        ),
                        // SỬA: totalAmount -> totalPrice
                        Text(
                          currencyFormatter.format(cart.totalPrice),
                          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16),
                        ),
                        const Icon(Icons.arrow_forward_ios_rounded, color: Colors.white, size: 16),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProductItem(dynamic product, NumberFormat formatter) {
    double price = double.tryParse(product['price']?.toString() ?? product['base_price']?.toString() ?? '0') ?? 0.0;

    return InkWell(
      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ProductDetailScreen(product: product))),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Image.network(product['image_url'] ?? '', width: 80, height: 80, fit: BoxFit.cover, errorBuilder: (c,e,s) => Container(width:80,height:80,color:Colors.grey[200])),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(product['name'] ?? '', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: primaryColor)),
                const SizedBox(height: 4),
                Text(formatter.format(price), style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: accentColor)),
                const SizedBox(height: 8),
                Align(alignment: Alignment.centerRight, child: Icon(Icons.add_circle, color: primaryColor, size: 28)),
              ],
            ),
          )
        ],
      ),
    );
  }

  String _getCategoryName(String id) {
    final cat = _categories.firstWhere((e) => e['id'] == id, orElse: () => {'name': 'Danh mục'});
    return cat['name'] ?? '';
  }

  IconData _getIcon(String? name) {
    if (name == null) return Icons.category;
    final lower = name.toLowerCase();
    if (lower.contains('tất cả')) return Icons.menu_book;
    if (lower.contains('trà')) return Icons.emoji_food_beverage;
    if (lower.contains('cà phê')) return Icons.coffee;
    if (lower.contains('đá')) return Icons.ac_unit;
    return Icons.fastfood;
  }
}