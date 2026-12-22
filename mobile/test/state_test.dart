import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:volt254/api/api_client.dart';
import 'package:volt254/models/order.dart';
import 'package:volt254/models/product.dart';
import 'package:volt254/state/cart.dart';
import 'package:volt254/state/paged.dart';
import 'package:volt254/state/session.dart';
import 'package:volt254/state/wishlist.dart';

import 'fixtures.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  final shoe = Product.fromJson(listItem());
  final boot = Product.fromJson(listItem(id: 'p2', name: 'Desert Boot', slug: 'desert-boot', callToOrder: true, price: null));
  final sized = Product.fromJson(detail(variants: [variant('v42', '42', price: '4800.00'), variant('v43', '43')]));

  group('Cart', () {
    test('adds, merges the same item and keeps options apart', () {
      final cart = Cart();
      cart.add(shoe);
      cart.add(shoe, quantity: 2);
      cart.add(sized, variant: sized.variants.first);
      cart.add(sized, variant: sized.variants.last);
      expect(cart.lines, hasLength(3));
      expect(cart.lines.first.quantity, 3);
      expect(cart.count, 5);
      expect(cart.lines[1].label, 'Air Runner (42)');
    });

    test('totals priced lines; an option\'s own price wins; unpriced lines are counted', () {
      final cart = Cart();
      cart.add(shoe, quantity: 2); // 2 x 4500
      cart.add(sized, variant: sized.variants.first); // 4800
      cart.add(sized, variant: sized.variants.last); // no own price: product price 4500
      cart.add(boot);
      expect(cart.total, 9000 + 4800 + 4500);
      expect(cart.unpriced, 1);
      expect(cart.lines.last.total, isNull);
    });

    test('quantity stays between 1 and 99; zero removes the line', () {
      final cart = Cart()..add(shoe);
      cart.setQuantity(cart.lines.single, 500);
      expect(cart.lines.single.quantity, 99);
      cart.setQuantity(cart.lines.single, 0);
      expect(cart.isEmpty, isTrue);
    });

    test('order items carry the product, option and quantity', () {
      final cart = Cart()..add(sized, variant: sized.variants.first, quantity: 2);
      expect(cart.lines.single.toOrderItem(), {'product_id': 'p1', 'variant_id': 'v42', 'quantity': 2});
    });

    test('holds at most 30 lines, as the order endpoint does', () {
      final cart = Cart();
      for (var i = 0; i < 30; i++) {
        expect(cart.add(Product.fromJson(listItem(id: 'x$i', slug: 'x$i'))), isTrue);
      }
      expect(cart.add(Product.fromJson(listItem(id: 'x31', slug: 'x31'))), isFalse);
      expect(cart.add(Product.fromJson(listItem(id: 'x0', slug: 'x0'))), isTrue, reason: 'more of an item already in the cart is fine');
    });

    test('is kept on the phone, with the shopper\'s details but not their notes', () async {
      final cart = Cart()..add(shoe, quantity: 2);
      await cart.rememberCustomer(const Customer(name: 'Wanjiku', phone: '0712345678', deliveryArea: 'Westlands', notes: 'secret'));
      await Future<void>.delayed(Duration.zero);
      final again = Cart();
      await again.load();
      expect(again.lines.single.product.name, 'Air Runner');
      expect(again.lines.single.quantity, 2);
      expect(again.customer.name, 'Wanjiku');
      expect(again.customer.deliveryArea, 'Westlands');
      expect(again.customer.notes, '');
    });

    test('a cart it cannot read is dropped', () async {
      SharedPreferences.setMockInitialValues({'volt254.cart': 'not json'});
      final cart = Cart();
      await cart.load();
      expect(cart.isEmpty, isTrue);
    });
  });

  group('Wishlist', () {
    test('toggles, newest first, and is kept on the phone', () async {
      final w = Wishlist();
      expect(w.toggle(shoe), isTrue);
      expect(w.toggle(boot), isTrue);
      expect(w.ids, ['p2', 'p1']);
      expect(w.toggle(shoe), isFalse);
      await Future<void>.delayed(Duration.zero);
      final again = Wishlist();
      await again.load();
      expect(again.ids, ['p2']);
    });

    test('refresh takes current prices and drops what left the shop', () {
      final w = Wishlist()
        ..toggle(shoe)
        ..toggle(boot);
      w.refresh([Product.fromJson(listItem(price: '3999.00'))]);
      expect(w.ids, ['p1']);
      expect(w.items.single.price, 3999);
    });
  });

  group('Paged', () {
    test('loads pages, skips repeats and knows when it is done', () async {
      final pages = {
        1: ['a', 'b'],
        2: ['b', 'c'],
      };
      final list = Paged<String>((page) async => (pages[page] ?? <String>[], 3), idOf: (s) => s);
      await list.reload();
      expect(list.items, ['a', 'b']);
      expect(list.hasMore, isTrue);
      await list.more();
      expect(list.items, ['a', 'b', 'c']);
      expect(list.hasMore, isFalse);
    });

    test('an empty later page ends the list even if the count was higher', () async {
      final list = Paged<String>((page) async => (page == 1 ? ['a'] : <String>[], 10));
      await list.reload();
      await list.more();
      expect(list.hasMore, isFalse);
    });

    test('shows the API error', () async {
      final list = Paged<String>((page) async => throw ApiException('You seem to be offline.'));
      await list.reload();
      expect(list.error, 'You seem to be offline.');
      expect(list.loading, isFalse);
    });
  });

  group('Session', () {
    test('a sign-in that ran out signs the shopper out and keeps the phone copy', () async {
      final store = MemoryKeyStore()..value = jsonEncode({'token': 'old', 'email': 'a@b.co', 'name': 'A'});
      final api = ApiClient(base: 'https://api.test/api', client: MockClient((_) async => http.Response('{"detail":"x"}', 401)));
      final wishlist = Wishlist();
      wishlist.toggle(shoe);
      final session = Session(api, wishlist, store: store);
      await session.load();
      expect(session.signedIn, isTrue); // straight away, from the phone
      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(session.signedIn, isFalse);
      expect(api.token, isNull);
      expect(store.value, isNull);
      expect(wishlist.ids, ['p1']);
    });
  });
}
