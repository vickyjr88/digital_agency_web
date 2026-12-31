import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:material_ui/material_ui.dart';

import '../api/api_client.dart';
import '../models/account.dart';
import '../models/order.dart';
import 'cart.dart';
import 'wishlist.dart';

/// Where the sign-in key is kept between launches.
abstract class KeyStore {
  Future<String?> read();
  Future<void> write(String? value);
}

/// The phone's keychain (iPhone) or encrypted storage (Android).
class SecureKeyStore implements KeyStore {
  static const _key = 'volt254.session';
  final _storage = const FlutterSecureStorage();

  @override
  Future<String?> read() async {
    try {
      return await _storage.read(key: _key);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> write(String? value) async {
    try {
      value == null ? await _storage.delete(key: _key) : await _storage.write(key: _key, value: value);
    } catch (_) {
      // A phone that can't store it just asks the shopper to sign in again next time.
    }
  }
}

/// For tests.
class MemoryKeyStore implements KeyStore {
  String? value;
  @override
  Future<String?> read() async => value;
  @override
  Future<void> write(String? v) async => value = v;
}

/// The signed-in shopper, if any. Signing in is optional: everything works signed out.
class Session extends ChangeNotifier {
  Session(this._api, this._wishlist, {KeyStore? store, Cart? cart}) : _store = store ?? SecureKeyStore(), _cart = cart; // ignore: prefer_initializing_formals

  final ApiClient _api;
  final Wishlist _wishlist;
  final Cart? _cart;
  final KeyStore _store;

  Account? _account;
  Account? get account => _account;
  bool get signedIn => _account != null;

  /// Picks up the last sign-in, then catches up with the account in the background.
  Future<void> load() async {
    final raw = await _store.read();
    if (raw == null) return;
    try {
      final data = jsonDecode(raw) as Map<String, dynamic>;
      _api.token = data['token'] as String;
      _account = Account.fromJson(data);
    } catch (_) {
      await _store.write(null);
      return;
    }
    notifyListeners();
    _catchUp();
  }

  Future<void> _catchUp() async {
    try {
      _account = await _api.me();
      await _save();
      notifyListeners();
      await _wishlist.linkAccount(_api);
    } on ApiException catch (e) {
      if (e.status == 401) await signOut(); // the sign-in ran out (after 7 days)
    } catch (_) {
      // Offline: keep the saved copies until next time.
    }
  }

  Future<void> signIn(String email, String password) => _start(() => _api.signIn(email, password));

  Future<void> createAccount(String name, String email, String password) =>
      _start(() => _api.createAccount(name, email, password));

  /// Sets a new password with the emailed code, which also signs in.
  Future<void> resetPassword(String email, String code, String password) =>
      _start(() => _api.resetPassword(email, code, password));

  Future<void> _start(Future<String> Function() getKey) async {
    final key = await getKey();
    _api.token = key;
    try {
      _account = await _api.me();
    } catch (_) {
      _api.token = null;
      rethrow;
    }
    await _save();
    notifyListeners();
    try {
      await _wishlist.linkAccount(_api);
    } catch (_) {
      // Saved products catch up next time the app opens.
    }
    await _claimOrders();
    await _syncDetails();
  }

  /// Checkout details: the account's fill gaps on this phone, and this phone's fill gaps on the account.
  Future<void> _syncDetails() async {
    final cart = _cart;
    if (cart == null) return;
    try {
      final server = await _api.myDetails();
      final local = cart.customer;
      final phone = local.phone.isNotEmpty ? local.phone : server.phone;
      final area = local.deliveryArea.isNotEmpty ? local.deliveryArea : server.deliveryArea;
      if (phone != local.phone || area != local.deliveryArea) {
        await cart.rememberCustomer(Customer(name: local.name.isNotEmpty ? local.name : (_account?.name ?? ''), phone: phone, deliveryArea: area));
      }
      if ((server.phone.isEmpty && phone.isNotEmpty) || (server.deliveryArea.isEmpty && area.isNotEmpty)) {
        await _api.saveDetails(phone: server.phone.isEmpty && phone.isNotEmpty ? phone : null, deliveryArea: server.deliveryArea.isEmpty && area.isNotEmpty ? area : null);
      }
    } catch (_) {
      // Tried again at the next sign-in.
    }
  }

  /// Adds orders sent from this phone while signed out to the account.
  Future<void> _claimOrders() async {
    final cart = _cart;
    if (cart == null) return;
    try {
      final waiting = await cart.unclaimed();
      if (waiting.isEmpty) return;
      await _api.claimOrders(waiting);
      await cart.forgetUnclaimed();
    } catch (_) {
      // Tried again at the next sign-in.
    }
  }

  /// Changes the name on the account.
  Future<void> changeName(String name) async {
    await _api.updateProfile(name: name.trim());
    _account = await _api.me();
    await _save();
    notifyListeners();
  }

  /// Changes the password; the current one is needed.
  Future<void> changePassword(String current, String next) => _api.updateProfile(password: next, currentPassword: current);

  Future<void> signOut() async {
    _api.token = null;
    _account = null;
    _wishlist.unlinkAccount();
    await _store.write(null);
    notifyListeners();
  }

  /// Deletes the account on Volt254, then forgets it and its saved products on this phone.
  Future<void> deleteAccount(String password) async {
    await _api.deleteAccount(password);
    _wishlist.clear();
    await signOut();
  }

  Future<void> _save() => _store.write(jsonEncode({'token': _api.token, ..._account!.toJson()}));
}
