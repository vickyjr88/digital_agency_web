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

const sentNote = 'If that email has a Volt254 account, a code is on its way. It works for 30 minutes.';

MockClient resetApi(List<String> forgotFor, List<Map> resets) => MockClient((req) async {
      final path = req.url.path;
      if (path == '/api/auth/password/forgot') {
        forgotFor.add((jsonDecode(req.body) as Map)['email'] as String);
        return http.Response(jsonEncode({'sent': true, 'message': sentNote}), 200);
      }
      if (path == '/api/auth/password/reset') {
        final body = jsonDecode(req.body) as Map;
        resets.add(body);
        return body['code'] == '482913'
            ? http.Response(jsonEncode({'access_token': 'key-1', 'token_type': 'bearer'}), 200)
            : http.Response(jsonEncode({'detail': "That code isn't right or has run out. Check the email, or ask for a new code."}), 400);
      }
      if (path == '/api/auth/me') return http.Response(jsonEncode({'email': 'wanjiru@example.com', 'name': 'Wanjiru'}), 200);
      if (path == '/api/me/saved') return http.Response(jsonEncode({'product_ids': []}), 200);
      if (path == '/api/products/') return http.Response('[]', 200, headers: {'x-total-count': '0'});
      if (path == '/api/categories/') return http.Response('[]', 200);
      return http.Response('{"detail":"Not found"}', 404);
    });

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('api: forgot sends the email; reset returns the sign-in key', () async {
    final asked = <String>[], resets = <Map>[];
    final api = ApiClient(base: 'https://api.test/api', client: resetApi(asked, resets));
    expect(await api.forgotPassword(' wanjiru@example.com '), sentNote);
    expect(asked, ['wanjiru@example.com']);
    expect(await api.resetPassword('wanjiru@example.com', ' 482913 ', 'new-password-1'), 'key-1');
    expect(resets.single, {'email': 'wanjiru@example.com', 'code': '482913', 'password': 'new-password-1'});
  });

  testWidgets('a forgotten password is reset with the emailed code, which signs in', (tester) async {
    tester.view.physicalSize = const Size(1080, 2600);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
    final asked = <String>[], resets = <Map>[];
    final wishlist = Wishlist();
    final api = ApiClient(base: 'https://api.test/api', client: resetApi(asked, resets));
    final session = Session(api, wishlist, store: MemoryKeyStore());
    await tester.pumpWidget(VoltApp(api: api, cart: Cart(), wishlist: wishlist, session: session));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('About and privacy'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Your account'));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextFormField, 'Email address'), 'wanjiru@example.com');
    await tester.tap(find.text('Forgot your password?'));
    await tester.pumpAndSettle();

    // The email typed on the sign-in screen comes along.
    expect(find.widgetWithText(TextFormField, 'wanjiru@example.com'), findsOneWidget);
    await tester.tap(find.text('Email me a code'));
    await tester.pumpAndSettle();
    expect(asked, ['wanjiru@example.com']);
    expect(find.textContaining('a code is on its way'), findsOneWidget);

    await tester.tap(find.text('Set new password'));
    await tester.pump();
    expect(find.text('Enter the 6-digit code.'), findsOneWidget);

    await tester.enterText(find.byKey(const Key('resetCode')), '111111');
    await tester.enterText(find.byKey(const Key('resetPassword')), 'new-password-1');
    await tester.enterText(find.byKey(const Key('resetAgain')), 'new-password-2');
    await tester.tap(find.text('Set new password'));
    await tester.pump();
    expect(find.text('The two passwords are not the same.'), findsOneWidget);
    expect(resets, isEmpty);

    await tester.enterText(find.byKey(const Key('resetAgain')), 'new-password-1');
    await tester.tap(find.text('Set new password'));
    await tester.pumpAndSettle();
    expect(find.textContaining("That code isn't right"), findsOneWidget);
    expect(session.signedIn, isFalse);

    await tester.enterText(find.byKey(const Key('resetCode')), '482913');
    await tester.tap(find.text('Set new password'));
    await tester.pumpAndSettle();
    expect(session.signedIn, isTrue);
    expect(find.text('Your password is changed and you are signed in.'), findsOneWidget);
    expect(find.text('Wanjiru'), findsOneWidget); // back on the account screen, signed in
    await tester.pump(const Duration(seconds: 5));
  });
}
