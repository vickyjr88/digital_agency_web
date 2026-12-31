import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:volt254/api/api_client.dart';
import 'package:volt254/main.dart';
import 'package:volt254/models/seller.dart';
import 'package:volt254/screens/sell_screen.dart';
import 'package:volt254/state/cart.dart';
import 'package:volt254/state/session.dart';
import 'package:volt254/state/wishlist.dart';

// A real 1x1 PNG, so the picture strip can draw it.
final png = base64Decode('iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg==');
final jpeg = Uint8List.fromList([0xFF, 0xD8, 0xFF, 0xE0, 0, 0x10, 0x4A, 0x46]);

/// What the pretend API saw of one seller.
class FakeSeller {
  FakeSeller({this.stores = const [{'id': 's1', 'brand_name': 'Drip Emporium', 'slug': 'drip-emporium'}]});
  final List<Map<String, Object?>> stores;
  final products = <Map<String, Object?>>[];
  final created = <Map<String, dynamic>>[];
  final uploads = <({String productId, String contentType, String body})>[];
  bool refuseCreate = false;
}

Map<String, Object?> sellerRow(String id, String name, {String status = 'active'}) => {
      'id': id,
      'name': name,
      'slug': name.toLowerCase().replaceAll(' ', '-'),
      'category': 'Sneakers',
      'call_to_order': false,
      'price': '4500.00',
      'currency': 'KES',
      'thumbnail': null,
      'in_stock': true,
      'status': status,
      'brand_name': 'Drip Emporium',
    };

MockClient sellerApi(FakeSeller seller) => MockClient((req) async {
      final path = req.url.path;
      final authed = req.headers['Authorization'] == 'Bearer key-1';
      if (path == '/api/auth/login') return http.Response(jsonEncode({'access_token': 'key-1'}), 200);
      if (path == '/api/auth/me') return http.Response(jsonEncode({'email': 'shop@example.com', 'name': 'Victor'}), 200);
      if (path == '/api/me/saved') return http.Response(jsonEncode({'product_ids': []}), 200);
      if (path == '/api/categories/') return http.Response(jsonEncode([{'name': 'Sneakers'}, {'name': 'Boots'}]), 200);
      if (path == '/api/brand-profiles/my-profiles') {
        return authed ? http.Response(jsonEncode(seller.stores), 200) : http.Response('{"detail":"Not authenticated"}', 401);
      }
      if (path == '/api/products/my-products') return http.Response(jsonEncode(seller.products), 200);
      if (path == '/api/products/' && req.method == 'POST') {
        if (!authed) return http.Response('{"detail":"Not authenticated"}', 401);
        if (seller.refuseCreate) {
          return http.Response(
              jsonEncode({'detail': [{'type': 'value_error', 'loc': ['body', 'price'], 'msg': 'Value error, price is required unless the product is call to order'}]}), 422);
        }
        final body = jsonDecode(req.body) as Map<String, dynamic>;
        seller.created.add(body);
        final id = 'new${seller.created.length}';
        seller.products.add(sellerRow(id, body['name'] as String));
        return http.Response(jsonEncode({'id': id, 'slug': 'new-product'}), 201);
      }
      final upload = RegExp(r'^/api/products/([^/]+)/upload-image$').firstMatch(path);
      if (upload != null) {
        seller.uploads.add((productId: upload.group(1)!, contentType: req.headers['content-type'] ?? '', body: latin1.decode(req.bodyBytes)));
        return http.Response(jsonEncode({'success': true}), 200);
      }
      if (path == '/api/products/') return http.Response('[]', 200, headers: {'x-total-count': '0'});
      if (path.startsWith('/api/events')) return http.Response('', 204);
      return http.Response('{"detail":"Not found"}', 404);
    });

Future<Session> pumpSignedIn(WidgetTester tester, MockClient client, {bool signIn = true}) async {
  final wishlist = Wishlist();
  final api = ApiClient(base: 'https://api.test/api', client: client);
  final session = Session(api, wishlist, store: MemoryKeyStore());
  await tester.pumpWidget(VoltApp(api: api, cart: Cart(), wishlist: wishlist, session: session));
  await tester.pumpAndSettle();
  if (signIn) await session.signIn('shop@example.com', 'right-pass');
  await tester.pumpAndSettle();
  return session;
}

/// The add-product screen's photo picker, answering with set pictures.
PickPhotosFake fakePicker(List<PickedPhoto> photos) => PickPhotosFake(photos);

class PickPhotosFake {
  PickPhotosFake(this.photos);
  final List<PickedPhoto> photos;
  final asks = <({bool camera, int limit})>[];
  Future<List<PickedPhoto>> call({required bool camera, required int limit}) async {
    asks.add((camera: camera, limit: limit));
    return photos;
  }
}

