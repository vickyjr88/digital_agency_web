import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

import '../api/api_client.dart';
import '../config.dart';
import '../models/product.dart';
import '../models/store.dart';
import '../state/paged.dart';
import '../widgets/common.dart';
import '../widgets/product_card.dart';

/// One store: what it is, how to reach it, and its products.
class StoreScreen extends StatefulWidget {
  const StoreScreen({super.key, required this.storeKey, this.name});

  /// The store's slug (or, for older links, its id).
  final String storeKey;
  final String? name;

  static Future<void> open(BuildContext context, String key, {String? name}) =>
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => StoreScreen(storeKey: key, name: name)));

  @override
  State<StoreScreen> createState() => _StoreScreenState();
}

class _StoreScreenState extends State<StoreScreen> {
  late final ApiClient api = context.read<ApiClient>();
  late final Paged<Product> list = Paged((page) async {
    final result = await api.store(widget.storeKey, category: _category, search: _search, page: page);
    if (mounted && (_store == null || page == 1)) {
      setState(() {
        _store = result.store;
        if (_categories.isEmpty) _categories = result.categories;
      });
    }
    return (result.products, result.total);
  }, idOf: (p) => p.id)
    ..addListener(() => setState(() {}));

  Store? _store;
  List<String> _categories = [];
  String? _category;
  String? _search;
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    list.reload();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    list.dispose();
    super.dispose();
  }

  void _onSearch(String text) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), () {
      _search = text.trim().isEmpty ? null : text.trim();
      list.reload();
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final store = _store;
    final title = store?.name ?? widget.name ?? 'Store';
    return Scaffold(
      appBar: AppBar(
        title: Text(title),
        actions: [
          IconButton(
            tooltip: 'Share',
            icon: const Icon(Icons.share_outlined),
            onPressed: () => SharePlus.instance.share(ShareParams(text: '$title on $storeName\n${storeLink(store?.key ?? widget.storeKey)}')),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: list.reload,
        child: Builder(builder: (context) {
          final header = <Widget>[
            if (store != null) SliverToBoxAdapter(child: _StoreHeader(store: store)),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 4, 12, 0),
                child: TextField(
                  decoration: InputDecoration(
                    hintText: 'Search $title',
                    prefixIcon: const Icon(Icons.search),
                    border: const OutlineInputBorder(),
                    isDense: true,
                  ),
                  textInputAction: TextInputAction.search,
                  onChanged: _onSearch,
                ),
              ),
            ),
            if (_categories.length > 1)
              SliverToBoxAdapter(
                child: SizedBox(
                  height: 52,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.fromLTRB(12, 10, 12, 0),
                    children: [
                      for (final c in [null, ..._categories])
                        Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ChoiceChip(
                            label: Text(c ?? 'All'),
                            selected: _category == c,
                            onSelected: (_) {
                              setState(() => _category = c);
                              list.reload();
                            },
                          ),
                        ),
                    ],
                  ),
                ),
              ),
          ];
          if (list.firstLoad) {
            return CustomScrollView(slivers: [...header, const SliverFillRemaining(child: Center(child: CircularProgressIndicator()))]);
          }
          if (list.items.isEmpty) {
            return CustomScrollView(slivers: [
              ...header,
              SliverFillRemaining(
                child: list.error != null
                    ? MessageView(icon: Icons.wifi_off, title: 'This store did not load', body: list.error, action: 'Try again', onAction: list.reload)
                    : MessageView(icon: Icons.search_off, title: 'Nothing matches', body: 'Try another word or category.', action: null),
              ),
            ]);
          }
          return ProductGrid(
            products: list.items,
            hasMore: list.hasMore,
            loadingMore: list.loading,
            onMore: list.more,
            header: [
              ...header,
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                  child: Text('${list.total} ${list.total == 1 ? 'product' : 'products'}', style: theme.textTheme.bodySmall),
                ),
              ),
            ],
          );
        }),
      ),
    );
  }
}

class _StoreHeader extends StatelessWidget {
  const _StoreHeader({required this.store});
  final Store store;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final chat = whatsappLink(store.whatsapp, 'Hi ${store.name}, I found your store on $storeName.');
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        if (store.description != null) Text(store.description!, style: theme.textTheme.bodyMedium),
        if (store.location != null) ...[
          const SizedBox(height: 8),
          Row(children: [
            const Icon(Icons.place_outlined, size: 18),
            const SizedBox(width: 6),
            Expanded(child: Text(store.location!, style: theme.textTheme.bodySmall)),
          ]),
        ],
        if (store.hours != null) ...[
          const SizedBox(height: 4),
          Row(children: [
            const Icon(Icons.schedule, size: 18),
            const SizedBox(width: 6),
            Expanded(child: Text(store.hours!, style: theme.textTheme.bodySmall)),
          ]),
        ],
        if (chat != null) ...[
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: () {
              context.read<ApiClient>().shopEvent('whatsapp', storeId: store.id, detail: 'store');
              openExternal(context, chat);
            },
            icon: const Icon(Icons.chat_outlined, color: VoltColors.whatsapp),
            label: const Text('Chat with the store'),
          ),
        ],
        Wrap(spacing: 8, children: [
          if (store.mapLink != null)
            ActionChip(avatar: const Icon(Icons.map_outlined, size: 18), label: const Text('Map'), onPressed: () => openExternal(context, store.mapLink!)),
          if (store.websiteLink != null)
            ActionChip(avatar: const Icon(Icons.language, size: 18), label: const Text('Website'), onPressed: () => openExternal(context, store.websiteLink!)),
          if (store.instagramLink != null)
            ActionChip(avatar: const Icon(Icons.camera_alt_outlined, size: 18), label: const Text('Instagram'), onPressed: () => openExternal(context, store.instagramLink!)),
          if (store.facebookLink != null)
            ActionChip(avatar: const Icon(Icons.facebook, size: 18), label: const Text('Facebook'), onPressed: () => openExternal(context, store.facebookLink!)),
        ]),
      ]),
    );
  }
}
