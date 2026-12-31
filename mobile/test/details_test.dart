import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:volt254/api/api_client.dart';
import 'package:volt254/models/order.dart';
import 'package:volt254/state/cart.dart';
import 'package:volt254/state/session.dart';
import 'package:volt254/state/wishlist.dart';

({ApiClient api, List<Map<String, dynamic>> saved}) fake(Map<String, Object?> details) {
  final saved = <Map<String, dynamic>>[];
  final client = MockClient((req) async {
    final path = req.url.path;
    if (path == '/api/auth/login') return http.Response(jsonEncode({'access_token': 'key-1'}), 200);
    if (path == '/api/auth/me') return http.Response(jsonEncode({'email': 'achieng@example.com', 'name': 'Achieng'}), 200);
    if (path == '/api/me/saved') return http.Response(jsonEncode({'product_ids': []}), 200);
    if (path == '/api/me') return http.Response(jsonEncode({'brands': [], 'shops': [], 'details': details}), 200);
    if (path == '/api/me/details') {
      saved.add(jsonDecode(req.body) as Map<String, dynamic>);
      return http.Response('{}', 200);
    }
    return http.Response('{"detail":"Not found"}', 404);
  });
  return (api: ApiClient(base: 'https://api.test/api', client: client), saved: saved);
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('signing in fills empty checkout details from the account', () async {
    final f = fake({'phone': '+254712345678', 'delivery_area': 'Kilimani'});
    final cart = Cart();
    await cart.load();
    final session = Session(f.api, Wishlist(), store: MemoryKeyStore(), cart: cart);
    await session.signIn('achieng@example.com', 'right-pass');
    expect(cart.customer.phone, '+254712345678');
    expect(cart.customer.deliveryArea, 'Kilimani');
    expect(cart.customer.name, 'Achieng');
    expect(f.saved, isEmpty);
  });

  test('details typed on this phone go to an account that has none, and are not overwritten', () async {
    final f = fake({'phone': null, 'delivery_area': 'Westlands'});
    final cart = Cart();
    await cart.load();
    await cart.rememberCustomer(const Customer(name: 'Achieng', phone: '0712345678', deliveryArea: 'Kilimani'));
    final session = Session(f.api, Wishlist(), store: MemoryKeyStore(), cart: cart);
    await session.signIn('achieng@example.com', 'right-pass');
    expect(cart.customer.deliveryArea, 'Kilimani'); // this phone's own stays
    expect(f.saved.single, {'phone': '0712345678'});
  });
}
