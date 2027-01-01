import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';

import '../config.dart';
import '../models/account.dart';
import '../models/creator.dart';
import '../models/money.dart';
import '../models/order.dart';
import '../models/payment.dart';
import '../models/product.dart';
import '../models/seller.dart';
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

  /// The signed-in shopper's key, sent with account calls. Null when signed out.
  String? token;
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

  Future<http.Response> _send(Future<http.Response> Function() request, {Duration timeout = _timeout}) async {
    final http.Response response;
    try {
      response = await request().timeout(timeout);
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

  Map<String, String> get _signedIn {
    final key = token;
    if (key == null) throw ApiException('Sign in first.', status: 401);
    return {..._headers, 'Content-Type': 'application/json', 'Authorization': 'Bearer $key'};
  }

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

  /// A store's phone number for calls: its own phone, or its WhatsApp number.
  Future<String?> storePhone(String storeId) async {
    final data = await _get('/brand-profiles/${Uri.encodeComponent(storeId)}/contact') as Map;
    return asText(data['phone_number']) ?? asText(data['whatsapp_number']);
  }

  /// The closest categories, stores and products to what has been typed, as the web shop's search box offers.
  Future<Suggestions> suggest(String typed) async {
    final data = await _get('/search/suggest', {'q': typed.trim()}) as Map<String, dynamic>;
    return Suggestions.fromJson(data);
  }

  /// Saves the cart as an order and returns the WhatsApp message for each store.
  Future<OrderReceipt> whatsappCheckout(Customer customer, List<Map<String, Object?>> items) async {
    final response = await _send(() => _client.post(
          _uri('/orders/whatsapp'),
          // Signed in, the order joins the account.
          headers: {..._headers, 'Content-Type': 'application/json', if (token != null) 'Authorization': 'Bearer $token'},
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


  // ── Paying online (Paystack, as on the web product page) ────────────────

  /// Starts a Paystack payment for one product. The signed-in shopper's key goes along, so the order joins their account.
  Future<PaymentStart> startPayment({
    required String productId,
    String? variantId,
    int quantity = 1,
    required String name,
    required String email,
    String? phone,
    String? notes,
    bool digital = false,
    String? affiliateCode,
  }) async {
    final headers = {..._headers, 'Content-Type': 'application/json', if (token != null) 'Authorization': 'Bearer $token'};
    final response = await _send(() => _client.post(_uri('/orders/initialize-payment'),
        headers: headers,
        body: jsonEncode({
          'product_id': productId,
          'variant_id': variantId,
          'quantity': quantity,
          'customer_name': name.trim(),
          'customer_email': email.trim(),
          'customer_phone': phone ?? '',
          'customer_notes': (notes ?? '').trim().isEmpty ? null : notes!.trim(),
          'is_digital': digital,
          'affiliate_code': ?affiliateCode,
        })));
    return PaymentStart.fromJson(_json(response) as Map<String, dynamic>);
  }

  /// Asks the server whether the payment went through; it makes the order the first time it does.
  Future<PaymentResult> checkPayment(String reference) async =>
      PaymentResult.fromJson(await _get('/orders/verify-payment/${Uri.encodeComponent(reference)}') as Map<String, dynamic>);

  // ── Account ─────────────────────────────────────────────────────────────

  /// Signs in and returns the account's key.
  Future<String> signIn(String email, String password) async {
    final response = await _send(() => _client.post(_uri('/auth/login'),
        headers: {..._headers, 'Content-Type': 'application/json'},
        body: jsonEncode({'email': email.trim(), 'password': password})));
    return (_json(response) as Map)['access_token'] as String;
  }

  /// Emails a six-digit code for a new password. The answer is the same whether or not the email has an account.
  Future<String> forgotPassword(String email) async {
    final response = await _send(() => _client.post(_uri('/auth/password/forgot'),
        headers: {..._headers, 'Content-Type': 'application/json'}, body: jsonEncode({'email': email.trim()})));
    return ((_json(response) as Map)['message'] as String?) ?? 'If that email has a Volt254 account, a code is on its way.';
  }

  /// Sets a new password with the emailed code and returns the account's key, signed in.
  Future<String> resetPassword(String email, String code, String password) async {
    final response = await _send(() => _client.post(_uri('/auth/password/reset'),
        headers: {..._headers, 'Content-Type': 'application/json'},
        body: jsonEncode({'email': email.trim(), 'code': code.trim(), 'password': password})));
    return (_json(response) as Map)['access_token'] as String;
  }

  /// Makes a Volt254 account (the same kind as on volt254.co.ke) and returns its key.
  Future<String> createAccount(String name, String email, String password) async {
    final response = await _send(() => _client.post(_uri('/auth/register'),
        headers: {..._headers, 'Content-Type': 'application/json'},
        body: jsonEncode({'name': name.trim(), 'email': email.trim(), 'password': password, 'user_type': 'brand'})));
    return (_json(response) as Map)['access_token'] as String;
  }

  Future<Account> me() async {
    final data = _json(await _send(() => _client.get(_uri('/auth/me'), headers: _signedIn)));
    return Account.fromJson(data as Map<String, dynamic>);
  }

  /// What the signed-in shopper ordered, newest first: one entry per order and store.
  Future<List<MyOrder>> myOrders() async {
    final data = _json(await _send(() => _client.get(_uri('/me/orders'), headers: _signedIn)));
    return (data as List).whereType<Map<String, dynamic>>().map(MyOrder.fromJson).toList();
  }

  /// Adds orders sent before signing in to the account; the phone must match each order's. Returns how many.
  Future<int> claimOrders(List<Map<String, String>> orders) async {
    if (orders.isEmpty) return 0;
    final data = _json(await _send(() => _client.post(_uri('/me/orders/claim'), headers: _signedIn, body: jsonEncode({'orders': orders.take(30).toList()}))));
    return asInt((data as Map)['claimed']) ?? 0;
  }

  /// Saved product ids on the account, newest first.
  Future<List<String>> savedIds() async {
    final data = _json(await _send(() => _client.get(_uri('/me/saved'), headers: _signedIn)));
    return ((data as Map)['product_ids'] as List).map((e) => e.toString()).toList();
  }

  /// Adds products saved before signing in; returns the account's whole list.
  Future<List<String>> mergeSaved(List<String> ids) async {
    final data = _json(await _send(() => _client.post(_uri('/me/saved'), headers: _signedIn, body: jsonEncode({'product_ids': ids.take(200).toList()}))));
    return ((data as Map)['product_ids'] as List).map((e) => e.toString()).toList();
  }

  Future<void> setSaved(String productId, bool saved) async {
    final uri = _uri('/me/saved/${Uri.encodeComponent(productId)}');
    await _send(() => saved ? _client.put(uri, headers: _signedIn) : _client.delete(uri, headers: _signedIn));
  }

  /// Changes the account's name, or its password (which needs the current one).
  Future<void> updateProfile({String? name, String? password, String? currentPassword}) async {
    await _send(() => _client.put(_uri('/auth/profile'),
        headers: _signedIn,
        body: jsonEncode({'name': ?name, 'password': ?password, 'current_password': ?currentPassword})));
  }

  // ── Push notifications ──────────────────────────────────────────────────

  /// Signs this phone up for notifications. Signed in, the phone is linked to the account,
  /// so notifications about the account's own orders reach it. Returns whether it is linked.
  Future<bool> registerPushDevice(String pushToken, {required String platform, String? appVersion}) async {
    final key = token;
    final response = await _send(() => _client.post(_uri('/push/devices'),
        headers: {..._headers, 'Content-Type': 'application/json', if (key != null) 'Authorization': 'Bearer $key'},
        body: jsonEncode({'token': pushToken, 'platform': platform, 'app_version': ?appVersion})));
    return (_json(response) as Map)['linked'] == true;
  }

  /// After signing out: the phone still gets notifications for everyone, but not the account's own.
  Future<void> unlinkPushDevice(String pushToken) async {
    await _send(() => _client.post(_uri('/push/devices/unlink'),
        headers: {..._headers, 'Content-Type': 'application/json'}, body: jsonEncode({'token': pushToken})));
  }

  /// Deletes the account for good. Needs its password.
  Future<void> deleteAccount(String password) async {
    await _send(() => _client.delete(_uri('/me'), headers: _signedIn, body: jsonEncode({'password': password})));
  }

  // ── Selling ─────────────────────────────────────────────────────────────

  /// Categories for products (type product) or shops (type brand).
  Future<List<String>> categoriesOf(String type) async {
    final data = await _get('/categories/', {'type': type});
    return (data as List).whereType<Map>().map((c) => c['name']?.toString()).whereType<String>().toList();
  }

  /// Brands the account made that aren't a shop yet; one can become the shop, as on the website.
  Future<List<({String id, String name, String? industry, String? description})>> spareBrands() async {
    final data = _json(await _send(() => _client.get(_uri('/me'), headers: _signedIn))) as Map;
    return [
      for (final b in (data['brands'] as List? ?? const []).whereType<Map>())
        if (b['has_shop'] != true)
          (id: b['id'].toString(), name: asText(b['name']) ?? 'My brand', industry: asText(b['industry']), description: asText(b['description'])),
    ];
  }

  /// Opens a shop: a brand (unless one is given), then its shop profile. Returns the new shop.
  Future<SellerStore> openShop({
    String? brandId,
    required String name,
    String? category,
    String? description,
    required String whatsapp,
    required String location,
    String? hours,
  }) async {
    var id = brandId;
    if (id == null) {
      final brand = _json(await _send(() => _client.post(_uri('/brands'),
          headers: _signedIn, body: jsonEncode({'name': name.trim(), 'industry': category, 'description': (description ?? '').trim().isEmpty ? null : description!.trim()}))));
      id = (brand as Map)['id'].toString();
    }
    final profile = _json(await _send(() => _client.post(_uri('/brand-profiles/'),
        headers: _signedIn,
        body: jsonEncode({
          'brand_id': id,
          'whatsapp_number': whatsapp,
          'business_location': location.trim(),
          'business_hours': (hours ?? '').trim().isEmpty ? null : hours!.trim(),
          'business_category': category,
          'business_description': (description ?? '').trim().isEmpty ? null : description!.trim(),
        }))));
    return SellerStore.fromJson(profile as Map<String, dynamic>);
  }

  /// The seller's sales figures for the last [days] days.
  Future<SellerStats> sellerStats({int days = 30}) async {
    final data = _json(await _send(() => _client.get(_uri('/affiliate-analytics/brand/dashboard', {'days': days}), headers: _signedIn)));
    return SellerStats.fromJson(data as Map<String, dynamic>);
  }

  /// Creators waiting for the seller's answer.
  Future<List<CreatorRequest>> creatorRequests() async {
    final data = _json(await _send(() => _client.get(_uri('/affiliate/pending-approvals'), headers: _signedIn)));
    return (data as List).whereType<Map<String, dynamic>>().map(CreatorRequest.fromJson).toList();
  }

  /// Approves or declines a creator's request.
  Future<void> answerCreator(String requestId, {required bool approve, String? reason}) async {
    await _send(() => _client.put(_uri('/affiliate/applications/${Uri.encodeComponent(requestId)}/review'),
        headers: _signedIn, body: jsonEncode({'status': approve ? 'approved' : 'rejected', 'rejection_reason': ?reason})));
  }

  /// Saves a shop's details (only the fields given).
  Future<void> updateShop(String brandId, Map<String, Object?> fields) async {
    await _send(() => _client.put(_uri('/brand-profiles/brand/${Uri.encodeComponent(brandId)}'), headers: _signedIn, body: jsonEncode(fields)));
  }

  /// The phone and delivery area kept on the account, for checkout.
  Future<({String phone, String deliveryArea})> myDetails() async {
    final data = _json(await _send(() => _client.get(_uri('/me'), headers: _signedIn))) as Map;
    final d = data['details'] is Map ? data['details'] as Map : const {};
    return (phone: asText(d['phone']) ?? '', deliveryArea: asText(d['delivery_area']) ?? '');
  }

  /// Keeps the phone and delivery area on the account, so any phone or the website fills them in.
  /// [onboarded] records that the welcome steps are done, as the website's welcome page does.
  Future<void> saveDetails({String? phone, String? deliveryArea, bool? onboarded}) async {
    await _send(() => _client.put(_uri('/me/details'),
        headers: _signedIn, body: jsonEncode({'phone': ?phone, 'delivery_area': ?deliveryArea, 'onboarded': ?onboarded})));
  }

  /// Whether the signed-in person's email address is confirmed, and the address.
  Future<({String email, bool verified, bool canSend})> emailStatus() async {
    final data = _json(await _send(() => _client.get(_uri('/me'), headers: _signedIn))) as Map;
    final email = data['email'] is Map ? data['email'] as Map : const {};
    return (email: asText(email['address']) ?? '', verified: email['verified'] == true, canSend: email['can_send'] != false);
  }

  /// Emails a 6-digit code to confirm the address. True when it was already confirmed.
  Future<bool> sendEmailCode() async {
    final data = _json(await _send(() => _client.post(_uri('/me/email/send-code'), headers: _signedIn))) as Map;
    return data['verified'] == true;
  }

  /// Confirms the email address with the emailed code.
  Future<void> confirmEmail(String code) async {
    await _send(() => _client.post(_uri('/me/email/verify'), headers: _signedIn, body: jsonEncode({'code': code.trim()})));
  }

  /// Digital products bought with the signed-in person's confirmed email address.
  Future<List<DigitalPurchase>> myDownloads(String email) async {
    final data = _json(await _send(() => _client.get(_uri('/digital-products/my-purchases', {'email': email}), headers: _signedIn)));
    return (data as List).whereType<Map<String, dynamic>>().map(DigitalPurchase.fromJson).toList();
  }

  /// The link that downloads a purchase (each opening counts as one download).
  String downloadLink(String accessToken) => _uri('/digital-products/download/${Uri.encodeComponent(accessToken)}').toString();

  /// Whether the signed-in person has a creator profile.
  Future<bool> isCreator() async => await creatorId() != null;

  /// The signed-in person's creator profile id, or null when they have none.
  Future<String?> creatorId() async {
    final data = _json(await _send(() => _client.get(_uri('/me'), headers: _signedIn))) as Map;
    final creator = data['creator'];
    return creator is Map ? asText(creator['id']) : null;
  }

  /// The creator's figures for the last [days] days.
  Future<CreatorStats> creatorStats({int days = 30}) async {
    final data = _json(await _send(() => _client.get(_uri('/affiliate-analytics/influencer/dashboard', {'days': days}), headers: _signedIn)));
    return CreatorStats.fromJson(data as Map<String, dynamic>);
  }

  /// The creator's product links, newest first.
  Future<List<CreatorLink>> creatorLinks() async {
    final data = _json(await _send(() => _client.get(_uri('/affiliate/links'), headers: _signedIn)));
    return (data as List).whereType<Map<String, dynamic>>().map(CreatorLink.fromJson).toList();
  }

  /// Asks the seller to let this creator promote a product. Returns the answer so far: pending or approved.
  Future<String> askToPromote(String productId, {String? message}) async {
    final data = _json(await _send(() => _client.post(_uri('/affiliate/apply'),
        headers: _signedIn, body: jsonEncode({'product_id': productId, 'application_message': ?message}))));
    return asText((data as Map)['status']) ?? 'pending';
  }

  /// The creator's earlier requests to promote products: product id to status.
  Future<Map<String, String>> promoteRequests() async {
    final data = _json(await _send(() => _client.get(_uri('/affiliate/applications'), headers: _signedIn)));
    return {
      for (final a in (data as List).whereType<Map>()) a['product_id'].toString(): asText(a['status']) ?? 'pending',
    };
  }

  /// A creator's public shop page: who they are and the products they promote.
  Future<CreatorShop> creatorShop(String id) async {
    final data = _json(await _send(() => _client.get(_uri('/affiliate/storefront/${Uri.encodeComponent(id)}'), headers: _headers)));
    return CreatorShop.fromJson(data as Map<String, dynamic>);
  }

  /// The signed-in seller's shops.
  Future<List<SellerStore>> myStores() async {
    final data = _json(await _send(() => _client.get(_uri('/brand-profiles/my-profiles'), headers: _signedIn)));
    return (data as List).whereType<Map<String, dynamic>>().map(SellerStore.fromJson).toList();
  }

  /// The signed-in seller's products, in the order the API gives (newest first once the API sorts them).
  Future<List<SellerProduct>> myProducts() async {
    final data = _json(await _send(() => _client.get(_uri('/products/my-products'), headers: _signedIn)));
    return (data as List).whereType<Map<String, dynamic>>().map(SellerProduct.fromJson).toList();
  }

  /// Orders for the seller's products, newest first. status: pending | contacted | in_progress | fulfilled | cancelled.
  Future<List<SellerOrder>> sellerOrders({String? status}) async {
    final data = _json(await _send(() => _client.get(_uri('/orders/brand/orders', {'status': status}), headers: _signedIn)));
    return (data as List).whereType<Map<String, dynamic>>().map(SellerOrder.fromJson).toList();
  }

  /// Moves an order on. Fulfilling it pays any creator's commission.
  Future<void> setOrderStatus(String orderId, String status, {String? reason}) async {
    await _send(() => _client.put(_uri('/orders/${Uri.encodeComponent(orderId)}/status'),
        headers: _signedIn, body: jsonEncode({'status': status, 'cancellation_reason': ?reason})));
  }

  /// Records the price agreed in a WhatsApp chat, for one item.
  Future<void> setOrderPrice(String orderId, double unitPrice) async {
    await _send(() => _client.put(_uri('/orders/${Uri.encodeComponent(orderId)}/price'),
        headers: _signedIn, body: jsonEncode({'unit_price': unitPrice})));
  }

  /// Adds a product to one of the seller's shops and returns its id and address.
  Future<({String id, String slug})> createProduct(Map<String, Object?> body) async {
    final data = _json(await _send(() => _client.post(_uri('/products/'), headers: _signedIn, body: jsonEncode(body)))) as Map;
    return (id: data['id'].toString(), slug: data['slug'].toString());
  }

  /// One of the seller's products in full, for editing.
  Future<Map<String, dynamic>> productForEditing(String productId) async =>
      await _get('/products/${Uri.encodeComponent(productId)}') as Map<String, dynamic>;

  Future<void> updateProduct(String productId, Map<String, Object?> body) async {
    await _send(() => _client.put(_uri('/products/${Uri.encodeComponent(productId)}'), headers: _signedIn, body: jsonEncode(body)));
  }

  /// Takes a product out of the shop for good (the server archives it).
  Future<void> archiveProduct(String productId) async {
    await _send(() => _client.delete(_uri('/products/${Uri.encodeComponent(productId)}'), headers: _signedIn));
  }

  /// Removes one of a product's pictures, named by the address it was shown at.
  Future<void> deleteProductPhoto(String productId, String shownUrl) async {
    await _send(() => _client.delete(_uri('/products/${Uri.encodeComponent(productId)}/delete-image', {'object_key': shownUrl}), headers: _signedIn));
  }

  /// Adds a picture to a product. The first picture becomes its thumbnail.
  Future<void> uploadProductPhoto(String productId, PickedPhoto photo, int index) async {
    final headers = Map.of(_signedIn)..remove('Content-Type');
    final mime = photo.mimeType ?? 'image/jpeg';
    final request = http.MultipartRequest('POST', _uri('/products/${Uri.encodeComponent(productId)}/upload-image'))
      ..headers.addAll(headers)
      ..files.add(http.MultipartFile.fromBytes('file', photo.bytes, filename: photoFileName(photo, index), contentType: MediaType.parse(mime)));
    // Pictures can take a while on a phone connection.
    await _send(() async => http.Response.fromStream(await _client.send(request)), timeout: const Duration(seconds: 120));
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

  /// Counts a visit from a creator's link (?ref=), as the website does. Never fails loudly.
  Future<void> trackReferral(String code, String productSlug) async {
    try {
      await _client.get(_uri('/affiliate/track-click', {'ref': code, 'product_slug': productSlug}), headers: _headers).timeout(const Duration(seconds: 8));
    } catch (_) {
      // Counting must never get in the shopper's way.
    }
  }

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
