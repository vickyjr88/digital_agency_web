import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../api/api_client.dart';
import '../models/seller.dart';

/// Edits how buyers find and reach one shop, as the website's shop settings page does.
class ShopDetailsScreen extends StatefulWidget {
  const ShopDetailsScreen({super.key, required this.store});
  final SellerStore store;

  @override
  State<ShopDetailsScreen> createState() => _ShopDetailsScreenState();
}

class _ShopDetailsScreenState extends State<ShopDetailsScreen> {
  final _form = GlobalKey<FormState>();
  late final Map<String, TextEditingController> _fields = {
    for (final key in const [
      'business_description',
      'whatsapp_number',
      'phone_number',
      'business_email',
      'business_location',
      'business_hours',
      'website_url',
      'instagram_handle',
      'facebook_page',
    ])
      key: TextEditingController(text: widget.store.details[key]?.toString() ?? ''),
  };
  late bool _open = widget.store.details['is_active'] != false;
  late bool _autoApprove = widget.store.details['auto_approve_influencers'] == true;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    for (final c in _fields.values) {
      c.dispose();
    }
    super.dispose();
  }

  /// The fields to send: required ones as typed, optional ones as null when cleared.
  Map<String, Object?> get _body {
    String? text(String key) {
      final v = _fields[key]!.text.trim();
      return v.isEmpty ? null : v;
    }

    return {
      for (final key in _fields.keys)
        if (key == 'whatsapp_number') key: shopWhatsapp(_fields[key]!.text) else key: text(key),
      'is_active': _open,
      'auto_approve_influencers': _autoApprove,
    };
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    final brandId = widget.store.brandId;
    if (brandId == null) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await context.read<ApiClient>().updateShop(brandId, _body);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Shop details saved')));
      Navigator.of(context).pop(true);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _field(String key, String label, {String? hint, TextInputType? type, int lines = 1, String? Function(String?)? check}) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: TextFormField(
          key: Key('shop_$key'),
          controller: _fields[key],
          keyboardType: type,
          minLines: lines,
          maxLines: lines == 1 ? 1 : lines + 2,
          decoration: InputDecoration(labelText: label, hintText: hint, border: const OutlineInputBorder()),
          validator: check,
        ),
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.store.name)),
      body: Form(
        key: _form,
        child: ListView(padding: const EdgeInsets.all(16), children: [
          _field('business_description', 'About your shop', lines: 3),
          _field('whatsapp_number', 'WhatsApp number for orders',
              hint: '0712 345 678 or +254712345678',
              type: TextInputType.phone,
              check: (v) => shopWhatsapp(v ?? '') == null ? 'Enter a phone number buyers can reach on WhatsApp' : null),
          _field('phone_number', 'Phone number for calls', type: TextInputType.phone),
          _field('business_email', 'Shop email',
              type: TextInputType.emailAddress,
              check: (v) => (v ?? '').trim().isEmpty || RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(v!.trim()) ? null : 'That email doesn\'t look right'),
          _field('business_location', 'Where you are', hint: 'e.g. Moi Avenue, Nairobi CBD', check: (v) => (v ?? '').trim().length < 2 ? 'Say where buyers can find you' : null),
          _field('business_hours', 'Opening hours', hint: 'e.g. Mon to Sat, 9am to 6pm'),
          _field('website_url', 'Website', type: TextInputType.url),
          _field('instagram_handle', 'Instagram', hint: '@yourshop'),
          _field('facebook_page', 'Facebook page'),
          SwitchListTile(
            key: const Key('shopOpen'),
            contentPadding: EdgeInsets.zero,
            title: const Text('Shop is open'),
            subtitle: const Text('When off, buyers don\'t see your shop'),
            value: _open,
            onChanged: (v) => setState(() => _open = v),
          ),
          SwitchListTile(
            key: const Key('shopAutoApprove'),
            contentPadding: EdgeInsets.zero,
            title: const Text('Approve creators automatically'),
            subtitle: const Text('Lets creators promote your products without asking you first'),
            value: _autoApprove,
            onChanged: (v) => setState(() => _autoApprove = v),
          ),
          if (_error != null) Padding(padding: const EdgeInsets.only(top: 8), child: Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error))),
          const SizedBox(height: 12),
          FilledButton(onPressed: _busy || widget.store.brandId == null ? null : _save, child: Text(_busy ? 'Saving…' : 'Save shop details')),
        ]),
      ),
    );
  }
}
