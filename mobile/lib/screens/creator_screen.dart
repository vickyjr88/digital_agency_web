import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

import '../api/api_client.dart';
import '../config.dart';
import '../models/money.dart';
import '../models/product.dart';
import '../models/seller.dart';
import '../state/session.dart';
import '../widgets/common.dart';
import 'account_screen.dart';
import 'creator_shop_screen.dart';
import 'promote_products_screen.dart';

/// Where a creator sets up their profile. It needs a desk-sized form, so it stays on the website for now.
const String creatorSetupLink = '$siteOrigin/influencer/onboarding';

void openCreator(BuildContext context) => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const CreatorScreen()));

/// The address a creator shares: the product on volt254.co.ke with their code, which credits them for 30 days.
String creatorShareLink(String slug, String code) => '${productLink(slug)}?ref=${Uri.encodeQueryComponent(code)}';

/// A creator's earnings and product links, as on the website's Promote & earn pages.
class CreatorScreen extends StatefulWidget {
  const CreatorScreen({super.key});
  @override
  State<CreatorScreen> createState() => _CreatorScreenState();
}

class _CreatorScreenState extends State<CreatorScreen> {
  bool? _creator;
  String? _creatorId;
  CreatorStats? _stats;
  List<CreatorLink>? _links;
  int _days = 30;
  String? _error;
  bool? _wasSignedIn;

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
    setState(() => _error = null);
    final api = context.read<ApiClient>();
    try {
      final id = await api.creatorId();
      if (id == null) {
        if (mounted) setState(() => _creator = false);
        return;
      }
      _creatorId = id;
      final results = await Future.wait([api.creatorStats(days: _days), api.creatorLinks()]);
      if (!mounted) return;
      setState(() {
        _creator = true;
        _stats = results[0] as CreatorStats;
        _links = results[1] as List<CreatorLink>;
      });
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    }
  }

  @override
  Widget build(BuildContext context) {
    final signedIn = context.watch<Session>().signedIn;
    return Scaffold(
      appBar: AppBar(title: const Text('Promote and earn')),
      body: _body(signedIn),
    );
  }

  Widget _body(bool signedIn) {
    if (!signedIn) {
      return MessageView(
        icon: Icons.campaign_outlined,
        title: 'Sign in to promote products',
        body: 'Creators earn a share of each sale made through their link.',
        action: 'Sign in',
        onAction: () => openAccount(context),
      );
    }
    if (_error != null) return MessageView(icon: Icons.wifi_off, title: 'Your earnings did not load', body: _error, action: 'Try again', onAction: _load);
    if (_creator == null) return const Center(child: CircularProgressIndicator());
    if (_creator == false) {
      return MessageView(
        icon: Icons.campaign_outlined,
        title: 'Set up your creator profile',
        body: 'Add your Instagram or TikTok on the Volt254 website once. Then ask sellers to promote their products, and share your links from here.',
        action: 'Set up on the website',
        onAction: () => openExternal(context, creatorSetupLink),
      );
    }
    final stats = _stats!;
    final links = _links ?? const <CreatorLink>[];
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text('Earnings', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          SegmentedButton<int>(
            showSelectedIcon: false,
            segments: const [
              ButtonSegment(value: 7, label: Text('7 days')),
              ButtonSegment(value: 30, label: Text('30 days')),
              ButtonSegment(value: 90, label: Text('90 days')),
            ],
            selected: {_days},
            onSelectionChanged: (s) {
              setState(() => _days = s.first);
              _load();
            },
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _Stat(label: 'Earned', value: formatMoney(stats.earned)),
              _Stat(label: 'Waiting to be paid', value: formatMoney(stats.pending)),
              _Stat(label: 'Clicks', value: '${stats.clicks}'),
              _Stat(label: 'Orders', value: '${stats.orders}', note: '${stats.fulfilled} fulfilled'),
            ],
          ),
          const SizedBox(height: 8),
          Text('Withdrawing your earnings is on the Volt254 website.', style: Theme.of(context).textTheme.bodySmall),
          if (_creatorId != null)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.storefront_outlined),
              title: const Text('My creator page'),
              subtitle: const Text('All your picks on one page to share'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => CreatorShopScreen(creatorId: _creatorId!))),
            ),
          const SizedBox(height: 20),
          Text('My links', style: Theme.of(context).textTheme.titleMedium),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.search),
            title: const Text('Find products to promote'),
            subtitle: const Text('Ask sellers, then share your link'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () async {
              await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const PromoteProductsScreen()));
              _load();
            },
          ),
          if (links.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 8),
              child: Text('No links yet. When a seller approves you, your link shows here.'),
            ),
          for (final l in links)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: SizedBox(width: 48, height: 48, child: NetImage(l.thumbnail)),
              ),
              title: Text(l.productName, maxLines: 2, overflow: TextOverflow.ellipsis),
              subtitle: Text(
                [
                  if (l.commission != null) l.commission!,
                  '${l.clicks} ${l.clicks == 1 ? 'click' : 'clicks'}, ${l.orders} ${l.orders == 1 ? 'order' : 'orders'}',
                  if (l.earned > 0) '${formatMoney(l.earned)} earned',
                ].join(' · '),
              ),
              trailing: l.slug == null ? null : _LinkActions(name: l.productName, link: creatorShareLink(l.slug!, l.code)),
            ),
        ],
      ),
    );
  }
}

