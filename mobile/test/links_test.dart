import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:volt254/api/api_client.dart';
import 'package:volt254/links.dart';
import 'package:volt254/main.dart';
import 'package:volt254/models/order.dart';
import 'package:volt254/screens/product_screen.dart';
import 'package:volt254/screens/store_screen.dart';
import 'package:volt254/screens/travel_screen.dart';
import 'package:volt254/state/cart.dart';
import 'package:volt254/state/referrals.dart';
import 'package:volt254/state/session.dart';
import 'package:volt254/state/wishlist.dart';

import 'fixtures.dart';

Widget? pageFor(String link) {
  final route = routeForLink(link) as MaterialPageRoute<void>?;
  return route?.builder(_FakeContext());
}

class _FakeContext extends Fake implements BuildContext {}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('volt254.co.ke links map to the app\'s screens', () {
    final product = pageFor('/shop/p/air-runner?ref=CR8') as ProductScreen;
    expect(product.slug, 'air-runner');
    expect(product.referral, 'CR8');
    expect((pageFor('/shop/p/air-runner') as ProductScreen).referral, isNull);
    expect((pageFor('/shop/store/drip-emporium') as StoreScreen).storeKey, 'drip-emporium');
    expect((pageFor('/stays') as TravelScreen).initialTab, 1);
    expect((pageFor('/car-hire') as TravelScreen).initialTab, 0);
    expect(pageFor('/shop'), isNull);
    expect(pageFor('/admin'), isNull);
    expect(pageFor('/'), isNull);
  });

  test('a referral is kept per product, and runs out after 30 days', () async {
    final r = Referrals();
    await r.remember('air-runner', ' CR8 ');
    expect(r.forProduct('air-runner'), 'CR8');
    expect(r.forProduct('desert-boot'), isNull);
    final again = Referrals();
    await again.load();
    expect(again.forProduct('air-runner'), 'CR8');
    SharedPreferences.setMockInitialValues({
      'volt254.referrals': jsonEncode({'old-shoe': {'code': 'X', 'at': DateTime.now().subtract(const Duration(days: 31)).toIso8601String()}}),
    });
    final old = Referrals();
    await old.load();
    expect(old.forProduct('old-shoe'), isNull);
  });

  testWidgets('a creator\'s link opens the product in the app, counts the visit and credits the order', (tester) async {
    tester.view.physicalSize = const Size(1080, 2600);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
    final clicks = <Map<String, String>>[];
    final orders = <Map<String, dynamic>>[];
    final client = MockClient((req) async {
      final path = req.url.path;
      if (path == '/api/affiliate/track-click') {
        clicks.add(req.url.queryParameters);
        return http.Response('{"success":true}', 200);
      }
      if (path == '/api/products/slug/air-runner') return http.Response(jsonEncode(detail()), 200);
      if (path == '/api/brand-profiles/storefronts/list') return http.Response(jsonEncode([storeRow()]), 200);
      if (path == '/api/orders/whatsapp') {
        orders.add(jsonDecode(req.body) as Map<String, dynamic>);
        return http.Response(jsonEncode({'reference': 'S254-REF1', 'stores': []}), 201);
      }
      if (path == '/api/products/') return http.Response('[]', 200, headers: {'x-total-count': '0'});
      if (path.startsWith('/api/events')) return http.Response('', 204);
      return http.Response('[]', 200);
    });
    final api = ApiClient(base: 'https://api.test/api', client: client);
    final cart = Cart();
    final wishlist = Wishlist();
    await tester.pumpWidget(VoltApp(api: api, cart: cart, wishlist: wishlist, session: Session(api, wishlist, store: MemoryKeyStore())));
    await tester.pumpAndSettle();

    await tester.binding.handlePushRoute('/shop/p/air-runner?ref=CR8');
    await tester.pumpAndSettle();
    expect(find.text('Air Runner'), findsWidgets);
    expect(clicks.single, {'ref': 'CR8', 'product_slug': 'air-runner'});

    await tester.tap(find.text('Add to cart'));
    await tester.pumpAndSettle();
    expect(cart.lines.single.affiliateCode, 'CR8');
    await api.whatsappCheckout(const Customer(name: 'W', phone: '0712345678'), cart.lines.map((l) => l.toOrderItem()).toList());
    expect((orders.single['items'] as List).single, {'product_id': 'p1', 'variant_id': null, 'quantity': 1, 'affiliate_code': 'CR8'});
    await tester.pump(const Duration(seconds: 5));
  });
}
