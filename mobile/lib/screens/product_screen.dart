import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

import '../api/api_client.dart';
import '../config.dart';
import '../models/money.dart';
import '../models/product.dart';
import '../state/cart.dart';
import '../state/wishlist.dart';
import '../widgets/common.dart';
import '../widgets/product_card.dart';
import 'cart_screen.dart';
import '../state/referrals.dart';
import 'creator_screen.dart';
import 'pay_screen.dart';
import 'store_screen.dart';

/// One product: its pictures, options and description, with Add to cart or Ask on WhatsApp.
class ProductScreen extends StatefulWidget {
  const ProductScreen({super.key, required this.slug, this.preview, this.referral});

  final String slug;

  /// A creator's code from the link that opened this product (?ref=).
  final String? referral;

  /// What the list already knows, shown while the full product loads.
  final Product? preview;

  static Future<void> open(BuildContext context, Product product, {String? referral}) =>
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => ProductScreen(slug: product.slug, preview: product, referral: referral)));

  @override
  State<ProductScreen> createState() => _ProductScreenState();
}

class _ProductScreenState extends State<ProductScreen> {
  late final ApiClient api = context.read<ApiClient>();
  Product? _product;
  String? _error;
  Variant? _variant;
  int _picture = 0;

  @override
  void initState() {
    super.initState();
    _product = widget.preview;
    final code = widget.referral;
    if (code != null && code.trim().isNotEmpty) {
      context.read<Referrals>().remember(widget.slug, code);
      api.trackReferral(code.trim(), widget.slug);
    }
    _load();
  }

  String? get _referral => context.read<Referrals>().forProduct(widget.slug);

  Future<void> _load() async {
    try {
      final full = await api.product(widget.slug);
      if (!mounted) return;
      final preview = widget.preview;
      setState(() {
        // The detail answer has no store name or WhatsApp number; keep the list's.
        _product = Product(
          id: full.id,
          name: full.name,
          slug: full.slug,
          category: full.category,
          price: full.price,
          compareAtPrice: full.compareAtPrice,
          currency: full.currency,
          callToOrder: full.callToOrder,
          thumbnail: full.thumbnail,
          images: full.images,
          inStock: full.inStock,
          isDigital: full.isDigital,
          description: full.description ?? preview?.description,
          storeId: full.storeId ?? preview?.storeId,
          storeSlug: full.storeSlug ?? preview?.storeSlug,
          storeName: preview?.storeName,
          storeWhatsapp: preview?.storeWhatsapp,
          variants: full.variants,
        );
        _error = null;
      });
      api.shopEvent('view', productId: full.id);
      if (_product!.storeName == null || _product!.storeWhatsapp == null) _findStore();
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    }
  }

  /// Fills in the store's name and WhatsApp number from the list of stores.
  Future<void> _findStore() async {
    try {
      final stores = await api.stores();
      final p = _product;
      if (!mounted || p == null) return;
      final store = stores.where((s) => s.id == p.storeId).firstOrNull;
      if (store == null) return;
      setState(() {
        _product = Product.fromJson({
          ...p.toJson(),
          'images': p.images,
          'description': p.description,
          'brand_name': store.name,
          'brand_profile_slug': store.slug,
          'brand_whatsapp_number': store.whatsapp,
        }).withVariants(p.variants);
      });
    } catch (_) {
      // The page works without it; only the WhatsApp button needs the number.
    }
  }

  void _addToCart(Product p) {
    if (p.variants.isNotEmpty && _variant == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Pick an option first.')));
      return;
    }
    final added = context.read<Cart>().add(p, variant: _variant, affiliateCode: _referral);
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    if (!added) {
      messenger.showSnackBar(const SnackBar(content: Text('Your cart is full. Order what is in it first.')));
      return;
    }
    api.shopEvent('cart', productId: p.id);
    messenger.showSnackBar(SnackBar(
      content: Text('${p.name} is in your cart.'),
      // A note with a button stays until closed unless told otherwise; this one should not cover the screen.
      persist: false,
      duration: const Duration(seconds: 3),
      action: SnackBarAction(label: 'View cart', onPressed: () => CartScreen.open(context)),
    ));
  }

  void _payOnline(Product p) {
    if (p.variants.isNotEmpty && _variant == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Pick an option first.')));
      return;
    }
    PayScreen.open(context, p, variant: _variant, affiliateCode: _referral);
  }

