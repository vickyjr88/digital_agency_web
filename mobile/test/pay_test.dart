import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:volt254/api/api_client.dart';
import 'package:volt254/models/payment.dart';
import 'package:volt254/models/product.dart';
import 'package:volt254/screens/pay_screen.dart';
import 'package:volt254/state/cart.dart';
import 'package:volt254/state/session.dart';
import 'package:volt254/state/wishlist.dart';

import 'fixtures.dart';

class FakePaystack {
  final started = <Map<String, dynamic>>[];
  final startHeaders = <Map<String, String>>[];
  var paid = false;
  var checks = 0;
  bool digital = false;
}

MockClient payApi(FakePaystack pay) => MockClient((req) async {
      final path = req.url.path;
      if (path == '/api/orders/initialize-payment') {
        pay.started.add(jsonDecode(req.body) as Map<String, dynamic>);
        pay.startHeaders.add(req.headers);
        return http.Response(jsonEncode({'status': 'success', 'authorization_url': 'https://checkout.paystack.com/abc123', 'reference': 'ref-9', 'amount': '9600.00', 'currency': 'KES'}), 200);
      }
      if (path == '/api/orders/verify-payment/ref-9') {
        pay.checks++;
        if (!pay.paid) return http.Response(jsonEncode({'status': 'failed', 'reference': 'ref-9', 'message': 'Payment was not successful'}), 200);
        return http.Response(
            jsonEncode({
              'status': 'success',
              'order_id': 'o1',
              'order_number': 'ORD-20261231-ABC',
              if (pay.digital) 'download_url': 'https://files.example/guide.pdf',
              if (pay.digital) 'download_file_name': 'guide.pdf',
              if (!pay.digital) 'brand_contact': {'whatsapp_number': '+254727206415'},
            }),
            200);
      }
      return http.Response('{"detail":"Not found"}', 404);
    });

class OpenedPages {
  final urls = <Uri>[];
  Future<bool> call(Uri url) async {
    urls.add(url);
    return true;
  }
}

Future<void> pumpPay(WidgetTester tester, FakePaystack pay, OpenedPages pages, {required Product product, Variant? variant}) async {
  tester.view.physicalSize = const Size(1080, 2600);
  tester.view.devicePixelRatio = 2.0;
  addTearDown(tester.view.reset);
  final api = ApiClient(base: 'https://api.test/api', client: payApi(pay));
  final wishlist = Wishlist();
  final cart = Cart();
  await cart.load();
  await tester.pumpWidget(MultiProvider(
    providers: [
      Provider.value(value: api),
      ChangeNotifierProvider.value(value: cart),
      ChangeNotifierProvider.value(value: wishlist),
      ChangeNotifierProvider.value(value: Session(api, wishlist, store: MemoryKeyStore())),
    ],
    child: MaterialApp(home: PayScreen(product: product, variant: variant, openPage: pages.call)),
  ));
  await tester.pumpAndSettle();
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('phone numbers become +254', () {
    expect(paymentPhone('0712 345 678'), '+254712345678');
    expect(paymentPhone('712345678'), '+254712345678');
    expect(paymentPhone('+254 110 000 000'), '+254110000000');
    expect(paymentPhone('12345'), isNull);
  });

  testWidgets('pay online: the form checks, Paystack opens, and the order shows once paid', (tester) async {
    final pay = FakePaystack();
    final pages = OpenedPages();
    final product = Product.fromJson(detail(variants: [variant('v42', '42', price: '4800.00')]));
    await pumpPay(tester, pay, pages, product: product, variant: product.variants.single);

    expect(find.text('KES 4,800'), findsOneWidget);
    await tester.tap(find.byTooltip('More'));
    await tester.pump();
    expect(find.text('KES 9,600'), findsOneWidget);

    await tester.tap(find.byKey(const Key('payButton')));
    await tester.pump();
    expect(find.text('Enter your name.'), findsOneWidget);
    expect(pay.started, isEmpty);

    await tester.enterText(find.byKey(const Key('payName')), 'Wanjiku');
    await tester.enterText(find.byKey(const Key('payEmail')), 'wanjiku@example.com');
    await tester.enterText(find.byKey(const Key('payPhone')), '0712 345 678');
    await tester.enterText(find.byKey(const Key('payNotes')), 'Westlands');
    await tester.tap(find.byKey(const Key('payButton')));
    await tester.pumpAndSettle();

    expect(pay.started.single, {
      'product_id': 'p1',
      'variant_id': 'v42',
      'quantity': 2,
      'customer_name': 'Wanjiku',
      'customer_email': 'wanjiku@example.com',
      'customer_phone': '+254712345678',
      'customer_notes': 'Westlands',
      'is_digital': false,
    });
    expect(pages.urls.single.toString(), 'https://checkout.paystack.com/abc123');
    expect(find.text("I've paid, check now"), findsOneWidget);

    // Coming back before paying: nothing yet.
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(pay.checks, 1);
    expect(find.byKey(const Key('payNote')), findsOneWidget);

    pay.paid = true;
    await tester.tap(find.text("I've paid, check now"));
    await tester.pumpAndSettle();
    expect(find.text('Payment received'), findsOneWidget);
    expect(find.text('Order ORD-20261231-ABC'), findsOneWidget);
    expect(find.text('Message the store on WhatsApp'), findsOneWidget);
  });

  testWidgets('a digital product needs no phone and offers the download once paid', (tester) async {
    final pay = FakePaystack()..digital = true;
    final pages = OpenedPages();
    final product = Product.fromJson({...detail(), 'is_digital': true, 'name': 'Sneaker care guide'});
    await pumpPay(tester, pay, pages, product: product);
    expect(find.byTooltip('More'), findsNothing); // one copy of a download
    await tester.enterText(find.byKey(const Key('payName')), 'Wanjiku');
    await tester.enterText(find.byKey(const Key('payEmail')), 'wanjiku@example.com');
    await tester.tap(find.byKey(const Key('payButton')));
    await tester.pumpAndSettle();
    expect(pay.started.single['is_digital'], isTrue);
    expect(pay.started.single['customer_phone'], '');
    pay.paid = true;
    await tester.tap(find.text("I've paid, check now"));
    await tester.pumpAndSettle();
    expect(find.text('Download guide.pdf'), findsOneWidget);
  });

  test('api: the signed-in key goes along so the order joins the account', () async {
    final pay = FakePaystack();
    final api = ApiClient(base: 'https://api.test/api', client: payApi(pay))..token = 'key-1';
    final start = await api.startPayment(productId: 'p1', name: 'W', email: 'w@example.com');
    expect(start.reference, 'ref-9');
    expect(pay.startHeaders.single['Authorization'], 'Bearer key-1');
  });
}
