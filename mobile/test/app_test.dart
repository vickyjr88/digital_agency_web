import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:volt254/api/api_client.dart';
import 'package:volt254/main.dart';
import 'package:volt254/state/cart.dart';
import 'package:volt254/state/wishlist.dart';

import 'fixtures.dart';

/// A pretend Volt254 API that answers like the real one.
MockClient fakeApi({List<Map<String, dynamic>>? orders}) => MockClient((req) async {
      final path = req.url.path;
      if (path == '/api/products/') {
        return http.Response(
          jsonEncode([
            listItem(),
            listItem(id: 'p2', name: 'Desert Boot', slug: 'desert-boot', callToOrder: true, price: null, compare: null),
          ]),
          200,
          headers: {'x-total-count': '2'},
        );
      }
      if (path == '/api/products/slug/air-runner') {
        return http.Response(jsonEncode(detail(variants: [variant('v42', '42', price: '4800.00')])), 200);
      }
      if (path == '/api/categories/') return http.Response(jsonEncode([{'name': 'Sneakers'}, {'name': 'Boots'}]), 200);
      if (path == '/api/brand-profiles/storefronts/list') return http.Response(jsonEncode([storeRow()]), 200);
      if (path == '/api/products/storefront/drip-emporium') return http.Response(jsonEncode(storefront()), 200);
      if (path == '/api/travel/car-hire') return http.Response(jsonEncode(cars()), 200);
      if (path == '/api/travel/stays') return http.Response(jsonEncode(stays()), 200);
      if (path == '/api/orders/whatsapp') {
        orders?.add(jsonDecode(req.body) as Map<String, dynamic>);
        return http.Response(
          jsonEncode({
            'reference': 'S254-K7M2QX',
            'stores': [
              {'brand_profile_id': 's1', 'brand_name': 'Drip Emporium', 'whatsapp_url': 'https://wa.me/254727206415?text=x'},
              {'brand_profile_id': 's2', 'brand_name': 'Nairobi Gents', 'whatsapp_url': 'https://wa.me/254700000000?text=y'},
            ],
          }),
          201,
        );
      }
      if (path.startsWith('/api/events')) return http.Response('', 204);
      return http.Response('{"detail":"Not found"}', 404);
    });

