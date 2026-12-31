import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// Creators' referral codes (?ref=) from links that opened the app, kept per product for 30 days,
/// so a later order of that product still credits the creator, as on the website.
class Referrals {
  static const _key = 'volt254.referrals';
  static const keepFor = Duration(days: 30);

  final Map<String, (String, DateTime)> _codes = {};

  Future<void> load() async {
    try {
      final raw = (await SharedPreferences.getInstance()).getString(_key);
      if (raw == null) return;
      final now = DateTime.now();
      (jsonDecode(raw) as Map<String, dynamic>).forEach((slug, value) {
        final when = DateTime.tryParse((value as Map)['at']?.toString() ?? '');
        final code = value['code']?.toString();
        if (code != null && when != null && now.difference(when) < keepFor) _codes[slug] = (code, when);
      });
    } catch (_) {
      // Unreadable: start again.
    }
  }

  /// The code that sent the shopper to this product, if it's still fresh.
  String? forProduct(String slug) {
    final found = _codes[slug];
    if (found == null || DateTime.now().difference(found.$2) >= keepFor) return null;
    return found.$1;
  }

  Future<void> remember(String slug, String code) async {
    final clean = code.trim();
    if (clean.isEmpty || clean.length > 50) return;
    _codes[slug] = (clean, DateTime.now());
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_key, jsonEncode({for (final e in _codes.entries) e.key: {'code': e.value.$1, 'at': e.value.$2.toIso8601String()}}));
    } catch (_) {
      // Kept for this visit only.
    }
  }
}
