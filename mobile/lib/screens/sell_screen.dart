import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../api/api_client.dart';
import '../config.dart';
import '../models/seller.dart';
import '../services/photo_picker.dart';
import '../state/session.dart';
import '../widgets/common.dart';
import 'account_screen.dart';
import 'open_shop_screen.dart';
import 'product_screen.dart';
import 'seller_orders.dart';
import 'seller_overview.dart';

/// Opens the seller's products.
void openSell(BuildContext context) =>
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const SellScreen()));

/// The signed-in seller's products, with a button to add one.
class SellScreen extends StatefulWidget {
  const SellScreen({super.key, this.pickPhotos = pickPhotosFromPhone});
  final PickPhotos pickPhotos;

  @override
  State<SellScreen> createState() => _SellScreenState();
}

class _SellScreenState extends State<SellScreen> {
  List<SellerStore>? _stores;
  List<SellerProduct>? _products;
  String? _error;
  bool _loading = false;
  bool? _wasSignedIn;
  String _search = '';
  String? _statusFilter;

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
    setState(() {
      _loading = true;
      _error = null;
    });
    final api = context.read<ApiClient>();
    try {
      final results = await Future.wait([api.myStores(), api.myProducts()]);
      if (!mounted) return;
      setState(() {
        _stores = results[0] as List<SellerStore>;
        _products = results[1] as List<SellerProduct>;
      });
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _add() async {
    final stores = _stores;
    if (stores == null || stores.isEmpty) return;
    final added = await Navigator.of(context).push<bool>(MaterialPageRoute(
      builder: (_) => AddProductScreen(stores: stores, pickPhotos: widget.pickPhotos),
    ));
    if (added == true) _load();
  }

  @override
  Widget build(BuildContext context) {
    final signedIn = context.watch<Session>().signedIn;
    final hasStores = _stores?.isNotEmpty ?? false;
    if (!signedIn || !hasStores) {
      return Scaffold(appBar: AppBar(title: const Text('My shop')), body: _gate(signedIn));
    }
    return DefaultTabController(
      length: 3,
      child: Builder(builder: (context) {
        final tabs = DefaultTabController.of(context);
        return Scaffold(
          appBar: AppBar(
            title: Text(_stores!.length == 1 ? _stores!.single.name : 'My shop'),
            bottom: const TabBar(tabs: [Tab(text: 'Overview'), Tab(text: 'Orders'), Tab(text: 'Products')]),
          ),
          floatingActionButton: ListenableBuilder(
            listenable: tabs,
            builder: (_, _) => tabs.index == 2
                ? FloatingActionButton.extended(
                    onPressed: _add,
                    backgroundColor: VoltColors.volt,
                    foregroundColor: VoltColors.ink,
                    icon: const Icon(Icons.add),
                    label: const Text('Add product'),
                  )
                : const SizedBox.shrink(),
          ),
          body: TabBarView(children: [
            SellerOverviewTab(stores: _stores!, products: _products ?? const [], onShopsChanged: _load),
            const SellerOrdersTab(),
            _productsList(),
          ]),
        );
      }),
    );
  }

  /// Signed out, still loading, failed, or no shop yet.
  Widget _gate(bool signedIn) {
    if (!signedIn) {
      return MessageView(
        icon: Icons.storefront_outlined,
        title: 'Sign in to sell on Volt254',
        body: 'Use the account your shop is on. Shoppers can still browse and order without one.',
        action: 'Sign in',
        onAction: () => openAccount(context),
      );
    }
    if (_error != null) {
      return MessageView(icon: Icons.wifi_off, title: 'Your products did not load', body: _error, action: 'Try again', onAction: _load);
    }
    if (_stores == null || _products == null) return const Center(child: CircularProgressIndicator());
    if (_stores!.isEmpty) {
      return MessageView(
        icon: Icons.add_business_outlined,
        title: 'Open your shop first',
        body: 'Products live in your shop. It takes two short steps: your shop\'s name, then your WhatsApp number.',
        action: 'Open my shop',
        onAction: () async {
          final opened = await Navigator.of(context).push<bool>(MaterialPageRoute(builder: (_) => const OpenShopScreen()));
          if (opened == true) _load();
        },
      );
    }
    return _productsList();
  }

  Future<void> _edit(SellerProduct p) async {
    final changed = await Navigator.of(context).push<bool>(MaterialPageRoute(
      builder: (_) => AddProductScreen(stores: _stores!, pickPhotos: widget.pickPhotos, productId: p.id),
    ));
    if (changed == true) _load();
  }

  Widget _productsList() {
    final all = _products ?? const <SellerProduct>[];
    final term = _search.trim().toLowerCase();
    final products = all
        .where((p) => _statusFilter == null || p.status == _statusFilter)
        .where((p) => term.isEmpty || p.name.toLowerCase().contains(term) || (p.category ?? '').toLowerCase().contains(term))
        .toList();
    int count(String status) => all.where((p) => p.status == status).length;
    final filters = <(String?, String)>[
      (null, 'All (${all.length})'),
      ('active', 'Live (${count('active')})'),
      ('paused', 'Paused (${count('paused')})'),
      ('archived', 'Archived (${count('archived')})'),
    ];
    return RefreshIndicator(
      onRefresh: _load,
      child: all.isEmpty
          ? ListView(children: const [
              SizedBox(height: 120),
              MessageView(icon: Icons.inventory_2_outlined, title: 'No products yet', body: 'Tap Add product to put your first one in your shop.'),
            ])
          : ListView(padding: const EdgeInsets.only(bottom: 96), children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
                child: TextField(
                  key: const Key('productSearch'),
                  decoration: const InputDecoration(hintText: 'Search your products', prefixIcon: Icon(Icons.search), border: OutlineInputBorder(), isDense: true),
                  onChanged: (v) => setState(() => _search = v),
                ),
              ),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
                child: Row(children: [
                  for (final (value, label) in filters)
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(label: Text(label), selected: _statusFilter == value, onSelected: (_) => setState(() => _statusFilter = value)),
                    ),
                ]),
              ),
              if (_loading) const LinearProgressIndicator(),
              if (products.isEmpty) const Padding(padding: EdgeInsets.only(top: 48), child: MessageView(icon: Icons.search_off, title: 'Nothing matches')),
              for (final p in products) ...[
                ListTile(
                  leading: ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: SizedBox(width: 56, height: 56, child: NetImage(p.thumbnail)),
                  ),
                  title: Text(p.name, maxLines: 2, overflow: TextOverflow.ellipsis),
                  subtitle: Text([
                    p.priceLabel,
                    p.statusLabel,
                    '${p.clicks} ${p.clicks == 1 ? 'click' : 'clicks'}, ${p.orders} ${p.orders == 1 ? 'order' : 'orders'}',
                    if (_stores!.length > 1 && p.storeName != null) p.storeName!,
                  ].join(' · ')),
                  trailing: p.status == 'active'
                      ? IconButton(
                          tooltip: 'See it in the shop',
                          icon: const Icon(Icons.open_in_new),
                          onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => ProductScreen(slug: p.slug))),
                        )
                      : null,
                  onTap: p.status == 'archived' ? null : () => _edit(p),
                ),
                const Divider(height: 1),
              ],
            ]),
    );
  }
}

