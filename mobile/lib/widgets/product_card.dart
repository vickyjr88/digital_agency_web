import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/money.dart';
import '../models/product.dart';
import '../screens/product_screen.dart';
import '../state/wishlist.dart';
import 'common.dart';

/// The price line: the price, the old price struck through, or "Price on request".
class PriceText extends StatelessWidget {
  const PriceText(this.product, {super.key, this.large = false, this.price});

  final Product product;
  final bool large;

  /// The price of the picked option, when it differs from the product's.
  final double? price;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final style = (large ? theme.textTheme.headlineSmall : theme.textTheme.titleSmall)?.copyWith(fontWeight: FontWeight.w800);
    if (!product.hasPrice) {
      return Text('Price on request', style: style?.copyWith(color: theme.colorScheme.primary, fontSize: large ? 20 : 13));
    }
    final shown = price ?? product.price!;
    return Wrap(crossAxisAlignment: WrapCrossAlignment.end, spacing: 6, children: [
      Text(formatMoney(shown, product.currency), style: style),
      if (product.onSale && price == null)
        Text(
          formatMoney(product.compareAtPrice!, product.currency),
          style: (large ? theme.textTheme.bodyLarge : theme.textTheme.bodySmall)?.copyWith(
            decoration: TextDecoration.lineThrough,
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
    ]);
  }
}

class ProductCard extends StatelessWidget {
  const ProductCard(this.product, {super.key, this.referral});
  final Product product;

  /// A creator's code, when the card is on their shop page, so the sale credits them.
  final String? referral;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final saved = context.select<Wishlist, bool>((w) => w.contains(product.id));
    return Card(
      clipBehavior: Clip.antiAlias,
      margin: EdgeInsets.zero,
      child: InkWell(
        onTap: () => ProductScreen.open(context, product, referral: referral),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          AspectRatio(
            aspectRatio: 1,
            child: Stack(fit: StackFit.expand, children: [
              NetImage(product.thumbnail),
              if (!product.inStock)
                Positioned(left: 8, top: 8, child: _Badge('Out of stock', theme.colorScheme.errorContainer, theme.colorScheme.onErrorContainer)),
              if (product.onSale && product.inStock)
                const Positioned(left: 8, top: 8, child: _Badge('Sale', Color(0xFFE6FF2B), Color(0xFF0B0D12))),
              Positioned(
                right: 4,
                top: 4,
                child: IconButton.filledTonal(
                  tooltip: saved ? 'Remove from saved' : 'Save',
                  visualDensity: VisualDensity.compact,
                  icon: Icon(saved ? Icons.favorite : Icons.favorite_border, size: 20, color: saved ? Colors.redAccent : null),
                  onPressed: () => context.read<Wishlist>().toggle(product),
                ),
              ),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(product.name, maxLines: 2, overflow: TextOverflow.ellipsis, style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600)),
              if (product.storeName != null)
                Text(product.storeName!, maxLines: 1, overflow: TextOverflow.ellipsis, style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
              const SizedBox(height: 4),
              PriceText(product),
            ]),
          ),
        ]),
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge(this.text, this.background, this.foreground);
  final String text;
  final Color background;
  final Color foreground;

  @override
  Widget build(BuildContext context) => DecoratedBox(
        decoration: BoxDecoration(color: background, borderRadius: BorderRadius.circular(6)),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          child: Text(text, style: TextStyle(color: foreground, fontWeight: FontWeight.w700, fontSize: 11)),
        ),
      );
}

/// A two-column grid of products that asks for more when the shopper nears the end.
class ProductGrid extends StatelessWidget {
  const ProductGrid({super.key, required this.products, required this.hasMore, required this.loadingMore, required this.onMore, this.header = const []});

  final List<Product> products;
  final bool hasMore;
  final bool loadingMore;
  final VoidCallback onMore;
  final List<Widget> header;

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final columns = width > 900 ? 4 : width > 600 ? 3 : 2;
    return NotificationListener<ScrollNotification>(
      onNotification: (n) {
        if (hasMore && !loadingMore && n.metrics.extentAfter < 600) onMore();
        return false;
      },
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          ...header,
          SliverPadding(
            padding: const EdgeInsets.all(12),
            sliver: SliverGrid(
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: columns,
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                childAspectRatio: 0.62,
              ),
              delegate: SliverChildBuilderDelegate((context, i) => ProductCard(products[i]), childCount: products.length),
            ),
          ),
          if (loadingMore)
            const SliverToBoxAdapter(child: Padding(padding: EdgeInsets.all(24), child: Center(child: CircularProgressIndicator()))),
          const SliverToBoxAdapter(child: SizedBox(height: 24)),
        ],
      ),
    );
  }
}
