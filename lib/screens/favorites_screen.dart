import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:intl/intl.dart';

// --- IMPORT CÁC FILE KHÁC (Sử dụng đường dẫn tương đối để tránh lỗi package) ---
import '../providers/cart_provider.dart';
import '../providers/favorite_provider.dart';
import 'product_detail/product_detail_screen.dart';

class FavoritesScreen extends StatefulWidget {
  const FavoritesScreen({Key? key}) : super(key: key);

  @override
  State<FavoritesScreen> createState() => _FavoritesScreenState();
}

class _FavoritesScreenState extends State<FavoritesScreen> {
  late Future<DataSnapshot> _productsFuture;

  // --- MÀU SẮC CHỦ ĐẠO ---
  final Color primaryColor = const Color(0xFF372D24);
  final Color accentColor = const Color(0xFFD97706);
  final Color backgroundColor = const Color(0xFFFFF7ED); // Nền kem ấm

  @override
  void initState() {
    super.initState();
    // Tải dữ liệu sản phẩm 1 lần khi vào màn hình
    _productsFuture = FirebaseDatabase.instance.ref('products').get();
  }

  @override
  Widget build(BuildContext context) {
    // Lắng nghe danh sách ID yêu thích từ Provider
    final favProvider = Provider.of<FavoriteProvider>(context);
    final favoriteIds = favProvider.favoriteProducts;

    return Scaffold(
      backgroundColor: backgroundColor,
      appBar: AppBar(
        title: Text('Món Yêu Thích', style: TextStyle(color: primaryColor, fontWeight: FontWeight.bold)),
        backgroundColor: backgroundColor,
        elevation: 0,
        centerTitle: true,
        automaticallyImplyLeading: false, // Ẩn nút back vì nằm trong TabBar
      ),
      body: favoriteIds.isEmpty
          ? _buildEmptyState() // Hiện màn hình trống nếu chưa like món nào
          : FutureBuilder<DataSnapshot>(
        future: _productsFuture,
        builder: (context, snapshot) {
          // 1. Đang tải
          if (snapshot.connectionState == ConnectionState.waiting) {
            return Center(child: CircularProgressIndicator(color: accentColor));
          }
          // 2. Lỗi
          if (snapshot.hasError) {
            return Center(child: Text('Lỗi tải dữ liệu: ${snapshot.error}'));
          }
          // 3. Không có dữ liệu
          if (!snapshot.hasData || snapshot.data?.value == null) {
            return _buildEmptyState();
          }

          // 4. Có dữ liệu -> Xử lý
          final List<Map<dynamic, dynamic>> favoriteProducts = [];
          final data = snapshot.data!.value;

          // Parse dữ liệu từ Firebase (hỗ trợ cả List và Map)
          if (data is List) {
            for (int i = 0; i < data.length; i++) {
              if (data[i] == null) continue;
              final product = Map<String, dynamic>.from(data[i] as Map);
              // Chỉ lấy những món có ID nằm trong danh sách yêu thích
              if (favoriteIds.contains(i.toString())) {
                product['id'] = i.toString(); // Gán ID nếu thiếu
                favoriteProducts.add(product);
              }
            }
          } else if (data is Map) {
            data.forEach((key, value) {
              if (favoriteIds.contains(key.toString())) {
                final product = Map<String, dynamic>.from(value as Map);
                product['id'] = key.toString();
                favoriteProducts.add(product);
              }
            });
          }

          // Kiểm tra lại lần nữa sau khi lọc
          if (favoriteProducts.isEmpty) {
            return _buildEmptyState();
          }

          // Hiển thị danh sách
          return ListView.separated(
            padding: const EdgeInsets.all(16.0),
            itemCount: favoriteProducts.length,
            separatorBuilder: (ctx, index) => const SizedBox(height: 16),
            itemBuilder: (ctx, index) {
              return _buildFavoriteItemCard(favoriteProducts[index]);
            },
          );
        },
      ),
    );
  }