Future<void> openSellFromAbout(WidgetTester tester, {PickPhotosFake? picker}) async {
  final context = tester.element(find.byType(Scaffold).first);
  Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => SellScreen(pickPhotos: picker?.call ?? ({required camera, required limit}) async => [])));
  await tester.pumpAndSettle();
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('the form checks what the API would refuse', () {
    ProductDraft good() => ProductDraft()
      ..storeId = 's1'
      ..name = 'Air Runner'
      ..description = 'Light running shoe, sizes 40 to 45.'
      ..category = 'Sneakers'
      ..price = '4,500'
      ..commissionRate = '15';

    test('a complete draft has no problem and sends what the web page sends', () {
      final d = good()..dimensions = '30 x 20 x 10';
      expect(d.problem(), isNull);
      final json = d.toJson();
      expect(json['brand_profile_id'], 's1');
      expect(json['price'], 4500);
      expect(json['commission_type'], 'percentage');
      expect(json['commission_rate'], 15);
      expect(json['platform_fee_rate'], 10);
      expect(json['dimensions'], {'length': 30.0, 'width': 20.0, 'height': 10.0});
    });

    test('short names and descriptions are caught first', () {
      expect((good()..name = 'AB').problem(), 'The product name needs at least 3 characters.');
      expect((good()..description = 'Nice shoe').problem(), 'The description needs at least 10 characters.');
      expect((good()..category = null).problem(), 'Pick a category.');
    });

    test('price on request needs no price, and sends none', () {
      final d = good()
        ..price = ''
        ..compareAtPrice = '6000'
        ..callToOrder = true;
      expect(d.problem(), isNull);
      expect(d.toJson()['price'], isNull);
      expect(d.toJson()['compare_at_price'], isNull);
      expect((good()..price = '').problem(), startsWith('Enter a price above 0'));
    });

    test('a fixed platform fee leaves out the percentage', () {
      final d = good()
        ..fixedPlatformFee = true
        ..platformFeeAmount = '75';
      expect(d.toJson().containsKey('platform_fee_rate'), isFalse);
      expect(d.toJson()['platform_fee_fixed'], 75);
      expect(d.toJson()['platform_fee_type'], 'fixed');
    });

    test('commission and dimensions are checked', () {
      expect((good()..commissionRate = '').problem(), 'The commission must be between 0 and 100%.');
      expect((good()..commissionRate = '120').problem(), 'The commission must be between 0 and 100%.');
      expect((good()..fixedCommission = true).problem(), 'The commission amount must be above 0.');
      expect((good()..dimensions = 'big').problem(), startsWith('Dimensions should look like'));
      expect((good()..dimensions = '30 x 0').problem(), 'Dimensions must be greater than 0.');
      expect(parseDimensions('30cm x 20cm').$1, {'length': 30.0, 'width': 20.0});
    });
  });

  test('pictures: the real type is read from the file, not its name', () {
    expect(photoMimeType(png), 'image/png');
    expect(photoMimeType(jpeg), 'image/jpeg');
    expect(photoMimeType(utf8.encode('RIFF1234WEBPVP8 ')), 'image/webp');
    expect(photoMimeType(utf8.encode('GIF89a')), 'image/gif');
    final heic = PickedPhoto(bytes: Uint8List.fromList(utf8.encode('....ftypheic')), name: 'IMG_1.HEIC');
    expect(photoProblem(heic), 'Only JPEG, PNG, WebP or GIF pictures can be added.');
    expect(photoFileName(PickedPhoto(bytes: png, name: 'IMG 20.jpeg'), 0), 'IMG20.png');
    expect(photoFileName(PickedPhoto(bytes: jpeg, name: ''), 2), 'photo-3.jpg');
  });

  test('api: a picture goes up as a form with its real type', () async {
    final seller = FakeSeller();
    final api = ApiClient(base: 'https://api.test/api', client: sellerApi(seller))..token = 'key-1';
    await api.uploadProductPhoto('p9', PickedPhoto(bytes: png, name: 'shoe.png'), 0);
    final up = seller.uploads.single;
    expect(up.productId, 'p9');
    expect(up.contentType, startsWith('multipart/form-data'));
    expect(up.body, contains('name="file"; filename="shoe.png"'));
    expect(up.body, contains('content-type: image/png'));
  });

  test('api: a refusal reads as plain words', () async {
    final api = ApiClient(base: 'https://api.test/api', client: sellerApi(FakeSeller()..refuseCreate = true))..token = 'key-1';
    expect(
      () => api.createProduct({}),
      throwsA(isA<ApiException>().having((e) => e.message, 'message', 'price is required unless the product is call to order')),
    );
  });

  testWidgets('a seller adds a product with pictures and sees it in their list', (tester) async {
    tester.view.physicalSize = const Size(1080, 3200);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
    final seller = FakeSeller()..products.add(sellerRow('p1', 'Desert Boot', status: 'paused'));
    final picker = fakePicker([PickedPhoto(bytes: png, name: 'front.png'), PickedPhoto(bytes: jpeg, name: 'side.jpg')]);
    await pumpSignedIn(tester, sellerApi(seller));
    await openSellFromAbout(tester, picker: picker);

    expect(find.text('Desert Boot'), findsOneWidget);
    expect(find.textContaining('Paused'), findsOneWidget);
    await tester.tap(find.text('Add product'));
    await tester.pumpAndSettle();
    expect(find.text('Adding to Drip Emporium'), findsOneWidget);

    await tester.tap(find.text('From gallery'));
    await tester.pumpAndSettle();
    expect(picker.asks.single, (camera: false, limit: 10));
    expect(find.text('Main'), findsOneWidget);
    expect(find.byTooltip('Remove picture'), findsNWidgets(2));

    // Too short a description is caught before anything is sent.
    await tester.enterText(find.byKey(const Key('name')), 'Air Runner');
    await tester.enterText(find.byKey(const Key('description')), 'Nice shoe');
    await tester.tap(find.byKey(const Key('submit')));
    await tester.pumpAndSettle();
    expect(find.text('The description needs at least 10 characters.'), findsOneWidget);
    expect(seller.created, isEmpty);

    await tester.enterText(find.byKey(const Key('description')), 'Light running shoe, sizes 40 to 45.');
    await tester.tap(find.byKey(const Key('category')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sneakers').last);
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('price')), '4500');
    await tester.enterText(find.byKey(const Key('commissionRate')), '10');
    await tester.tap(find.byKey(const Key('submit')));
    await tester.pumpAndSettle();

    final sent = seller.created.single;
    expect(sent['brand_profile_id'], 's1');
    expect(sent['name'], 'Air Runner');
    expect(sent['category'], 'Sneakers');
    expect(sent['price'], 4500);
    expect(seller.uploads.map((u) => u.productId), ['new1', 'new1']);
    expect(seller.uploads.first.body, contains('content-type: image/png')); // the main picture first
    expect(find.text('Your product is in your shop.'), findsOneWidget);
    expect(find.text('Air Runner'), findsOneWidget); // back on the list, reloaded
  });

  testWidgets('a seller with two shops must pick one, and a refusal shows in words', (tester) async {
    tester.view.physicalSize = const Size(1080, 3200);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
    final seller = FakeSeller(stores: [
      {'id': 's1', 'brand_name': 'Drip Emporium'},
      {'id': 's2', 'brand_name': 'Nairobi Gents'},
    ]);
    await pumpSignedIn(tester, sellerApi(seller));
    await openSellFromAbout(tester);
    expect(find.text('No products yet'), findsOneWidget);
    await tester.tap(find.text('Add product'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(const Key('name')), 'Linen shirt');
    await tester.enterText(find.byKey(const Key('description')), 'Breathable linen, sizes M to XL.');
    await tester.tap(find.byKey(const Key('submit')));
    await tester.pumpAndSettle();
    expect(find.text('Pick the shop this product goes in.'), findsOneWidget);

    await tester.tap(find.byKey(const Key('store')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Nairobi Gents').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('category')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Boots').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('callToOrder')));
    await tester.enterText(find.byKey(const Key('commissionRate')), '10');
    seller.refuseCreate = true;
    await tester.tap(find.byKey(const Key('submit')));
    await tester.pumpAndSettle();
    expect(find.text('price is required unless the product is call to order'), findsOneWidget);

    seller.refuseCreate = false;
    await tester.tap(find.byKey(const Key('submit')));
    await tester.pumpAndSettle();
    expect(seller.created.single['brand_profile_id'], 's2');
    expect(seller.created.single['call_to_order'], isTrue);
    expect(seller.uploads, isEmpty);
    expect(find.text('Linen shirt'), findsOneWidget);
  });

  testWidgets('without a shop the seller is sent to set one up', (tester) async {
    await pumpSignedIn(tester, sellerApi(FakeSeller(stores: const [])));
    await openSellFromAbout(tester);
    expect(find.text('Open your shop first'), findsOneWidget);
    expect(find.text('Set up my shop'), findsOneWidget);
    expect(find.text('Add product'), findsNothing);
  });

  testWidgets('signed out, selling asks for a sign-in; the menus lead there', (tester) async {
    await pumpSignedIn(tester, sellerApi(FakeSeller()), signIn: false);
    await tester.tap(find.byTooltip('About and privacy'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sell on Volt254'));
    await tester.pumpAndSettle();
    expect(find.text('Sign in to sell on Volt254'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Sign in'));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextFormField, 'Email address'), 'shop@example.com');
    await tester.enterText(find.widgetWithText(TextFormField, 'Password'), 'right-pass');
    await tester.tap(find.widgetWithText(FilledButton, 'Sign in'));
    await tester.pumpAndSettle();
    expect(find.text('Sell on Volt254'), findsOneWidget); // on the account screen
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Add product'), findsOneWidget); // the products screen loaded once signed in
    await tester.pump(const Duration(seconds: 5));
  });
}
