import 'package:material_ui/material_ui.dart';

import '../widgets/common.dart';

void openFaq(BuildContext context) => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const FaqScreen()));

/// Questions about Volt254. The first five follow the website's shop answers (src/components/shop/shopFacts.js),
/// in the app's own button names; the rest are about what the app does.
const faqs = <(String, String)>[
  (
    'What is Volt254?',
    'Volt254 is an online shop for Kenya. You browse products and order on WhatsApp. The shop confirms the price and delivery in the chat. Prices are in Kenyan shillings (KES).',
  ),
  (
    'What can I buy on Volt254?',
    'Volt254 lists computers and laptops, smartphones and gadgets, clothing and accessories, and e-books and guides. Some items show a price in KES. Others say price on request, and the shop confirms the latest price on a call or on WhatsApp before you order.',
  ),
  (
    'How do I order on Volt254?',
    'Tap Add to cart on the product, then Order on WhatsApp in the cart. For an item with no public price, tap Ask for the price on WhatsApp. Digital products are bought on the product page. WhatsApp is there if you have a question.',
  ),
  ('How much does delivery cost?', 'Delivery cost is confirmed in the WhatsApp chat. It depends on the item and your town in Kenya.'),
  ('What currency does Volt254 use?', 'Volt254 prices are in Kenyan shillings, written as KES.'),
  (
    'Can I pay in the app?',
    'Yes, for products with a price. Tap Buy now and pay online on the product page and pay with Paystack. Your order shows in My orders.',
  ),
  (
    'Where do I find what I ordered or downloaded?',
    'Open Your account, then My orders or My downloads. Orders you sent from this phone before signing in join your account when you sign in. Downloads show once your email is confirmed.',
  ),
  (
    'I forgot my password. What do I do?',
    'On the sign-in screen, tap Forgot your password? We email you a 6-digit code that works for 30 minutes. Type it with a new password and you are signed in.',
  ),
  (
    'How do I sell on Volt254?',
    'Open Sell on Volt254 and open your shop in two short steps: your shop\'s name, then your WhatsApp number. Then add products with pictures. Orders reach you on WhatsApp and in your shop\'s Orders tab.',
  ),
  (
    'How do creators earn?',
    'Set up a creator profile on the Volt254 website, then ask sellers to let you promote their products. Share your link, and you earn a share of each sale made through it. Your earnings show in Promote and earn.',
  ),
  (
    'How do I delete my account?',
    'Open Your account and tap Delete account. It deletes your account, saved products and details for good. The delete-data page on the website explains how to ask for anything else to be removed.',
  ),
];

class FaqScreen extends StatelessWidget {
  const FaqScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Questions')),
      body: ListView(padding: const EdgeInsets.symmetric(vertical: 8), children: [
        for (final (question, answer) in faqs)
          ExpansionTile(
            title: Text(question, style: theme.textTheme.titleSmall),
            expandedCrossAxisAlignment: CrossAxisAlignment.start,
            childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            children: [Text(answer)],
          ),
        const Divider(),
        ListTile(
          leading: const Icon(Icons.mail_outline),
          title: const Text('Still stuck? Email Volt254'),
          subtitle: const Text('info@vitaldigitalmedia.net'),
          onTap: () => openExternal(context, 'mailto:info@vitaldigitalmedia.net'),
        ),
      ]),
    );
  }
}
