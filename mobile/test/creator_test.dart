import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:volt254/models/product.dart';
import 'package:volt254/models/seller.dart';
import 'package:volt254/links.dart';
import 'package:volt254/screens/creator_screen.dart';
import 'package:volt254/screens/creator_shop_screen.dart';
import 'package:volt254/screens/product_screen.dart';
import 'package:volt254/screens/promote_products_screen.dart';

import 'sell_test.dart' show pumpSignedIn;

class FakeCreator {
  bool creator = true;
  final links = <Map<String, Object?>>[];
  final requests = <Map<String, Object?>>[];
  final asked = <Map<String, dynamic>>[];
  final statsDays = <String>[];
  final tracked = <String>[];
}

MockClient creatorApi(FakeCreator c) => MockClient((req) async {
      final path = req.url.path;
      if (path == '/api/auth/login') return http.Response(jsonEncode({'access_token': 'key-1'}), 200);
      if (path == '/api/auth/me') return http.Response(jsonEncode({'email': 'wanjiku@example.com', 'name': 'Wanjiku'}), 200);
      if (path == '/api/me/saved') return http.Response(jsonEncode({'product_ids': []}), 200);
      if (path == '/api/me') return http.Response(jsonEncode({'brands': [], 'shops': [], 'creator': c.creator ? {'id': 'inf'} : null}), 200);
      if (path == '/api/affiliate-analytics/influencer/dashboard') {
        c.statsDays.add(req.url.queryParameters['days'] ?? '');
        return http.Response(
            jsonEncode({'total_clicks': 120, 'total_orders': 6, 'total_orders_fulfilled': 4, 'total_sales': '30000.00',
              'total_commissions_earned': '3000.00', 'pending_commissions': '800.00', 'available_to_withdraw': '2200.00'}),
            200);
      }
      if (path == '/api/affiliate/links') return http.Response(jsonEncode(c.links), 200);
      if (path == '/api/affiliate/applications') return http.Response(jsonEncode(c.requests), 200);
      if (path == '/api/affiliate/apply') {
        final body = jsonDecode(req.body) as Map<String, dynamic>;
        c.asked.add(body);
        return http.Response(jsonEncode({'id': 'a1', 'product_id': body['product_id'], 'status': 'pending'}), 201);
      }
      if (path == '/api/affiliate/storefront/inf') {
        return http.Response(
            jsonEncode({
              'influencer': {'id': 'inf', 'name': 'Wanjiku', 'display_name': 'Wanjiku Styles', 'bio': 'Sneakers and streetwear', 'instagram_handle': '@wanjikustyles'},
              'products': [
                {'product_id': 'p1', 'name': 'Desert Boot', 'slug': 'desert-boot', 'price': 6500.0, 'currency': 'KES', 'call_to_order': false, 'affiliate_code': 'WANJ-p1', 'brand_name': 'Drip Emporium'},
              ],
            }),
            200);
      }
      if (path.startsWith('/api/products/') && path != '/api/products/') {
        return http.Response(jsonEncode({'id': 'p1', 'name': 'Desert Boot', 'slug': 'desert-boot', 'price': '6500.00', 'currency': 'KES', 'in_stock': true, 'images': [], 'variants': []}), 200);
      }
      if (path.startsWith('/api/affiliate/track-click')) {
        c.tracked.add(req.url.queryParameters['ref']!);
        return http.Response('{}', 200);
      }
      if (path.startsWith('/api/events')) return http.Response('', 204);
      if (path == '/api/products/') {
        return http.Response(
            jsonEncode([
              {'id': 'p1', 'name': 'Desert Boot', 'slug': 'desert-boot', 'price': '6500.00', 'currency': 'KES', 'brand_name': 'Drip Emporium'},
              {'id': 'p2', 'name': 'Air Runner', 'slug': 'air-runner', 'price': '4500.00', 'currency': 'KES', 'brand_name': 'Nairobi Gents'},
              {'id': 'p3', 'name': 'Canvas Tote', 'slug': 'canvas-tote', 'price': '1500.00', 'currency': 'KES'},
            ]),
            200,
            headers: {'x-total-count': '3'});
      }
      return http.Response('{"detail":"Not found"}', 404);
    });

Map<String, Object?> linkRow(String productId, String slug) => {
      'id': 'l-$productId', 'product_id': productId, 'affiliate_code': 'WANJ-$productId', 'clicks': 12, 'orders': 2,
      'total_commission_earned': 900.0,
      'product': {'name': 'Desert Boot', 'slug': slug, 'commission_type': 'percentage', 'commission_rate': 10.0},
    };

