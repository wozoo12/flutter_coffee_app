import 'package:flutter/material.dart';

class StoreListScreen extends StatelessWidget {
  const StoreListScreen({Key? key}) : super(key: key);

  final Color primaryColor = const Color(0xFF372D24);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: Text("Danh sách cửa hàng", style: TextStyle(color: primaryColor, fontWeight: FontWeight.bold)),
        backgroundColor: Colors.white,
        elevation: 0,
        automaticallyImplyLeading: false,
      ),
      body: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: 5,
        itemBuilder: (context, index) {
          return Container(
            margin: const EdgeInsets.only(bottom: 16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.grey[200]!),
              boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, 5))],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  height: 120,
                  decoration: BoxDecoration(
                    borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
                    color: Colors.grey[300],
                    image: const DecorationImage(
                      image: NetworkImage("https://lh3.googleusercontent.com/p/AF1QipNd23w_kX4yX_T5v5v-t6y6y7z8z9z0z1z2z3"), // Ảnh placeholder
                      fit: BoxFit.cover,
                    ),
                  ),
                  child: Center(child: Icon(Icons.store, size: 50, color: Colors.white.withOpacity(0.8))),
                ),
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text("Bean & Brew Quận ${index + 1}", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: primaryColor)),
                      const SizedBox(height: 4),
                      Text("123 Đường Số ${index + 1}, Phường Bến Nghé, Quận 1, TP.HCM", style: TextStyle(color: Colors.grey[600], fontSize: 13)),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          _buildTag("7:00 - 22:00", Icons.access_time),
                          const SizedBox(width: 12),
                          _buildTag("Cách 2.5km", Icons.location_on),
                        ],
                      )
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildTag(String text, IconData icon) {
    return Row(
      children: [
        Icon(icon, size: 14, color: Colors.green),
        const SizedBox(width: 4),
        Text(text, style: const TextStyle(fontSize: 12, color: Colors.green, fontWeight: FontWeight.bold)),
      ],
    );
  }
}