/// The add-product form: the same fields and checks as the web page, with pictures from the phone.
class AddProductScreen extends StatefulWidget {
  const AddProductScreen({super.key, required this.stores, this.pickPhotos = pickPhotosFromPhone, this.productId});
  final List<SellerStore> stores;
  final PickPhotos pickPhotos;

  /// Set to edit a saved product instead of adding one.
  final String? productId;

  @override
  State<AddProductScreen> createState() => _AddProductScreenState();
}

class _AddProductScreenState extends State<AddProductScreen> {
  var _draft = ProductDraft();
  final _photos = <PickedPhoto>[];
  // When editing: the pictures it has (as shown), the ones taken off, and whether it shows in the shop.
  final _saved = <String>[];
  final _removed = <String>[];
  bool _showInShop = true;
  bool _loaded = true;
  String? _loadError;
  bool get _editing => widget.productId != null;
  List<String>? _categories;
  String? _categoryError;
  String? _error;
  String? _progress;
  bool _busy = false;
  bool _more = false;

  @override
  void initState() {
    super.initState();
    if (widget.stores.length == 1) _draft.storeId = widget.stores.single.id;
    _loadCategories();
    if (_editing) _loadProduct();
  }

  Future<void> _loadProduct() async {
    setState(() {
      _loaded = false;
      _loadError = null;
    });
    try {
      final json = await context.read<ApiClient>().productForEditing(widget.productId!);
      if (!mounted) return;
      final images = (json['images'] as List? ?? const []).map((e) => e?.toString()).whereType<String>().where((e) => e.isNotEmpty);
      setState(() {
        _draft = ProductDraft.fromProduct(json);
        _saved
          ..clear()
          ..addAll(images);
        _showInShop = json['status'] != 'paused';
        _loaded = true;
      });
    } catch (e) {
      if (mounted) setState(() => _loadError = e.toString());
    }
  }

