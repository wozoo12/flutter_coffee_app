import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';

import '../services/notification_service.dart';

class RateProductScreen extends StatefulWidget {
  final Map<dynamic, dynamic> productItem;
  final String orderKey;
  final int itemIndex; // Vị trí món trong mảng items của đơn hàng

  const RateProductScreen({
    Key? key,
    required this.productItem,
    required this.orderKey,
    required this.itemIndex,
  }) : super(key: key);

  @override
  State<RateProductScreen> createState() => _RateProductScreenState();
}

class _RateProductScreenState extends State<RateProductScreen> {
  final TextEditingController _commentController = TextEditingController();
  double _rating = 5.0; // Mặc định 5 sao
  bool _isSubmitting = false;

  // Màu chủ đạo
  final Color primaryColor = const Color(0xFF372D24);
  final Color accentColor = const Color(0xFFD97706);

  Future<void> _submitReview() async {
    if (_isSubmitting) return;
    setState(() => _isSubmitting = true);

    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    try {
      final db = FirebaseDatabase.instance.ref();
      final String productId = widget.productItem['id']?.toString() ?? 'unknown';
      final String productName = widget.productItem['name'] ?? 'Sản phẩm';
      final String productImg = widget.productItem['imageUrl'] ?? widget.productItem['image_url'] ?? '';

      // 1. Dữ liệu Review để lưu vào kho chung (Cho màn hình "Lịch sử đánh giá")
      final reviewData = {
        'userId': user.uid,
        'userEmail': user.email,
        'orderKey': widget.orderKey,
        'productId': productId,
        'productName': productName,
        'productImage': productImg,
        'rating': _rating,
        'comment': _commentController.text.trim(),
        'date': DateTime.now().toIso8601String(),
      };



      // 2. Thực hiện cập nhật song song
      // A. Lưu vào kho Review chung
      await db.child('reviews').push().set(reviewData);

      // B. Đánh dấu món này trong đơn hàng là "đã đánh giá"
      await db.child('orders/${widget.orderKey}/items/${widget.itemIndex}').update({
        'isReviewed': true,
        'userRating': _rating,
        'userComment': _commentController.text.trim(),
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Cảm ơn bạn đã đánh giá!'), backgroundColor: Colors.green),
        );
        // Trả về true để màn hình trước biết mà load lại
        Navigator.pop(context, true);
      }
      await NotificationService.sendNotification(
        title: "Cảm ơn đánh giá của bạn",
        body: "Bạn đã đánh giá 5 sao cho sản phẩm $productName. Bean & Brew rất cảm kích!",
        type: "system",
      );
    } catch (e) {
      print('Lỗi đánh giá: $e');
      if (mounted) {
        setState(() => _isSubmitting = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Lỗi: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final String productName = widget.productItem['name'] ?? 'Sản phẩm';
    final String productImg = widget.productItem['imageUrl'] ?? widget.productItem['image_url'] ?? '';

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text("Đánh giá sản phẩm", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.black)),
        backgroundColor: Colors.white,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.black),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            // Ảnh sản phẩm
            Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 10, offset: const Offset(0, 5))],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: productImg.isNotEmpty
                    ? Image.network(productImg, height: 120, width: 120, fit: BoxFit.cover,
                    errorBuilder: (c,e,s) => Container(height:120, width:120, color:Colors.grey[200], child:const Icon(Icons.broken_image)))
                    : Container(height: 120, width: 120, color: Colors.grey[200], child: const Icon(Icons.coffee, size: 50, color: Colors.grey)),
              ),
            ),
            const SizedBox(height: 16),

            Text(productName, style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: primaryColor), textAlign: TextAlign.center),
            const SizedBox(height: 30),

            const Text("Bạn cảm thấy thế nào?", style: TextStyle(fontSize: 16, color: Colors.grey)),
            const SizedBox(height: 10),

            // --- TỰ TẠO THANH ĐÁNH GIÁ SAO (KHÔNG CẦN PACKAGE) ---
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(5, (index) {
                return IconButton(
                  onPressed: () {
                    setState(() {
                      _rating = index + 1.0;
                    });
                  },
                  icon: Icon(
                    index < _rating ? Icons.star_rounded : Icons.star_border_rounded,
                    color: Colors.amber,
                    size: 40,
                  ),
                  splashRadius: 24, // Hiệu ứng bấm gọn gàng
                );
              }),
            ),
            // -----------------------------------------------------

            const SizedBox(height: 30),

            // Ô nhập bình luận
            TextField(
              controller: _commentController,
              maxLines: 4,
              decoration: InputDecoration(
                hintText: "Hãy chia sẻ cảm nhận của bạn về món này nhé...",
                filled: true,
                fillColor: Colors.grey[50],
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide(color: Colors.grey[300]!)),
                enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide(color: Colors.grey[300]!)),
                focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide(color: accentColor)),
              ),
            ),

            const SizedBox(height: 40),

            // Nút Gửi
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                onPressed: _isSubmitting ? null : _submitReview,
                style: ElevatedButton.styleFrom(
                  backgroundColor: primaryColor,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                child: _isSubmitting
                    ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 3))
                    : const Text("Gửi đánh giá", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white)),
              ),
            )
          ],
        ),
      ),
    );
  }
}