class _LinkActions extends StatelessWidget {
  const _LinkActions({required this.name, required this.link});
  final String name;
  final String link;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      IconButton(
        tooltip: 'Copy link',
        icon: const Icon(Icons.copy_outlined),
        onPressed: () async {
          await Clipboard.setData(ClipboardData(text: link));
          if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Link copied')));
        },
      ),
      IconButton(
        tooltip: 'Share link',
        icon: const Icon(Icons.share_outlined),
        onPressed: () => SharePlus.instance.share(ShareParams(text: '$name on $storeName\n$link')),
      ),
    ],
  );
}

class _Stat extends StatelessWidget {
  const _Stat({required this.label, required this.value, this.note});
  final String label;
  final String value;
  final String? note;

  @override
  Widget build(BuildContext context) => Container(
    width: 160,
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: Theme.of(context).dividerColor),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: Theme.of(context).textTheme.bodySmall),
        FittedBox(child: Text(value, style: Theme.of(context).textTheme.titleLarge)),
        if (note != null) Text(note!, style: Theme.of(context).textTheme.bodySmall),
      ],
    ),
  );
}

/// On a product page: the creator's link if they have one, or a request to the seller.
Future<void> showPromoteSheet(BuildContext context, Product product) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  builder: (_) => Padding(
    padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
    child: _PromoteSheet(product: product),
  ),
);

class _PromoteSheet extends StatefulWidget {
  const _PromoteSheet({required this.product});
  final Product product;
  @override
  State<_PromoteSheet> createState() => _PromoteSheetState();
}

class _PromoteSheetState extends State<_PromoteSheet> {
  bool? _creator;
  CreatorLink? _link;
  String? _request; // pending, approved or rejected
  String? _error;
  bool _busy = false;
  final _message = TextEditingController();

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _message.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final api = context.read<ApiClient>();
    try {
      final creator = await api.isCreator();
      CreatorLink? link;
      String? request;
      if (creator) {
        final results = await Future.wait([api.creatorLinks(), api.promoteRequests()]);
        link = (results[0] as List<CreatorLink>).where((l) => l.productId == widget.product.id).firstOrNull;
        request = (results[1] as Map<String, String>)[widget.product.id];
      }
      if (!mounted) return;
      setState(() {
        _creator = creator;
        _link = link;
        _request = request;
      });
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    }
  }

  Future<void> _ask() async {
    setState(() => _busy = true);
    try {
      final message = _message.text.trim();
      final answer = await context.read<ApiClient>().askToPromote(widget.product.id, message: message.isEmpty ? null : message);
      if (!mounted) return;
      if (answer == 'approved') {
        await _load();
        return;
      }
      setState(() => _request = answer);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final signedIn = context.watch<Session>().signedIn;
    Widget content;
    if (!signedIn) {
      content = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text('Sign in to promote this product and earn from each sale.'),
          const SizedBox(height: 12),
          FilledButton(onPressed: () => openAccount(context), child: const Text('Sign in')),
        ],
      );
    } else if (_error != null) {
      content = Text(_error!, style: TextStyle(color: theme.colorScheme.error));
    } else if (_creator == null) {
      content = const Center(
        child: Padding(padding: EdgeInsets.all(16), child: CircularProgressIndicator()),
      );
    } else if (_creator == false) {
      content = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text('Set up your creator profile on the Volt254 website first. It takes your Instagram or TikTok.'),
          const SizedBox(height: 12),
          FilledButton(onPressed: () => openExternal(context, creatorSetupLink), child: const Text('Set up on the website')),
        ],
      );
    } else if (_link != null) {
      final link = creatorShareLink(widget.product.slug, _link!.code);
      content = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Your link${_link!.commission != null ? ' · ${_link!.commission}' : ''}', style: theme.textTheme.bodySmall),
          SelectableText(link),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [_LinkActions(name: widget.product.name, link: link)],
          ),
        ],
      );
    } else if (_request == 'pending') {
      content = const Text('You asked the seller. Your link shows here and in Promote and earn once they approve.');
    } else if (_request == 'rejected') {
      content = const Text('The seller declined your request for this product.');
    } else {
      content = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text('Ask the seller to let you promote this product. You earn a share of each sale made through your link.'),
          const SizedBox(height: 12),
          TextField(
            key: const Key('promoteMessage'),
            controller: _message,
            minLines: 2,
            maxLines: 4,
            decoration: const InputDecoration(
              labelText: 'Message to the seller (optional)',
              hintText: 'Where you post and who follows you',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          FilledButton(onPressed: _busy ? null : _ask, child: const Text('Ask to promote')),
        ],
      );
    }
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Promote and earn', style: theme.textTheme.titleLarge),
            const SizedBox(height: 8),
            content,
          ],
        ),
      ),
    );
  }
}
