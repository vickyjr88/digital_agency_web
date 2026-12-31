import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../api/api_client.dart';
import '../config.dart';
import '../models/order.dart';
import '../state/cart.dart';
import 'creator_screen.dart';
import 'open_shop_screen.dart';

/// The first thing a new account sees, as the website's welcome page: what they want to do, where orders reach them,
/// and confirming their email. Every step can be skipped.
class WelcomeScreen extends StatefulWidget {
  const WelcomeScreen({super.key});
  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

const _goals = <(String, IconData, String, String)>[
  ('shop', Icons.shopping_bag_outlined, 'Shop', 'Browse, order on WhatsApp and keep track of orders.'),
  ('sell', Icons.storefront_outlined, 'Sell my products', 'Open a shop. Takes about three minutes.'),
  ('earn', Icons.campaign_outlined, 'Promote and earn', 'Share products with your own link and earn commission.'),
];

class _WelcomeScreenState extends State<WelcomeScreen> {
  int _step = 0;
  final _picked = <String>{'shop'};
  late final TextEditingController _phone;
  late final TextEditingController _area;
  final _code = TextEditingController();
  String? _email;
  bool _askEmail = false;
  bool _codeSent = false;
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final customer = context.read<Cart>().customer;
    _phone = TextEditingController(text: customer.phone);
    _area = TextEditingController(text: customer.deliveryArea);
    context
        .read<ApiClient>()
        .emailStatus()
        .then((s) {
          if (!mounted) return;
          setState(() {
            _email = s.email;
            _askEmail = !s.verified && s.canSend;
          });
        })
        .catchError((_) {});
  }

  @override
  void dispose() {
    for (final c in [_phone, _area, _code]) {
      c.dispose();
    }
    super.dispose();
  }

  int get _stepCount => _askEmail ? 3 : 2;

  Future<void> _saveDetails({required bool keep}) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    final api = context.read<ApiClient>();
    final cart = context.read<Cart>();
    try {
      final phone = _phone.text.trim();
      final area = _area.text.trim();
      if (keep && (phone.isNotEmpty || area.isNotEmpty)) {
        await api.saveDetails(phone: phone, deliveryArea: area, onboarded: true);
        await cart.rememberCustomer(Customer(name: cart.customer.name, phone: phone, deliveryArea: area));
      } else {
        await api.saveDetails(onboarded: true);
      }
      if (!mounted) return;
      if (_askEmail) {
        setState(() => _step = 2);
      } else {
        _leave();
      }
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _sendCode() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final already = await context.read<ApiClient>().sendEmailCode();
      if (!mounted) return;
      if (already) {
        _leave();
      } else {
        setState(() => _codeSent = true);
      }
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _confirm() async {
    if (_code.text.trim().length < 6) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await context.read<ApiClient>().confirmEmail(_code.text);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Email confirmed')));
      _leave();
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// Goes on to what they picked: opening a shop first, then promoting, otherwise back to the shop.
  void _leave() {
    final navigator = Navigator.of(context);
    if (_picked.contains('sell')) {
      navigator.pushReplacement(MaterialPageRoute<void>(builder: (_) => const OpenShopScreen()));
    } else if (_picked.contains('earn')) {
      navigator.pushReplacement(MaterialPageRoute<void>(builder: (_) => const CreatorScreen()));
    } else {
      navigator.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final (title, intro, body) = switch (_step) {
      0 => ('Welcome to $storeName', 'What would you like to do? Pick as many as you like. You can change your mind later.', _goalsStep()),
      1 => ('Where should orders reach you?', 'We fill these in at checkout so you don\'t type them each time.', _detailsStep()),
      _ => ('Confirm your email', 'So orders and downloads bought with it show in your account.', _emailStep()),
    };
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: Text('Step ${_step + 1} of $_stepCount'),
        leading: _step == 1 ? IconButton(tooltip: 'Back', icon: const Icon(Icons.arrow_back), onPressed: () => setState(() => _step = 0)) : null,
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(title, style: theme.textTheme.headlineSmall),
          const SizedBox(height: 6),
          Text(intro),
          const SizedBox(height: 20),
          body,
          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Text(_error!, style: TextStyle(color: theme.colorScheme.error)),
            ),
        ],
      ),
    );
  }

  Widget _goalsStep() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      for (final (id, icon, name, about) in _goals)
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: CheckboxListTile(
            key: Key('goal_$id'),
            value: _picked.contains(id),
            onChanged: (v) => setState(() => v == true ? _picked.add(id) : _picked.remove(id)),
            secondary: Icon(icon),
            title: Text(name),
            subtitle: Text(about),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: BorderSide(color: Theme.of(context).dividerColor),
            ),
          ),
        ),
      const SizedBox(height: 8),
      FilledButton(onPressed: () => setState(() => _step = 1), child: const Text('Continue')),
    ],
  );

  Widget _detailsStep() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      TextField(
        key: const Key('welcomePhone'),
        controller: _phone,
        keyboardType: TextInputType.phone,
        decoration: const InputDecoration(labelText: 'Phone number', helperText: 'The one you use on WhatsApp.', border: OutlineInputBorder()),
      ),
      const SizedBox(height: 12),
      TextField(
        key: const Key('welcomeArea'),
        controller: _area,
        decoration: const InputDecoration(labelText: 'Delivery area', hintText: 'e.g. Kilimani, Nairobi', border: OutlineInputBorder()),
      ),
      const SizedBox(height: 16),
      FilledButton(onPressed: _busy ? null : () => _saveDetails(keep: true), child: const Text('Save and continue')),
      TextButton(onPressed: _busy ? null : () => _saveDetails(keep: false), child: const Text('Skip for now')),
    ],
  );

  Widget _emailStep() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(_codeSent ? 'We sent a 6-digit code to $_email. It works for 30 minutes.' : 'We\'ll email a 6-digit code to $_email.'),
      const SizedBox(height: 12),
      if (_codeSent) ...[
        TextField(
          key: const Key('welcomeCode'),
          controller: _code,
          keyboardType: TextInputType.number,
          maxLength: 6,
          decoration: const InputDecoration(labelText: 'Code', border: OutlineInputBorder()),
          onSubmitted: (_) => _confirm(),
        ),
        FilledButton(onPressed: _busy ? null : _confirm, child: const Text('Confirm')),
      ] else
        FilledButton(onPressed: _busy ? null : _sendCode, child: const Text('Email me a code')),
      TextButton(onPressed: _busy ? null : _leave, child: const Text('Do this later')),
    ],
  );
}
