import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:volt254/api/api_client.dart';
import 'package:volt254/main.dart';
import 'package:volt254/screens/account_screen.dart';
import 'package:volt254/screens/faq_screen.dart';
import 'package:volt254/screens/open_shop_screen.dart';
import 'package:volt254/screens/welcome_screen.dart';
import 'package:volt254/state/cart.dart';
import 'package:volt254/state/session.dart';
import 'package:volt254/state/wishlist.dart';

class FakeNewAccount {
  bool verified = false;
  final registered = <Map<String, dynamic>>[];
  final details = <Map<String, dynamic>>[];
  final codes = <String>[];
  int sends = 0;
}

MockClient newAccountApi(FakeNewAccount a) => MockClient((req) async {
      final path = req.url.path;
      if (path == '/api/auth/register') {
        a.registered.add(jsonDecode(req.body) as Map<String, dynamic>);
        return http.Response(jsonEncode({'access_token': 'key-1'}), 201);
      }
      if (path == '/api/auth/me') return http.Response(jsonEncode({'email': 'njeri@example.com', 'name': 'Njeri'}), 200);
      if (path == '/api/me/saved') return http.Response(jsonEncode({'product_ids': []}), 200);
      if (path == '/api/me') {
        return http.Response(
            jsonEncode({'brands': [], 'shops': [], 'creator': null, 'email': {'address': 'njeri@example.com', 'verified': a.verified, 'can_send': true}, 'details': {}}),
            200);
      }
      if (path == '/api/me/details') {
        a.details.add(jsonDecode(req.body) as Map<String, dynamic>);
        return http.Response('{}', 200);
      }
      if (path == '/api/me/email/send-code') {
        a.sends++;
        return http.Response(jsonEncode({'verified': false, 'sent_to': 'njeri@example.com'}), 200);
      }
      if (path == '/api/me/email/verify') {
        a.codes.add((jsonDecode(req.body) as Map)['code'] as String);
        a.verified = true;
        return http.Response(jsonEncode({'verified': true}), 200);
      }
      if (path == '/api/categories/') return http.Response(jsonEncode([{'name': 'Fashion'}]), 200);
      if (path.startsWith('/api/events')) return http.Response('', 204);
      if (path == '/api/products/') return http.Response('[]', 200, headers: {'x-total-count': '0'});
      return http.Response('{"detail":"Not found"}', 404);
    });

Future<void> pumpSignedOut(WidgetTester tester, MockClient client) async {
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 2.0;
  addTearDown(tester.view.reset);
  final wishlist = Wishlist();
  final api = ApiClient(base: 'https://api.test/api', client: client);
  final cart = Cart();
  await tester.pumpWidget(VoltApp(api: api, cart: cart, wishlist: wishlist, session: Session(api, wishlist, store: MemoryKeyStore(), cart: cart)));
  await tester.pumpAndSettle();
}

Future<void> createAccount(WidgetTester tester) async {
  openAccount(tester.element(find.byType(Scaffold).first));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Create account').first);
  await tester.pumpAndSettle();
  await tester.enterText(find.widgetWithText(TextFormField, 'Your name'), 'Njeri');
  await tester.enterText(find.widgetWithText(TextFormField, 'Email address'), 'njeri@example.com');
  await tester.enterText(find.widgetWithText(TextFormField, 'Password'), 'long-password-1');
  await tester.tap(find.widgetWithText(FilledButton, 'Create account'));
  await tester.pumpAndSettle();
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('a new account is welcomed: goals, delivery details, email code', (tester) async {
    final a = FakeNewAccount();
    await pumpSignedOut(tester, newAccountApi(a));
    await createAccount(tester);

    expect(a.registered, hasLength(1));
    expect(find.byType(WelcomeScreen), findsOneWidget);
    expect(find.text('Step 1 of 3'), findsOneWidget);
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();

    expect(find.text('Where should orders reach you?'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('welcomePhone')), '0712345678');
    await tester.enterText(find.byKey(const Key('welcomeArea')), 'Kilimani');
    await tester.tap(find.text('Save and continue'));
    await tester.pumpAndSettle();
    expect(a.details.single, {'phone': '0712345678', 'delivery_area': 'Kilimani', 'onboarded': true});

    expect(find.text('Confirm your email'), findsOneWidget);
    await tester.tap(find.text('Email me a code'));
    await tester.pumpAndSettle();
    expect(a.sends, 1);
    await tester.enterText(find.byKey(const Key('welcomeCode')), '654321');
    await tester.tap(find.text('Confirm'));
    await tester.pumpAndSettle();
    expect(a.codes, ['654321']);
    expect(find.byType(WelcomeScreen), findsNothing);
    expect(find.text('Your account'), findsOneWidget); // back on the account
  });

  testWidgets('picking Sell, skipping details and the email goes on to opening a shop', (tester) async {
    final a = FakeNewAccount();
    await pumpSignedOut(tester, newAccountApi(a));
    await createAccount(tester);

    await tester.tap(find.byKey(const Key('goal_sell')));
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Skip for now'));
    await tester.pumpAndSettle();
    expect(a.details.single, {'onboarded': true});
    await tester.tap(find.text('Do this later'));
    await tester.pumpAndSettle();
    expect(a.sends, 0);
    expect(find.byType(OpenShopScreen), findsOneWidget);
  });

  testWidgets('questions open from the About sheet and show their answers', (tester) async {
    await pumpSignedOut(tester, newAccountApi(FakeNewAccount()));
    await tester.tap(find.byTooltip('About and privacy'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Questions'));
    await tester.pumpAndSettle();
    expect(find.byType(FaqScreen), findsOneWidget);
    expect(find.text('What is Volt254?'), findsOneWidget);
    await tester.tap(find.text('I forgot my password. What do I do?'));
    await tester.pumpAndSettle();
    expect(find.textContaining('6-digit code that works for 30 minutes'), findsOneWidget);
    expect(faqs.length, greaterThanOrEqualTo(10));
  });
}