  void _ask(Product p) {
    final link = whatsappLink(
      p.storeWhatsapp,
      'Hi ${p.storeName ?? 'there'}, I saw ${p.name} on $storeName. Is it available? ${productLink(p.slug)}',
    );
    if (link == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('This store has not added a WhatsApp number yet.')));
      return;
    }
    api.shopEvent('whatsapp', productId: p.id, detail: p.hasPrice ? 'ask' : 'inquire');
    openExternal(context, link);
  }

  Future<void> _call(Product p) async {
    final messenger = ScaffoldMessenger.of(context);
    String? phone;
    try {
      phone = p.storeId == null ? null : await api.storePhone(p.storeId!);
    } catch (_) {
      phone = null;
    }
    phone ??= p.storeWhatsapp;
    if (!mounted) return;
    if (phone == null) {
      messenger.showSnackBar(const SnackBar(content: Text('This store has not added a phone number yet.')));
      return;
    }
    openExternal(context, 'tel:${phone.replaceAll(RegExp(r'[^\d+]'), '')}');
  }

  void _share(Product p) {
    api.shopEvent('share', productId: p.id, detail: 'device');
    // A creator's code travels with the link, as on the website.
    final code = _referral;
    final link = code == null ? productLink(p.slug) : '${productLink(p.slug)}?ref=${Uri.encodeQueryComponent(code)}';
    SharePlus.instance.share(ShareParams(text: '${p.name} on $storeName\n$link'));
  }

  @override
  Widget build(BuildContext context) {
    final p = _product;
    if (p == null) {
      return Scaffold(
        appBar: AppBar(),
        body: _error != null
            ? MessageView(icon: Icons.error_outline, title: 'This product did not load', body: _error, action: 'Try again', onAction: _load)
            : const Center(child: CircularProgressIndicator()),
      );
    }
    final theme = Theme.of(context);
    final saved = context.select<Wishlist, bool>((w) => w.contains(p.id));
    final pictures = p.pictures;
    final canBuy = p.hasPrice && p.inStock && !p.isDigital;

    return Scaffold(
      appBar: AppBar(
        actions: [
          IconButton(
            tooltip: saved ? 'Remove from saved' : 'Save',
            icon: Icon(saved ? Icons.favorite : Icons.favorite_border, color: saved ? Colors.redAccent : null),
            onPressed: () {
              if (context.read<Wishlist>().toggle(p)) api.shopEvent('wishlist', productId: p.id);
            },
          ),
          IconButton(tooltip: 'Share', icon: const Icon(Icons.share_outlined), onPressed: () => _share(p)),
          IconButton(tooltip: 'Promote and earn', icon: const Icon(Icons.campaign_outlined), onPressed: () => showPromoteSheet(context, p)),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          AspectRatio(
            aspectRatio: 1,
            child: Stack(children: [
              PageView.builder(
                itemCount: pictures.isEmpty ? 1 : pictures.length,
                onPageChanged: (i) => setState(() => _picture = i),
                itemBuilder: (_, i) => NetImage(pictures.isEmpty ? null : pictures[i], fit: BoxFit.contain),
              ),
              if (pictures.length > 1)
                Positioned(
                  bottom: 10,
                  left: 0,
                  right: 0,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      for (var i = 0; i < pictures.length; i++)
                        Container(
                          width: i == _picture ? 18 : 7,
                          height: 7,
                          margin: const EdgeInsets.symmetric(horizontal: 3),
                          decoration: BoxDecoration(
                            color: i == _picture ? VoltColors.ink : Colors.black26,
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                    ],
                  ),
                ),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              if (p.storeName != null && p.storeKey != null)
                ActionChip(
                  avatar: const Icon(Icons.storefront_outlined, size: 18),
                  label: Text(p.storeName!),
                  onPressed: () => StoreScreen.open(context, p.storeKey!, name: p.storeName),
                ),
              const SizedBox(height: 6),
              Text(p.name, style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              PriceText(p, large: true, price: _variant?.price),
              const SizedBox(height: 6),
              Text(
                p.isDigital
                    ? 'Digital product'
                    : p.inStock
                        ? 'In stock'
                        : 'Out of stock',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: p.inStock ? Colors.green.shade700 : theme.colorScheme.error,
                  fontWeight: FontWeight.w600,
                ),
              ),
              if (p.variants.isNotEmpty) ...[
                const SizedBox(height: 16),
                Text('Options', style: theme.textTheme.titleSmall),
                const SizedBox(height: 8),
                Wrap(spacing: 8, runSpacing: 8, children: [
                  for (final v in p.variants)
                    ChoiceChip(
                      label: Text(v.price != null && p.hasPrice ? '${v.name} · ${formatMoney(v.price!, p.currency)}' : v.name),
                      selected: _variant?.id == v.id,
                      onSelected: (v.stock ?? 1) > 0 ? (_) => setState(() => _variant = _variant?.id == v.id ? null : v) : null,
                    ),
                ]),
              ],
              const SizedBox(height: 20),
              if (canBuy)
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: () => _addToCart(p),
                    icon: const Icon(Icons.add_shopping_cart),
                    label: const Text('Add to cart'),
                  ),
                ),
              if (canBuy) ...[
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: () => _payOnline(p),
                    icon: const Icon(Icons.lock_outline),
                    label: const Text('Buy now and pay online'),
                  ),
                ),
              ],
              if (p.isDigital)
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: p.hasPrice ? () => _payOnline(p) : () => openExternal(context, productLink(p.slug)),
                    icon: Icon(p.hasPrice ? Icons.download : Icons.open_in_new),
                    label: Text(p.hasPrice ? 'Buy and download' : 'Buy on volt254.co.ke'),
                  ),
                ),
              if (!p.isDigital) ...[
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: () => _ask(p),
                    icon: const Icon(Icons.chat_outlined, color: VoltColors.whatsapp),
                    label: Text(p.hasPrice ? 'Ask the store on WhatsApp' : 'Ask for the price on WhatsApp'),
                  ),
                ),
                if (p.storeId != null)
                  Center(
                    child: TextButton.icon(
                      onPressed: () => _call(p),
                      icon: const Icon(Icons.call_outlined, size: 18),
                      label: Text(p.hasPrice ? 'Call the store' : 'Call to confirm the price'),
                    ),
                  ),
              ],
              if (p.description != null) ...[
                const SizedBox(height: 24),
                Text('About this product', style: theme.textTheme.titleSmall),
                const SizedBox(height: 6),
                Text(p.description!, style: theme.textTheme.bodyMedium?.copyWith(height: 1.45)),
              ],
              if (p.category != null) ...[
                const SizedBox(height: 16),
                Text('Category: ${p.category}', style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
              ],
            ]),
          ),
        ],
      ),
    );
  }
}
