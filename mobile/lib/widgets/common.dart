import 'package:cached_network_image/cached_network_image.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../config.dart';
import '../screens/account_screen.dart';
import '../screens/faq_screen.dart';
import '../screens/my_orders_screen.dart';
import '../screens/sell_screen.dart';

/// A picture from the web that fills its box, with a quiet stand-in while loading or when missing.
class NetImage extends StatelessWidget {
  const NetImage(this.url, {super.key, this.fit = BoxFit.cover, this.icon = Icons.image_outlined});

  final String? url;
  final BoxFit fit;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final placeholder = ColoredBox(
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      child: Center(child: Icon(icon, color: Theme.of(context).colorScheme.outline)),
    );
    if (url == null || !url!.startsWith('http')) return placeholder;
    return CachedNetworkImage(
      imageUrl: url!,
      fit: fit,
      placeholder: (_, _) => placeholder,
      errorWidget: (_, _, _) => placeholder,
    );
  }
}

/// The Volt254 mark: a lightning bolt on the brand's yellow.
class VoltLogo extends StatelessWidget {
  const VoltLogo({super.key, this.size = 30});
  final double size;

  @override
  Widget build(BuildContext context) => Row(mainAxisSize: MainAxisSize.min, children: [
        Container(
          width: size,
          height: size,
          decoration: BoxDecoration(color: VoltColors.volt, borderRadius: BorderRadius.circular(size * 0.22)),
          child: Icon(Icons.bolt, color: VoltColors.ink, size: size * 0.8),
        ),
        const SizedBox(width: 8),
        Text.rich(TextSpan(children: [
          const TextSpan(text: 'Volt', style: TextStyle(color: Colors.white)),
          TextSpan(text: '254', style: TextStyle(color: VoltColors.volt)),
        ]), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 20)),
      ]);
}

/// A full-page message, used for errors and empty lists.
class MessageView extends StatelessWidget {
  const MessageView({super.key, required this.icon, required this.title, this.body, this.action, this.onAction});

  final IconData icon;
  final String title;
  final String? body;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, size: 48, color: theme.colorScheme.outline),
          const SizedBox(height: 12),
          Text(title, style: theme.textTheme.titleMedium, textAlign: TextAlign.center),
          if (body != null) ...[
            const SizedBox(height: 6),
            Text(body!, style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant), textAlign: TextAlign.center),
          ],
          if (action != null && onAction != null) ...[
            const SizedBox(height: 16),
            FilledButton.tonal(onPressed: onAction, child: Text(action!)),
          ],
        ]),
      ),
    );
  }
}

/// Opens a web page or WhatsApp link outside the app. Tells the shopper when it cannot.
Future<void> openExternal(BuildContext context, String url) async {
  final uri = Uri.tryParse(url);
  var opened = false;
  if (uri != null) {
    try {
      opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      opened = false;
    }
  }
  if (!opened && context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('We could not open that link on this phone.')));
  }
}

/// A WhatsApp chat link with the message written in. Numbers like +254 727 206 415 or 0727206415.
String? whatsappLink(String? number, String message) {
  if (number == null) return null;
  var digits = number.replaceAll(RegExp(r'\D'), '');
  if (digits.startsWith('0') && digits.length == 10) digits = '254${digits.substring(1)}';
  if (digits.length < 9) return null;
  return 'https://wa.me/$digits?text=${Uri.encodeComponent(message)}';
}

/// A short sheet about the app: the privacy policy and how to reach Volt254.
Future<void> showAboutVolt(BuildContext context) => showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (sheet) => SafeArea(
        child: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Padding(padding: EdgeInsets.fromLTRB(16, 0, 16, 8), child: VoltLogo()),
          ListTile(
            leading: const Icon(Icons.account_circle_outlined),
            title: const Text('Your account'),
            subtitle: const Text('Sign in, sign out or delete your account'),
            onTap: () {
              Navigator.of(sheet).pop();
              openAccount(context);
            },
          ),
          ListTile(
            leading: const Icon(Icons.receipt_long_outlined),
            title: const Text('My orders'),
            subtitle: const Text('What you ordered, and where each order stands'),
            onTap: () {
              Navigator.of(sheet).pop();
              openMyOrders(context);
            },
          ),
          ListTile(
            leading: const Icon(Icons.storefront_outlined),
            title: const Text('Sell on Volt254'),
            subtitle: const Text('Your shop\'s orders and products'),
            onTap: () {
              Navigator.of(sheet).pop();
              openSell(context);
            },
          ),
          ListTile(
            leading: const Icon(Icons.help_outline),
            title: const Text('Questions'),
            subtitle: const Text('Ordering, paying, selling and your account'),
            onTap: () {
              Navigator.of(sheet).pop();
              openFaq(context);
            },
          ),
          ListTile(
            leading: const Icon(Icons.privacy_tip_outlined),
            title: const Text('Privacy policy'),
            subtitle: const Text('What the app does with your details'),
            onTap: () => openExternal(sheet, privacyLink),
          ),
          ListTile(
            leading: const Icon(Icons.gavel_outlined),
            title: const Text('Terms of service'),
            onTap: () => openExternal(sheet, termsLink),
          ),
          ListTile(
            leading: const Icon(Icons.mail_outline),
            title: const Text('Contact Volt254'),
            subtitle: const Text('info@vitaldigitalmedia.net'),
            onTap: () => openExternal(sheet, 'mailto:info@vitaldigitalmedia.net'),
          ),
          const SizedBox(height: 8),
        ])),
      ),
    );
