import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:volt254/api/api_client.dart';
import 'package:volt254/models/order.dart';

import 'fixtures.dart';

void main() {
  const base = 'https://api.test/api';

  test('products: asks for active items and reads the total from the header', () async {
    late Uri asked;
    final api = ApiClient(
      base: base,
      client: MockClient((req) async {
        asked = req.url;
        return http.Response(jsonEncode([listItem()]), 200, headers: {'x-total-count': '57', 'content-type': 'application/json'});
      }),
    );
    final page = await api.products(category: 'Sneakers', page: 2);
    expect(asked.path, '/api/products/');
    expect(asked.queryParameters, containsPair('status', 'active'));
    expect(asked.queryParameters, containsPair('page', '2'));
    expect(asked.queryParameters, containsPair('sort', 'newest'));
    expect(asked.queryParameters, containsPair('category', 'Sneakers'));
    expect(asked.queryParameters.containsKey('search'), isFalse);
    expect(page.total, 57);
    expect(page.items.single.name, 'Air Runner');
  });

  test('products: a search is sorted by best match unless another order was picked', () async {
    final asked = <Uri>[];
    final api = ApiClient(base: base, client: MockClient((req) async {
      asked.add(req.url);
      return http.Response('[]', 200);
    }));
    await api.products(search: ' boots ');
    await api.products(search: 'boots', sort: 'price_asc');
    expect(asked[0].queryParameters['sort'], 'relevance');
    expect(asked[0].queryParameters['search'], 'boots');
    expect(asked[1].queryParameters['sort'], 'price_asc');
  });

  test('store: uses the slug in the address', () async {
    late Uri asked;
    final api = ApiClient(base: base, client: MockClient((req) async {
      asked = req.url;
      return http.Response(jsonEncode(storefront()), 200);
    }));
    final page = await api.store('drip-emporium', category: 'Boots');
    expect(asked.path, '/api/products/storefront/drip-emporium');
    expect(asked.queryParameters['category'], 'Boots');
    expect(page.products, hasLength(2));
  });

  test('checkout: sends the cart and reads the WhatsApp links', () async {
    late Map<String, dynamic> sent;
    final api = ApiClient(base: base, client: MockClient((req) async {
      expect(req.method, 'POST');
      expect(req.url.path, '/api/orders/whatsapp');
      sent = jsonDecode(req.body) as Map<String, dynamic>;
      return http.Response(
        jsonEncode({
          'reference': 'S254-K7M2QX',
          'stores': [
            {'brand_profile_id': 's1', 'brand_name': 'Drip Emporium', 'whatsapp_url': 'https://wa.me/254727206415?text=x'},
          ],
        }),
        201,
      );
    }));
    final receipt = await api.whatsappCheckout(
      const Customer(name: ' Wanjiku ', phone: '0712345678', deliveryArea: '', notes: 'Call first'),
      [
        {'product_id': 'p1', 'variant_id': null, 'quantity': 2},
      ],
    );
    expect(sent['customer_name'], 'Wanjiku');
    expect(sent['delivery_area'], isNull);
    expect(sent['notes'], 'Call first');
    expect(sent['items'], [
      {'product_id': 'p1', 'variant_id': null, 'quantity': 2},
    ]);
    expect(receipt.reference, 'S254-K7M2QX');
  });

  test('errors: the API\'s own words are shown', () async {
    final api = ApiClient(base: base, client: MockClient((req) async => http.Response(jsonEncode({'detail': 'Only 1 of Air Runner in stock.'}), 400)));
    expect(
      () => api.whatsappCheckout(const Customer(name: 'A B', phone: '0712345678'), []),
      throwsA(isA<ApiException>().having((e) => e.message, 'message', 'Only 1 of Air Runner in stock.')),
    );
  });

  test('errors: a validation list shows its first message', () async {
    final api = ApiClient(base: base, client: MockClient((req) async => http.Response(
          jsonEncode({
            'detail': [
              {'loc': ['body', 'customer_phone'], 'msg': 'Value error, Enter a Kenyan phone number.'},
            ],
          }),
          422,
        )));
    expect(
      () => api.whatsappCheckout(const Customer(name: 'A B', phone: '1'), []),
      throwsA(isA<ApiException>().having((e) => e.message, 'message', 'Enter a Kenyan phone number.')),
    );
  });

  test('errors: no connection gives a plain message', () async {
    final api = ApiClient(base: base, client: MockClient((req) async => throw http.ClientException('down')));
    expect(() => api.stores(), throwsA(isA<ApiException>().having((e) => e.message, 'message', contains('connection'))));
  });

  test('counting never throws, even when the API is down', () async {
    final api = ApiClient(base: base, client: MockClient((req) async => throw http.ClientException('down')));
    await api.shopEvent('view', productId: 'p1');
    await api.travelEvent('car-hire', 'visit');
  });

  test('travel: passes filters and reads the cars', () async {
    late Uri asked;
    final api = ApiClient(base: base, client: MockClient((req) async {
      asked = req.url;
      return http.Response(jsonEncode(cars()), 200);
    }));
    final list = await api.cars(county: 'Nairobi', driver: 'SELF_DRIVE', page: 2);
    expect(asked.path, '/api/travel/car-hire');
    expect(asked.queryParameters, {'county': 'Nairobi', 'driver': 'SELF_DRIVE', 'page': '2'});
    expect(list.items.single.title, 'Toyota Harrier 2020');
  });
}
