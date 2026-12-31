import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../api/api_client.dart';
import '../models/money.dart';
import '../models/seller.dart';
import '../widgets/common.dart';
import 'shop_details_screen.dart';

/// The seller's sales figures, creators waiting for an answer, and shop details, as on the website's seller dashboard.
class SellerOverviewTab extends StatefulWidget {
  const SellerOverviewTab({super.key, required this.stores, required this.products, required this.onShopsChanged});
  final List<SellerStore> stores;
  final List<SellerProduct> products;
  final VoidCallback onShopsChanged;

  @override
  State<SellerOverviewTab> createState() => _SellerOverviewTabState();
}

class _SellerOverviewTabState extends State<SellerOverviewTab> with AutomaticKeepAliveClientMixin {
  int _days = 30;
  SellerStats? _stats;
  List<CreatorRequest>? _requests;
  String? _error;
  String? _working;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _error = null);
    final api = context.read<ApiClient>();
    try {
      final results = await Future.wait([api.sellerStats(days: _days), api.creatorRequests()]);
      if (!mounted) return;
      setState(() {
        _stats = results[0] as SellerStats;
        _requests = results[1] as List<CreatorRequest>;
      });
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    }
  }

  Future<void> _answer(CreatorRequest r, bool approve) async {
    String? reason;
    if (!approve) {
      final controller = TextEditingController();
      final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text('Decline ${r.creatorName}?'),
          content: TextField(
            key: const Key('declineReason'),
            controller: controller,
            decoration: const InputDecoration(labelText: 'Reason (optional)', hintText: 'The creator sees this'),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Keep')),
            FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Decline')),
          ],
        ),
      );
      if (ok != true) return;
      reason = controller.text.trim().isEmpty ? null : controller.text.trim();
    }
    if (!mounted) return;
    setState(() => _working = r.id);
    try {
      await context.read<ApiClient>().answerCreator(r.id, approve: approve, reason: reason);
      if (!mounted) return;
      setState(() => _requests = _requests?.where((x) => x.id != r.id).toList());
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(approve ? '${r.creatorName} can now promote it' : 'Request declined')));
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
    } finally {
      if (mounted) setState(() => _working = null);
    }
  }

  Future<void> _editShop(SellerStore store) async {
    final saved = await Navigator.of(context).push<bool>(MaterialPageRoute(builder: (_) => ShopDetailsScreen(store: store)));
    if (saved == true) widget.onShopsChanged();
  }

  String _productName(String id) => widget.products.where((p) => p.id == id).firstOrNull?.name ?? 'one of your products';

  @override
  Widget build(BuildContext context) {
    super.build(context);
    if (_error != null && _stats == null) {
      return MessageView(icon: Icons.wifi_off, title: 'Your figures did not load', body: _error, action: 'Try again', onAction: _load);
    }
    final stats = _stats;
    final requests = _requests ?? const <CreatorRequest>[];
    final top = [...widget.products.where((p) => p.orders > 0 || p.clicks > 0)]
      ..sort((a, b) => b.orders != a.orders ? b.orders.compareTo(a.orders) : b.clicks.compareTo(a.clicks));
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text('Sales', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          SegmentedButton<int>(
            showSelectedIcon: false,
            segments: const [
              ButtonSegment(value: 7, label: Text('7 days')),
              ButtonSegment(value: 30, label: Text('30 days')),
              ButtonSegment(value: 90, label: Text('90 days')),
            ],
            selected: {_days},
            onSelectionChanged: (s) {
              setState(() => _days = s.first);
              _load();
            },
          ),
          const SizedBox(height: 12),
          if (stats == null)
            const Padding(
              padding: EdgeInsets.all(24),
              child: Center(child: CircularProgressIndicator()),
            )
          else
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 8,
              crossAxisSpacing: 8,
              childAspectRatio: 2.2,
              children: [
                _Figure(label: 'Sales', value: formatMoney(stats.sales)),
                _Figure(label: 'Orders', value: '${stats.orders}', note: '${stats.fulfilled} fulfilled'),
                _Figure(label: 'Clicks', value: '${stats.clicks}'),
                _Figure(label: 'Paid to creators', value: formatMoney(stats.commissions)),
              ],
            ),
          if (top.isNotEmpty) ...[
            const SizedBox(height: 20),
            Text('Top products', style: Theme.of(context).textTheme.titleMedium),
            for (final p in top.take(5))
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: SizedBox(width: 44, height: 44, child: NetImage(p.thumbnail)),
                ),
                title: Text(p.name, maxLines: 1, overflow: TextOverflow.ellipsis),
                subtitle: Text('${p.orders} ${p.orders == 1 ? 'order' : 'orders'}, ${p.clicks} ${p.clicks == 1 ? 'click' : 'clicks'}'),
              ),
          ],
          const SizedBox(height: 20),
          Text(requests.isEmpty ? 'Creator requests' : 'Creator requests (${requests.length})', style: Theme.of(context).textTheme.titleMedium),
          if (_requests != null && requests.isEmpty)
            const Padding(padding: EdgeInsets.symmetric(vertical: 8), child: Text('No creators are waiting for an answer.')),
          for (final r in requests)
            Card(
              margin: const EdgeInsets.only(top: 8),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(r.creatorName, style: const TextStyle(fontWeight: FontWeight.w600)),
                    Text('Wants to promote ${_productName(r.productId)}'),
                    if (r.instagram != null || r.tiktok != null)
                      Text(
                        [
                          if (r.instagram != null) 'Instagram ${r.instagram}${r.followers != null ? ' (${r.followers} followers)' : ''}',
                          if (r.tiktok != null) 'TikTok ${r.tiktok}',
                        ].join(' · '),
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    if (r.message != null) Padding(padding: const EdgeInsets.only(top: 6), child: Text('"${r.message}"')),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        TextButton(onPressed: _working == r.id ? null : () => _answer(r, false), child: const Text('Decline')),
                        const SizedBox(width: 8),
                        FilledButton(onPressed: _working == r.id ? null : () => _answer(r, true), child: const Text('Approve')),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          const SizedBox(height: 20),
          Text(widget.stores.length == 1 ? 'Shop details' : 'Your shops', style: Theme.of(context).textTheme.titleMedium),
          for (final s in widget.stores)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.storefront_outlined),
              title: Text(s.name),
              subtitle: Text(s.details['is_active'] == false ? 'Closed to buyers' : (asText(s.details['business_location']) ?? 'Open')),
              trailing: const Icon(Icons.edit_outlined),
              onTap: () => _editShop(s),
            ),
        ],
      ),
    );
  }
}

class _Figure extends StatelessWidget {
  const _Figure({required this.label, required this.value, this.note});
  final String label;
  final String value;
  final String? note;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: Theme.of(context).dividerColor),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(label, style: Theme.of(context).textTheme.bodySmall),
        FittedBox(child: Text(value, style: Theme.of(context).textTheme.titleLarge)),
        if (note != null) Text(note!, style: Theme.of(context).textTheme.bodySmall),
      ],
    ),
  );
}