Future<(Cart, Wishlist)> pumpApp(WidgetTester tester, MockClient client) async {
  final cart = Cart();
  final wishlist = Wishlist();
  await tester.pumpWidget(VoltApp(api: ApiClient(base: 'https://api.test/api', client: client), cart: cart, wishlist: wishlist));
  await tester.pumpAndSettle();
  return (cart, wishlist);
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('shop lists products with prices, and price on request', (tester) async {
    await pumpApp(tester, fakeApi());
    expect(find.text('Air Runner'), findsOneWidget);
    expect(find.text('KES 4,500'), findsOneWidget);
    expect(find.text('KES 5,200'), findsOneWidget); // the old price
    expect(find.text('Price on request'), findsOneWidget);
    expect(find.text('2 products'), findsOneWidget);
    expect(find.widgetWithText(ChoiceChip, 'Sneakers'), findsOneWidget);
  });

  testWidgets('pick an option, add to cart, order on WhatsApp', (tester) async {
    tester.view.physicalSize = const Size(1080, 2600);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
    final orders = <Map<String, dynamic>>[];
    final (cart, _) = await pumpApp(tester, fakeApi(orders: orders));

    await tester.tap(find.text('Air Runner'));
    await tester.pumpAndSettle();
    expect(find.text('Add to cart'), findsOneWidget);

    // An option must be picked first.
    await tester.tap(find.text('Add to cart'));
    await tester.pump();
    expect(find.text('Pick an option first.'), findsOneWidget);
    expect(cart.isEmpty, isTrue);

    await tester.tap(find.text('42 · KES 4,800'));
    await tester.pump();
    expect(find.text('KES 4,800'), findsOneWidget); // the option's price
    await tester.tap(find.text('Add to cart'));
    await tester.pump();
    expect(cart.count, 1);
    expect(cart.total, 4800);

    // Let the "in your cart" note show and go away by itself.
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 4));
    await tester.pumpAndSettle();
    expect(find.byType(SnackBar), findsNothing);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('1'), findsWidgets); // the cart badge

    await tester.tap(find.text('Cart'));
    await tester.pumpAndSettle();
    expect(find.text('Air Runner (42)'), findsOneWidget);
    await tester.tap(find.text('Order on WhatsApp'));
    await tester.pumpAndSettle();

    // The form asks for a name and a phone number.
    expect(find.text('How we use your details: privacy policy'), findsOneWidget);
    await tester.tap(find.text('Send order on WhatsApp'));
    await tester.pump();
    expect(find.text('Enter your name.'), findsOneWidget);

    await tester.enterText(find.widgetWithText(TextFormField, 'Your name'), 'Wanjiku');
    await tester.enterText(find.widgetWithText(TextFormField, 'Phone number'), '0712 345 678');
    await tester.enterText(find.widgetWithText(TextFormField, 'Delivery area (optional)'), 'Westlands');
    await tester.tap(find.text('Send order on WhatsApp'));
    await tester.pumpAndSettle();

    expect(orders.single['customer_name'], 'Wanjiku');
    expect(orders.single['delivery_area'], 'Westlands');
    expect(orders.single['items'], [
      {'product_id': 'p1', 'variant_id': 'v42', 'quantity': 1},
    ]);
    expect(find.text('Reference S254-K7M2QX'), findsOneWidget);
    expect(find.text('Send to Drip Emporium'), findsOneWidget);
    expect(find.text('Send to Nairobi Gents'), findsOneWidget);
    expect(cart.isEmpty, isTrue);
    expect(cart.customer.name, 'Wanjiku');
  });

  testWidgets('save a product and find it under Saved', (tester) async {
    final (_, wishlist) = await pumpApp(tester, fakeApi());
    await tester.tap(find.byTooltip('Save').first);
    await tester.pump();
    expect(wishlist.ids, ['p1']);
    await tester.tap(find.text('Saved'));
    await tester.pumpAndSettle();
    expect(find.text('Air Runner'), findsWidgets);
  });

  testWidgets('the privacy policy is one tap from the shop', (tester) async {
    await pumpApp(tester, fakeApi());
    await tester.tap(find.byTooltip('About and privacy'));
    await tester.pumpAndSettle();
    expect(find.text('Privacy policy'), findsOneWidget);
    expect(find.text('Contact Volt254'), findsOneWidget);
  });

  testWidgets('stores open to their products', (tester) async {
    await pumpApp(tester, fakeApi());
    await tester.tap(find.text('Stores'));
    await tester.pumpAndSettle();
    expect(find.text('Drip Emporium'), findsOneWidget);
    await tester.tap(find.text('Drip Emporium'));
    await tester.pumpAndSettle();
    expect(find.text('Desert Boot'), findsOneWidget);
    expect(find.text('Chat with the store'), findsOneWidget);
    expect(find.widgetWithText(ChoiceChip, 'Boots'), findsOneWidget);
  });

  testWidgets('travel shows cars with both prices, and stays', (tester) async {
    await pumpApp(tester, fakeApi());
    await tester.tap(find.text('Travel'));
    await tester.pumpAndSettle();
    expect(find.text('Toyota Harrier 2020'), findsOneWidget);
    expect(find.text('KES 9,000 a day'), findsOneWidget);
    expect(find.text('KES 10,000 a day if it leaves CBD'), findsOneWidget);
    expect(find.text('Book on Garime'), findsOneWidget);

    await tester.tap(find.text('Stays'));
    await tester.pumpAndSettle();
    expect(find.text('Nyali Beach Apartment'), findsOneWidget);
    expect(find.text('KES 6,500 a night'), findsOneWidget);
  });

  testWidgets('a shop that does not answer offers to try again', (tester) async {
    await pumpApp(tester, MockClient((req) async => throw http.ClientException('down')));
    expect(find.text('The shop did not load'), findsOneWidget);
    expect(find.text('Try again'), findsOneWidget);
  });
}
