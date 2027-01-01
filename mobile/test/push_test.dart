import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:volt254/api/api_client.dart';
import 'package:volt254/screens/account_screen.dart';
import 'package:volt254/services/push.dart';
import 'package:volt254/state/session.dart';
import 'package:volt254/state/wishlist.dart';

/// Stands in for Firebase on the phone.
class FakeBackend implements PushBackend {
  FakeBackend({this.permission, this.grant = true, this.launched});
  bool? permission; // null: never asked
  bool grant;
  PushMessage? launched;
  int asked = 0;
  final refreshes = StreamController<String>.broadcast();
  final arrived = StreamController<PushMessage>.broadcast();
  final tapped = StreamController<PushMessage>.broadcast();

  @override
  Future<bool> requestPermission() async {
    asked++;
    permission = grant;
    return grant;
  }

  @override
  Future<bool?> allowed() async => permission;
  @override
  Future<String?> token() async => 'fcm-token-0123456789abcdef';
  @override
  Stream<String> get tokenRefreshes => refreshes.stream;
  @override
  Stream<PushMessage> get arrivals => arrived.stream;
  @override
  Stream<PushMessage> get taps => tapped.stream;
  @override
  Future<PushMessage?> launchedFrom() async => launched;
}

/// A pretend API that records what the phone sends.
class Recorder {
  final calls = <Map<String, dynamic>>[];

  MockClient get client => MockClient((req) async {
        final path = req.url.path;
        if (path == '/api/auth/login') return http.Response(jsonEncode({'access_token': 'key-1'}), 200);
        if (path == '/api/auth/me') return http.Response(jsonEncode({'email': 'wanjiru@example.com', 'name': 'Wanjiru'}), 200);
        if (path.startsWith('/api/me')) return http.Response('[]', 200);
        if (path.startsWith('/api/push/')) {
          calls.add({'path': path, 'auth': req.headers['Authorization'], ...jsonDecode(req.body) as Map<String, dynamic>});
          return http.Response(jsonEncode({'ok': true, 'linked': req.headers['Authorization'] != null}), 200);
        }
        return http.Response('{}', 404);
      });
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('pathForLink', () {
    test('opens volt254.co.ke pages and bare paths in the app', () {
      expect(pathForLink('https://volt254.co.ke/shop/p/air-runner'), '/shop/p/air-runner');
      expect(pathForLink('https://www.volt254.co.ke/shop/store/drip-emporium?x=1'), '/shop/store/drip-emporium?x=1');
      expect(pathForLink('/car-hire'), '/car-hire');
    });

    test('ignores other sites and odd addresses', () {
      expect(pathForLink('https://evil.example/shop/p/x'), isNull);
      expect(pathForLink('http://volt254.co.ke/shop/p/x'), isNull);
      expect(pathForLink('javascript:alert(1)'), isNull);
      expect(pathForLink('shop/p/x'), isNull);
      expect(pathForLink(''), isNull);
      expect(pathForLink(null), isNull);
    });
  });

  test('asks once on first open, then signs the phone up', () async {
    final rec = Recorder();
    final api = ApiClient(client: rec.client);
    final session = Session(api, Wishlist(), store: MemoryKeyStore());
    final backend = FakeBackend();
    final push = PushNotifications(api, session, backend, platform: 'android');
    await push.start();
    expect(backend.asked, 1);
    expect(push.state, PushState.on);
    expect(rec.calls.single, containsPair('token', 'fcm-token-0123456789abcdef'));
    expect(rec.calls.single['platform'], 'android');
    expect(rec.calls.single['app_version'], appVersion);
    expect(rec.calls.single['auth'], isNull);

    // The next open doesn't ask again.
    backend.permission = null;
    final again = PushNotifications(api, session, backend, platform: 'android');
    await again.start();
    expect(backend.asked, 1);
    expect(again.state, PushState.off);
  });

  test('a no leaves it off, and the account screen offers to try again', () async {
    final rec = Recorder();
    final api = ApiClient(client: rec.client);
    final session = Session(api, Wishlist(), store: MemoryKeyStore());
    final push = PushNotifications(api, session, FakeBackend(grant: false), platform: 'android');
    await push.start();
    expect(push.state, PushState.blocked);
    expect(rec.calls, isEmpty);
  });

