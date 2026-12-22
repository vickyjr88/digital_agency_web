import 'package:flutter_test/flutter_test.dart';
import 'package:volt254/models/money.dart';
import 'package:volt254/models/order.dart';
import 'package:volt254/models/product.dart';
import 'package:volt254/models/store.dart';
import 'package:volt254/models/travel.dart';

import 'fixtures.dart';

void main() {
  group('money', () {
    test('formats whole shillings with separators', () {
      expect(formatMoney(4500), 'KES 4,500');
      expect(formatMoney(1234567.6), 'KES 1,234,568');
      expect(formatMoney(999), 'KES 999');
      expect(formatMoney(0), 'KES 0');
    });

    test('reads numbers and decimal strings', () {
      expect(asAmount('4500.00'), 4500);
      expect(asAmount(12), 12.0);
      expect(asAmount(null), isNull);
      expect(asAmount('n/a'), isNull);
    });
  });

  group('Product', () {
    test('reads a list item with decimal-string prices', () {
      final p = Product.fromJson(listItem());
      expect(p.price, 4500);
      expect(p.compareAtPrice, 5200);
      expect(p.hasPrice, isTrue);
      expect(p.onSale, isTrue);
      expect(p.storeKey, 'drip-emporium');
      expect(p.storeWhatsapp, '+254727206415');
    });

    test('a call-to-order item has no price, even if one is stored', () {
      final p = Product.fromJson(listItem(callToOrder: true, price: '100.00'));
      expect(p.hasPrice, isFalse);
      expect(p.onSale, isFalse);
    });

    test('detail keeps active options only and pictures without repeats', () {
      final p = Product.fromJson(detail(variants: [variant('v1', '42', price: '4800.00'), variant('v2', '43', status: 'archived')]));
      expect(p.variants.map((v) => v.id), ['v1']);
      expect(p.variants.first.price, 4800);
      expect(p.pictures, ['https://img.example/a.jpg', 'https://img.example/b.jpg']);
    });

    test('survives the round trip through the phone copy', () {
      final p = Product.fromJson(Product.fromJson(listItem()).toJson());
      expect(p.name, 'Air Runner');
      expect(p.price, 4500);
      expect(p.storeName, 'Drip Emporium');
    });
  });

  test('StorePage gives each product its store', () {
    final page = StorePage.fromJson(storefront());
    expect(page.store.name, 'Drip Emporium');
    expect(page.store.key, 'drip-emporium');
    expect(page.categories, ['Boots', 'Sneakers']);
    expect(page.products, hasLength(2));
    expect(page.products.first.storeName, 'Drip Emporium');
    expect(page.products.first.storeWhatsapp, '+254727206415');
    expect(page.products.last.hasPrice, isFalse);
  });

  group('travel', () {
    test('cars: reads the out-of-town price and skips broken rows', () {
      final l = Listings.fromJson<Car>(cars(), Car.fromJson);
      expect(l.ok, isTrue);
      expect(l.items, hasLength(1));
      final car = l.items.single;
      expect(car.dailyRate, 'KES 9,000');
      expect(car.outOfTownRate, 'KES 10,000');
      expect(car.hireCity, 'CBD');
      expect(car.facts, '2020 · Automatic · 5 seats · Self-drive');
      expect(l.hasMore, isTrue);
      expect(l.options['counties']!.map((c) => c.label), ['Nairobi', 'Mombasa']);
      expect(l.options['categories']!.last.value, 'SALOON');
    });

    test('stays: reads rating, place and destinations', () {
      final l = Listings.fromJson<Stay>(stays(), Stay.fromJson);
      final stay = l.items.single;
      expect(stay.place, 'Nyali, Mombasa');
      expect(stay.rating, 4.8);
      expect(stay.ratingCount, 12);
      expect(stay.facts, 'Apartment · 4 guests · 2 bedrooms · 1 bath');
      expect(l.destinations.map((d) => d.name), ['Nairobi', 'Mombasa']);
      expect(l.options.containsKey('destinations'), isFalse);
    });

    test('a partner that did not answer gives an empty, not-ok list', () {
      final l = Listings.fromJson<Car>({'ok': false, 'items': [], 'total': 0, 'page': 1, 'pages': 1}, Car.fromJson);
      expect(l.ok, isFalse);
      expect(l.items, isEmpty);
    });
  });

  test('OrderReceipt reads the reference and each store link', () {
    final r = OrderReceipt.fromJson({
      'reference': 'S254-ABC234',
      'stores': [
        {'brand_profile_id': 's1', 'brand_name': 'Drip Emporium', 'whatsapp_number': '+254', 'message': 'm', 'whatsapp_url': 'https://wa.me/254727206415?text=hi'},
      ],
    });
    expect(r.reference, 'S254-ABC234');
    expect(r.stores.single.storeName, 'Drip Emporium');
    expect(r.stores.single.whatsappUrl, startsWith('https://wa.me/'));
  });
}
