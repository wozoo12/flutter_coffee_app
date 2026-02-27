import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:intl/intl.dart';

class MyReviewsScreen extends StatefulWidget {
  const MyReviewsScreen({Key? key}) : super(key: key);

  @override
  State<MyReviewsScreen> createState() => _MyReviewsScreenState();
}

class _MyReviewsScreenState extends State<MyReviewsScreen> {
  final User? user = FirebaseAuth.instance.currentUser;
  List<Map<dynamic, dynamic>> _myReviews = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchReviews();
  }

  // --- HÀM TẢI DỮ LIỆU TỪ FIREBASE ---
  Future<void> _fetchReviews() async {
    if (user == null) return;

    try {
      final ref = FirebaseDatabase.instance.ref('reviews');
      final snapshot = await ref.get();

      if (snapshot.exists && snapshot.value != null) {
        final data = Map<dynamic, dynamic>.from(snapshot.value as Map);
        List<Map<dynamic, dynamic>> loadedReviews = [];

        data.forEach((key, value) {
          final review = Map<dynamic, dynamic>.from(value);
          // Chỉ lấy đánh giá của User hiện tại
          if (review['userId'] == user!.uid) {
            loadedReviews.add(review);
          }
        });

        // Sắp xếp theo thời gian (Mới nhất lên đầu)
        loadedReviews.sort((a, b) {
          DateTime dateA = DateTime.tryParse(a['date'] ?? '') ?? DateTime(2000);
          DateTime dateB = DateTime.tryParse(b['date'] ?? '') ?? DateTime(2000);
          return dateB.compareTo(dateA);
        });

        if (mounted) {
          setState(() {
            _myReviews = loadedReviews;
            _isLoading = false;
          });
        }
      } else {
        if (mounted) setState(() => _isLoading = false);
      }
    } catch (e) {
      print("Lỗi tải đánh giá: $e");
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFFF7ED), // Màu nền kem
      appBar: AppBar(
        title: const Text("Lịch sử đánh giá", style: TextStyle(color: Color(0xFF372D24), fontWeight: FontWeight.bold)),
        backgroundColor: Colors.white,
        elevation: 0,
        iconTheme: const IconThemeData(color: Color(0xFF372D24)),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: Color(0xFFD97706)))
          : _myReviews.isEmpty
      // --- GIAO DIỆN TRỐNG (NHƯ ẢNH BẠN GỬI) ---
          ? Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.rate_review_outlined, size: 80, color: Colors.grey[300]),
            const SizedBox(height: 16),
            const Text("Bạn chưa đánh giá món nào", style: TextStyle(color: Colors.grey, fontSize: 16)),
          ],
        ),
      )
      // --- DANH SÁCH ĐÁNH GIÁ ---
          : ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: _myReviews.length,
        itemBuilder: (context, index) {
          return _buildReviewCard(_myReviews[index]);
        },
      ),
    );
  }

  // Widget hiển thị 1 bài đánh giá
  Widget _buildReviewCard(Map<dynamic, dynamic> review) {
    final String productName = review['productName'] ?? 'Sản phẩm';
    final String productImage = review['productImage'] ?? '';
    final double rating = double.tryParse(review['rating']?.toString() ?? '5.0') ?? 5.0;
    final String comment = review['comment'] ?? '';
    final String date = review['date'] != null
        ? DateFormat('dd/MM/yyyy HH:mm').format(DateTime.parse(review['date']))
        : '';

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, 2))
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 1. Header: Ảnh + Tên món + Ngày
          Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: productImage.isNotEmpty
                    ? Image.network(productImage, width: 50, height: 50, fit: BoxFit.cover)
                    : Container(width: 50, height: 50, color: Colors.grey[200], child: const Icon(Icons.coffee, color: Colors.grey)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(productName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Color(0xFF372D24))),
                    const SizedBox(height: 4),
                    Text(date, style: TextStyle(fontSize: 12, color: Colors.grey[500])),
                  ],
                ),
              ),
            ],
          ),

          const Divider(height: 24),

          // 2. Số sao
          Row(
            children: List.generate(5, (index) {
              return Icon(
                index < rating ? Icons.star_rounded : Icons.star_border_rounded,
                color: Colors.amber,
                size: 20,
              );
            }),
          ),

          const SizedBox(height: 12),

          // 3. Nội dung bình luận
          if (comment.isNotEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.grey[50],
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(comment, style: const TextStyle(color: Colors.black87)),
            )
          else
            const Text("Không có lời bình.", style: TextStyle(fontStyle: FontStyle.italic, color: Colors.grey)),
        ],
      ),
    );
  }
}