import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:volt254/api/api_client.dart';
import 'package:volt254/main.dart';
import 'package:volt254/state/cart.dart';
import 'package:volt254/state/session.dart';
import 'package:volt254/state/wishlist.dart';

import 'fixtures.dart';

/// What the pretend API keeps on its one account.
class FakeAccount {
  final saved = <String>['p2'];
  bool deleted = false;
}

/// A pretend Volt254 API that answers like the real one.
MockClient fakeApi({List<Map<String, dynamic>>? orders, FakeAccount? account}) => MockClient((req) async {
      final path = req.url.path;
      final acct = account ?? FakeAccount();
      final authed = req.headers['Authorization'] == 'Bearer key-1' && !acct.deleted;
      if (path == '/api/auth/login') {
        final body = jsonDecode(req.body) as Map;
        return body['password'] == 'right-pass'
            ? http.Response(jsonEncode({'access_token': 'key-1', 'token_type': 'bearer'}), 200)
            : http.Response(jsonEncode({'detail': 'Incorrect email or password'}), 401);
      }
      if (path == '/api/auth/me') {
        return authed ? http.Response(jsonEncode({'email': 'wanjiru@example.com', 'name': 'Wanjiru'}), 200) : http.Response('{"detail":"x"}', 401);
      }
      if (path.startsWith('/api/me')) {
        if (!authed) return http.Response('{"detail":"x"}', 401);
        if (path == '/api/me' && req.method == 'DELETE') {
          if ((jsonDecode(req.body) as Map)['password'] != 'right-pass') return http.Response(jsonEncode({'detail': "That password isn't right."}), 403);
          acct.deleted = true;
          return http.Response(jsonEncode({'status': 'deleted'}), 200);
        }
        if (path == '/api/me/saved' && req.method == 'POST') {
          for (final id in ((jsonDecode(req.body) as Map)['product_ids'] as List).reversed) {
            if (!acct.saved.contains(id)) acct.saved.insert(0, id as String);
          }
        } else if (path.startsWith('/api/me/saved/')) {
          final id = path.split('/').last;
          acct.saved.remove(id);
          if (req.method == 'PUT') acct.saved.insert(0, id);
        }
        return http.Response(jsonEncode({'product_ids': acct.saved}), 200);
      }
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

late Session lastSession;

Future<(Cart, Wishlist)> pumpApp(WidgetTester tester, MockClient client) async {
  final cart = Cart();
  final wishlist = Wishlist();
  final api = ApiClient(base: 'https://api.test/api', client: client);
  lastSession = Session(api, wishlist, store: MemoryKeyStore());
  await tester.pumpWidget(VoltApp(api: api, cart: cart, wishlist: wishlist, session: lastSession));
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
    expect(find.text('Buy now and pay online'), findsOneWidget);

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

  testWidgets('signing in adds what was saved on the phone to the account', (tester) async {
    final account = FakeAccount();
    final (_, wishlist) = await pumpApp(tester, fakeApi(account: account));
    await tester.tap(find.byTooltip('Save').first);
    await tester.pump();
    await tester.tap(find.text('Saved'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Keep your saved products on any phone'));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextFormField, 'Email address'), 'wanjiru@example.com');
    await tester.enterText(find.widgetWithText(TextFormField, 'Password'), 'wrong');
    await tester.tap(find.widgetWithText(FilledButton, 'Sign in'));
    await tester.pumpAndSettle();
    expect(find.text('Incorrect email or password'), findsOneWidget);
    await tester.enterText(find.widgetWithText(TextFormField, 'Password'), 'right-pass');
    await tester.tap(find.widgetWithText(FilledButton, 'Sign in'));
    await tester.pumpAndSettle();
    expect(find.text('Wanjiru'), findsOneWidget);
    expect(account.saved, ['p1', 'p2']);
    expect(wishlist.ids, ['p1', 'p2']);
    // Unsaving now reaches the account too.
    wishlist.toggle(wishlist.items.first);
    await tester.pumpAndSettle();
    expect(account.saved, ['p2']);
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('the account can be deleted in the app', (tester) async {
    final account = FakeAccount();
    final (_, wishlist) = await pumpApp(tester, fakeApi(account: account));
    await lastSession.signIn('wanjiru@example.com', 'right-pass');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Saved'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Your account'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Delete account'), 200, scrollable: find.byType(Scrollable).last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete account'));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextField, 'Your password'), 'wrong');
    await tester.tap(find.text('Delete for good'));
    await tester.pumpAndSettle();
    expect(find.text("That password isn't right."), findsOneWidget);
    expect(account.deleted, isFalse);
    await tester.enterText(find.widgetWithText(TextField, 'Your password'), 'right-pass');
    await tester.tap(find.text('Delete for good'));
    await tester.pumpAndSettle();
    expect(account.deleted, isTrue);
    expect(lastSession.signedIn, isFalse);
    expect(wishlist.ids, isEmpty);
    expect(find.text('Sign in'), findsWidgets);
    await tester.pump(const Duration(seconds: 5));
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
