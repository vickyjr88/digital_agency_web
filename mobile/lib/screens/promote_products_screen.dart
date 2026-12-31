import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../api/api_client.dart';
import '../models/product.dart';
import '../models/seller.dart';
import '../widgets/common.dart';
import '../widgets/product_card.dart';

/// Products a creator can ask to promote, as on the website's product marketplace.
class PromoteProductsScreen extends StatefulWidget {
  const PromoteProductsScreen({super.key});
  @override
  State<PromoteProductsScreen> createState() => _PromoteProductsScreenState();
}

class _PromoteProductsScreenState extends State<PromoteProductsScreen> {
  final _products = <Product>[];
  Map<String, String> _status = const {}; // product id: promoting, pending or rejected
  int _page = 1;
  int _total = 0;
  bool _loading = false;
  String _search = '';
  String? _error;
  final _asking = <String>{};

  @override
  void initState() {
    super.initState();
    _load(reset: true);
  }

  Future<void> _load({bool reset = false}) async {
    if (_loading) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    final api = context.read<ApiClient>();
    try {
      final page = reset ? 1 : _page + 1;
      final results = await Future.wait([
        api.products(search: _search, page: page),
        if (reset) api.promoteRequests(),
        if (reset) api.creatorLinks(),
      ]);
      if (!mounted) return;
      final got = results[0] as ProductPage;
      setState(() {
        if (reset) {
          _products.clear();
          final requests = results[1] as Map<String, String>;
          final links = results[2] as List<CreatorLink>;
          _status = {...requests, for (final l in links) l.productId: 'promoting'};
        }
        _products.addAll(got.items);
        _total = got.total;
        _page = page;
      });
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _ask(Product p) async {
    setState(() => _asking.add(p.id));
    try {
      final answer = await context.read<ApiClient>().askToPromote(p.id);
      if (!mounted) return;
      setState(() => _status = {..._status, p.id: answer == 'approved' ? 'promoting' : answer});
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(answer == 'approved' ? 'You can promote ${p.name} now. Your link is in Promote and earn.' : 'Asked the seller of ${p.name}')));
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
    } finally {
      if (mounted) setState(() => _asking.remove(p.id));
    }
  }

  Widget _action(Product p) {
    switch (_status[p.id]) {
      case 'promoting':
      case 'approved':
        return const Chip(label: Text('Promoting'));
      case 'pending':
        return const Chip(label: Text('Asked'));
      case 'rejected':
        return const Chip(label: Text('Declined'));
    }
    return FilledButton.tonal(onPressed: _asking.contains(p.id) ? null : () => _ask(p), child: const Text('Ask'));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Products to promote')),
      body: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
          child: TextField(
            key: const Key('promoteSearch'),
            textInputAction: TextInputAction.search,
            decoration: const InputDecoration(hintText: 'Search products', prefixIcon: Icon(Icons.search), border: OutlineInputBorder(), isDense: true),
            onSubmitted: (v) {
              _search = v;
              _load(reset: true);
            },
          ),
        ),
        if (_loading && _products.isEmpty) const Expanded(child: Center(child: CircularProgressIndicator())),
        if (_error != null && _products.isEmpty)
          Expanded(child: MessageView(icon: Icons.wifi_off, title: 'Products did not load', body: _error, action: 'Try again', onAction: () => _load(reset: true))),
        if (_products.isNotEmpty || (!_loading && _error == null))
          Expanded(
            child: ListView.builder(
              itemCount: _products.length + 1,
              itemBuilder: (_, i) {
                if (i == _products.length) {
                  if (_products.isEmpty) return const Padding(padding: EdgeInsets.only(top: 48), child: MessageView(icon: Icons.search_off, title: 'Nothing matches'));
                  if (_products.length >= _total) return const SizedBox(height: 24);
                  return Padding(
                    padding: const EdgeInsets.all(16),
                    child: OutlinedButton(onPressed: _loading ? null : () => _load(), child: const Text('Show more')),
                  );
                }
                final p = _products[i];
                return ListTile(
                  leading: ClipRRect(borderRadius: BorderRadius.circular(8), child: SizedBox(width: 48, height: 48, child: NetImage(p.thumbnail))),
                  title: Text(p.name, maxLines: 2, overflow: TextOverflow.ellipsis),
                  subtitle: Row(children: [Flexible(child: PriceText(p)), if (p.storeName != null) Flexible(child: Text('  ·  ${p.storeName}', overflow: TextOverflow.ellipsis))]),
                  trailing: _action(p),
                );
              },
            ),
          ),
      ]),
    );
  }
}