  // --- WIDGET: MÀN HÌNH TRỐNG ---
  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.favorite_border_rounded, size: 80, color: Colors.grey[300]),
            const SizedBox(height: 24),
            Text(
              'Chưa có món yêu thích',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: primaryColor),
            ),
            const SizedBox(height: 12),
            Text(
              'Thả tim các món bạn thích để lưu vào đây nhé!',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 16, color: Colors.grey[600]),
            ),
            const SizedBox(height: 40),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                  backgroundColor: primaryColor,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  elevation: 3
              ),
              onPressed: () {
                // SỬA LỖI TẠI ĐÂY: Thay vì gọi _MainScreenState (gây lỗi), ta pop về trang đầu
                Navigator.of(context).popUntil((route) => route.isFirst);
              },
              child: const Text('Khám phá Menu ngay', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            ),
          ],
        ),
      ),
    );
  }

  // --- WIDGET: THẺ SẢN PHẨM ---
  Widget _buildFavoriteItemCard(Map<dynamic, dynamic> product) {
    final String name = product['name']?.toString() ?? 'Món chưa đặt tên';
    final String imageUrl = product['imageUrl']?.toString() ?? product['image_url']?.toString() ?? '';

    // Xử lý giá tiền an toàn
    double price = 0.0;
    if (product['price'] != null) {
      price = double.tryParse(product['price'].toString()) ?? 0.0;
    } else if (product['base_price'] != null) {
      price = double.tryParse(product['base_price'].toString()) ?? 0.0;
    }

    final String productId = product['id'].toString();

    return GestureDetector(
      onTap: () {
        Navigator.push(context, MaterialPageRoute(builder: (context) => ProductDetailScreen(product: product)));
      },
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: primaryColor.withOpacity(0.08),
              blurRadius: 15,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: Row(
          children: [
            // 1. Ảnh sản phẩm
            ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: imageUrl.isEmpty
                  ? Container(width: 80, height: 80, color: Colors.grey[200], child: Icon(Icons.coffee, color: Colors.grey[400]))
                  : Image.network(
                imageUrl,
                width: 80, height: 80, fit: BoxFit.cover,
                errorBuilder: (ctx, err, stack) => Container(width: 80, height: 80, color: Colors.grey[200], child: Icon(Icons.broken_image, color: Colors.grey[400])),
              ),
            ),
            const SizedBox(width: 16),

            // 2. Thông tin
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: primaryColor),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    NumberFormat.currency(locale: 'vi_VN', symbol: 'đ').format(price),
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: accentColor),
                  ),
                ],
              ),
            ),

            // 3. Nút thao tác
            Column(
              children: [
                // Nút Xóa tim (Bỏ yêu thích)
                InkWell(
                  onTap: () {
                    context.read<FavoriteProvider>().toggleFavorite(productId);
                  },
                  child: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(color: Colors.red[50], shape: BoxShape.circle),
                    child: const Icon(Icons.favorite_rounded, color: Colors.red, size: 20),
                  ),
                ),
                const SizedBox(height: 12),
                // Nút Thêm vào giỏ nhanh
                InkWell(
                  onTap: () {
                    // Chuyển đổi dữ liệu an toàn sang Map<String, dynamic> cho CartProvider
                    final cartItem = product.map((key, value) => MapEntry(key.toString(), value));
                    context.read<CartProvider>().addItem(cartItem, 1);

                    ScaffoldMessenger.of(context).hideCurrentSnackBar();
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Đã thêm "$name" vào giỏ!'),
                        backgroundColor: Colors.green[700],
                        behavior: SnackBarBehavior.floating,
                        duration: const Duration(seconds: 1),
                      ),
                    );
                  },
                  child: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(color: primaryColor, shape: BoxShape.circle),
                    child: const Icon(Icons.add_shopping_cart_rounded, color: Colors.white, size: 20),
                  ),
                ),
              ],
            )
          ],
        ),
      ),
    );
  }
}