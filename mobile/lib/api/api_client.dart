import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../config.dart';
import '../models/order.dart';
import '../models/product.dart';
import '../models/store.dart';
import '../models/travel.dart';

/// A problem worth showing to the shopper, in plain words.
class ApiException implements Exception {
  ApiException(this.message, {this.status});
  final String message;
  final int? status;
  @override
  String toString() => message;
}

/// Reads the Volt254 shop from the same public API the web shop uses.
class ApiClient {
  ApiClient({http.Client? client, String? base})
      : _client = client ?? http.Client(),
        _base = base ?? apiBase;

  final http.Client _client;
  final String _base;
  static const _timeout = Duration(seconds: 20);
  static const _headers = {'Accept': 'application/json', 'X-Client': 'volt254-app'};

  Uri _uri(String path, [Map<String, Object?> query = const {}]) {
    final params = <String, String>{};
    query.forEach((key, value) {
      if (value == null) return;
      final text = value.toString();
      if (text.isNotEmpty) params[key] = text;
    });
    final uri = Uri.parse('$_base$path');
    return params.isEmpty ? uri : uri.replace(queryParameters: params);
  }

  Future<http.Response> _send(Future<http.Response> Function() request) async {
    final http.Response response;
    try {
      response = await request().timeout(_timeout);
    } on TimeoutException {
      throw ApiException('The shop took too long to answer. Check your connection and try again.');
    } on SocketException {
      throw ApiException('You seem to be offline. Check your connection and try again.');
    } on http.ClientException {
      throw ApiException('We could not reach the shop. Check your connection and try again.');
    }
    if (response.statusCode >= 400) {
      throw ApiException(_errorText(response), status: response.statusCode);
    }
    return response;
  }

  static String _errorText(http.Response response) {
    try {
      final detail = (jsonDecode(utf8.decode(response.bodyBytes)) as Map)['detail'];
      if (detail is String && detail.isNotEmpty) return detail;
      if (detail is List && detail.isNotEmpty) {
        final msg = (detail.first as Map)['msg']?.toString();
        if (msg != null) return msg.replaceFirst(RegExp(r'^Value error, '), '');
      }
    } catch (_) {
      // not JSON: fall through to a general message
    }
    if (response.statusCode == 404) return 'That is no longer in the shop.';
    if (response.statusCode == 429) return 'Too many tries. Wait a few minutes and try again.';
    return 'Something went wrong on our side. Please try again.';
  }

  dynamic _json(http.Response response) => jsonDecode(utf8.decode(response.bodyBytes));

  Future<dynamic> _get(String path, [Map<String, Object?> query = const {}]) async =>
      _json(await _send(() => _client.get(_uri(path, query), headers: _headers)));

  // ── Shop ────────────────────────────────────────────────────────────────

  /// sort: newest | relevance | price_asc | price_desc
  Future<ProductPage> products({String? search, String? category, String sort = 'newest', int page = 1, int size = pageSize}) async {
    final searching = search != null && search.trim().isNotEmpty;
    final response = await _send(() => _client.get(
          _uri('/products/', {
            'status': 'active',
            'page': page,
            'page_size': size,
            // While searching, the default order is the closest match first, as on the web.
            'sort': searching && sort == 'newest' ? 'relevance' : sort,
            'search': searching ? search.trim() : null,
            'category': category,
          }),
          headers: _headers,
        ));
    final items = (_json(response) as List).whereType<Map<String, dynamic>>().map(Product.fromJson).toList();
    final total = int.tryParse(response.headers['x-total-count'] ?? '') ?? items.length;
    return ProductPage(items, total);
  }

  /// Particular products, for the wishlist.
  Future<List<Product>> productsByIds(List<String> ids) async {
    if (ids.isEmpty) return const [];
    final data = await _get('/products/', {'status': 'active', 'ids': ids.take(100).join(','), 'page_size': 100});
    return (data as List).whereType<Map<String, dynamic>>().map(Product.fromJson).toList();
  }

  Future<Product> product(String slug) async =>
      Product.fromJson(await _get('/products/slug/${Uri.encodeComponent(slug)}') as Map<String, dynamic>);

  Future<List<String>> categories() async {
    final data = await _get('/categories/', {'type': 'product'});
    return (data as List).whereType<Map>().map((c) => c['name']?.toString()).whereType<String>().toList();
  }

  Future<List<Store>> stores() async {
    final data = await _get('/brand-profiles/storefronts/list');
    return (data as List).whereType<Map<String, dynamic>>().map(Store.fromJson).toList();
  }

  Future<StorePage> store(String key, {String? category, String? search, int page = 1}) async {
    final data = await _get('/products/storefront/${Uri.encodeComponent(key)}', {
      'category': category,
      'search': search?.trim(),
      'page': page,
      'page_size': pageSize,
    });
    return StorePage.fromJson(data as Map<String, dynamic>);
  }

  /// Saves the cart as an order and returns the WhatsApp message for each store.
  Future<OrderReceipt> whatsappCheckout(Customer customer, List<Map<String, Object?>> items) async {
    final response = await _send(() => _client.post(
          _uri('/orders/whatsapp'),
          headers: {..._headers, 'Content-Type': 'application/json'},
          body: jsonEncode({
            'customer_name': customer.name.trim(),
            'customer_phone': customer.phone.trim(),
            'delivery_area': customer.deliveryArea.trim().isEmpty ? null : customer.deliveryArea.trim(),
            'notes': customer.notes.trim().isEmpty ? null : customer.notes.trim(),
            'items': items,
          }),
        ));
    return OrderReceipt.fromJson(_json(response) as Map<String, dynamic>);
  }

  // ── Car hire and stays ──────────────────────────────────────────────────

  Future<Listings<Car>> cars({String? q, String? county, String? category, String? driver, String? sort, int page = 1}) async {
    final data = await _get('/travel/car-hire', {'q': q?.trim(), 'county': county, 'category': category, 'driver': driver, 'sort': sort, 'page': page});
    return Listings.fromJson<Car>(data as Map<String, dynamic>, Car.fromJson);
  }

  Future<Listings<Stay>> stays({String? city, int? guests, String? type, String? sort, int page = 1}) async {
    final data = await _get('/travel/stays', {'city': city, 'guests': guests, 'type': type, 'sort': sort, 'page': page});
    return Listings.fromJson<Stay>(data as Map<String, dynamic>, Stay.fromJson);
  }

  // ── Counts for the shop's own analytics (same as the web shop) ───────────

  /// kind: view | whatsapp | cart | search | wishlist | share. Never fails loudly.
  Future<void> shopEvent(String kind, {String? productId, String? storeId, String? detail, int? results}) =>
      _event('/events', {'kind': kind, 'product_id': productId, 'brand_profile_id': storeId, 'detail': detail, 'results': results});

  /// section: car-hire | stays; kind: visit | open | browse | search | filter.
  Future<void> travelEvent(String section, String kind, {String? item, String? label, String? detail, int? results}) =>
      _event('/events/travel', {'section': section, 'kind': kind, 'item': item, 'label': label, 'detail': detail, 'results': results});

  Future<void> _event(String path, Map<String, Object?> body) async {
    try {
      await _client
          .post(_uri(path), headers: {..._headers, 'Content-Type': 'application/json'}, body: jsonEncode(body..removeWhere((_, v) => v == null)))
          .timeout(const Duration(seconds: 8));
    } catch (_) {
      // Counting must never get in the shopper's way.
    }
  }
}
