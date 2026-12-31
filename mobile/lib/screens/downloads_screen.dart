import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../api/api_client.dart';
import '../models/order.dart';
import '../state/session.dart';
import '../widgets/common.dart';
import 'account_screen.dart';

void openDownloads(BuildContext context) =>
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const DownloadsScreen()));

/// Digital products bought with the account's email, as on the website's Digital library page.
/// The server shows them only once the email address is confirmed, so this screen confirms it first.
class DownloadsScreen extends StatefulWidget {
  const DownloadsScreen({super.key});
  @override
  State<DownloadsScreen> createState() => _DownloadsScreenState();
}

class _DownloadsScreenState extends State<DownloadsScreen> {
  String? _email;
  bool? _verified;
  List<DigitalPurchase>? _purchases;
  String? _error;
  bool? _wasSignedIn;
  bool _codeSent = false;
  bool _busy = false;
  final _code = TextEditingController();

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final signedIn = context.watch<Session>().signedIn;
    if (signedIn != _wasSignedIn) {
      _wasSignedIn = signedIn;
      if (signedIn) _load();
    }
  }

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _error = null);
    final api = context.read<ApiClient>();
    try {
      final status = await api.emailStatus();
      final purchases = status.verified ? await api.myDownloads(status.email) : null;
      if (!mounted) return;
      setState(() {
        _email = status.email;
        _verified = status.verified;
        _purchases = purchases;
      });
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    }
  }

  Future<void> _sendCode() async {
    setState(() => _busy = true);
    try {
      final already = await context.read<ApiClient>().sendEmailCode();
      if (!mounted) return;
      if (already) {
        await _load();
        return;
      }
      setState(() => _codeSent = true);
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _confirm() async {
    if (_code.text.trim().length < 6) return;
    setState(() => _busy = true);
    try {
      await context.read<ApiClient>().confirmEmail(_code.text);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Email confirmed')));
      await _load();
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final signedIn = context.watch<Session>().signedIn;
    return Scaffold(appBar: AppBar(title: const Text('My downloads')), body: _body(signedIn));
  }

  Widget _body(bool signedIn) {
    if (!signedIn) {
      return MessageView(
        icon: Icons.download_outlined,
        title: 'Sign in to see your downloads',
        body: 'Use the email address you bought with.',
        action: 'Sign in',
        onAction: () => openAccount(context),
      );
    }
    if (_error != null) return MessageView(icon: Icons.wifi_off, title: 'Your downloads did not load', body: _error, action: 'Try again', onAction: _load);
    if (_verified == null) return const Center(child: CircularProgressIndicator());
    if (_verified == false) return _confirmView();
    final purchases = _purchases ?? const <DigitalPurchase>[];
    if (purchases.isEmpty) {
      return MessageView(icon: Icons.download_outlined, title: 'No downloads yet', body: 'Digital products you buy with $_email show here.');
    }
    final api = context.read<ApiClient>();
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(vertical: 8),
        itemCount: purchases.length,
        separatorBuilder: (_, _) => const Divider(height: 1),
        itemBuilder: (_, i) {
          final p = purchases[i];
          return ListTile(
            leading: ClipRRect(borderRadius: BorderRadius.circular(8), child: SizedBox(width: 48, height: 48, child: NetImage(p.thumbnail))),
            title: Text(p.productName),
            subtitle: Text(p.note),
            trailing: p.canDownload
                ? FilledButton.tonal(
                    onPressed: () async {
                      await openExternal(context, api.downloadLink(p.accessToken!));
                      _load();
                    },
                    child: const Text('Download'),
                  )
                : null,
          );
        },
      ),
    );
  }

  Widget _confirmView() => ListView(padding: const EdgeInsets.all(24), children: [
        const Icon(Icons.mark_email_unread_outlined, size: 48),
        const SizedBox(height: 12),
        Text('Confirm your email to see your downloads', style: Theme.of(context).textTheme.titleLarge, textAlign: TextAlign.center),
        const SizedBox(height: 8),
        Text(
          _codeSent ? 'We sent a 6-digit code to $_email. It works for 30 minutes.' : 'Purchases are linked to $_email. We\'ll email you a 6-digit code to show it\'s yours.',
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 20),
        if (_codeSent) ...[
          TextField(
            key: const Key('emailCode'),
            controller: _code,
            keyboardType: TextInputType.number,
            maxLength: 6,
            textAlign: TextAlign.center,
            decoration: const InputDecoration(labelText: 'Code', border: OutlineInputBorder()),
            onSubmitted: (_) => _confirm(),
          ),
          FilledButton(onPressed: _busy ? null : _confirm, child: const Text('Confirm')),
          TextButton(onPressed: _busy ? null : _sendCode, child: const Text('Send a new code')),
        ] else
          FilledButton(onPressed: _busy ? null : _sendCode, child: const Text('Email me a code')),
      ]);
}