  Future<void> _archive() async {
    final sure = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: const Text('Archive this product?'),
        content: const Text('It leaves your shop and shoppers can no longer find or order it. Past orders stay.'),
        actions: [
          TextButton(onPressed: () => Navigator.of(dialog).pop(false), child: const Text('Keep it')),
          FilledButton(onPressed: () => Navigator.of(dialog).pop(true), child: const Text('Archive')),
        ],
      ),
    );
    if (sure != true || !mounted) return;
    setState(() => _busy = true);
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    try {
      await context.read<ApiClient>().archiveProduct(widget.productId!);
      messenger.showSnackBar(const SnackBar(persist: false, content: Text('The product is archived.')));
      navigator.pop(true);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _loadCategories() async {
    setState(() => _categoryError = null);
    try {
      final list = await context.read<ApiClient>().categories();
      if (mounted) setState(() => _categories = list);
    } catch (e) {
      if (mounted) setState(() => _categoryError = e.toString());
    }
  }

  Future<void> _pick(bool camera) async {
    final room = maxPhotos - _photos.length - _saved.length;
    if (room <= 0) return;
    final messenger = ScaffoldMessenger.of(context);
    List<PickedPhoto> picked;
    try {
      picked = await widget.pickPhotos(camera: camera, limit: room);
    } catch (_) {
      messenger.showSnackBar(SnackBar(
        persist: false,
        content: Text(camera ? 'The camera did not open. Check that Volt254 may use it.' : 'Your pictures did not open. Check that Volt254 may see them.'),
      ));
      return;
    }
    final ok = <PickedPhoto>[];
    String? problem;
    for (final photo in picked.take(room)) {
      final p = photoProblem(photo);
      p == null ? ok.add(photo) : problem ??= p;
    }
    if (!mounted) return;
    setState(() => _photos.addAll(ok));
    if (problem != null) messenger.showSnackBar(SnackBar(persist: false, content: Text(problem)));
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    final problem = widget.stores.length > 1 && _draft.storeId == null ? 'Pick the shop this product goes in.' : _draft.problem();
    if (problem != null) {
      setState(() => _error = problem);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
      _progress = _editing ? 'Saving…' : 'Adding your product…';
    });
    final api = context.read<ApiClient>();
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    if (_editing) {
      await _save(api, messenger, navigator);
      return;
    }
    try {
      final created = await api.createProduct(_draft.toJson());
      var failed = 0;
      for (var i = 0; i < _photos.length; i++) {
        if (mounted) setState(() => _progress = 'Uploading picture ${i + 1} of ${_photos.length}…');
        try {
          await api.uploadProductPhoto(created.id, _photos[i], i);
        } catch (_) {
          failed++;
        }
      }
      messenger.showSnackBar(SnackBar(
        persist: false,
        content: Text(failed == 0
            ? 'Your product is in your shop.'
            : 'Your product is in your shop, but $failed of ${_photos.length} pictures did not upload. You can add them on volt254.co.ke.'),
      ));
      navigator.pop(true);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) {
        setState(() {
          _busy = false;
          _progress = null;
        });
      }
    }
  }

  Future<void> _save(ApiClient api, ScaffoldMessengerState messenger, NavigatorState navigator) async {
    final id = widget.productId!;
    try {
      await api.updateProduct(id, _draft.toUpdateJson(showInShop: _showInShop));
      var failed = 0;
      for (final url in List.of(_removed)) {
        try {
          await api.deleteProductPhoto(id, url);
          _removed.remove(url);
        } catch (_) {
          failed++;
        }
      }
      for (var i = 0; i < _photos.length; i++) {
        if (mounted) setState(() => _progress = 'Uploading picture ${i + 1} of ${_photos.length}…');
        try {
          await api.uploadProductPhoto(id, _photos[i], _saved.length + i);
        } catch (_) {
          failed++;
        }
      }
      messenger.showSnackBar(SnackBar(
        persist: false,
        content: Text(failed == 0 ? 'Your changes are saved.' : 'Your changes are saved, but $failed picture changes did not go through. Try them again.'),
      ));
      navigator.pop(true);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) {
        setState(() {
          _busy = false;
          _progress = null;
        });
      }
    }
  }

  InputDecoration _box(String label, {String? helper, String? prefix, String? suffix}) => InputDecoration(
        labelText: label,
        helperText: helper,
        prefixText: prefix,
        suffixText: suffix,
        border: const OutlineInputBorder(),
      );

  Widget _heading(String text) => Padding(
        padding: const EdgeInsets.only(top: 24, bottom: 8),
        child: Text(text, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
      );

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    const gap = SizedBox(height: 12);
    const number = TextInputType.numberWithOptions(decimal: true);
    if (!_loaded) {
      return Scaffold(
        appBar: AppBar(title: const Text('Edit product')),
        body: _loadError != null
            ? MessageView(icon: Icons.error_outline, title: 'This product did not load', body: _loadError, action: 'Try again', onAction: _loadProduct)
            : const Center(child: CircularProgressIndicator()),
      );
    }
    final photoCount = _photos.length + _saved.length;
    return Scaffold(
      appBar: AppBar(title: Text(_editing ? 'Edit product' : 'Add a product')),
      body: AbsorbPointer(
        absorbing: _busy,
        child: ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 32), children: [
          if (_editing)
            SwitchListTile(
              key: const Key('showInShop'),
              contentPadding: EdgeInsets.zero,
              title: const Text('Show in my shop'),
              subtitle: Text(_showInShop ? 'Shoppers can find and order it' : 'Paused: hidden until you turn this on'),
              value: _showInShop,
              onChanged: (v) => setState(() => _showInShop = v),
            )
          else if (widget.stores.length > 1) ...[
            _heading('Shop'),
            DropdownButtonFormField<String>(
              key: const Key('store'),
              initialValue: _draft.storeId,
              decoration: _box('Which shop is it for?'),
              items: [for (final s in widget.stores) DropdownMenuItem(value: s.id, child: Text(s.name))],
              onChanged: (v) => setState(() => _draft.storeId = v),
            ),
          ] else
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text('Adding to ${widget.stores.single.name}', style: theme.textTheme.bodyMedium),
            ),
          if (_saved.isNotEmpty) ...[
            const SizedBox(height: 8),
            SizedBox(
              height: 104,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: _saved.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (context, i) => Stack(children: [
                  ClipRRect(borderRadius: BorderRadius.circular(8), child: SizedBox(width: 96, height: 96, child: NetImage(_saved[i]))),
                  Positioned(
                    right: 0,
                    top: 0,
                    child: IconButton(
                      tooltip: 'Remove saved picture',
                      visualDensity: VisualDensity.compact,
                      style: IconButton.styleFrom(backgroundColor: Colors.black54, foregroundColor: Colors.white),
                      icon: const Icon(Icons.close, size: 16),
                      onPressed: () => setState(() => _removed.add(_saved.removeAt(i))),
                    ),
                  ),
                ]),
              ),
            ),
          ],

          _heading('Pictures'),
          Text(_editing ? 'Up to $maxPhotos pictures in all. New ones go after the ones above.' : 'Up to $maxPhotos pictures. The first one is the main picture shoppers see.',
              style: theme.textTheme.bodySmall),
          const SizedBox(height: 8),
          _PhotoStrip(
            photos: _photos,
            onRemove: (i) => setState(() => _photos.removeAt(i)),
            onMakeMain: (i) => setState(() => _photos.insert(0, _photos.removeAt(i))),
          ),
          Row(children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: photoCount >= maxPhotos ? null : () => _pick(false),
                icon: const Icon(Icons.photo_library_outlined),
                label: const Text('From gallery'),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: photoCount >= maxPhotos ? null : () => _pick(true),
                icon: const Icon(Icons.photo_camera_outlined),
                label: const Text('Take photo'),
              ),
            ),
          ]),

          _heading('Details'),
          TextFormField(
            key: const Key('name'),
            initialValue: _draft.name,
            decoration: _box('Product name', helper: 'At least 3 characters'),
            textCapitalization: TextCapitalization.sentences,
            onChanged: (v) => _draft.name = v,
          ),
          gap,
          TextFormField(
            key: const Key('description'),
            initialValue: _draft.description,
            decoration: _box('Description', helper: 'At least 10 characters: material, sizes, condition'),
            textCapitalization: TextCapitalization.sentences,
            minLines: 3,
            maxLines: 8,
            onChanged: (v) => _draft.description = v,
          ),
          gap,
          if (_categoryError != null)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(Icons.error_outline, color: theme.colorScheme.error),
              title: const Text('Categories did not load'),
              trailing: TextButton(onPressed: _loadCategories, child: const Text('Try again')),
            )
          else
            DropdownButtonFormField<String>(
              key: const Key('category'),
              initialValue: _draft.category,
              isExpanded: true,
              decoration: _box(_categories == null ? 'Loading categories…' : 'Category'),
              items: [for (final c in _categories ?? const <String>[]) DropdownMenuItem(value: c, child: Text(c))],
              onChanged: (v) => setState(() => _draft.category = v),
            ),

          _heading('Price'),
          SwitchListTile(
            key: const Key('callToOrder'),
            contentPadding: EdgeInsets.zero,
            title: const Text('Price on request'),
            subtitle: const Text('No public price. Shoppers ask you on WhatsApp or by phone.'),
            value: _draft.callToOrder,
            onChanged: (v) => setState(() => _draft.callToOrder = v),
          ),
          if (!_draft.callToOrder) ...[
            gap,
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(
                child: TextFormField(
                  key: const Key('price'),
                  initialValue: _draft.price,
                  decoration: _box('Price', prefix: 'KES '),
                  keyboardType: number,
                  onChanged: (v) => _draft.price = v,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TextFormField(
                  key: const Key('compare'),
                  initialValue: _draft.compareAtPrice,
                  decoration: _box('Was (optional)', prefix: 'KES ', helper: 'Shows as a discount'),
                  keyboardType: number,
                  onChanged: (v) => _draft.compareAtPrice = v,
                ),
              ),
            ]),
          ],

          _heading('Influencer commission'),
          Text('What an influencer earns when a sale comes through their link.', style: theme.textTheme.bodySmall),
          const SizedBox(height: 8),
          SegmentedButton<bool>(
            segments: const [ButtonSegment(value: false, label: Text('Percentage')), ButtonSegment(value: true, label: Text('Fixed amount'))],
            selected: {_draft.fixedCommission},
            onSelectionChanged: (v) => setState(() => _draft.fixedCommission = v.first),
          ),
          gap,
          if (_draft.fixedCommission)
            TextFormField(
              key: const Key('commissionAmount'),
              initialValue: _draft.commissionAmount,
              decoration: _box('Commission per sale', prefix: 'KES '),
              keyboardType: number,
              onChanged: (v) => _draft.commissionAmount = v,
            )
          else
            TextFormField(
              key: const Key('commissionRate'),
              initialValue: _draft.commissionRate,
              decoration: _box('Commission', suffix: '%', helper: 'Share of the price, for example 15'),
              keyboardType: number,
              onChanged: (v) => _draft.commissionRate = v,
            ),

          const SizedBox(height: 16),
          ExpansionTile(
            key: const Key('more'),
            tilePadding: EdgeInsets.zero,
            title: const Text('More settings'),
            subtitle: const Text('Platform fee, stock, weight and size'),
            initiallyExpanded: _more,
            onExpansionChanged: (v) => _more = v,
            childrenPadding: const EdgeInsets.only(bottom: 8),
            children: [
              Align(alignment: Alignment.centerLeft, child: Text('Platform fee (taken from the commission)', style: theme.textTheme.labelLarge)),
              const SizedBox(height: 8),
              SegmentedButton<bool>(
                segments: const [ButtonSegment(value: false, label: Text('Percentage')), ButtonSegment(value: true, label: Text('Fixed amount'))],
                selected: {_draft.fixedPlatformFee},
                onSelectionChanged: (v) => setState(() => _draft.fixedPlatformFee = v.first),
              ),
              gap,
              if (_draft.fixedPlatformFee)
                TextFormField(
                  key: const Key('feeAmount'),
                  initialValue: _draft.platformFeeAmount,
                  decoration: _box('Platform fee', prefix: 'KES '),
                  keyboardType: number,
                  onChanged: (v) => _draft.platformFeeAmount = v,
                )
              else
                TextFormField(
                  key: const Key('feeRate'),
                  initialValue: _draft.platformFeeRate,
                  decoration: _box('Platform fee', suffix: '%', helper: 'Usually 10'),
                  keyboardType: number,
                  onChanged: (v) => _draft.platformFeeRate = v,
                ),
              SwitchListTile(
                key: const Key('trackStock'),
                contentPadding: EdgeInsets.zero,
                title: const Text('Track stock'),
                value: _draft.trackInventory,
                onChanged: (v) => setState(() => _draft.trackInventory = v),
              ),
              if (_draft.trackInventory) ...[
                TextFormField(
                  key: const Key('stock'),
                  initialValue: _draft.stockQuantity,
                  decoration: _box('How many in stock'),
                  keyboardType: TextInputType.number,
                  onChanged: (v) => _draft.stockQuantity = v,
                ),
                gap,
              ],
              Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Expanded(
                  child: TextFormField(
                    key: const Key('weight'),
                    initialValue: _draft.weight,
                    decoration: _box('Weight (optional)', suffix: 'kg'),
                    keyboardType: number,
                    onChanged: (v) => _draft.weight = v,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextFormField(
                    key: const Key('dimensions'),
                    initialValue: _draft.dimensions,
                    decoration: _box('Size (optional)', helper: '30 x 20 x 10 cm'),
                    onChanged: (v) => _draft.dimensions = v,
                  ),
                ),
              ]),
            ],
          ),

          if (_error != null) ...[
            const SizedBox(height: 12),
            Text(_error!, key: const Key('formError'), style: TextStyle(color: theme.colorScheme.error)),
          ],
          const SizedBox(height: 16),
          FilledButton(
            key: const Key('submit'),
            style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
            onPressed: _busy ? null : _submit,
            child: Text(_progress ?? (_editing ? 'Save changes' : 'Add product')),
          ),
          if (_editing) ...[
            const SizedBox(height: 8),
            TextButton.icon(
              onPressed: _busy ? null : _archive,
              icon: Icon(Icons.archive_outlined, color: theme.colorScheme.error),
              label: Text('Archive product', style: TextStyle(color: theme.colorScheme.error)),
            ),
          ],
        ]),
      ),
    );
  }
}

