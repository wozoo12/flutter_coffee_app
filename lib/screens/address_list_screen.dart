import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'add_edit_address_screen.dart';

class AddressListScreen extends StatelessWidget {
  const AddressListScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    // Đường dẫn: users/{uid}/addresses
    final Query addressRef = FirebaseDatabase.instance.ref('users/${user?.uid}/addresses');

    return Scaffold(
      backgroundColor: const Color(0xFFFFF7ED),
      appBar: AppBar(
        title: const Text("Sổ địa chỉ", style: TextStyle(color: Color(0xFF372D24), fontWeight: FontWeight.bold)),
        backgroundColor: const Color(0xFFFFF7ED),
        elevation: 0,
        iconTheme: const IconThemeData(color: Color(0xFF372D24)),
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: const Color(0xFFD97706),
        child: const Icon(Icons.add, color: Colors.white),
        onPressed: () {
          Navigator.push(context, MaterialPageRoute(builder: (context) => const AddEditAddressScreen()));
        },
      ),
      body: StreamBuilder(
        stream: addressRef.onValue,
        builder: (context, snapshot) {
          if (snapshot.hasError) return const Center(child: Text("Lỗi tải dữ liệu"));
          if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());

          // Xử lý dữ liệu
          if (!snapshot.hasData || snapshot.data!.snapshot.value == null) {
            return const Center(child: Text("Chưa có địa chỉ nào."));
          }

          final data = Map<String, dynamic>.from(snapshot.data!.snapshot.value as Map);
          final List<MapEntry<String, dynamic>> items = data.entries.toList();

          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: items.length,
            separatorBuilder: (ctx, i) => const SizedBox(height: 12),
            itemBuilder: (context, index) {
              final key = items[index].key;
              final address = Map<String, dynamic>.from(items[index].value);
              final bool isDefault = address['is_default'] ?? false;

              return Dismissible(
                key: Key(key),
                direction: DismissDirection.endToStart,
                background: Container(
                  alignment: Alignment.centerRight,
                  padding: const EdgeInsets.only(right: 20),
                  color: Colors.red,
                  child: const Icon(Icons.delete, color: Colors.white),
                ),
                confirmDismiss: (direction) async {
                  return await showDialog(
                    context: context,
                    builder: (ctx) => AlertDialog(
                      title: const Text("Xóa địa chỉ?"),
                      actions: [
                        TextButton(child: const Text("Hủy"), onPressed: () => Navigator.pop(ctx, false)),
                        TextButton(child: const Text("Xóa", style: TextStyle(color: Colors.red)), onPressed: () => Navigator.pop(ctx, true)),
                      ],
                    ),
                  );
                },
                onDismissed: (direction) {
                  // Xóa trên Firebase
                  FirebaseDatabase.instance.ref('users/${user?.uid}/addresses/$key').remove();
                },
                child: Card(
                  elevation: 2,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  child: ListTile(
                    contentPadding: const EdgeInsets.all(16),
                    leading: Icon(Icons.location_on_outlined, color: isDefault ? const Color(0xFFD97706) : Colors.grey, size: 30),
                    title: Text(address['full_name'] ?? 'No Name', style: const TextStyle(fontWeight: FontWeight.bold)),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: 4),
                        Text(address['phone'] ?? ''),
                        Text("${address['address']}, ${address['city']}", style: const TextStyle(color: Colors.black87)),
                        if (isDefault)
                          Container(
                            margin: const EdgeInsets.only(top: 8),
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(color: const Color(0xFFD97706).withOpacity(0.1), borderRadius: BorderRadius.circular(4)),
                            child: const Text("Mặc định", style: TextStyle(color: Color(0xFFD97706), fontSize: 12)),
                          )
                      ],
                    ),
                    trailing: IconButton(
                      icon: const Icon(Icons.edit, color: Colors.blueGrey),
                      onPressed: () {
                        // Mở màn hình sửa
                        Navigator.push(context, MaterialPageRoute(
                          builder: (context) => AddEditAddressScreen(existingAddress: address, addressKey: key),
                        ));
                      },
                    ),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}