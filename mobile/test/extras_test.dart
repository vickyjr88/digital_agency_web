import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:volt254/api/api_client.dart';
import 'package:volt254/main.dart';
import 'package:volt254/models/product.dart';
import 'package:volt254/models/store.dart';
import 'package:volt254/state/cart.dart';
import 'package:volt254/state/session.dart';
import 'package:volt254/state/wishlist.dart';

import 'fixtures.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('a store links to its own pages and a map, as on the website', () {
    final s = Store.fromJson({...storeRow(), 'facebook_page': 'Drip Emporium'});
    expect(s.websiteLink, 'https://dripemporium.store');
    expect(s.instagramLink, 'https://instagram.com/emporium_drip');
    expect(s.facebookLink, 'https://facebook.com/Drip%20Emporium');
    expect(s.mapLink, contains('Ronald%20Ngala%20Street'));
  });

  test('suggestions read categories, stores and products', () {
    final s = Suggestions.fromJson({
      'categories': [{'name': 'Sneakers', 'count': 40}],
      'stores': [{'id': 's1', 'slug': 'drip-emporium', 'brand_name': 'Drip Emporium', 'product_count': 222}],
      'products': [{'id': 'p1', 'slug': 'air-runner', 'name': 'Air Runner', 'brand_name': 'Drip Emporium'}],
    });
    expect(s.categories, ['Sneakers']);
    expect(s.stores.single.key, 'drip-emporium');
    expect(s.products.single.slug, 'air-runner');
  });

  testWidgets('search suggests categories and stores while typing', (tester) async {
    final asked = <String>[];
    final client = MockClient((req) async {
      final path = req.url.path;
      if (path == '/api/search/suggest') {
        asked.add(req.url.queryParameters['q']!);
        return http.Response(
            jsonEncode({
              'categories': [{'name': 'Sneakers', 'count': 40}],
              'stores': [{'id': 's1', 'slug': 'drip-emporium', 'brand_name': 'Drip Emporium'}],
              'products': [],
            }),
            200);
      }
      if (path == '/api/products/') return http.Response(jsonEncode([listItem()]), 200, headers: {'x-total-count': '1'});
      if (path == '/api/products/storefront/drip-emporium') return http.Response(jsonEncode(storefront()), 200);
      if (path == '/api/categories/') return http.Response(jsonEncode([{'name': 'Sneakers'}]), 200);
      return http.Response('[]', 200);
    });
    final api = ApiClient(base: 'https://api.test/api', client: client);
    final wishlist = Wishlist();
    await tester.pumpWidget(VoltApp(api: api, cart: Cart(), wishlist: wishlist, session: Session(api, wishlist, store: MemoryKeyStore())));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(SearchBar), 'run');
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();
    expect(asked, ['run']);
    expect(find.text('In Sneakers'), findsOneWidget);
    await tester.tap(find.widgetWithText(ActionChip, 'Drip Emporium'));
    await tester.pumpAndSettle();
    expect(find.text('Chat with the store'), findsOneWidget);
    expect(find.text('Website'), findsOneWidget);
    expect(find.text('Instagram'), findsOneWidget);
  });

  testWidgets('the account changes its name and password', (tester) async {
    final updates = <Map<String, dynamic>>[];
    var name = 'Wanjiru';
    final client = MockClient((req) async {
      final path = req.url.path;
      if (path == '/api/auth/login') return http.Response(jsonEncode({'access_token': 'key-1'}), 200);
      if (path == '/api/auth/me') return http.Response(jsonEncode({'email': 'wanjiru@example.com', 'name': name}), 200);
      if (path == '/api/me/saved') return http.Response(jsonEncode({'product_ids': []}), 200);
      if (path == '/api/auth/profile') {
        final body = jsonDecode(req.body) as Map<String, dynamic>;
        if (body.containsKey('password') && body['current_password'] != 'right-pass') {
          return http.Response(jsonEncode({'detail': 'Current password is incorrect'}), 400);
        }
        updates.add(body);
        if (body['name'] != null) name = body['name'] as String;
        return http.Response(jsonEncode({'status': 'success'}), 200);
      }
      return http.Response('[]', 200);
    });
    final api = ApiClient(base: 'https://api.test/api', client: client);
    final wishlist = Wishlist();
    final session = Session(api, wishlist, store: MemoryKeyStore());
    await tester.pumpWidget(VoltApp(api: api, cart: Cart(), wishlist: wishlist, session: session));
    await tester.pumpAndSettle();
    tester.view.physicalSize = const Size(1080, 3200);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
    await session.signIn('wanjiru@example.com', 'right-pass');
    await tester.tap(find.byTooltip('About and privacy'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Your account'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Change your name'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('newName')), 'Wanjiru Kamau');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(updates.single, {'name': 'Wanjiru Kamau'});
    expect(find.text('Wanjiru Kamau'), findsOneWidget);
    await tester.pump(const Duration(seconds: 5)); // let the note go
    await tester.pumpAndSettle();

    await tester.tap(find.text('Change your password'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('currentPassword')), 'wrong');
    await tester.enterText(find.byKey(const Key('nextPassword')), 'new-password-1');
    await tester.tap(find.widgetWithText(FilledButton, 'Change password'));
    await tester.pumpAndSettle();
    expect(find.text('Current password is incorrect'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('currentPassword')), 'right-pass');
    await tester.tap(find.widgetWithText(FilledButton, 'Change password'));
    await tester.pumpAndSettle();
    expect(updates.last, {'password': 'new-password-1', 'current_password': 'right-pass'});
    expect(find.text('Your password is changed.'), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
  });
}
