import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../api/api_client.dart';
import '../models/seller.dart';
import '../state/cart.dart';

/// Opens a shop in two short steps, as the website's Start selling page does: the shop, then how buyers reach it.
/// The first product is added on the shop's Products tab afterwards.
class OpenShopScreen extends StatefulWidget {
  const OpenShopScreen({super.key});
  @override
  State<OpenShopScreen> createState() => _OpenShopScreenState();
}

class _OpenShopScreenState extends State<OpenShopScreen> {
  final _shopForm = GlobalKey<FormState>();
  final _contactForm = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _description = TextEditingController();
  // Made in initState, not lazily: a lazy one first made in dispose would look up the cart from a closed screen.
  late final TextEditingController _whatsapp;
  late final TextEditingController _location;
  final _hours = TextEditingController();
  String? _category;
  List<String> _categories = const [];
  List<({String id, String name, String? industry, String? description})> _spare = const [];
  String? _brandId; // a brand made earlier that becomes the shop
  int _step = 0;
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final customer = context.read<Cart>().customer;
    _whatsapp = TextEditingController(text: customer.phone);
    _location = TextEditingController(text: customer.deliveryArea);
    final api = context.read<ApiClient>();
    api.categoriesOf('brand').then((c) {
      if (mounted) setState(() => _categories = c);
    }).catchError((_) {});
    api.spareBrands().then((spare) {
      if (!mounted || spare.isEmpty) return;
      setState(() => _spare = spare);
      _useBrand(spare.first.id);
    }).catchError((_) {});
  }

  void _useBrand(String? id) {
    final brand = _spare.where((b) => b.id == id).firstOrNull;
    setState(() {
      _brandId = brand?.id;
      if (brand != null) {
        _name.text = brand.name;
        _description.text = brand.description ?? '';
        _category = brand.industry;
      }
    });
  }

  @override
  void dispose() {
    for (final c in [_name, _description, _whatsapp, _location, _hours]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (!_contactForm.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    try {
      final shop = await context.read<ApiClient>().openShop(
            brandId: _brandId,
            name: _name.text,
            category: _category,
            description: _description.text,
            whatsapp: shopWhatsapp(_whatsapp.text)!,
            location: _location.text,
            hours: _hours.text,
          );
      messenger.showSnackBar(SnackBar(persist: false, content: Text('${shop.name} is open. Add your first product on the Products tab.')));
      navigator.pop(true);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    const gap = SizedBox(height: 12);
    final error = _error == null ? const SizedBox.shrink() : Padding(padding: const EdgeInsets.only(top: 12), child: Text(_error!, style: TextStyle(color: theme.colorScheme.error)));
    return Scaffold(
      appBar: AppBar(title: Text(_step == 0 ? 'Open your shop (1 of 2)' : 'How buyers reach you (2 of 2)')),
      body: _step == 0
          ? Form(
              key: _shopForm,
              child: ListView(padding: const EdgeInsets.all(16), children: [
                Text('Buyers see your shop\'s name on every product.', style: theme.textTheme.bodyMedium),
                const SizedBox(height: 16),
                if (_spare.isNotEmpty) ...[
                  DropdownButtonFormField<String?>(
                    initialValue: _brandId,
                    decoration: const InputDecoration(labelText: 'Use a brand you already made', border: OutlineInputBorder()),
                    items: [
                      for (final b in _spare) DropdownMenuItem(value: b.id, child: Text(b.name)),
                      const DropdownMenuItem(value: null, child: Text('A new shop name')),
                    ],
                    onChanged: _useBrand,
                  ),
                  gap,
                ],
                TextFormField(
                  key: const Key('shopName'),
                  controller: _name,
                  readOnly: _brandId != null,
                  decoration: const InputDecoration(labelText: 'Shop name', hintText: 'e.g. Amani Fashion', border: OutlineInputBorder()),
                  textCapitalization: TextCapitalization.words,
                  validator: (v) => (v ?? '').trim().length < 2 ? 'Enter your shop\'s name.' : null,
                ),
                gap,
                DropdownButtonFormField<String>(
                  key: const Key('shopCategory'),
                  initialValue: _categories.contains(_category) ? _category : null,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'What do you sell?', border: OutlineInputBorder()),
                  items: [for (final c in _categories) DropdownMenuItem(value: c, child: Text(c))],
                  onChanged: (v) => setState(() => _category = v),
                ),
                gap,
                TextFormField(
                  controller: _description,
                  decoration: const InputDecoration(labelText: 'About your shop (optional)', border: OutlineInputBorder()),
                  maxLines: 3,
                ),
                const SizedBox(height: 16),
                FilledButton(
                  key: const Key('shopNext'),
                  style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
                  onPressed: () {
                    if (_shopForm.currentState!.validate()) setState(() => _step = 1);
                  },
                  child: const Text('Next'),
                ),
              ]),
            )
          : Form(
              key: _contactForm,
              child: ListView(padding: const EdgeInsets.all(16), children: [
                Text('Orders arrive as WhatsApp messages to this number.', style: theme.textTheme.bodyMedium),
                const SizedBox(height: 16),
                TextFormField(
                  key: const Key('shopWhatsapp'),
                  controller: _whatsapp,
                  decoration: const InputDecoration(labelText: 'WhatsApp number', hintText: '0712 345 678', border: OutlineInputBorder()),
                  keyboardType: TextInputType.phone,
                  validator: (v) => shopWhatsapp(v ?? '') == null ? 'Enter a number such as 0712 345 678, or start with your country code.' : null,
                ),
                gap,
                TextFormField(
                  key: const Key('shopLocation'),
                  controller: _location,
                  decoration: const InputDecoration(labelText: 'Where you are', helperText: 'Shown to buyers for pickup and delivery', border: OutlineInputBorder()),
                  validator: (v) => (v ?? '').trim().length < 2 ? 'Enter where you are.' : null,
                ),
                gap,
                TextFormField(
                  controller: _hours,
                  decoration: const InputDecoration(labelText: 'Opening hours (optional)', hintText: 'Mon to Sat, 9 AM to 6 PM', border: OutlineInputBorder()),
                ),
                error,
                const SizedBox(height: 16),
                FilledButton(
                  key: const Key('shopOpen'),
                  style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
                  onPressed: _busy ? null : _save,
                  child: Text(_busy ? 'Opening…' : 'Open my shop'),
                ),
                TextButton(onPressed: _busy ? null : () => setState(() => _step = 0), child: const Text('Back')),
              ]),
            ),
    );
  }
}
