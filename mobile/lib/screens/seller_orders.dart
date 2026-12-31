import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../api/api_client.dart';
import '../config.dart';
import '../models/money.dart';
import '../models/seller.dart';
import '../widgets/common.dart';

/// Orders for the seller's products, to contact, price, fulfil or cancel, as on the website's Orders page.
class SellerOrdersTab extends StatefulWidget {
  const SellerOrdersTab({super.key});

  @override
  State<SellerOrdersTab> createState() => _SellerOrdersTabState();
}

class _SellerOrdersTabState extends State<SellerOrdersTab> with AutomaticKeepAliveClientMixin {
  List<SellerOrder>? _orders;
  String? _error;
  String? _filter; // null: open orders
  String? _working; // the order being changed

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _error = null);
    try {
      final orders = await context.read<ApiClient>().sellerOrders();
      if (mounted) setState(() => _orders = orders);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    }
  }

  List<SellerOrder> get _shown {
    final all = _orders ?? const <SellerOrder>[];
    if (_filter == null) return all.where((o) => o.open).toList();
    if (_filter == 'all') return all;
    return all.where((o) => o.status == _filter).toList();
  }

  int _count(String status) => (_orders ?? const <SellerOrder>[]).where((o) => o.status == status).length;

  Future<void> _change(SellerOrder order, String status) async {
    String? reason;
    if (status == 'fulfilled' || status == 'cancelled') {
      final answer = await showDialog<String>(context: context, builder: (_) => _ConfirmDialog(order: order, status: status));
      if (answer == null) return;
      reason = answer.isEmpty ? null : answer;
    }
    if (!mounted) return;
    setState(() => _working = order.id);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await context.read<ApiClient>().setOrderStatus(order.id, status, reason: status == 'cancelled' ? reason : null);
      messenger.showSnackBar(SnackBar(persist: false, content: Text('Order ${order.number} is ${orderStatusLabels[status]!.toLowerCase()}.')));
      await _load();
    } catch (e) {
      messenger.showSnackBar(SnackBar(persist: false, content: Text(e.toString())));
    } finally {
      if (mounted) setState(() => _working = null);
    }
  }

  Future<void> _price(SellerOrder order) async {
    final price = await showDialog<double>(context: context, builder: (_) => _PriceDialog(order: order));
    if (price == null || !mounted) return;
    setState(() => _working = order.id);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await context.read<ApiClient>().setOrderPrice(order.id, price);
      messenger.showSnackBar(SnackBar(persist: false, content: Text('Price saved for order ${order.number}.')));
      await _load();
    } catch (e) {
      messenger.showSnackBar(SnackBar(persist: false, content: Text(e.toString())));
    } finally {
      if (mounted) setState(() => _working = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    if (_error != null && _orders == null) {
      return MessageView(icon: Icons.wifi_off, title: 'Your orders did not load', body: _error, action: 'Try again', onAction: _load);
    }
    if (_orders == null) return const Center(child: CircularProgressIndicator());
    final open = _orders!.where((o) => o.open).length;
    final filters = <(String?, String)>[
      (null, 'Open ($open)'),
      ('pending', 'New (${_count('pending')})'),
      ('contacted', 'Contacted (${_count('contacted')})'),
      ('in_progress', 'In progress (${_count('in_progress')})'),
      ('fulfilled', 'Fulfilled (${_count('fulfilled')})'),
      ('cancelled', 'Cancelled (${_count('cancelled')})'),
      ('all', 'All (${_orders!.length})'),
    ];
    final shown = _shown;
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(padding: const EdgeInsets.only(bottom: 96), children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 6),
          child: Row(children: [
            for (final (value, label) in filters)
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(label: Text(label), selected: _filter == value, onSelected: (_) => setState(() => _filter = value)),
              ),
          ]),
        ),
        if (shown.isEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 80),
            child: MessageView(
              icon: Icons.receipt_long_outlined,
              title: _orders!.isEmpty ? 'No orders yet' : 'Nothing here',
              body: _orders!.isEmpty ? 'Orders from WhatsApp and online payments show here.' : null,
            ),
          ),
        for (final order in shown)
          _OrderCard(order: order, busy: _working == order.id, onStatus: (s) => _change(order, s), onPrice: () => _price(order)),
      ]),
    );
  }
}

