import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../api/api_client.dart';
import '../state/wishlist.dart';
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
    return Scaffold(
      appBar: AppBar(title: const Text('Saved')),
      body: RefreshIndicator(
        onRefresh: _refresh,
        child: items.isEmpty
            ? ListView(children: const [
                SizedBox(
                  height: 480,
                  child: MessageView(icon: Icons.favorite_border, title: 'Nothing saved yet', body: 'Tap the heart on a product to keep it here.'),
                ),
              ])
            : ProductGrid(products: items, hasMore: false, loadingMore: false, onMore: () {}),
      ),
    );
  }
}
