import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/product.dart';

/// Saved products, kept on the phone. The newest first.
class Wishlist extends ChangeNotifier {
  static const _key = 'volt254.wishlist';
  static const maxItems = 100;

  final List<Product> _items = [];

  List<Product> get items => List.unmodifiable(_items);
  List<String> get ids => _items.map((p) => p.id).toList();
  bool contains(String productId) => _items.any((p) => p.id == productId);

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    _items.clear();
    try {
      final raw = prefs.getString(_key);
      if (raw != null) {
        _items.addAll((jsonDecode(raw) as List).whereType<Map<String, dynamic>>().map(Product.fromJson));
      }
    } catch (_) {
      await prefs.remove(_key);
    }
    notifyListeners();
  }

  /// Saves or unsaves. Returns true when the product is now saved.
  bool toggle(Product product) {
    final saved = contains(product.id);
    if (saved) {
      _items.removeWhere((p) => p.id == product.id);
    } else {
      _items.insert(0, product);
      if (_items.length > maxItems) _items.removeLast();
    }
    _changed();
    return !saved;
  }

  /// Replaces the saved copies with what the shop has now; drops what left the shop.
  void refresh(List<Product> current) {
    final byId = {for (final p in current) p.id: p};
    final kept = _items.where((p) => byId.containsKey(p.id)).map((p) => byId[p.id]!).toList();
    _items
      ..clear()
      ..addAll(kept);
    _changed();
  }

  void _changed() {
    notifyListeners();
    SharedPreferences.getInstance().then((prefs) => prefs.setString(_key, jsonEncode(_items.map((p) => p.toJson()).toList())));
  }
}
