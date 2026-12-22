import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../api/api_client.dart';
import '../state/session.dart';
import '../state/wishlist.dart';
import 'account_screen.dart';
import '../widgets/common.dart';
import '../widgets/product_card.dart';

/// Products the shopper saved, refreshed from the shop so prices stay current.
class WishlistScreen extends StatefulWidget {
  const WishlistScreen({super.key});
  @override
  State<WishlistScreen> createState() => _WishlistScreenState();
}

class _WishlistScreenState extends State<WishlistScreen> {
  @override
  void initState() {
    super.initState();
    _refresh();
  }

  Future<void> _refresh() async {
    final wishlist = context.read<Wishlist>();
    if (wishlist.ids.isEmpty) return;
    try {
      final current = await context.read<ApiClient>().productsByIds(wishlist.ids);
      wishlist.refresh(current);
    } catch (_) {
      // Offline: show the saved copies.
    }
  }

  @override
  Widget build(BuildContext context) {
    final items = context.watch<Wishlist>().items;
    final signedIn = context.watch<Session>().signedIn;
    final grid = items.isEmpty
        ? ListView(children: const [
            SizedBox(
              height: 420,
              child: MessageView(icon: Icons.favorite_border, title: 'Nothing saved yet', body: 'Tap the heart on a product to keep it here.'),
            ),
          ])
        : ProductGrid(products: items, hasMore: false, loadingMore: false, onMore: () {});
    return Scaffold(
      appBar: AppBar(title: const Text('Saved'), actions: [
        IconButton(
          tooltip: signedIn ? 'Your account' : 'Sign in',
          icon: Icon(signedIn ? Icons.account_circle : Icons.account_circle_outlined),
          onPressed: () => openAccount(context),
        ),
      ]),
      body: RefreshIndicator(
        onRefresh: _refresh,
        child: Column(children: [
          if (!signedIn)
            Material(
              color: Theme.of(context).colorScheme.secondaryContainer,
              child: ListTile(
                leading: const Icon(Icons.cloud_outlined),
                title: const Text('Keep your saved products on any phone'),
                subtitle: const Text('Sign in or create a free Volt254 account.'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => openAccount(context),
              ),
            ),
          Expanded(child: grid),
        ]),
      ),
    );
  }
}
