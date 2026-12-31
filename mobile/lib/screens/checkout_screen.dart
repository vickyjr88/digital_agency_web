import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../api/api_client.dart';
import '../config.dart';
import '../models/order.dart';
import '../state/cart.dart';
import '../widgets/common.dart';

/// Name, phone and delivery area, then the order is saved and handed to WhatsApp.
class CheckoutScreen extends StatefulWidget {
  const CheckoutScreen({super.key});

  static Future<void> open(BuildContext context) =>
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => const CheckoutScreen()));

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  final _form = GlobalKey<FormState>();
  late final Cart cart = context.read<Cart>();
  late final _name = TextEditingController(text: cart.customer.name);
  late final _phone = TextEditingController(text: cart.customer.phone);
  late final _area = TextEditingController(text: cart.customer.deliveryArea);
  final _notes = TextEditingController();
  bool _sending = false;
  String? _error;

  @override
  void dispose() {
    for (final c in [_name, _phone, _area, _notes]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _send() async {
    if (!_form.currentState!.validate()) return;
    setState(() {
      _sending = true;
      _error = null;
    });
    final api = context.read<ApiClient>();
    final customer = Customer(name: _name.text, phone: _phone.text, deliveryArea: _area.text, notes: _notes.text);
    try {
      final receipt = await api.whatsappCheckout(customer, cart.lines.map((l) => l.toOrderItem()).toList());
      await cart.rememberCustomer(customer);
      // Signed in: keep the details on the account too, as the website does.
      if (api.token != null) unawaited(api.saveDetails(phone: customer.phone.trim(), deliveryArea: customer.deliveryArea.trim()).catchError((_) {}));
      // Signed out: keep the reference, so signing in later adds the order to the account.
      if (api.token == null) await cart.rememberUnclaimed(receipt.reference, customer.phone);
      cart.clear();
      if (!mounted) return;
      Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => OrderSentScreen(receipt: receipt)));
      // With one store, go straight to WhatsApp, as the web shop does.
      if (receipt.stores.length == 1) {
        api.shopEvent('whatsapp', detail: 'send_order');
        openExternal(context, receipt.stores.first.whatsappUrl);
      }
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Your details')),
      body: Form(
        key: _form,
        child: ListView(padding: const EdgeInsets.all(16), children: [
          Text(
            'The store confirms your order, delivery and payment with you on WhatsApp.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _name,
            decoration: const InputDecoration(labelText: 'Your name', border: OutlineInputBorder()),
            textCapitalization: TextCapitalization.words,
            autofillHints: const [AutofillHints.name],
            maxLength: 120,
            validator: (v) => (v ?? '').trim().length < 2 ? 'Enter your name.' : null,
          ),
          const SizedBox(height: 8),
          TextFormField(
            controller: _phone,
            decoration: const InputDecoration(labelText: 'Phone number', hintText: '0712 345 678', border: OutlineInputBorder()),
            keyboardType: TextInputType.phone,
            autofillHints: const [AutofillHints.telephoneNumber],
            maxLength: 30,
            validator: (v) => (v ?? '').replaceAll(RegExp(r'\D'), '').length < 9 ? 'Enter a phone number the store can reach.' : null,
          ),
          const SizedBox(height: 8),
          TextFormField(
            controller: _area,
            decoration: const InputDecoration(labelText: 'Delivery area (optional)', hintText: 'e.g. Westlands, Nairobi', border: OutlineInputBorder()),
            maxLength: 200,
          ),
          const SizedBox(height: 8),
          TextFormField(
            controller: _notes,
            decoration: const InputDecoration(labelText: 'Notes for the store (optional)', border: OutlineInputBorder()),
            maxLines: 3,
            maxLength: 500,
          ),
          if (_error != null) ...[
            const SizedBox(height: 8),
            Text(_error!, style: TextStyle(color: theme.colorScheme.error)),
          ],
          const SizedBox(height: 16),
          FilledButton.icon(
            style: FilledButton.styleFrom(backgroundColor: VoltColors.whatsapp, foregroundColor: Colors.white, minimumSize: const Size.fromHeight(52)),
            onPressed: _sending ? null : _send,
            icon: _sending
                ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                : const Icon(Icons.chat),
            label: Text(_sending ? 'Saving your order…' : 'Send order on WhatsApp'),
          ),
          const SizedBox(height: 4),
          Center(
            child: TextButton(
              onPressed: () => openExternal(context, privacyLink),
              child: const Text('How we use your details: privacy policy'),
            ),
          ),
        ]),
      ),
    );
  }
}

/// After the order is saved: the reference, and the message to send each store.
class OrderSentScreen extends StatelessWidget {
  const OrderSentScreen({super.key, required this.receipt});
  final OrderReceipt receipt;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Order saved')),
      body: ListView(padding: const EdgeInsets.all(24), children: [
        const Icon(Icons.check_circle, size: 64, color: Colors.green),
        const SizedBox(height: 12),
        Text('Reference ${receipt.reference}', textAlign: TextAlign.center, style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
        const SizedBox(height: 8),
        Text(
          'One last step: send the message in WhatsApp so the store can confirm your order.',
          textAlign: TextAlign.center,
          style: theme.textTheme.bodyMedium,
        ),
        const SizedBox(height: 20),
        for (final store in receipt.stores)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: FilledButton.icon(
              style: FilledButton.styleFrom(backgroundColor: VoltColors.whatsapp, foregroundColor: Colors.white, minimumSize: const Size.fromHeight(52)),
              onPressed: () {
                context.read<ApiClient>().shopEvent('whatsapp', detail: 'send_order');
                openExternal(context, store.whatsappUrl);
              },
              icon: const Icon(Icons.chat),
              label: Text(receipt.stores.length == 1 ? 'Send on WhatsApp' : 'Send to ${store.storeName}'),
            ),
          ),
        const SizedBox(height: 8),
        TextButton(onPressed: () => Navigator.of(context).popUntil((r) => r.isFirst), child: const Text('Back to the shop')),
      ]),
    );
  }
}
