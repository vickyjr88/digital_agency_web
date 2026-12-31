import 'package:material_ui/material_ui.dart';

import 'screens/creator_shop_screen.dart';
import 'screens/product_screen.dart';
import 'screens/store_screen.dart';
import 'screens/travel_screen.dart';

/// The screen for a volt254.co.ke link that opened the app, such as /shop/p/air-runner?ref=CODE.
/// Null for any other address, which leaves the app where it is.
Route<void>? routeForLink(String? name) {
  if (name == null || name == '/') return null;
  final uri = Uri.tryParse(name);
  if (uri == null) return null;
  final parts = uri.pathSegments.where((p) => p.isNotEmpty).toList();
  Widget? page;
  if (parts.length == 3 && parts[0] == 'shop' && parts[1] == 'p') {
    final ref = uri.queryParameters['ref'];
    page = ProductScreen(slug: parts[2], referral: (ref != null && ref.trim().isNotEmpty) ? ref.trim() : null);
  } else if (parts.length == 3 && parts[0] == 'shop' && parts[1] == 'store') {
    page = StoreScreen(storeKey: parts[2]);
  } else if (parts.length == 3 && parts[0] == 'shop' && parts[1] == 'i') {
    page = CreatorShopScreen(creatorId: parts[2]);
  } else if (parts.length == 1 && parts[0] == 'car-hire') {
    page = const TravelScreen();
  } else if (parts.length == 1 && parts[0] == 'stays') {
    page = const TravelScreen(initialTab: 1);
  }
  if (page == null) return null;
  final screen = page;
  return MaterialPageRoute<void>(settings: RouteSettings(name: name), builder: (_) => screen);
}
