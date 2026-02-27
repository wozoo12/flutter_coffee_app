import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';

class AddEditAddressScreen extends StatefulWidget {
  final Map<dynamic, dynamic>? existingAddress; // Nếu null là Thêm mới, có data là Sửa
  final String? addressKey; // Key trên Firebase (để sửa)

  const AddEditAddressScreen({super.key, this.existingAddress, this.addressKey});

  @override
  State<AddEditAddressScreen> createState() => _AddEditAddressScreenState();
}

class _AddEditAddressScreenState extends State<AddEditAddressScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _detailController = TextEditingController();
  final _cityController = TextEditingController(text: 'TP.HCM'); // Mặc định
  bool _isDefault = false;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    // Nếu là chế độ Sửa, điền dữ liệu cũ vào form
    if (widget.existingAddress != null) {
      _nameController.text = widget.existingAddress!['full_name'] ?? '';
      _phoneController.text = widget.existingAddress!['phone'] ?? '';
      _detailController.text = widget.existingAddress!['address'] ?? '';
      _cityController.text = widget.existingAddress!['city'] ?? '';
      _isDefault = widget.existingAddress!['is_default'] ?? false;
    }
  }

  // --- LOGIC LƯU ĐỊA CHỈ ---
  Future<void> _saveAddress() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    try {
      final DatabaseReference ref = FirebaseDatabase.instance.ref('users/${user.uid}/addresses');

      final Map<String, dynamic> addressData = {
        'full_name': _nameController.text.trim(),
        'phone': _phoneController.text.trim(),
        'address': _detailController.text.trim(),
        'city': _cityController.text.trim(),
        'is_default': _isDefault,
        'created_at': DateTime.now().toIso8601String(),
      };

      if (widget.addressKey != null) {
        // --- Cập nhật (Update) ---
        await ref.child(widget.addressKey!).update(addressData);
      } else {
        // --- Thêm mới (Create) ---
        await ref.push().set(addressData);
      }

      if (mounted) {
        Navigator.pop(context); // Quay lại danh sách
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Đã lưu địa chỉ thành công!')));
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Lỗi: $e')));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.addressKey != null ? 'Sửa địa chỉ' : 'Thêm địa chỉ mới'),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              _buildTextField(_nameController, 'Tên người nhận', Icons.person),
              const SizedBox(height: 16),
              _buildTextField(_phoneController, 'Số điện thoại', Icons.phone, inputType: TextInputType.phone),
              const SizedBox(height: 16),
              _buildTextField(_cityController, 'Tỉnh/Thành phố', Icons.location_city),
              const SizedBox(height: 16),
              _buildTextField(_detailController, 'Địa chỉ chi tiết (Số nhà, Đường...)', Icons.home, maxLines: 3),
              const SizedBox(height: 16),

              SwitchListTile(
                title: const Text("Đặt làm địa chỉ mặc định"),
                value: _isDefault,
                activeColor: const Color(0xFFD97706),
                onChanged: (val) => setState(() => _isDefault = val),
              ),

              const SizedBox(height: 30),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: _isLoading ? null : _saveAddress,
                  style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF372D24)),
                  child: _isLoading
                      ? const CircularProgressIndicator(color: Colors.white)
                      : const Text('LƯU ĐỊA CHỈ', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
                ),
              )
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTextField(TextEditingController controller, String label, IconData icon, {TextInputType inputType = TextInputType.text, int maxLines = 1}) {
    return TextFormField(
      controller: controller,
      keyboardType: inputType,
      maxLines: maxLines,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, color: Colors.grey),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFFD97706), width: 2)),
      ),
      validator: (val) => val == null || val.isEmpty ? 'Vui lòng nhập thông tin này' : null,
    );
  }
}