class _PhotoStrip extends StatelessWidget {
  const _PhotoStrip({required this.photos, required this.onRemove, required this.onMakeMain});
  final List<PickedPhoto> photos;
  final void Function(int) onRemove;
  final void Function(int) onMakeMain;

  @override
  Widget build(BuildContext context) {
    if (photos.isEmpty) return const SizedBox.shrink();
    return SizedBox(
      height: 104,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: photos.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, i) => Stack(children: [
          GestureDetector(
            onTap: i == 0 ? null : () => onMakeMain(i),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Image.memory(photos[i].bytes, width: 96, height: 96, fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => const SizedBox(width: 96, height: 96, child: Icon(Icons.image_outlined))),
            ),
          ),
          if (i == 0)
            Positioned(
              left: 4,
              bottom: 12,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(color: VoltColors.volt, borderRadius: BorderRadius.circular(4)),
                child: const Text('Main', style: TextStyle(color: VoltColors.ink, fontSize: 11, fontWeight: FontWeight.w700)),
              ),
            ),
          Positioned(
            right: 0,
            top: 0,
            child: IconButton(
              tooltip: 'Remove picture',
              visualDensity: VisualDensity.compact,
              style: IconButton.styleFrom(backgroundColor: Colors.black54, foregroundColor: Colors.white),
              icon: const Icon(Icons.close, size: 16),
              onPressed: () => onRemove(i),
            ),
          ),
        ]),
      ),
    );
  }
}
