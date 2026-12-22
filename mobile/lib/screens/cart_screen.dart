import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/money.dart';
import '../state/cart.dart';
import '../widgets/common.dart';
import 'checkout_screen.dart';
import 'product_screen.dart';

/// The cart: change quantities, then send the order to the stores on WhatsApp.
class CartScreen extends StatelessWidget {
  const CartScreen({super.key, this.standalone = false});

  /// True when opened on top of another page, so it gets a back button.
  final bool standalone;

  static Future<void> open(BuildContext context) =>
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => const CartScreen(standalone: true)));

  @override
  Widget build(BuildContext context) {
    final cart = context.watch<Cart>();
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Your cart'), automaticallyImplyLeading: standalone),
      body: cart.isEmpty
          ? const MessageView(
              icon: Icons.shopping_cart_outlined,
              title: 'Your cart is empty',
              body: 'Add products from the shop, then order them on WhatsApp.',
            )
          : ListView.separated(
              padding: const EdgeInsets.symmetric(vertical: 8),
              itemCount: cart.lines.length,
              separatorBuilder: (_, _) => const Divider(height: 1),
              itemBuilder: (context, i) => _LineTile(line: cart.lines[i]),
            ),
      bottomNavigationBar: cart.isEmpty
          ? null
          : SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Row(children: [
                    Text('Total', style: theme.textTheme.titleMedium),
                    const Spacer(),
                    Text(formatMoney(cart.total, cart.currency), style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
                  ]),
                  if (cart.unpriced > 0)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(
                        cart.unpriced == 1
                            ? 'One item has no price yet. The store confirms it on WhatsApp.'
                            : '${cart.unpriced} items have no price yet. The stores confirm them on WhatsApp.',
                        style: theme.textTheme.bodySmall,
                      ),
                    ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: () => CheckoutScreen.open(context),
                      icon: const Icon(Icons.chat),
                      label: const Text('Order on WhatsApp'),
                    ),
                  ),
                ]),
              ),
            ),
    );
  }
}

class _LineTile extends StatelessWidget {
  const _LineTile({required this.line});
  final CartLine line;

  @override
  Widget build(BuildContext context) {
    final cart = context.read<Cart>();
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        InkWell(
          onTap: () => ProductScreen.open(context, line.product),
          child: ClipRRect(borderRadius: BorderRadius.circular(8), child: SizedBox(width: 72, height: 72, child: NetImage(line.product.thumbnail))),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(line.label, maxLines: 2, overflow: TextOverflow.ellipsis, style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600)),
            if (line.product.storeName != null) Text(line.product.storeName!, style: theme.textTheme.bodySmall),
            const SizedBox(height: 4),
            Text(
              line.total == null ? 'Price on request' : formatMoney(line.total!, line.product.currency),
              style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
            ),
          ]),
        ),
        Column(children: [
          Row(mainAxisSize: MainAxisSize.min, children: [
            IconButton(
              tooltip: 'One less',
              icon: Icon(line.quantity == 1 ? Icons.delete_outline : Icons.remove),
              onPressed: () => cart.setQuantity(line, line.quantity - 1),
            ),
            Text('${line.quantity}', style: theme.textTheme.titleMedium),
            IconButton(
              tooltip: 'One more',
              icon: const Icon(Icons.add),
              onPressed: line.quantity >= CartLine.maxQuantity ? null : () => cart.setQuantity(line, line.quantity + 1),
            ),
          ]),
        ]),
      ]),
    );
  }
}