Product boot() => Product.fromJson({'id': 'p1', 'name': 'Desert Boot', 'slug': 'desert-boot', 'price': '6500.00', 'currency': 'KES', 'in_stock': true});

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('a creator link reads its commission and builds the volt254.co.ke address', () {
    final l = CreatorLink.fromJson(linkRow('p1', 'desert-boot'));
    expect(l.commission, '10% a sale');
    expect(creatorShareLink(l.slug!, l.code), 'https://volt254.co.ke/shop/p/desert-boot?ref=WANJ-p1');
    final fixed = CreatorLink.fromJson({'product_id': 'p2', 'affiliate_code': 'X', 'product': {'commission_type': 'fixed', 'fixed_commission': 250}});
    expect(fixed.commission, 'KES 250 a sale');
  });

  testWidgets('promote and earn: earnings by period and links to copy', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
    final c = FakeCreator()..links.add(linkRow('p1', 'desert-boot'));
    String? copied;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') copied = (call.arguments as Map)['text'] as String;
      return null;
    });
    await pumpSignedIn(tester, creatorApi(c));
    openCreator(tester.element(find.byType(Scaffold).first));
    await tester.pumpAndSettle();

    expect(find.text('KES 3,000'), findsOneWidget);
    expect(find.text('KES 800'), findsOneWidget);
    expect(find.text('4 fulfilled'), findsOneWidget);
    await tester.tap(find.text('90 days'));
    await tester.pumpAndSettle();
    expect(c.statsDays, ['30', '90']);

    expect(find.textContaining('10% a sale'), findsOneWidget);
    await tester.tap(find.byTooltip('Copy link'));
    await tester.pumpAndSettle();
    expect(copied, 'https://volt254.co.ke/shop/p/desert-boot?ref=WANJ-p1');
  });

  testWidgets('someone without a creator profile is sent to set one up', (tester) async {
    final c = FakeCreator()..creator = false;
    await pumpSignedIn(tester, creatorApi(c));
    openCreator(tester.element(find.byType(Scaffold).first));
    await tester.pumpAndSettle();
    expect(find.text('Set up your creator profile'), findsOneWidget);
    expect(find.text('Set up on the website'), findsOneWidget);
  });

  testWidgets('on a product: ask the seller, then the request waits', (tester) async {
    final c = FakeCreator();
    await pumpSignedIn(tester, creatorApi(c));
    showPromoteSheet(tester.element(find.byType(Scaffold).first), boot());
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('promoteMessage')), 'I review sneakers on TikTok');
    await tester.tap(find.text('Ask to promote'));
    await tester.pumpAndSettle();
    expect(c.asked.single, {'product_id': 'p1', 'application_message': 'I review sneakers on TikTok'});
    expect(find.textContaining('You asked the seller'), findsOneWidget);
  });

  testWidgets('on a product the creator already promotes: the link is there', (tester) async {
    final c = FakeCreator()..links.add(linkRow('p1', 'desert-boot'));
    await pumpSignedIn(tester, creatorApi(c));
    showPromoteSheet(tester.element(find.byType(Scaffold).first), boot());
    await tester.pumpAndSettle();
    expect(find.text('https://volt254.co.ke/shop/p/desert-boot?ref=WANJ-p1'), findsOneWidget);
    expect(find.text('Ask to promote'), findsNothing);
  });

  testWidgets('a creator page lists their picks, and a pick credits them', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
    final c = FakeCreator();
    await pumpSignedIn(tester, creatorApi(c));
    final route = routeForLink('/shop/i/inf');
    expect(route, isNotNull);
    Navigator.of(tester.element(find.byType(Scaffold).first)).push(route!);
    await tester.pumpAndSettle();
    expect(find.byType(CreatorShopScreen), findsOneWidget);
    expect(find.text('Wanjiku Styles'), findsWidgets);
    expect(find.text('Sneakers and streetwear'), findsOneWidget);
    await tester.tap(find.text('Desert Boot'));
    await tester.pumpAndSettle();
    expect(tester.widget<ProductScreen>(find.byType(ProductScreen)).referral, 'WANJ-p1');
    expect(c.tracked, ['WANJ-p1']);
  });

  testWidgets('products to promote show what is already asked, and ask for the rest', (tester) async {
    final c = FakeCreator()
      ..links.add(linkRow('p1', 'desert-boot'))
      ..requests.add({'id': 'a9', 'product_id': 'p2', 'status': 'pending'});
    await pumpSignedIn(tester, creatorApi(c));
    Navigator.of(tester.element(find.byType(Scaffold).first)).push(MaterialPageRoute<void>(builder: (_) => const PromoteProductsScreen()));
    await tester.pumpAndSettle();
    expect(find.text('Promoting'), findsOneWidget);
    expect(find.text('Asked'), findsOneWidget);
    await tester.tap(find.text('Ask'));
    await tester.pumpAndSettle();
    expect(c.asked.single, {'product_id': 'p3'});
    expect(find.text('Asked'), findsNWidgets(2));
  });
}
