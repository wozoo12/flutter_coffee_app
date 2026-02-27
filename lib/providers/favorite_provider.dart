import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class FavoriteProvider extends ChangeNotifier {
  List<String> _favoriteProducts = [];

  List<String> get favoriteProducts => _favoriteProducts;

  FavoriteProvider() {
    _loadFavorites();
  }

  void _loadFavorites() async {
    final prefs = await SharedPreferences.getInstance();
    _favoriteProducts = prefs.getStringList('favorites') ?? [];
    notifyListeners();
  }

  void _saveFavorites() async {
    final prefs = await SharedPreferences.getInstance();
    prefs.setStringList('favorites', _favoriteProducts);
  }

  bool isFavorite(String productId) {
    return _favoriteProducts.contains(productId);
  }

  void toggleFavorite(String productId) {
    if (_favoriteProducts.contains(productId)) {
      _favoriteProducts.remove(productId);
    } else {
      _favoriteProducts.add(productId);
    }
    _saveFavorites();
    notifyListeners();
  }
}
