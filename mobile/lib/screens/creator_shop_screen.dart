import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

import '../api/api_client.dart';
import '../config.dart';
import '../models/creator.dart';
import '../widgets/common.dart';
import '../widgets/product_card.dart';

String creatorShopLink(String id) => '$siteOrigin/shop/i/${Uri.encodeComponent(id)}';

/// A creator's picks, as on the website's /shop/i/ page. Each product carries the creator's code.
class CreatorShopScreen extends StatefulWidget {
  const CreatorShopScreen({super.key, required this.creatorId});
  final String creatorId;

  @override
  State<CreatorShopScreen> createState() => _CreatorShopScreenState();
}

class _CreatorShopScreenState extends State<CreatorShopScreen> {
  CreatorShop? _shop;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _error = null);
    try {
      final shop = await context.read<ApiClient>().creatorShop(widget.creatorId);
      if (mounted) setState(() => _shop = shop);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    }
  }

  @override
  Widget build(BuildContext context) {
    final shop = _shop;
    return Scaffold(
      appBar: AppBar(
        title: Text(shop?.name ?? ''),
        actions: [
          if (shop != null)
            IconButton(
              tooltip: 'Share',
              icon: const Icon(Icons.share_outlined),
              onPressed: () => SharePlus.instance.share(ShareParams(text: '${shop.name}\'s picks on $storeName\n${creatorShopLink(shop.id)}')),
            ),
        ],
      ),
      body: _error != null
          ? MessageView(icon: Icons.error_outline, title: 'This page did not load', body: _error, action: 'Try again', onAction: _load)
          : shop == null
              ? const Center(child: CircularProgressIndicator())
              : _body(shop),
    );
  }

  Widget _body(CreatorShop shop) {
    final theme = Theme.of(context);
    final width = MediaQuery.sizeOf(context).width;
    final columns = width > 900 ? 4 : width > 600 ? 3 : 2;
    final handles = [
      if (shop.instagram != null) 'Instagram ${shop.instagram}',
      if (shop.tiktok != null) 'TikTok ${shop.tiktok}',
    ];
    return RefreshIndicator(
      onRefresh: _load,
      child: CustomScrollView(slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              CircleAvatar(radius: 32, child: ClipOval(child: SizedBox(width: 64, height: 64, child: NetImage(shop.photo)))),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(shop.name, style: theme.textTheme.titleLarge),
                  if (handles.isNotEmpty) Text(handles.join(' · '), style: theme.textTheme.bodySmall),
                  if (shop.bio != null) Padding(padding: const EdgeInsets.only(top: 6), child: Text(shop.bio!)),
                ]),
              ),
            ]),
          ),
        ),
        if (shop.products.isEmpty)
          const SliverToBoxAdapter(
            child: Padding(padding: EdgeInsets.only(top: 48), child: MessageView(icon: Icons.inventory_2_outlined, title: 'No picks yet')),
          )
        else
          SliverPadding(
            padding: const EdgeInsets.all(12),
            sliver: SliverGrid(
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: columns, mainAxisSpacing: 12, crossAxisSpacing: 12, childAspectRatio: 0.62),
              delegate: SliverChildBuilderDelegate(
                (_, i) => ProductCard(shop.products[i].product, referral: shop.products[i].code),
                childCount: shop.products.length,
              ),
            ),
          ),
      ]),
    );
  }
}
