import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:volt254/api/api_client.dart';
import 'package:volt254/models/order.dart';
import 'package:volt254/screens/downloads_screen.dart';

import 'sell_test.dart' show pumpSignedIn;

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('a purchase says whether it can still be downloaded', () {
    final ok = DigitalPurchase.fromJson({'id': '1', 'product_name': 'Guide', 'access_token': 't', 'downloads_remaining': 2, 'status': 'active'});
    expect(ok.canDownload, isTrue);
    expect(ok.note, '2 downloads left');
    final used = DigitalPurchase.fromJson({'id': '2', 'access_token': 't', 'downloads_remaining': 0, 'status': 'active'});
    expect(used.canDownload, isFalse);
    expect(used.note, startsWith('No downloads left'));
    final old = DigitalPurchase.fromJson({'id': '3', 'access_token': 't', 'downloads_remaining': 3, 'expires_at': '2020-01-01T00:00:00'});
    expect(old.canDownload, isFalse);
    expect(old.note, startsWith('This download has expired'));
    expect(ApiClient(base: 'https://api.test/api').downloadLink('a b'), 'https://api.test/api/digital-products/download/a%20b');
  });

  testWidgets('downloads: confirm the email with a code, then see purchases', (tester) async {
    var verified = false;
    final sent = <String>[];
    final codes = <String>[];
    final looked = <String>[];
    final client = MockClient((req) async {
      final path = req.url.path;
      if (path == '/api/auth/login') return http.Response(jsonEncode({'access_token': 'key-1'}), 200);
      if (path == '/api/auth/me') return http.Response(jsonEncode({'email': 'shop@example.com', 'name': 'Victor'}), 200);
      if (path == '/api/me/saved') return http.Response(jsonEncode({'product_ids': []}), 200);
      if (path == '/api/me') {
        return http.Response(jsonEncode({'brands': [], 'shops': [], 'email': {'address': 'shop@example.com', 'verified': verified, 'can_send': true}}), 200);
      }
      if (path == '/api/me/email/send-code') {
        sent.add('x');
        return http.Response(jsonEncode({'verified': false, 'sent_to': 'shop@example.com'}), 200);
      }
      if (path == '/api/me/email/verify') {
        final code = (jsonDecode(req.body) as Map)['code'] as String;
        codes.add(code);
        if (code != '123456') return http.Response(jsonEncode({'detail': 'That code is not right.'}), 400);
        verified = true;
        return http.Response(jsonEncode({'verified': true}), 200);
      }
      if (path == '/api/digital-products/my-purchases') {
        looked.add(req.url.queryParameters['email']!);
        return http.Response(
            jsonEncode([
              {'id': 'd1', 'product_name': 'Sneaker care guide', 'access_token': 'tok1', 'downloads_remaining': 4, 'download_count': 1, 'status': 'active', 'created_at': '2026-12-30T10:00:00'},
              {'id': 'd2', 'product_name': 'Old ebook', 'access_token': 'tok2', 'downloads_remaining': 0, 'download_count': 5, 'status': 'active'},
            ]),
            200);
      }
      if (path.startsWith('/api/events')) return http.Response('', 204);
      if (path == '/api/products/') return http.Response('[]', 200, headers: {'x-total-count': '0'});
      return http.Response('{"detail":"Not found"}', 404);
    });
    await pumpSignedIn(tester, client);
    final context = tester.element(find.byType(Scaffold).first);
    openDownloads(context);
    await tester.pumpAndSettle();

    expect(find.text('Confirm your email to see your downloads'), findsOneWidget);
    expect(looked, isEmpty);
    await tester.tap(find.text('Email me a code'));
    await tester.pumpAndSettle();
    expect(sent, hasLength(1));
    expect(find.textContaining('We sent a 6-digit code to shop@example.com'), findsOneWidget);

    await tester.enterText(find.byKey(const Key('emailCode')), '000000');
    await tester.tap(find.text('Confirm'));
    await tester.pumpAndSettle();
    expect(find.text('That code is not right.'), findsOneWidget);
    await tester.pumpAndSettle(const Duration(seconds: 5));

    await tester.enterText(find.byKey(const Key('emailCode')), '123456');
    await tester.tap(find.text('Confirm'));
    await tester.pumpAndSettle();
    expect(looked, ['shop@example.com']);
    expect(find.text('Sneaker care guide'), findsOneWidget);
    expect(find.text('4 downloads left'), findsOneWidget);
    expect(find.text('Download'), findsOneWidget); // the used-up one has no button
    expect(find.textContaining('No downloads left'), findsOneWidget);
  });
}
