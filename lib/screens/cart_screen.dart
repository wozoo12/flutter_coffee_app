import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';

// Import
import '../providers/cart_provider.dart';
import 'checkout_screen.dart';
import 'voucher_list_screen.dart';

class CartScreen extends StatelessWidget {
  const CartScreen({super.key});

  final Color primaryColor = const Color(0xFF372D24);
  final Color accentColor = const Color(0xFFD97706);
  final Color backgroundColor = const Color(0xFFFFF7ED);

  // --- ĐÃ XÓA DÒNG await markVoucherAsUsed() Ở ĐÂY VÌ SAI CHỖ ---

  @override
  Widget build(BuildContext context) {
    return Consumer<CartProvider>(
      builder: (context, cartProvider, child) {
        final cartItemsList = cartProvider.items.values.toList();
        final cartItemKeys = cartProvider.items.keys.toList();
        final totalPrice = cartProvider.totalPrice;

        return Scaffold(
          backgroundColor: backgroundColor,
          appBar: AppBar(
            title: Text('Giỏ hàng (${cartProvider.totalItemQuantity})', style: TextStyle(color: primaryColor, fontWeight: FontWeight.bold)),
            backgroundColor: backgroundColor,
            elevation: 0,
            centerTitle: true,
            iconTheme: IconThemeData(color: primaryColor),
            automaticallyImplyLeading: false,
            actions: [
              if (cartItemsList.isNotEmpty) IconButton(icon: const Icon(Icons.delete_sweep_outlined, color: Colors.red), onPressed: () => _showClearCartDialog(context, cartProvider)),
            ],
          ),
          body: cartItemsList.isEmpty
              ? _buildEmptyCart(context)
              : Column(
            children: [
              Expanded(
                child: ListView.separated(
                  padding: const EdgeInsets.all(16.0),
                  itemCount: cartItemsList.length,
                  separatorBuilder: (ctx, i) => const SizedBox(height: 16),
                  itemBuilder: (context, index) {
                    return _buildCartItemCard(context, cartItemKeys[index], cartItemsList[index], cartProvider);
                  },
                ),
              ),

              // Chọn Voucher
              _buildVoucherSelector(context, cartProvider),

              // Thanh toán
              _buildBottomCheckoutSection(context, cartProvider),
            ],
          ),
        );
      },
    );
  }

  // ... (Giữ nguyên các widget con: _buildVoucherSelector, _buildEmptyCart, _buildCartItemCard, _buildBottomCheckoutSection, _showClearCartDialog)
  // Bạn copy lại các hàm con từ code cũ hoặc CartScreen trước đó, không cần thay đổi gì bên trong chúng.

