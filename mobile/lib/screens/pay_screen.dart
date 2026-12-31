import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../api/api_client.dart';
import '../config.dart';
import '../models/money.dart';
import '../models/order.dart';
import '../models/payment.dart';
import '../models/product.dart';
import '../state/cart.dart';
import '../state/session.dart';
import '../widgets/common.dart';

/// Opens Paystack's page. Swapped for a stand-in in tests.
typedef OpenPaymentPage = Future<bool> Function(Uri url);

Future<bool> openPaymentPage(Uri url) async {
  try {
    return await launchUrl(url, mode: LaunchMode.inAppBrowserView);
  } catch (_) {
    return launchUrl(url, mode: LaunchMode.externalApplication);
  }
}

/// Buy one product and pay online with Paystack (card or M-Pesa), as on the web product page.
class PayScreen extends StatefulWidget {
  const PayScreen({super.key, required this.product, this.variant, this.openPage = openPaymentPage, this.affiliateCode});
  final Product product;
  final Variant? variant;
  final String? affiliateCode;
  final OpenPaymentPage openPage;

  static Future<void> open(BuildContext context, Product product, {Variant? variant, String? affiliateCode}) =>
      Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => PayScreen(product: product, variant: variant, affiliateCode: affiliateCode)));

  @override
  State<PayScreen> createState() => _PayScreenState();
}

enum _Stage { form, paying, paid }

class _PayScreenState extends State<PayScreen> with WidgetsBindingObserver {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _email;
  late final TextEditingController _phone;
  final _notes = TextEditingController();
  int _quantity = 1;
  _Stage _stage = _Stage.form;
  PaymentStart? _payment;
  PaymentResult? _result;
  String? _error;
  String? _note;
  bool _busy = false;

