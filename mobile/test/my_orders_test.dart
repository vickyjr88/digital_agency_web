import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:volt254/api/api_client.dart';
import 'package:volt254/main.dart';
import 'package:volt254/models/order.dart';
import 'package:volt254/state/cart.dart';
import 'package:volt254/state/session.dart';
import 'package:volt254/state/wishlist.dart';

final myOrdersJson = [
  {
    'reference': 'S254-K7M2QX',
    'created_at': '2026-12-30T09:15:00Z',
    'store': {'id': 's1', 'name': 'Drip Emporium', 'whatsapp': '254727206415'},
    'items': [
      {'id': 'o1', 'name': 'Air Runner', 'slug': 'air-runner', 'thumbnail': null, 'quantity': 2, 'total': 9000.0, 'status': 'in_progress', 'digital': false},
      {'id': 'o2', 'name': 'Desert Boot', 'slug': 'desert-boot', 'thumbnail': null, 'quantity': 1, 'total': null, 'status': 'pending', 'digital': false},
    ],
    'total': 9000.0,
    'to_be_confirmed': true,
    'currency': 'KES',
    'status': 'pending',
  },
];

class Seen {
  final checkoutAuth = <String?>[];
  final claims = <List>[];
}

MockClient ordersApi(Seen seen) => MockClient((req) async {
      final path = req.url.path;
      if (path == '/api/auth/login') return http.Response(jsonEncode({'access_token': 'key-1'}), 200);
      if (path == '/api/auth/me') return http.Response(jsonEncode({'email': 'wanjiru@example.com', 'name': 'Wanjiru'}), 200);
      if (path == '/api/me/saved') return http.Response(jsonEncode({'product_ids': []}), 200);
      if (path == '/api/me/orders/claim') {
        seen.claims.add((jsonDecode(req.body) as Map)['orders'] as List);
        return http.Response(jsonEncode({'claimed': 1}), 200);
      }
      if (path == '/api/me/orders') return http.Response(jsonEncode(myOrdersJson), 200);
      if (path == '/api/orders/whatsapp') {
        seen.checkoutAuth.add(req.headers['Authorization']);
        return http.Response(jsonEncode({'reference': 'S254-NEW001', 'stores': []}), 201);
      }
      if (path == '/api/products/') return http.Response('[]', 200, headers: {'x-total-count': '0'});
      if (path == '/api/categories/') return http.Response('[]', 200);
      return http.Response('{"detail":"Not found"}', 404);
    });

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('an order on the account reads with its items and what is still to confirm', () {
    final o = MyOrder.fromJson(myOrdersJson.single);
    expect(o.storeName, 'Drip Emporium');
    expect(o.items.map((i) => i.name), ['Air Runner', 'Desert Boot']);
    expect(o.items.last.total, isNull);
    expect(o.toBeConfirmed, isTrue);
    expect(o.statusLabel, 'Sent to the store');
  });

  test('orders sent signed out are claimed at sign-in, once', () async {
    final seen = Seen();
    final api = ApiClient(base: 'https://api.test/api', client: ordersApi(seen));
    final cart = Cart();
    await cart.load();
    await api.whatsappCheckout(const Customer(name: 'W', phone: '0712345678'), []);
    expect(seen.checkoutAuth.single, isNull);
    await cart.rememberUnclaimed('S254-NEW001', '0712345678');
    final session = Session(api, Wishlist(), store: MemoryKeyStore(), cart: cart);
    await session.signIn('wanjiru@example.com', 'right-pass');
    expect(seen.claims.single, [
      {'reference': 'S254-NEW001', 'phone': '0712345678'},
    ]);
    expect(await cart.unclaimed(), isEmpty);
    // Signed in, the next order goes with the account's key.
    await api.whatsappCheckout(const Customer(name: 'W', phone: '0712345678'), []);
    expect(seen.checkoutAuth.last, 'Bearer key-1');
  });

  testWidgets('My orders lists the account\'s orders, from the menu', (tester) async {
    tester.view.physicalSize = const Size(1080, 2600);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
    final seen = Seen();
    final wishlist = Wishlist();
    final cart = Cart();
    final api = ApiClient(base: 'https://api.test/api', client: ordersApi(seen));
    final session = Session(api, wishlist, store: MemoryKeyStore(), cart: cart);
    await tester.pumpWidget(VoltApp(api: api, cart: cart, wishlist: wishlist, session: session));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('About and privacy'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('My orders'));
    await tester.pumpAndSettle();
    expect(find.text('Sign in to see your orders'), findsOneWidget);

    await session.signIn('wanjiru@example.com', 'right-pass');
    await tester.pumpAndSettle();
    expect(find.text('Drip Emporium'), findsOneWidget);
    expect(find.text('Air Runner × 2'), findsOneWidget);
    expect(find.text('Price to confirm'), findsOneWidget);
    expect(find.text('Total so far: KES 9,000'), findsOneWidget);
    expect(find.text('Ask the store'), findsOneWidget);
  });
}