class _OrderCard extends StatelessWidget {
  const _OrderCard({required this.order, required this.busy, required this.onStatus, required this.onPrice});
  final SellerOrder order;
  final bool busy;
  final void Function(String) onStatus;
  final VoidCallback onPrice;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final o = order;
    final when = o.createdAt == null ? '' : '${o.createdAt!.day}/${o.createdAt!.month}/${o.createdAt!.year}';
    final chat = whatsappLink(o.customerPhone, 'Hi ${o.customerName}, about your $storeName order ${o.number}${o.productName == null ? '' : ' (${o.productName})'}.');
    final statusColor = switch (o.status) {
      'pending' => Colors.orange.shade800,
      'fulfilled' => Colors.green.shade700,
      'cancelled' => theme.colorScheme.error,
      _ => theme.colorScheme.primary,
    };
    return Card(
      margin: const EdgeInsets.fromLTRB(12, 6, 12, 6),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(child: Text(o.productName ?? 'Order ${o.number}', style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700))),
            Text(o.statusLabel, style: theme.textTheme.labelLarge?.copyWith(color: statusColor)),
          ]),
          const SizedBox(height: 4),
          Text(
            [
              'Order ${o.number}',
              'Qty ${o.quantity}',
              o.needsPrice ? 'Price to confirm' : formatMoney(o.total, o.currency),
              if (o.isWhatsApp) 'WhatsApp' else 'Paid online',
              if (when.isNotEmpty) when,
            ].join(' · '),
            style: theme.textTheme.bodySmall,
          ),
          const SizedBox(height: 8),
          Text(o.customerName, style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600)),
          if (o.customerPhone.isNotEmpty) Text(o.customerPhone, style: theme.textTheme.bodySmall),
          if (o.customerEmail != null) Text(o.customerEmail!, style: theme.textTheme.bodySmall),
          if (o.notes != null) ...[
            const SizedBox(height: 4),
            Text('Note: ${o.notes}', style: theme.textTheme.bodySmall?.copyWith(fontStyle: FontStyle.italic)),
          ],
          const SizedBox(height: 8),
          Wrap(spacing: 8, runSpacing: 4, children: [
            if (chat != null)
              OutlinedButton.icon(
                onPressed: () => openExternal(context, chat),
                icon: const Icon(Icons.chat_outlined, color: VoltColors.whatsapp, size: 18),
                label: const Text('WhatsApp'),
              ),
            if (o.customerPhone.isNotEmpty)
              OutlinedButton.icon(
                onPressed: () => openExternal(context, 'tel:${o.customerPhone.replaceAll(RegExp(r'[^\d+]'), '')}'),
                icon: const Icon(Icons.call_outlined, size: 18),
                label: const Text('Call'),
              ),
            if (o.canSetPrice)
              OutlinedButton(onPressed: busy ? null : onPrice, child: Text(o.needsPrice ? 'Set price' : 'Change price')),
          ]),
          if (o.open) ...[
            const Divider(height: 20),
            Wrap(spacing: 8, runSpacing: 4, children: [
              if (o.status == 'pending') FilledButton.tonal(onPressed: busy ? null : () => onStatus('contacted'), child: const Text('Mark contacted')),
              if (o.status == 'pending' || o.status == 'contacted')
                FilledButton.tonal(onPressed: busy ? null : () => onStatus('in_progress'), child: const Text('Mark in progress')),
              FilledButton(onPressed: busy || o.needsPrice ? null : () => onStatus('fulfilled'), child: const Text('Mark fulfilled')),
              TextButton(onPressed: busy ? null : () => onStatus('cancelled'), child: const Text('Cancel order')),
            ]),
            if (o.needsPrice) Text('Set the agreed price before marking it fulfilled.', style: theme.textTheme.bodySmall),
          ],
        ]),
      ),
    );
  }
}

/// Confirms fulfilling (which pays any creator's commission) or cancelling, with an optional reason.
class _ConfirmDialog extends StatefulWidget {
  const _ConfirmDialog({required this.order, required this.status});
  final SellerOrder order;
  final String status;
  @override
  State<_ConfirmDialog> createState() => _ConfirmDialogState();
}

class _ConfirmDialogState extends State<_ConfirmDialog> {
  final _reason = TextEditingController();

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cancel = widget.status == 'cancelled';
    return AlertDialog(
      title: Text(cancel ? 'Cancel order ${widget.order.number}?' : 'Mark order ${widget.order.number} fulfilled?'),
      content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(cancel
            ? 'The order closes. Let the shopper know on WhatsApp or by phone.'
            : 'Do this once the shopper has their order. Any creator who sent the shopper is paid their commission straight away.'),
        if (cancel) ...[
          const SizedBox(height: 12),
          TextField(controller: _reason, decoration: const InputDecoration(labelText: 'Reason (optional)', border: OutlineInputBorder())),
        ],
      ]),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(cancel ? 'Keep order' : 'Not yet')),
        FilledButton(onPressed: () => Navigator.of(context).pop(_reason.text.trim()), child: Text(cancel ? 'Cancel order' : 'Mark fulfilled')),
      ],
    );
  }
}

class _PriceDialog extends StatefulWidget {
  const _PriceDialog({required this.order});
  final SellerOrder order;
  @override
  State<_PriceDialog> createState() => _PriceDialogState();
}

class _PriceDialogState extends State<_PriceDialog> {
  late final _price = TextEditingController(
      text: widget.order.needsPrice ? '' : (widget.order.total / widget.order.quantity).toStringAsFixed(0));
  String? _error;

  @override
  void dispose() {
    _price.dispose();
    super.dispose();
  }

  void _save() {
    final value = double.tryParse(_price.text.replaceAll(RegExp(r'[,\s]'), ''));
    if (value == null || value <= 0) {
      setState(() => _error = 'Enter a price above 0.');
      return;
    }
    Navigator.of(context).pop(value);
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: const Text('Agreed price'),
        content: TextField(
          key: const Key('orderPrice'),
          controller: _price,
          autofocus: true,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[\d.,]'))],
          decoration: InputDecoration(
            labelText: 'Price for one item',
            prefixText: 'KES ',
            helperText: 'Quantity ${widget.order.quantity}',
            errorText: _error,
            border: const OutlineInputBorder(),
          ),
          onSubmitted: (_) => _save(),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Back')),
          FilledButton(onPressed: _save, child: const Text('Save price')),
        ],
      );
}
