import 'dart:async';
import 'package:coffee_app_flutter/providers/cart_provider.dart';
import 'package:coffee_app_flutter/providers/favorite_provider.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:intl/intl.dart';

// --- IMPORT CÁC MÀN HÌNH ---
import 'product_detail/product_detail_screen.dart';
import 'product_search_delegate.dart';
import 'profile_screen.dart';
import 'category_products_screen.dart';
import 'voucher_list_screen.dart';
import 'notification_screen.dart'; // Import màn hình thông báo

class HomeScreen extends StatefulWidget {
  final Function(int) onSwitchTab;

  const HomeScreen({super.key, required this.onSwitchTab});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  // ... (Giữ nguyên các biến state của bạn)
  List<Map<String, dynamic>> _branches = [];
  bool _isLoadingBranches = true;
  final User? _user = FirebaseAuth.instance.currentUser;
  final Color primaryColor = const Color(0xFF372D24);
  final Color accentColor = const Color(0xFFD97706);
  final Color backgroundColor = const Color(0xFFFFF7ED);
  late Future<Map<String, dynamic>> _dataFuture;
  bool _isDataInitialized = false;
  final List<Map<dynamic, dynamic>> _categories = [];
  final List<Map<dynamic, dynamic>> _products = [];
  final PageController _bannerController = PageController();
  int _currentBannerIndex = 0;
  Timer? _bannerTimer;
  List<String> _bannerImages = [];

  @override
  void initState() {
    super.initState();
    _dataFuture = _fetchFirebaseData();
    _fetchBranches();
  }

  // ... (Giữ nguyên các hàm dispose, _startBannerTimer, _fetchBranches, _fetchFirebaseData, _getGreeting)
  @override
  void dispose() {
    _bannerTimer?.cancel();
    _bannerController.dispose();
    super.dispose();
  }

  void _startBannerTimer() {
    _bannerTimer?.cancel();
    if (_bannerImages.isNotEmpty) {
      _bannerTimer = Timer.periodic(const Duration(seconds: 3), (timer) {
        if (_bannerImages.isEmpty || !_bannerController.hasClients) return;
        int nextPage = _currentBannerIndex + 1;
        if (nextPage >= _bannerImages.length) {
          nextPage = 0;
        }
        _bannerController.animateToPage(
          nextPage,
          duration: const Duration(milliseconds: 500),
          curve: Curves.easeInOut,
        );
      });
    }
  }

  Future<void> _fetchBranches() async {
    try {
      final ref = FirebaseDatabase.instance.ref('branches');
      final snapshot = await ref.get();
      if (snapshot.exists && snapshot.value != null) {
        final List<dynamic> data = snapshot.value as List<dynamic>;
        final List<Map<String, dynamic>> loadedBranches = [];
        for (var item in data) {
          if (item != null) loadedBranches.add(Map<String, dynamic>.from(item));
        }
        if (mounted) setState(() { _branches = loadedBranches; _isLoadingBranches = false; });
      } else {
        if (mounted) setState(() => _isLoadingBranches = false);
      }
    } catch (e) {
      if (mounted) setState(() => _isLoadingBranches = false);
    }
  }

  Future<Map<String, dynamic>> _fetchFirebaseData() async {
    try {
      _categories.clear();
      _products.clear();
      List<String> fetchedBanners = [];
      final dbRef = FirebaseDatabase.instance.ref();

      final bannerSnapshot = await dbRef.child('banners').get();
      if (bannerSnapshot.exists && bannerSnapshot.value != null) {
        final data = bannerSnapshot.value;
        if (data is List) {
          for (var item in data) if (item is String && item.isNotEmpty) fetchedBanners.add(item);
        }
      }

      final catSnapshot = await dbRef.child('categories').get();
      if (catSnapshot.exists && catSnapshot.value != null) {
        final dynamic catValue = catSnapshot.value;
        if (catValue is List) {
          for (int i = 0; i < catValue.length; i++) {
            if (catValue[i] == null) continue;
            final category = Map<String, dynamic>.from(catValue[i] as Map);
            category['id'] = i.toString();
            _categories.add(category);
          }
        } else if (catValue is Map) {
          catValue.forEach((key, value) {
            final category = Map<String, dynamic>.from(value as Map);
            category['id'] = key.toString();
            _categories.add(category);
          });
        }
        _categories.sort((a, b) => (a['category_id'] as num? ?? 99).compareTo(b['category_id'] as num? ?? 99));
      }

      final prodSnapshot = await dbRef.child('products').get();
      if (prodSnapshot.exists && prodSnapshot.value != null) {
        final dynamic prodValue = prodSnapshot.value;
        if (prodValue is List) {
          for (int i = 0; i < prodValue.length; i++) {
            if (prodValue[i] == null) continue;
            final product = Map<String, dynamic>.from(prodValue[i] as Map);
            product['id'] = i.toString();
            _products.add(product);
          }
        } else if (prodValue is Map) {
          prodValue.forEach((key, value) {
            final product = Map<String, dynamic>.from(value as Map);
            product['id'] = key.toString();
            _products.add(product);
          });
        }
      }
      return {'categories': _categories, 'products': _products, 'banners': fetchedBanners};
    } catch (e) {
      return {'categories': [], 'products': [], 'banners': []};
    }
  }

