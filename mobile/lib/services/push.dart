import 'dart:async';
import 'dart:io' show Platform;

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../api/api_client.dart';
import '../config.dart';
import '../firebase_options.dart';
import '../links.dart';
import '../state/session.dart';

/// What version the server is told the phone runs. Keep in step with pubspec.yaml.
const String appVersion = '1.2.0';

/// A notification as the app sees it.
class PushMessage {
  const PushMessage({this.title, this.body, this.link});
  final String? title;
  final String? body;
  final String? link;

  factory PushMessage.fromRemote(RemoteMessage message) => PushMessage(
        title: message.notification?.title,
        body: message.notification?.body,
        link: message.data['link']?.toString(),
      );
}

/// The in-app path a notification's link opens, such as /shop/p/air-runner.
/// Only volt254.co.ke addresses (or a bare path) open inside the app; anything else is ignored.
String? pathForLink(String? link) {
  if (link == null || link.trim().isEmpty) return null;
  final uri = Uri.tryParse(link.trim());
  if (uri == null) return null;
  if (uri.hasScheme) {
    if (uri.scheme != 'https') return null;
    if (uri.host != 'volt254.co.ke' && uri.host != 'www.volt254.co.ke') return null;
  } else if (!link.trim().startsWith('/')) {
    return null;
  }
  final path = uri.path.isEmpty ? '/' : uri.path;
  return uri.hasQuery ? '$path?${uri.query}' : path;
}

enum PushState {
  /// This build has no Firebase settings, or Firebase could not start.
  unavailable,

  /// Not asked yet, or the shopper said not now.
  off,

  /// Notifications are allowed and the phone is signed up.
  on,

  /// Turned off in the phone's settings.
  blocked,
}

/// The phone side of Firebase, kept apart so tests can stand in for it.
abstract class PushBackend {
  /// True when notifications are allowed (asks the shopper if it hasn't yet).
  Future<bool> requestPermission();

  /// Whether notifications are allowed now, without asking. Null if the shopper was never asked.
  Future<bool?> allowed();
  Future<String?> token();
  Stream<String> get tokenRefreshes;
  Stream<PushMessage> get arrivals;
  Stream<PushMessage> get taps;
  Future<PushMessage?> launchedFrom();
}

class FirebasePushBackend implements PushBackend {
  FirebaseMessaging get _m => FirebaseMessaging.instance;

  static Future<FirebasePushBackend?> start() async {
    final options = volt254Firebase;
    if (options == null) return null;
    try {
      await Firebase.initializeApp(options: options);
      return FirebasePushBackend();
    } catch (_) {
      return null;
    }
  }

  @override
  Future<bool> requestPermission() async {
    final settings = await _m.requestPermission();
    return settings.authorizationStatus == AuthorizationStatus.authorized ||
        settings.authorizationStatus == AuthorizationStatus.provisional;
  }

  @override
  Future<bool?> allowed() async {
    final status = (await _m.getNotificationSettings()).authorizationStatus;
    if (status == AuthorizationStatus.notDetermined) return null;
    return status == AuthorizationStatus.authorized || status == AuthorizationStatus.provisional;
  }

  // The server sends to FCM registration tokens, as the Garime and Drip Emporium apps do. The newer
  // installation-id sign-up (register/onRegistered) is off by default and turns these calls off.
  @override
  Future<String?> token() => _m.getToken(); // ignore: deprecated_member_use

  @override
  Stream<String> get tokenRefreshes => _m.onTokenRefresh; // ignore: deprecated_member_use

  @override
  Stream<PushMessage> get arrivals => FirebaseMessaging.onMessage.map(PushMessage.fromRemote);

  @override
  Stream<PushMessage> get taps => FirebaseMessaging.onMessageOpenedApp.map(PushMessage.fromRemote);

  @override
  Future<PushMessage?> launchedFrom() async {
    final message = await _m.getInitialMessage();
    return message == null ? null : PushMessage.fromRemote(message);
  }
}

