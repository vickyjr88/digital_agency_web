import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/money.dart';
import '../models/order.dart';
import '../models/product.dart';

/// One line of the cart: a product, the option picked (if any) and how many.
class CartLine {
  CartLine({required this.product, required this.quantity, this.variantId, this.variantName, this.variantPrice, this.affiliateCode});

  final Product product;
  final String? variantId;
  final String? variantName;
  final double? variantPrice;

  /// The creator whose link brought the shopper to this product, credited with the sale.
  final String? affiliateCode;
  int quantity;

  String get key => '${product.id}|${variantId ?? ''}';

  String get label => variantName == null ? product.name : '${product.name} ($variantName)';

  /// The price of one, or null when the store confirms it on WhatsApp.
  double? get unitPrice => product.callToOrder ? null : (variantPrice ?? product.price);

  double? get total => unitPrice == null ? null : unitPrice! * quantity;

  Map<String, dynamic> toJson() => {
        'product': product.toJson(),
        'variant_id': variantId,
        'variant_name': variantName,
        'variant_price': variantPrice,
        'quantity': quantity,
        'affiliate_code': affiliateCode,
      };

  factory CartLine.fromJson(Map<String, dynamic> json) => CartLine(
        product: Product.fromJson(json['product'] as Map<String, dynamic>),
        variantId: asText(json['variant_id']),
        variantName: asText(json['variant_name']),
        variantPrice: asAmount(json['variant_price']),
        quantity: (asInt(json['quantity']) ?? 1).clamp(1, maxQuantity),
        affiliateCode: asText(json['affiliate_code']),
      );

  /// What the order endpoint takes for this line.
  Map<String, Object?> toOrderItem() =>
      {'product_id': product.id, 'variant_id': variantId, 'quantity': quantity, 'affiliate_code': ?affiliateCode};

  static const maxQuantity = 99;
}

/// The cart, kept on the phone between visits.
class Cart extends ChangeNotifier {
  static const _key = 'volt254.cart';
  static const _customerKey = 'volt254.customer';
  static const _claimsKey = 'volt254.unclaimed_orders';
  static const maxLines = 30; // the order endpoint takes up to 30 lines

  final List<CartLine> _lines = [];
  Customer _customer = const Customer();

  List<CartLine> get lines => List.unmodifiable(_lines);
  Customer get customer => _customer;
  bool get isEmpty => _lines.isEmpty;
  int get count => _lines.fold(0, (sum, l) => sum + l.quantity);

  /// The total of the priced lines.
  double get total => _lines.fold(0.0, (sum, l) => sum + (l.total ?? 0));

  /// How many lines wait for the store to give a price.
  int get unpriced => _lines.where((l) => l.unitPrice == null).length;

  String get currency => _lines.isEmpty ? 'KES' : _lines.first.product.currency;

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    _lines.clear();
    try {
      final raw = prefs.getString(_key);
      if (raw != null) {
        _lines.addAll((jsonDecode(raw) as List).whereType<Map<String, dynamic>>().map(CartLine.fromJson));
      }
    } catch (_) {
      await prefs.remove(_key); // a cart we cannot read is dropped, not crashed on
    }
    try {
      final raw = prefs.getString(_customerKey);
      if (raw != null) _customer = Customer.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      await prefs.remove(_customerKey);
    }
    notifyListeners();
  }

  /// Orders sent while signed out, to add to the account at the next sign-in: (reference, phone).
  Future<void> rememberUnclaimed(String reference, String phone) async {
    final prefs = await SharedPreferences.getInstance();
    final list = prefs.getStringList(_claimsKey) ?? <String>[];
    list.add(jsonEncode({'reference': reference, 'phone': phone}));
    await prefs.setStringList(_claimsKey, list.length > 30 ? list.sublist(list.length - 30) : list);
  }

  Future<List<Map<String, String>>> unclaimed() async {
    final prefs = await SharedPreferences.getInstance();
    return [
      for (final raw in prefs.getStringList(_claimsKey) ?? const <String>[])
        if (jsonDecode(raw) case {'reference': final String r, 'phone': final String p}) {'reference': r, 'phone': p},
    ];
  }

  Future<void> forgetUnclaimed() async => (await SharedPreferences.getInstance()).remove(_claimsKey);

  /// Adds the product, or more of it when it is already in the cart. False when the cart is full.
  bool add(Product product, {Variant? variant, int quantity = 1, String? affiliateCode}) {
    final key = '${product.id}|${variant?.id ?? ''}';
    final existing = _lines.where((l) => l.key == key).firstOrNull;
    if (existing != null) {
      existing.quantity = (existing.quantity + quantity).clamp(1, CartLine.maxQuantity);
    } else {
      if (_lines.length >= maxLines) return false;
      _lines.add(CartLine(
        product: product,
        variantId: variant?.id,
        variantName: variant?.name,
        variantPrice: variant?.price,
        quantity: quantity.clamp(1, CartLine.maxQuantity),
        affiliateCode: affiliateCode,
      ));
    }
    _changed();
    return true;
  }

  void setQuantity(CartLine line, int quantity) {
    if (quantity < 1) return remove(line);
    line.quantity = quantity.clamp(1, CartLine.maxQuantity);
    _changed();
  }

  void remove(CartLine line) {
    _lines.removeWhere((l) => l.key == line.key);
    _changed();
  }

  void clear() {
    _lines.clear();
    _changed();
  }

  Future<void> rememberCustomer(Customer customer) async {
    _customer = Customer(name: customer.name.trim(), phone: customer.phone.trim(), deliveryArea: customer.deliveryArea.trim());
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_customerKey, jsonEncode(_customer.toJson()));
  }

  void _changed() {
    notifyListeners();
    SharedPreferences.getInstance().then((prefs) => prefs.setString(_key, jsonEncode(_lines.map((l) => l.toJson()).toList())));
  }
}