  String _getGreeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Chào buổi sáng';
    if (hour < 18) return 'Chào buổi chiều';
    return 'Chào buổi tối';
  }

  @override
  Widget build(BuildContext context) {
    // ... (Giữ nguyên cấu trúc build)
    return Scaffold(
      backgroundColor: backgroundColor,
      appBar: AppBar(
        backgroundColor: backgroundColor,
        elevation: 0,
        centerTitle: false,
        automaticallyImplyLeading: false,
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(color: primaryColor, borderRadius: BorderRadius.circular(12)),
              child: const Icon(Icons.coffee_rounded, size: 24, color: Colors.white),
            ),
            const SizedBox(width: 12),
            Text('Bean & Brew', style: TextStyle(color: primaryColor, fontWeight: FontWeight.w900, fontSize: 20)),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.confirmation_number_outlined, color: Color(0xFF372D24), size: 28),
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const VoucherListScreen())),
          ),

          // --- ICON THÔNG BÁO MỚI ---
          StreamBuilder(
            stream: FirebaseDatabase.instance.ref('notifications/${FirebaseAuth.instance.currentUser?.uid}').onValue,
            builder: (context, snapshot) {
              int unreadCount = 0;
              if (snapshot.hasData && snapshot.data?.snapshot.value != null) {
                final data = Map<dynamic, dynamic>.from(snapshot.data!.snapshot.value as Map);
                data.forEach((key, value) {
                  if (value['isRead'] == false) unreadCount++;
                });
              }

              return Stack(
                alignment: Alignment.center,
                children: [
                  IconButton(
                    icon: const Icon(Icons.notifications_none_rounded, color: Color(0xFF372D24), size: 28),
                    onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const NotificationScreen())),
                  ),
                  if (unreadCount > 0)
                    Positioned(
                      top: 10,
                      right: 10,
                      child: Container(
                        padding: const EdgeInsets.all(4),
                        decoration: const BoxDecoration(color: Colors.red, shape: BoxShape.circle),
                        child: Text(
                          unreadCount > 9 ? '9+' : '$unreadCount',
                          style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
                        ),
                      ),
                    )
                ],
              );
            },
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: FutureBuilder<Map<String, dynamic>>(
        future: _dataFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return Center(child: CircularProgressIndicator(color: accentColor));
          }

          if (!_isDataInitialized && snapshot.hasData) {
            _bannerImages = snapshot.data!['banners'] as List<String>? ?? [];
            _isDataInitialized = true;
            if (_bannerImages.isNotEmpty) {
              WidgetsBinding.instance.addPostFrameCallback((_) { _startBannerTimer(); });
            }
          }

          return SingleChildScrollView(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildUserInfoSection(),
                const SizedBox(height: 20),
                _buildBannerSlider(),
                const SizedBox(height: 24),
                _buildCategoryList(),
                const SizedBox(height: 24),
                _buildMainActions(),
                const SizedBox(height: 30),
                _buildHorizontalSection(title: 'Best Seller ⭐', products: _products.take(5).toList()),
                const SizedBox(height: 24),
                _buildHorizontalSection(title: 'Gợi ý cho bạn ❤️', products: _products.length > 5 ? _products.skip(5).take(5).toList() : []),
                const SizedBox(height: 24),
                _buildSpecialOfferBanner(),
                const SizedBox(height: 40),
              ],
            ),
          );
        },
      ),
    );
  }

  // --- WIDGETS CON ---

  Widget _buildCategoryList() {
    if (_categories.isEmpty) return const SizedBox.shrink();
    return SizedBox(
      height: 100,
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        scrollDirection: Axis.horizontal,
        itemCount: _categories.length,
        separatorBuilder: (_, __) => const SizedBox(width: 16),
        itemBuilder: (context, index) {
          final category = _categories[index];
          final String name = category['category_name'] ?? category['name'] ?? 'Danh mục';
          final String lowerName = name.toLowerCase();

          IconData iconData = Icons.category_rounded;
          if (lowerName.contains('nóng')) iconData = Icons.local_fire_department_rounded;
          else if (lowerName.contains('lạnh') || lowerName.contains('đá')) iconData = Icons.ac_unit_rounded;
          else if (lowerName.contains('cà phê') || lowerName.contains('cafe')) iconData = Icons.coffee_rounded;
          else if (lowerName.contains('trà')) iconData = Icons.emoji_food_beverage_rounded;

          return InkWell(
            onTap: () {
              Navigator.push(context, MaterialPageRoute(builder: (_) => CategoryProductsScreen(
                initialCategoryId: category['id'].toString(),
              )));
            },
            borderRadius: BorderRadius.circular(16),
            child: Container(
              width: 80,
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), boxShadow: [BoxShadow(color: primaryColor.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, 4))]),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: accentColor.withOpacity(0.1), shape: BoxShape.circle), child: Icon(iconData, size: 28, color: accentColor)),
                  const SizedBox(height: 8),
                  Text(name, style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: primaryColor), textAlign: TextAlign.center, maxLines: 1, overflow: TextOverflow.ellipsis),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildUserInfoSection() {
    final String displayName = _user?.displayName ?? _user?.email?.split('@')[0] ?? 'Bạn mới';
    return InkWell(
      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ProfileScreen())),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 10.0),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(_getGreeting(), style: TextStyle(fontSize: 16, color: Colors.grey[600])),
                Text(displayName, style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: primaryColor)),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBannerSlider() {
    if (_bannerImages.isEmpty) return Container(height: 160, margin: const EdgeInsets.symmetric(horizontal: 20), decoration: BoxDecoration(color: Colors.grey[200], borderRadius: BorderRadius.circular(20)), child: Center(child: Icon(Icons.image, color: Colors.grey[400], size: 50)));
    return Column(
      children: [
        GestureDetector(
          onPanDown: (_) => _bannerTimer?.cancel(),
          onPanEnd: (_) => _startBannerTimer(),
          onPanCancel: () => _startBannerTimer(),
          child: SizedBox(
            height: 160,
            child: PageView.builder(
              controller: _bannerController,
              itemCount: _bannerImages.length,
              onPageChanged: (index) => setState(() => _currentBannerIndex = index),
              itemBuilder: (context, index) {
                return Container(
                  margin: const EdgeInsets.symmetric(horizontal: 20),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(20),
                    image: DecorationImage(image: NetworkImage(_bannerImages[index]), fit: BoxFit.cover),
                    boxShadow: [BoxShadow(color: primaryColor.withOpacity(0.2), blurRadius: 10, offset: const Offset(0, 5))],
                  ),
                );
              },
            ),
          ),
        ),
        const SizedBox(height: 12),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(_bannerImages.length, (index) => AnimatedContainer(duration: const Duration(milliseconds: 300), margin: const EdgeInsets.symmetric(horizontal: 4), height: 8, width: _currentBannerIndex == index ? 24 : 8, decoration: BoxDecoration(color: _currentBannerIndex == index ? accentColor : Colors.grey[300], borderRadius: BorderRadius.circular(4)))),
        ),
      ],
    );
  }

  Widget _buildMainActions() {
    return Consumer<CartProvider>(builder: (context, cart, _) {
      bool isDelivery = cart.orderType == 'delivery';
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20.0),
        child: Row(
          children: [
            Expanded(
              child: InkWell(
                  onTap: () {
                    cart.setOrderType('delivery');
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Đã chọn: Giao hàng tận nơi"), duration: Duration(milliseconds: 500)));
                    widget.onSwitchTab(1); // Chuyển sang Tab Menu
                  },
                  child: _buildActionCard(Icons.delivery_dining_rounded, 'Giao hàng', isDelivery)
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: InkWell(
                  onTap: () => _showPickupBottomSheet(context, cart),
                  child: _buildActionCard(Icons.shopping_bag_rounded, 'Mang đi', !isDelivery)
              ),
            ),
          ],
        ),
      );
    });
  }

  Widget _buildActionCard(IconData icon, String title, bool isSelected) {
    return Container(
      height: 100,
      decoration: BoxDecoration(
        color: isSelected ? Colors.white : Colors.grey[100],
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: isSelected ? accentColor : Colors.transparent, width: 2),
        boxShadow: [if (isSelected) BoxShadow(color: accentColor.withOpacity(0.2), blurRadius: 10)],
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 32, color: isSelected ? accentColor : Colors.grey),
          const SizedBox(height: 8),
          Text(title, style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: isSelected ? primaryColor : Colors.grey)),
        ],
      ),
    );
  }

  void _showPickupBottomSheet(BuildContext context, CartProvider cart) {
    if (_branches.isEmpty) { ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Đang tải danh sách chi nhánh..."))); return; }
    Map<String, dynamic> tempBranch = _branches[0];
    TimeOfDay tempTime = TimeOfDay.now();
    showModalBottomSheet(context: context, isScrollControlled: true, shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(25))), builder: (ctx) {
      return StatefulBuilder(builder: (context, setModalState) {
        return Padding(padding: const EdgeInsets.all(24.0), child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text("Đặt lịch Mang đi", style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: primaryColor)), const SizedBox(height: 20),
          Text("Chọn chi nhánh:", style: TextStyle(color: Colors.grey[700])), const SizedBox(height: 10),
          DropdownButtonFormField<Map<String, dynamic>>(value: tempBranch, isExpanded: true, items: _branches.map((branch) => DropdownMenuItem(value: branch, child: Text("${branch['name']} - ${branch['address']}", overflow: TextOverflow.ellipsis))).toList(), onChanged: (val) => val != null ? setModalState(() => tempBranch = val) : null, decoration: InputDecoration(border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)), contentPadding: const EdgeInsets.symmetric(horizontal: 16))),
          const SizedBox(height: 20),
          Text("Thời gian lấy:", style: TextStyle(color: Colors.grey[700])), const SizedBox(height: 10),
          InkWell(onTap: () async { final t = await showTimePicker(context: context, initialTime: TimeOfDay.now()); if (t != null) setModalState(() => tempTime = t); }, child: Container(padding: const EdgeInsets.all(16), decoration: BoxDecoration(color: Colors.grey[100], borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.grey[300]!)), child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [Text("${tempTime.hour}:${tempTime.minute.toString().padLeft(2, '0')}", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: primaryColor)), const Icon(Icons.access_time_rounded, color: Colors.orange)]))),
          const SizedBox(height: 30),
          SizedBox(width: double.infinity, height: 50, child: ElevatedButton(onPressed: () { final now = DateTime.now(); cart.setPickupInfo(tempBranch, DateTime(now.year, now.month, now.day, tempTime.hour, tempTime.minute)); Navigator.pop(context); ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Đã chuyển sang chế độ Mang đi"), backgroundColor: Colors.green)); widget.onSwitchTab(1); }, style: ElevatedButton.styleFrom(backgroundColor: primaryColor), child: const Text("Xác nhận", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold))))
        ]));
      });
    });
  }

  Widget _buildHorizontalSection({required String title, required List<Map<dynamic, dynamic>> products}) {
    if (products.isEmpty) return const SizedBox.shrink();
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Padding(padding: const EdgeInsets.symmetric(horizontal: 20.0), child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [Text(title, style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: primaryColor))])), const SizedBox(height: 16), SizedBox(height: 130, child: ListView.separated(padding: const EdgeInsets.symmetric(horizontal: 20), scrollDirection: Axis.horizontal, itemCount: products.length, separatorBuilder: (_, __) => const SizedBox(width: 16), itemBuilder: (_, index) => SizedBox(width: 300, child: _buildHorizontalProductCard(products[index]))))]);
  }

  Widget _buildSpecialOfferBanner() {
    return Container(margin: const EdgeInsets.symmetric(horizontal: 20), padding: const EdgeInsets.all(16), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), border: Border.all(color: accentColor.withOpacity(0.3)), boxShadow: [BoxShadow(color: accentColor.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, 4))]), child: Row(children: [Container(padding: const EdgeInsets.all(10), decoration: BoxDecoration(color: accentColor.withOpacity(0.1), shape: BoxShape.circle), child: Icon(Icons.local_offer_rounded, color: accentColor, size: 24)), const SizedBox(width: 16), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text("Ưu đãi thành viên", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: primaryColor)), const SizedBox(height: 4), Text('Tích điểm đổi quà ngay hôm nay!', style: TextStyle(fontSize: 14, color: Colors.grey[700]))]))]));
  }

  Widget _buildHorizontalProductCard(Map<dynamic, dynamic> product) {
    final String name = product['name']?.toString() ?? 'Sản phẩm';
    final String imageUrl = product['image_url']?.toString() ?? '';
    final double price = double.tryParse(product['price']?.toString() ?? product['base_price']?.toString() ?? '0') ?? 0.0;
    final bool isHot = (product['category_id'] as num? ?? 1) == 1;
    final String productId = product['id']?.toString() ?? '0';

    return InkWell(
      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ProductDetailScreen(product: product))),
      borderRadius: BorderRadius.circular(20),
      child: Container(
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), boxShadow: [BoxShadow(color: primaryColor.withOpacity(0.06), blurRadius: 10, offset: const Offset(0, 4))]),
        child: Padding(
          padding: const EdgeInsets.all(10.0),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Stack(children: [
                ClipRRect(borderRadius: BorderRadius.circular(16), child: imageUrl.isEmpty ? Container(height: 100, width: 100, color: Colors.grey[200], child: Icon(Icons.broken_image, color: Colors.grey[400])) : Image.network(imageUrl, height: 100, width: 100, fit: BoxFit.cover, errorBuilder: (_, __, ___) => Container(height: 100, width: 100, color: Colors.grey[200]))),
                Positioned(top: 6, left: 6, child: Container(padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3), decoration: BoxDecoration(color: (isHot ? Colors.red : Colors.blue).withOpacity(0.9), borderRadius: BorderRadius.circular(8)), child: Row(children: [Icon(isHot ? Icons.local_fire_department : Icons.ac_unit, color: Colors.white, size: 10), const SizedBox(width: 2), Text(isHot ? 'Hot' : 'Cold', style: const TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.bold))]))),
              ]),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, crossAxisAlignment: CrossAxisAlignment.start, children: [Expanded(child: Text(name, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: primaryColor), maxLines: 2, overflow: TextOverflow.ellipsis)), Consumer<FavoriteProvider>(builder: (ctx, fav, _) { final isFav = fav.isFavorite(productId); return InkWell(onTap: () => fav.toggleFavorite(productId), child: Icon(isFav ? Icons.favorite : Icons.favorite_border, color: isFav ? Colors.red : Colors.grey[300], size: 20)); })]),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(NumberFormat.currency(locale: 'vi_VN', symbol: 'đ').format(price), style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900, color: accentColor)),
                        InkWell(
                          onTap: () {
                            // --- THÊM GIỎ VÀ CHUYỂN TAB ---
                            Map<String, dynamic> itemToAdd = Map<String, dynamic>.from(product);
                            if (itemToAdd['price'] == null) itemToAdd['price'] = price;
                            itemToAdd['selected_size'] = 'M';

                            Provider.of<CartProvider>(context, listen: false).addItem(itemToAdd, 1);
                            ScaffoldMessenger.of(context).hideCurrentSnackBar();
                            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Đã thêm vào giỏ hàng!"), duration: Duration(milliseconds: 500), backgroundColor: Colors.green));
                            widget.onSwitchTab(1); // Chuyển sang Menu
                          },
                          child: Container(padding: const EdgeInsets.all(6), decoration: BoxDecoration(color: primaryColor, shape: BoxShape.circle), child: const Icon(Icons.add_shopping_cart, color: Colors.white, size: 18)),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}