/// Signs the phone up for Volt254 notifications, keeps the sign-up linked to whoever is signed in,
/// and opens the right screen when a notification is tapped.
class PushNotifications extends ChangeNotifier {
  PushNotifications(this._api, this._session, this._backend, {this.navigatorKey, this.messengerKey, String? platform})
      : _platform = platform ?? (Platform.isIOS ? 'ios' : 'android');

  static const _askedKey = 'push_asked';

  final ApiClient _api;
  final Session _session;
  final PushBackend? _backend;
  final GlobalKey<NavigatorState>? navigatorKey;
  final GlobalKey<ScaffoldMessengerState>? messengerKey;
  final String _platform;

  PushState _state = PushState.unavailable;
  PushState get state => _state;
  String? _token;
  bool _signedIn = false;
  final _subscriptions = <StreamSubscription<Object?>>[];

  /// Sets up listeners. Asks for permission once, the first time the app opens with push.
  Future<void> start({bool askFirstTime = true}) async {
    final backend = _backend;
    if (backend == null) return;
    _signedIn = _session.signedIn;
    _session.addListener(_sessionChanged);
    _subscriptions
      ..add(backend.tokenRefreshes.listen((token) {
        _token = token;
        _register();
      }))
      ..add(backend.taps.listen(open))
      ..add(backend.arrivals.listen(_showInApp));
    final allowed = await backend.allowed();
    _setState(allowed == true ? PushState.on : (allowed == false ? PushState.blocked : PushState.off));
    if (allowed == true) {
      await _signUp();
    } else if (allowed == null && askFirstTime) {
      final prefs = await SharedPreferences.getInstance();
      if (!(prefs.getBool(_askedKey) ?? false)) {
        await prefs.setBool(_askedKey, true);
        await turnOn();
      }
    }
    final first = await backend.launchedFrom();
    if (first != null) open(first);
  }

  /// Asks the phone for permission and signs up. Returns whether notifications are now on.
  Future<bool> turnOn() async {
    final backend = _backend;
    if (backend == null) return false;
    bool granted;
    try {
      granted = await backend.requestPermission();
    } catch (_) {
      granted = false;
    }
    if (!granted) {
      _setState(PushState.blocked);
      return false;
    }
    _setState(PushState.on);
    await _signUp();
    return true;
  }

  Future<void> _signUp() async {
    try {
      _token = await _backend?.token();
    } catch (_) {
      _token = null;
    }
    await _register();
  }

  Future<void> _register() async {
    final token = _token;
    if (token == null || _state != PushState.on) return;
    try {
      await _api.registerPushDevice(token, platform: _platform, appVersion: appVersion);
    } catch (_) {
      // Offline: tried again at the next start, sign-in or token change.
    }
  }

  void _sessionChanged() {
    final now = _session.signedIn;
    if (now == _signedIn) return;
    _signedIn = now;
    final token = _token;
    if (now) {
      _register(); // claims this phone for the account
    } else if (token != null) {
      _api.unlinkPushDevice(token).catchError((_) {});
    }
  }

  void _setState(PushState next) {
    if (_state == next) return;
    _state = next;
    notifyListeners();
  }

  /// Opens the screen a notification points at. An address with no screen of its own opens the app.
  void open(PushMessage message) {
    final path = pathForLink(message.link);
    final route = routeForLink(path);
    if (route != null) navigatorKey?.currentState?.push(route);
  }

  /// A notification that arrives while the app is open shows as a bar at the bottom.
  void _showInApp(PushMessage message) {
    final messenger = messengerKey?.currentState;
    final text = [message.title, message.body].whereType<String>().where((t) => t.isNotEmpty).join(': ');
    if (messenger == null || text.isEmpty) return;
    final route = routeForLink(pathForLink(message.link));
    messenger.showSnackBar(SnackBar(
      content: Text(text, maxLines: 3, overflow: TextOverflow.ellipsis),
      duration: const Duration(seconds: 6),
      persist: false,
      action: route == null ? null : SnackBarAction(label: 'Open', textColor: VoltColors.volt, onPressed: () => open(message)),
    ));
  }

  @override
  void dispose() {
    _session.removeListener(_sessionChanged);
    for (final s in _subscriptions) {
      s.cancel();
    }
    super.dispose();
  }
}
