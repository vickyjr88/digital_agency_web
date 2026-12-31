import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'api/api_client.dart';
import 'config.dart';
import 'screens/cart_screen.dart';
import 'screens/shop_screen.dart';
import 'screens/stores_screen.dart';
import 'screens/travel_screen.dart';
import 'screens/wishlist_screen.dart';
import 'state/cart.dart';
import 'state/session.dart';
import 'state/wishlist.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final api = ApiClient();
  final cart = Cart();
  final wishlist = Wishlist();
  await Future.wait([cart.load(), wishlist.load()]);
  final session = Session(api, wishlist, cart: cart);
  await session.load();
  runApp(VoltApp(api: api, cart: cart, wishlist: wishlist, session: session));
}

ThemeData voltTheme() {
  final scheme = ColorScheme.fromSeed(seedColor: VoltColors.ink, primary: VoltColors.ink, secondary: VoltColors.volt);
  return ThemeData(
    colorScheme: scheme,
    useMaterial3: true,
    appBarTheme: const AppBarTheme(backgroundColor: VoltColors.ink, foregroundColor: Colors.white),
    tabBarTheme: const TabBarThemeData(labelColor: VoltColors.volt, unselectedLabelColor: Colors.white70, indicatorColor: VoltColors.volt),
    navigationBarTheme: NavigationBarThemeData(indicatorColor: VoltColors.volt.withValues(alpha: 0.85)),
    chipTheme: ChipThemeData(selectedColor: VoltColors.volt, checkmarkColor: VoltColors.ink),
  );
}

class VoltApp extends StatelessWidget {
  const VoltApp({super.key, required this.api, required this.cart, required this.wishlist, required this.session});

  final ApiClient api;
  final Cart cart;
  final Wishlist wishlist;
  final Session session;

  @override
  Widget build(BuildContext context) => MultiProvider(
        providers: [
          Provider.value(value: api),
          ChangeNotifierProvider.value(value: cart),
          ChangeNotifierProvider.value(value: wishlist),
          ChangeNotifierProvider.value(value: session),
        ],
        child: MaterialApp(
          title: storeName,
          debugShowCheckedModeBanner: false,
          theme: voltTheme(),
          home: const HomeShell(),
        ),
      );
}

/// The five sections, each keeping its place when the shopper switches.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});
  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _tab = 0;
  final _visited = <int>{0};

  static const _pages = <Widget>[ShopScreen(), StoresScreen(), TravelScreen(), WishlistScreen(), CartScreen()];

  @override
  Widget build(BuildContext context) {
    final count = context.select<Cart, int>((c) => c.count);
    return Scaffold(
      body: IndexedStack(
        index: _tab,
        // A section loads the first time it is opened, not at start-up.
        children: [for (var i = 0; i < _pages.length; i++) _visited.contains(i) ? _pages[i] : const SizedBox.shrink()],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (i) => setState(() {
          _tab = i;
          _visited.add(i);
        }),
        destinations: [
          const NavigationDestination(icon: Icon(Icons.storefront_outlined), selectedIcon: Icon(Icons.storefront), label: 'Shop'),
          const NavigationDestination(icon: Icon(Icons.store_mall_directory_outlined), selectedIcon: Icon(Icons.store_mall_directory), label: 'Stores'),
          const NavigationDestination(icon: Icon(Icons.flight_takeoff_outlined), selectedIcon: Icon(Icons.flight_takeoff), label: 'Travel'),
          const NavigationDestination(icon: Icon(Icons.favorite_border), selectedIcon: Icon(Icons.favorite), label: 'Saved'),
          NavigationDestination(
            icon: Badge(isLabelVisible: count > 0, label: Text('$count'), child: const Icon(Icons.shopping_cart_outlined)),
            selectedIcon: Badge(isLabelVisible: count > 0, label: Text('$count'), child: const Icon(Icons.shopping_cart)),
            label: 'Cart',
          ),
        ],
      ),
    );
  }
}