  Product get p => widget.product;
  double get _unit => widget.variant?.price ?? p.price ?? 0;
  double get _total => _unit * _quantity;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final customer = context.read<Cart>().customer;
    _name = TextEditingController(text: customer.name.isNotEmpty ? customer.name : context.read<Session>().account?.name ?? '');
    _email = TextEditingController(text: context.read<Session>().account?.email ?? '');
    _phone = TextEditingController(text: customer.phone);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    for (final c in [_name, _email, _phone, _notes]) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Back from Paystack's page: see whether the payment went through.
    if (state == AppLifecycleState.resumed && _stage == _Stage.paying && !_busy) _check();
  }

  Future<void> _start() async {
    if (!_form.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    final api = context.read<ApiClient>();
    final cart = context.read<Cart>();
    final phone = _phone.text.trim().isEmpty ? null : paymentPhone(_phone.text);
    try {
      final payment = await api.startPayment(
        productId: p.id,
        variantId: widget.variant?.id,
        quantity: _quantity,
        name: _name.text,
        email: _email.text,
        phone: phone,
        notes: _notes.text,
        digital: p.isDigital,
        affiliateCode: widget.affiliateCode,
      );
      if (_name.text.trim().isNotEmpty || phone != null) {
        cart.rememberCustomer(Customer(name: _name.text, phone: _phone.text.trim(), deliveryArea: cart.customer.deliveryArea));
      }
      if (!mounted) return;
      setState(() {
        _payment = payment;
        _stage = _Stage.paying;
        _note = null;
      });
      await _openPage();
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _openPage() async {
    final url = Uri.tryParse(_payment?.url ?? '');
    final opened = url != null && await widget.openPage(url);
    if (!opened && mounted) setState(() => _error = 'The payment page did not open on this phone. Try again.');
  }

  Future<void> _check() async {
    final payment = _payment;
    if (payment == null) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final result = await context.read<ApiClient>().checkPayment(payment.reference);
      if (!mounted) return;
      setState(() {
        if (result.paid) {
          _result = result;
          _stage = _Stage.paid;
        } else {
          _note = 'We haven\'t seen your payment yet. If you paid, wait a moment and check again.';
        }
      });
    } catch (e) {
      if (mounted) setState(() => _note = 'We couldn\'t check the payment just now. ${e.toString()}');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(_stage == _Stage.paid ? 'Paid' : 'Pay online')),
      body: switch (_stage) {
        _Stage.form => _formView(context),
        _Stage.paying => _payingView(context),
        _Stage.paid => _paidView(context),
      },
    );
  }

  Widget _summary(BuildContext context) {
    final theme = Theme.of(context);
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: ClipRRect(borderRadius: BorderRadius.circular(8), child: SizedBox(width: 56, height: 56, child: NetImage(p.thumbnail))),
      title: Text(widget.variant == null ? p.name : '${p.name} (${widget.variant!.name})', maxLines: 2, overflow: TextOverflow.ellipsis),
      subtitle: Text(p.storeName ?? '', style: theme.textTheme.bodySmall),
      trailing: Text(formatMoney(_total, p.currency), style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
    );
  }

  Widget _formView(BuildContext context) {
    final theme = Theme.of(context);
    const gap = SizedBox(height: 12);
    return Form(
      key: _form,
      child: ListView(padding: const EdgeInsets.all(16), children: [
        _summary(context),
        if (!p.isDigital) ...[
          gap,
          Row(children: [
            Text('Quantity', style: theme.textTheme.titleSmall),
            const Spacer(),
            IconButton(tooltip: 'Fewer', onPressed: _quantity > 1 ? () => setState(() => _quantity--) : null, icon: const Icon(Icons.remove)),
            Text('$_quantity', key: const Key('payQuantity'), style: theme.textTheme.titleMedium),
            IconButton(tooltip: 'More', onPressed: _quantity < 20 ? () => setState(() => _quantity++) : null, icon: const Icon(Icons.add)),
          ]),
        ],
        const Divider(height: 32),
        TextFormField(
          key: const Key('payName'),
          controller: _name,
          decoration: const InputDecoration(labelText: 'Your name', border: OutlineInputBorder()),
          textCapitalization: TextCapitalization.words,
          autofillHints: const [AutofillHints.name],
          validator: (v) => (v ?? '').trim().length < 2 ? 'Enter your name.' : null,
        ),
        gap,
        TextFormField(
          key: const Key('payEmail'),
          controller: _email,
          decoration: InputDecoration(
            labelText: 'Email address',
            helperText: p.isDigital ? 'Your download link and receipt go here' : 'Your receipt goes here',
            border: const OutlineInputBorder(),
          ),
          keyboardType: TextInputType.emailAddress,
          autofillHints: const [AutofillHints.email],
          validator: (v) => RegExp(r'^\S+@\S+\.\S+$').hasMatch((v ?? '').trim()) ? null : 'Enter your email address.',
        ),
        gap,
        TextFormField(
          key: const Key('payPhone'),
          controller: _phone,
          decoration: InputDecoration(
            labelText: p.isDigital ? 'Phone number (optional)' : 'Phone number',
            helperText: p.isDigital ? null : 'The store calls or texts this number about delivery',
            border: const OutlineInputBorder(),
          ),
          keyboardType: TextInputType.phone,
          autofillHints: const [AutofillHints.telephoneNumber],
          validator: (v) {
            final text = (v ?? '').trim();
            if (text.isEmpty) return p.isDigital ? null : 'Enter your phone number.';
            return paymentPhone(text) == null ? 'Enter a Kenyan mobile number, like 0712 345 678.' : null;
          },
        ),
        if (!p.isDigital) ...[
          gap,
          TextFormField(
            key: const Key('payNotes'),
            controller: _notes,
            decoration: const InputDecoration(labelText: 'Delivery area and notes (optional)', border: OutlineInputBorder()),
            maxLines: 2,
          ),
        ],
        if (_error != null) ...[
          gap,
          Text(_error!, style: TextStyle(color: theme.colorScheme.error)),
        ],
        const SizedBox(height: 16),
        FilledButton.icon(
          key: const Key('payButton'),
          style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
          onPressed: _busy ? null : _start,
          icon: const Icon(Icons.lock_outline),
          label: Text(_busy ? 'Please wait…' : 'Pay ${formatMoney(_total, p.currency)} with Paystack'),
        ),
        const SizedBox(height: 8),
        Text(
          'You pay on Paystack\'s secure page, by card or M-Pesa. Volt254 never sees your card.',
          style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
          textAlign: TextAlign.center,
        ),
      ]),
    );
  }

  Widget _payingView(BuildContext context) {
    final theme = Theme.of(context);
    return ListView(padding: const EdgeInsets.all(16), children: [
      _summary(context),
      const SizedBox(height: 16),
      Text('Finish paying on the Paystack page, then come back here. We check the payment when you return.',
          style: theme.textTheme.bodyLarge),
      if (_note != null) ...[
        const SizedBox(height: 12),
        Text(_note!, key: const Key('payNote'), style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.error)),
      ],
      if (_error != null) ...[
        const SizedBox(height: 12),
        Text(_error!, style: TextStyle(color: theme.colorScheme.error)),
      ],
      const SizedBox(height: 20),
      FilledButton(
        style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
        onPressed: _busy ? null : _check,
        child: Text(_busy ? 'Checking…' : 'I\'ve paid, check now'),
      ),
      const SizedBox(height: 8),
      OutlinedButton(onPressed: _busy ? null : _openPage, child: const Text('Open the payment page again')),
    ]);
  }

  Widget _paidView(BuildContext context) {
    final theme = Theme.of(context);
    final r = _result!;
    final chat = whatsappLink(r.storeWhatsapp ?? p.storeWhatsapp, 'Hi, I just paid for ${p.name} on $storeName. Order ${r.orderNumber ?? ''}.');
    return ListView(padding: const EdgeInsets.all(24), children: [
      const Icon(Icons.check_circle, color: Colors.green, size: 64),
      const SizedBox(height: 12),
      Text('Payment received', style: theme.textTheme.headlineSmall, textAlign: TextAlign.center),
      if (r.orderNumber != null) ...[
        const SizedBox(height: 6),
        Text('Order ${r.orderNumber}', key: const Key('paidOrder'), style: theme.textTheme.titleMedium, textAlign: TextAlign.center),
      ],
      const SizedBox(height: 12),
      Text(
        p.isDigital
            ? 'Download it below. The link is also in the email Paystack sends.'
            : '${p.storeName ?? 'The store'} has your order and will contact you about delivery.',
        style: theme.textTheme.bodyMedium,
        textAlign: TextAlign.center,
      ),
      const SizedBox(height: 24),
      if (r.downloadUrl != null)
        FilledButton.icon(
          style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
          onPressed: () => openExternal(context, r.downloadUrl!),
          icon: const Icon(Icons.download),
          label: Text(r.downloadName == null ? 'Download' : 'Download ${r.downloadName}'),
        ),
      if (!p.isDigital && chat != null)
        OutlinedButton.icon(
          style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48)),
          onPressed: () => openExternal(context, chat),
          icon: const Icon(Icons.chat_outlined, color: VoltColors.whatsapp),
          label: const Text('Message the store on WhatsApp'),
        ),
      const SizedBox(height: 8),
      TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Back to the product')),
    ]);
  }
}
