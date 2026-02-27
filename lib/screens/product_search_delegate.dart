import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:coffee_app_flutter/screens/product_detail/product_detail_screen.dart';

class ProductSearchDelegate extends SearchDelegate {
  // Danh sách tất cả sản phẩm được truyền từ HomeScreen sang
  final List<Map<dynamic, dynamic>> allProducts;

  // Màu sắc theme (để đồng bộ giao diện)
  final Color primaryColor = const Color(0xFF372D24);
  final Color accentColor = const Color(0xFFD97706);
  final Color backgroundColor = const Color(0xFFFFF7ED);

  ProductSearchDelegate({required this.allProducts});

  // --- Tùy chỉnh giao diện thanh tìm kiếm ---
  @override
  ThemeData appBarTheme(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return theme.copyWith(
      appBarTheme: AppBarTheme(
        backgroundColor: backgroundColor, // Nền trắng
        iconTheme: IconThemeData(color: primaryColor), // Icon màu nâu
        elevation: 1, // Đổ bóng nhẹ
      ),
      inputDecorationTheme: InputDecorationTheme(
        hintStyle: TextStyle(color: Colors.grey[400]),
        border: InputBorder.none, // Bỏ viền gạch chân mặc định
      ),
      // Màu chữ khi gõ
      textTheme: theme.textTheme.copyWith(
        titleLarge: TextStyle(color: primaryColor, fontSize: 18),
      ),
    );
  }

  @override
  String? get searchFieldLabel => 'Tìm tên món...';


  // --- 1. Nút hành động bên phải thanh tìm kiếm (thường là nút 'X' để xóa) ---
  @override
  List<Widget>? buildActions(BuildContext context) {
    return [
      // Chỉ hiện nút X khi có nội dung đang gõ
      if (query.isNotEmpty)
        IconButton(
          icon: const Icon(Icons.clear_rounded),
          onPressed: () {
            query = ''; // Xóa nội dung tìm kiếm
            showSuggestions(context); // Hiển thị lại gợi ý ban đầu
          },
        ),
    ];
  }

  // --- 2. Nút bên trái thanh tìm kiếm (nút Back) ---
  @override
  Widget? buildLeading(BuildContext context) {
    return IconButton(
      icon: const Icon(Icons.arrow_back_rounded),
      onPressed: () {
        close(context, null); // Đóng màn hình tìm kiếm
      },
    );
  }

  // --- 3. Giao diện kết quả khi nhấn Enter (Ta dùng chung với gợi ý) ---
  @override
  Widget buildResults(BuildContext context) {
    return buildSuggestions(context);
  }

  // --- 4. Giao diện gợi ý khi đang gõ (QUAN TRỌNG NHẤT) ---
  @override
  Widget buildSuggestions(BuildContext context) {
    // Nếu chưa nhập gì, hiện hướng dẫn
    if (query.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.search_rounded, size: 80, color: Colors.grey[300]),
            const SizedBox(height: 16),
            Text('Nhập tên món bạn muốn tìm', style: TextStyle(color: Colors.grey[600], fontSize: 16)),
          ],
        ),
      );
    }

    // --- LOGIC LỌC SẢN PHẨM ---
    final lowercaseQuery = query.toLowerCase(); // Chuyển từ khóa về chữ thường
    final filteredList = allProducts.where((product) {
      final String name = product['name'].toString().toLowerCase();
      // Kiểm tra tên sản phẩm có CHỨA từ khóa không
      return name.contains(lowercaseQuery);
    }).toList();
    // ---------------------------

    // Nếu không tìm thấy kết quả nào
    if (filteredList.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.sentiment_dissatisfied_rounded, size: 80, color: Colors.grey[300]),
            const SizedBox(height: 16),
            Text('Không tìm thấy món nào tên "$query"', style: TextStyle(color: Colors.grey[600], fontSize: 16)),
          ],
        ),
      );
    }

    // Hiển thị danh sách kết quả
    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: filteredList.length,
      separatorBuilder: (context, index) => Divider(color: Colors.grey[200]),
      itemBuilder: (context, index) {
        final product = filteredList[index];
        final String name = product['name'] ?? 'Chưa có tên';
        final String imageUrl = product['image_url'] ?? '';
        final double price = (product['base_price'] is num) ? (product['base_price'] as num).toDouble() : double.tryParse(product['base_price']?.toString() ?? '0') ?? 0.0;

        return ListTile(
          contentPadding: EdgeInsets.zero,
          // Ảnh nhỏ bên trái
          leading: ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: imageUrl.isNotEmpty
                ? Image.network(imageUrl, width: 60, height: 60, fit: BoxFit.cover,
                errorBuilder: (ctx, err, stack) => Container(width: 60, height: 60, color: Colors.grey[200], child: const Icon(Icons.broken_image, size: 30, color: Colors.grey)))
                : Container(width: 60, height: 60, color: Colors.grey[200], child: const Icon(Icons.image, size: 30, color: Colors.grey)),
          ),
          // Tên sản phẩm
          title: Text(name, style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: primaryColor)),
          // Giá tiền
          subtitle: Text(
            NumberFormat.currency(locale: 'vi_VN', symbol: 'đ').format(price),
            style: TextStyle(color: accentColor, fontWeight: FontWeight.w600),
          ),
          // Hành động khi bấm vào -> Mở trang chi tiết
          onTap: () {
            // Đóng màn hình tìm kiếm trước
            close(context, null);
            // Chuyển sang trang chi tiết
            Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => ProductDetailScreen(product: product)),
            );
          },
        );
      },
    );
  }
}