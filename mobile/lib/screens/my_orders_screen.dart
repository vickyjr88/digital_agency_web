import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../api/api_client.dart';
import '../config.dart';
import '../models/money.dart';
import '../models/order.dart';
import '../state/session.dart';
import '../widgets/common.dart';
import 'account_screen.dart';
import 'product_screen.dart';

void openMyOrders(BuildContext context) =>
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const MyOrdersScreen()));

/// What the signed-in shopper ordered, on WhatsApp or paid online, as on the website's My orders page.
class MyOrdersScreen extends StatefulWidget {
  const MyOrdersScreen({super.key});
  @override
  State<MyOrdersScreen> createState() => _MyOrdersScreenState();
}

class _MyOrdersScreenState extends State<MyOrdersScreen> {
  List<MyOrder>? _orders;
  String? _error;
  bool? _wasSignedIn;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final signedIn = context.watch<Session>().signedIn;
    if (signedIn != _wasSignedIn) {
      _wasSignedIn = signedIn;
      if (signedIn) _load();
    }
  }

  Future<void> _load() async {
    setState(() => _error = null);
    try {
      final orders = await context.read<ApiClient>().myOrders();
      if (mounted) setState(() => _orders = orders);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    }
  }

  @override
  Widget build(BuildContext context) {
    final signedIn = context.watch<Session>().signedIn;
    return Scaffold(appBar: AppBar(title: const Text('My orders')), body: _body(signedIn));
  }

  Widget _body(bool signedIn) {
    if (!signedIn) {
      return MessageView(
        icon: Icons.receipt_long_outlined,
        title: 'Sign in to see your orders',
        body: 'Orders you send while signed in, and orders sent from this phone before, show here.',
        action: 'Sign in',
        onAction: () => openAccount(context),
      );
    }
    if (_error != null) return MessageView(icon: Icons.wifi_off, title: 'Your orders did not load', body: _error, action: 'Try again', onAction: _load);
    final orders = _orders;
    if (orders == null) return const Center(child: CircularProgressIndicator());
    if (orders.isEmpty) {
      return const MessageView(
        icon: Icons.receipt_long_outlined,
        title: 'No orders yet',
        body: 'Orders you send on WhatsApp or pay for online show here.',
      );
    }
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView.builder(
        padding: const EdgeInsets.symmetric(vertical: 8),
        itemCount: orders.length,
        itemBuilder: (context, i) => _OrderCard(order: orders[i]),
      ),
    );
  }
}

class _OrderCard extends StatelessWidget {
  const _OrderCard({required this.order});
  final MyOrder order;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final o = order;
    final date = o.createdAt == null ? null : '${o.createdAt!.day}/${o.createdAt!.month}/${o.createdAt!.year}';
    final chat = whatsappLink(o.storeWhatsapp, 'Hi ${o.storeName}, about my $storeName order ${o.reference}.');
    final cancelled = o.status == 'cancelled';
    return Card(
      margin: const EdgeInsets.fromLTRB(12, 6, 12, 6),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(child: Text(o.storeName, style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700))),
            Text(o.statusLabel,
                style: theme.textTheme.labelLarge?.copyWith(
                    color: cancelled ? theme.colorScheme.error : (o.status == 'fulfilled' ? Colors.green.shade700 : theme.colorScheme.primary))),
          ]),
          Text(['Order ${o.reference}', ?date].join(' · '), style: theme.textTheme.bodySmall),
          const SizedBox(height: 8),
          for (final item in o.items)
            ListTile(
              contentPadding: EdgeInsets.zero,
              dense: true,
              leading: ClipRRect(borderRadius: BorderRadius.circular(6), child: SizedBox(width: 44, height: 44, child: NetImage(item.thumbnail))),
              title: Text(item.quantity > 1 ? '${item.name} × ${item.quantity}' : item.name, maxLines: 2, overflow: TextOverflow.ellipsis),
              trailing: Text(item.total == null ? 'Price to confirm' : formatMoney(item.total!, o.currency)),
              onTap: item.slug == null ? null : () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => ProductScreen(slug: item.slug!))),
            ),
          const Divider(height: 16),
          Row(children: [
            Expanded(
              child: Text(o.toBeConfirmed ? 'Total so far: ${formatMoney(o.total, o.currency)}' : 'Total: ${formatMoney(o.total, o.currency)}',
                  style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600)),
            ),
            if (chat != null && !cancelled)
              TextButton.icon(
                onPressed: () => openExternal(context, chat),
                icon: const Icon(Icons.chat_outlined, color: VoltColors.whatsapp, size: 18),
                label: const Text('Ask the store'),
              ),
          ]),
          if (o.toBeConfirmed && !cancelled)
            Text('The store confirms the price of some items on WhatsApp.', style: theme.textTheme.bodySmall),
        ]),
      ),
    );
  }
}
