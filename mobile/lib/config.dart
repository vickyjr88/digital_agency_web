import 'package:material_ui/material_ui.dart';

/// Where the app reads the shop from. The web shop at volt254.co.ke uses the same API.
/// Override for testing with: flutter run --dart-define=VOLT_API=https://example.com/api
const String apiBase = String.fromEnvironment(
  'VOLT_API',
  defaultValue: 'https://dexter-api.vitaldigitalmedia.net/api',
);

/// The public web shop, used for links that people share.
const String siteOrigin = 'https://volt254.co.ke';

const String storeName = 'Volt254';

/// How many products a page of the shop loads at a time.
const int pageSize = 24;

class VoltColors {
  static const volt = Color(0xFFE6FF2B);
  static const ink = Color(0xFF0B0D12);
  static const whatsapp = Color(0xFF25D366);
}

/// The privacy policy, which has a section on this app.
const String privacyLink = '$siteOrigin/privacy';

/// The terms of service.
const String termsLink = '$siteOrigin/terms';

/// How to ask for orders, details or an account to be deleted.
const String deleteDataLink = '$siteOrigin/delete-data';

String productLink(String slug) => '$siteOrigin/shop/p/${Uri.encodeComponent(slug)}';
String storeLink(String key) => '$siteOrigin/shop/store/${Uri.encodeComponent(key)}';