  test('signing in claims the phone and signing out lets it go', () async {
    final rec = Recorder();
    final api = ApiClient(client: rec.client);
    final session = Session(api, Wishlist(), store: MemoryKeyStore());
    final push = PushNotifications(api, session, FakeBackend(permission: true), platform: 'android');
    await push.start();
    expect(rec.calls.last['auth'], isNull);

    await session.signIn('wanjiru@example.com', 'pass');
    await pumpEventQueue();
    expect(rec.calls.last['path'], '/api/push/devices');
    expect(rec.calls.last['auth'], 'Bearer key-1');

    await session.signOut();
    await pumpEventQueue();
    expect(rec.calls.last['path'], '/api/push/devices/unlink');
    expect(rec.calls.last['token'], 'fcm-token-0123456789abcdef');
  });

  test('a new token is sent to the server', () async {
    final rec = Recorder();
    final api = ApiClient(client: rec.client);
    final session = Session(api, Wishlist(), store: MemoryKeyStore());
    final backend = FakeBackend(permission: true);
    final push = PushNotifications(api, session, backend, platform: 'android');
    await push.start();
    backend.refreshes.add('fcm-token-replacement-000000');
    await pumpEventQueue();
    expect(rec.calls.last['token'], 'fcm-token-replacement-000000');
  });

  test('without Firebase settings the app runs without push', () async {
    final rec = Recorder();
    final api = ApiClient(client: rec.client);
    final push = PushNotifications(api, Session(api, Wishlist(), store: MemoryKeyStore()), null, platform: 'android');
    await push.start();
    expect(push.state, PushState.unavailable);
    expect(await push.turnOn(), isFalse);
    expect(rec.calls, isEmpty);
  });

  testWidgets('a notification that arrives in the app shows a bar, and other sites open nothing', (tester) async {
    final rec = Recorder();
    final api = ApiClient(client: rec.client);
    final session = Session(api, Wishlist(), store: MemoryKeyStore());
    final backend = FakeBackend(permission: true);
    final nav = GlobalKey<NavigatorState>();
    final messenger = GlobalKey<ScaffoldMessengerState>();
    final push = PushNotifications(api, session, backend, platform: 'android', navigatorKey: nav, messengerKey: messenger);
    await tester.pumpWidget(MaterialApp(
      navigatorKey: nav,
      scaffoldMessengerKey: messenger,
      home: const Scaffold(body: Text('home')),
    ));
    await tester.runAsync(push.start);

    backend.arrived.add(const PushMessage(title: 'New drops', body: 'Fresh sneakers', link: 'https://volt254.co.ke/car-hire'));
    await tester.pump();
    await tester.pump();
    expect(find.text('New drops: Fresh sneakers'), findsOneWidget);
    expect(find.text('Open'), findsOneWidget);

    // A link to another site opens nothing.
    push.open(const PushMessage(link: 'https://evil.example/car-hire'));
    await tester.pump();
    expect(nav.currentState!.canPop(), isFalse);
  });

  testWidgets('the account screen shows whether notifications are on', (tester) async {
    final rec = Recorder();
    final api = ApiClient(client: rec.client);
    final session = Session(api, Wishlist(), store: MemoryKeyStore());
    final backend = FakeBackend(permission: false, grant: true);
    final push = PushNotifications(api, session, backend, platform: 'android');
    await tester.runAsync(() => push.start(askFirstTime: false));
    await tester.pumpWidget(MultiProvider(
      providers: [ChangeNotifierProvider.value(value: session), ChangeNotifierProvider.value(value: push)],
      child: const MaterialApp(home: Scaffold(body: NotificationsTile())),
    ));
    expect(find.textContaining("phone's settings"), findsOneWidget);
    await tester.tap(find.text('Try again'));
    await tester.runAsync(() => pumpEventQueue());
    await tester.pump();
    expect(find.textContaining('On: news and offers'), findsOneWidget);
    expect(rec.calls.single['token'], 'fcm-token-0123456789abcdef');
  });
}