  // Widget chọn voucher
  Widget _buildVoucherSelector(BuildContext context, CartProvider cart) {
    bool hasVoucher = cart.appliedVoucherCode.isNotEmpty;
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12)),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(children: [
            Icon(Icons.local_offer, color: hasVoucher ? accentColor : Colors.grey),
            const SizedBox(width: 8),
            Text(hasVoucher ? "Mã: ${cart.appliedVoucherCode}" : "Chọn Voucher", style: TextStyle(fontWeight: FontWeight.bold, color: hasVoucher ? accentColor : Colors.black87)),
          ]),
          if (hasVoucher)
            TextButton(onPressed: () => cart.removeVoucher(), child: const Text("Gỡ", style: TextStyle(color: Colors.red)))
          else
            TextButton(
              onPressed: () async {
                final result = await Navigator.push(context, MaterialPageRoute(builder: (_) => const VoucherListScreen(isSelectionMode: true)));
                if (result != null) {
                  String msg = await cart.applyVoucher(result);
                  if (context.mounted) {
                    if (msg == 'SUCCESS') {
                      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Áp dụng mã thành công!"), backgroundColor: Colors.green));
                    } else {
                      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg), backgroundColor: Colors.red));
                    }
                  }
                }
              },
              child: const Text("Chọn mã"),
            )
        ],
      ),
    );
  }

  Widget _buildEmptyCart(BuildContext context) {
    return Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [Icon(Icons.shopping_cart_outlined, size: 120, color: Colors.grey[300]), const SizedBox(height: 24), Text('Giỏ hàng trống trơn', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: primaryColor))]));
  }

  Widget _buildCartItemCard(BuildContext context, String key, CartItem item, CartProvider provider) {
    String details = "Size: ${item.selectedSize}";
    if (item.selectedToppings.isNotEmpty) details += " | +${item.selectedToppings.join(', ')}";
    final currencyFormatter = NumberFormat.currency(locale: 'vi_VN', symbol: 'đ');

    return Dismissible(
      key: ValueKey(key),
      direction: DismissDirection.endToStart,
      background: Container(alignment: Alignment.centerRight, padding: const EdgeInsets.only(right: 20), decoration: BoxDecoration(color: Colors.red[100], borderRadius: BorderRadius.circular(20)), child: Icon(Icons.delete_forever_rounded, color: Colors.red[700], size: 32)),
      onDismissed: (_) => provider.removeItem(key),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), boxShadow: [BoxShadow(color: primaryColor.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, 4))]),
        child: Row(children: [
          ClipRRect(borderRadius: BorderRadius.circular(16), child: Image.network(item.imageUrl, width: 80, height: 80, fit: BoxFit.cover, errorBuilder: (c,e,s)=>Container(width:80,height:80,color:Colors.grey[200]))),
          const SizedBox(width: 16),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(item.name, style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: primaryColor), maxLines: 1),
            Text(details, style: TextStyle(color: Colors.grey[600], fontSize: 12), maxLines: 2),
            const SizedBox(height: 8),
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              Text(currencyFormatter.format(item.price * item.quantity), style: TextStyle(color: accentColor, fontWeight: FontWeight.w800, fontSize: 15)),
              Container(decoration: BoxDecoration(color: Colors.grey[100], borderRadius: BorderRadius.circular(30)), child: Row(children: [
                InkWell(onTap: () => provider.removeSingleItem(key), child: Padding(padding: const EdgeInsets.all(8.0), child: Icon(Icons.remove_rounded, size: 20, color: Colors.grey[600]))),
                Text('${item.quantity}', style: TextStyle(fontWeight: FontWeight.bold, color: primaryColor)),
                InkWell(onTap: () => provider.addSingleItem(key), child: Padding(padding: const EdgeInsets.all(8.0), child: Icon(Icons.add_rounded, size: 20, color: accentColor))),
              ]))
            ])
          ]))
        ]),
      ),
    );
  }

  Widget _buildBottomCheckoutSection(BuildContext context, CartProvider cart) {
    final currencyFormatter = NumberFormat.currency(locale: 'vi_VN', symbol: 'đ');
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(color: Colors.white, borderRadius: const BorderRadius.vertical(top: Radius.circular(30)), boxShadow: [BoxShadow(color: primaryColor.withOpacity(0.08), blurRadius: 20, offset: const Offset(0, -5))]),
      child: SafeArea(child: Column(mainAxisSize: MainAxisSize.min, children: [
        if (cart.discountAmount > 0)
          Padding(
            padding: const EdgeInsets.only(bottom: 8.0),
            child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [const Text("Giảm giá:", style: TextStyle(color: Colors.green)), Text("-${currencyFormatter.format(cart.discountAmount)}", style: const TextStyle(color: Colors.green, fontWeight: FontWeight.bold))]),
          ),
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [Text('Tổng thanh toán:', style: TextStyle(fontSize: 16, color: Colors.grey[700])), Text(currencyFormatter.format(cart.totalPrice), style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900, color: primaryColor))]),
        const SizedBox(height: 20),
        SizedBox(width: double.infinity, height: 55, child: ElevatedButton(
          onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (context) => const CheckoutScreen())),
          style: ElevatedButton.styleFrom(backgroundColor: primaryColor, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
          child: const Text('Tiến hành đặt hàng', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white)),
        ))
      ])),
    );
  }

  void _showClearCartDialog(BuildContext context, CartProvider provider) {
    showDialog(context: context, builder: (ctx) => AlertDialog(title: const Text('Dọn sạch giỏ hàng?'), actions: [TextButton(child: const Text('Không'), onPressed: () => Navigator.pop(ctx)), TextButton(child: const Text('Dọn sạch', style: TextStyle(color: Colors.red)), onPressed: () { provider.clearCart(); Navigator.pop(ctx); })]));
  }
}