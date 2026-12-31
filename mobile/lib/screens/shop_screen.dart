import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../api/api_client.dart';
import '../models/product.dart';
import '../state/paged.dart';
import '../widgets/common.dart';
import '../widgets/product_card.dart';
import 'store_screen.dart';

const sorts = {
  'newest': 'Newest',
  'price_asc': 'Price: low to high',
  'price_desc': 'Price: high to low',
};

/// The whole shop: search, categories, sorting and every store's products.
class ShopScreen extends StatefulWidget {
  const ShopScreen({super.key});
  @override
  State<ShopScreen> createState() => _ShopScreenState();
}

class _ShopScreenState extends State<ShopScreen> {
  late final ApiClient api = context.read<ApiClient>();
  late final Paged<Product> list = Paged((page) async {
    final result = await api.products(search: _search, category: _category, sort: _sort, page: page);
    return (result.items, result.total);
  }, idOf: (p) => p.id)
    ..addListener(_changed);

  final _searchField = TextEditingController();
  Timer? _debounce;
  String? _search;
  String? _category;
  String _sort = 'newest';
  List<String> _categories = [];
  Suggestions _suggestions = const Suggestions();

  @override
  void initState() {
    super.initState();
    list.reload();
    api.categories().then((c) => mounted ? setState(() => _categories = c) : null).catchError((_) => null);
  }

  void _changed() => setState(() {});

  void _onSearch(String text) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), () {
      final term = text.trim().isEmpty ? null : text.trim();
      if (term == _search) return;
      _search = term;
      _suggest(term);
      list.reload().then((_) {
        if (term != null && term.length >= 2) api.shopEvent('search', detail: term, results: list.total);
      });
    });
  }

  /// Categories and stores that match what has been typed, as the web shop's search box suggests.
  Future<void> _suggest(String? term) async {
    if (term == null || term.length < 2) {
      setState(() => _suggestions = const Suggestions());
      return;
    }
    try {
      final found = await api.suggest(term);
      if (mounted && term == _search) setState(() => _suggestions = found);
    } catch (_) {
      // Suggestions are a help, not a need.
    }
  }

  void _pickCategory(String? category) {
    if (category == _category) return;
    setState(() => _category = category);
    list.reload();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchField.dispose();
    list.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const VoltLogo(),
        actions: [
          PopupMenuButton<String>(
            tooltip: 'Sort',
            icon: const Icon(Icons.sort),
            initialValue: _sort,
            onSelected: (value) {
              setState(() => _sort = value);
              list.reload();
            },
            itemBuilder: (_) => [for (final e in sorts.entries) PopupMenuItem(value: e.key, child: Text(e.value))],
          ),
          IconButton(
            tooltip: 'About and privacy',
            icon: const Icon(Icons.info_outline),
            onPressed: () => showAboutVolt(context),
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(64),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
            child: SearchBar(
              controller: _searchField,
              hintText: 'Search the shop',
              leading: const Icon(Icons.search),
              trailing: [
                if (_searchField.text.isNotEmpty)
                  IconButton(
                    tooltip: 'Clear',
                    icon: const Icon(Icons.close),
                    onPressed: () {
                      _searchField.clear();
                      _onSearch('');
                      setState(() => _suggestions = const Suggestions());
                    },
                  ),
              ],
              onChanged: (text) {
                setState(() {});
                _onSearch(text);
              },
              textInputAction: TextInputAction.search,
            ),
          ),
        ),
      ),
      body: RefreshIndicator(
        onRefresh: list.reload,
        child: _body(theme),
      ),
    );
  }

  Widget _body(ThemeData theme) {
    final chips = SliverToBoxAdapter(
      child: SizedBox(
        height: 52,
        child: ListView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 0),
          children: [
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(label: const Text('All'), selected: _category == null, onSelected: (_) => _pickCategory(null)),
            ),
            for (final c in _categories)
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(label: Text(c), selected: _category == c, onSelected: (_) => _pickCategory(c)),
              ),
          ],
        ),
      ),
    );
    final suggested = _suggestions.categories.isEmpty && _suggestions.stores.isEmpty
        ? null
        : SliverToBoxAdapter(
            child: SingleChildScrollView(
              key: const Key('suggestions'),
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
              child: Row(children: [
                for (final c in _suggestions.categories)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ActionChip(
                      avatar: const Icon(Icons.category_outlined, size: 18),
                      label: Text('In $c'),
                      onPressed: () {
                        _searchField.clear();
                        _search = null;
                        setState(() => _suggestions = const Suggestions());
                        _pickCategory(c);
                      },
                    ),
                  ),
                for (final s in _suggestions.stores)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ActionChip(
                      avatar: const Icon(Icons.storefront_outlined, size: 18),
                      label: Text(s.name),
                      onPressed: () => StoreScreen.open(context, s.key, name: s.name),
                    ),
                  ),
              ]),
            ),
          );
    final count = SliverToBoxAdapter(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
        child: Text(
          list.firstLoad ? 'Loading…' : '${list.total} ${list.total == 1 ? 'product' : 'products'}${_sort != 'newest' ? ' · ${sorts[_sort]}' : ''}',
          style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
        ),
      ),
    );

    if (list.firstLoad) {
      return CustomScrollView(slivers: [chips, const SliverFillRemaining(child: Center(child: CircularProgressIndicator()))]);
    }
    if (list.error != null && list.items.isEmpty) {
      return CustomScrollView(slivers: [
        chips,
        SliverFillRemaining(
          child: MessageView(icon: Icons.wifi_off, title: 'The shop did not load', body: list.error, action: 'Try again', onAction: list.reload),
        ),
      ]);
    }
    if (list.items.isEmpty) {
      return CustomScrollView(slivers: [
        chips,
        SliverFillRemaining(
          child: MessageView(
            icon: Icons.search_off,
            title: 'Nothing matches',
            body: 'Try another word or category.',
            action: 'Show everything',
            onAction: () {
              _searchField.clear();
              _search = null;
              _pickCategory(null);
              list.reload();
            },
          ),
        ),
      ]);
    }
    return ProductGrid(
      products: list.items,
      hasMore: list.hasMore,
      loadingMore: list.loading,
      onMore: list.more,
      header: [chips, ?suggested, count],
    );
  }
}
