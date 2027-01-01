import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../config.dart';
import '../services/push.dart';
import '../state/session.dart';
import '../widgets/common.dart';
import 'forgot_password_screen.dart';
import 'creator_screen.dart';
import 'downloads_screen.dart';
import 'my_orders_screen.dart';
import 'sell_screen.dart';
import 'welcome_screen.dart';

/// Opens the account screen.
void openAccount(BuildContext context) =>
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const AccountScreen()));

/// Sign in, create an account, sign out or delete the account.
class AccountScreen extends StatelessWidget {
  const AccountScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final session = context.watch<Session>();
    return Scaffold(
      appBar: AppBar(title: Text(session.signedIn ? 'Your account' : 'Sign in')),
      body: session.signedIn ? const _SignedIn() : const _SignInForm(),
    );
  }
}

class _SignInForm extends StatefulWidget {
  const _SignInForm();
  @override
  State<_SignInForm> createState() => _SignInFormState();
}

class _SignInFormState extends State<_SignInForm> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _creating = false;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    final session = context.read<Session>();
    // Captured now: this form is replaced by the signed-in view as soon as the account exists.
    final navigator = Navigator.of(context);
    try {
      if (_creating) {
        await session.createAccount(_name.text, _email.text, _password.text);
        navigator.push(MaterialPageRoute<void>(builder: (_) => const WelcomeScreen()));
      } else {
        await session.signIn(_email.text, _password.text);
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(_creating ? 'Account created. Your saved products are on it now.' : 'Signed in. Your saved products are on your account.')));
      }
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Form(
      key: _form,
      child: ListView(padding: const EdgeInsets.all(16), children: [
        Text(
          'Sign in to keep your saved products on your Volt254 account, so they show on any phone you sign in on, '
          'and to add products to your shop if you sell on Volt254. You can still shop and order without an account.',
          style: theme.textTheme.bodyMedium,
        ),
        const SizedBox(height: 16),
        SegmentedButton<bool>(
          segments: const [
            ButtonSegment(value: false, label: Text('Sign in')),
            ButtonSegment(value: true, label: Text('Create account')),
          ],
          selected: {_creating},
          onSelectionChanged: (v) => setState(() {
            _creating = v.first;
            _error = null;
          }),
        ),
        const SizedBox(height: 16),
        if (_creating) ...[
          TextFormField(
            controller: _name,
            decoration: const InputDecoration(labelText: 'Your name', border: OutlineInputBorder()),
            textCapitalization: TextCapitalization.words,
            autofillHints: const [AutofillHints.name],
            validator: (v) => (v ?? '').trim().length < 2 ? 'Enter your name.' : null,
          ),
          const SizedBox(height: 12),
        ],
        TextFormField(
          controller: _email,
          decoration: const InputDecoration(labelText: 'Email address', border: OutlineInputBorder()),
          keyboardType: TextInputType.emailAddress,
          autofillHints: const [AutofillHints.email],
          validator: (v) => RegExp(r'^\S+@\S+\.\S+$').hasMatch((v ?? '').trim()) ? null : 'Enter your email address.',
        ),
        const SizedBox(height: 12),
        TextFormField(
          controller: _password,
          decoration: InputDecoration(
            labelText: 'Password',
            helperText: _creating ? 'At least 8 characters' : null,
            border: const OutlineInputBorder(),
          ),
          obscureText: true,
          autofillHints: [_creating ? AutofillHints.newPassword : AutofillHints.password],
          validator: (v) => (v ?? '').length < (_creating ? 8 : 1) ? (_creating ? 'Use at least 8 characters.' : 'Enter your password.') : null,
          onFieldSubmitted: (_) => _submit(),
        ),
        if (!_creating)
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: () => Navigator.of(context).push(MaterialPageRoute<bool>(builder: (_) => ForgotPasswordScreen(email: _email.text.trim()))),
              child: const Text('Forgot your password?'),
            ),
          ),
        if (_error != null) ...[
          const SizedBox(height: 12),
          Text(_error!, style: TextStyle(color: theme.colorScheme.error)),
        ],
        const SizedBox(height: 16),
        FilledButton(
          style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
          onPressed: _busy ? null : _submit,
          child: Text(_busy ? 'Please wait…' : (_creating ? 'Create account' : 'Sign in')),
        ),
        const SizedBox(height: 8),
        Center(
          child: TextButton(onPressed: () => openExternal(context, privacyLink), child: const Text('Privacy policy')),
        ),
      ]),
    );
  }
}

class _SignedIn extends StatelessWidget {
  const _SignedIn();

  @override
  Widget build(BuildContext context) {
    final account = context.watch<Session>().account!;
    final theme = Theme.of(context);
    return ListView(padding: const EdgeInsets.all(16), children: [
      ListTile(
        contentPadding: EdgeInsets.zero,
        leading: const CircleAvatar(child: Icon(Icons.person)),
        title: Text(account.label),
        subtitle: account.name == null ? null : Text(account.email),
      ),
      Text('Your saved products are kept on this account, on any phone you sign in on.', style: theme.textTheme.bodyMedium),
      const SizedBox(height: 16),
      Card(
        margin: EdgeInsets.zero,
        child: ListTile(
          leading: const Icon(Icons.receipt_long_outlined),
          title: const Text('My orders'),
          subtitle: const Text('What you ordered, and where each order stands'),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => openMyOrders(context),
        ),
      ),
      const SizedBox(height: 8),
      Card(
        margin: EdgeInsets.zero,
        child: ListTile(
          leading: const Icon(Icons.download_outlined),
          title: const Text('My downloads'),
          subtitle: const Text('Digital products you bought'),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => openDownloads(context),
        ),
      ),
      const SizedBox(height: 8),
      Card(
        margin: EdgeInsets.zero,
        child: ListTile(
          leading: const Icon(Icons.campaign_outlined),
          title: const Text('Promote and earn'),
          subtitle: const Text('Your creator links and earnings'),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => openCreator(context),
        ),
      ),
      const SizedBox(height: 8),
      Card(
        margin: EdgeInsets.zero,
        child: ListTile(
          leading: const Icon(Icons.storefront_outlined),
          title: const Text('Sell on Volt254'),
          subtitle: const Text('Your orders and products, and add new products'),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => openSell(context),
        ),
      ),
      const SizedBox(height: 8),
      const NotificationsTile(),
      ListTile(
        contentPadding: EdgeInsets.zero,
        leading: const Icon(Icons.badge_outlined),
        title: const Text('Change your name'),
        onTap: () => showDialog<void>(context: context, builder: (_) => _NameDialog(current: account.name ?? '')),
      ),
      ListTile(
        contentPadding: EdgeInsets.zero,
        leading: const Icon(Icons.password),
        title: const Text('Change your password'),
        onTap: () => showDialog<void>(context: context, builder: (_) => const _PasswordDialog()),
      ),
      const SizedBox(height: 16),
      OutlinedButton(
        style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48)),
        onPressed: () => context.read<Session>().signOut(),
        child: const Text('Sign out'),
      ),
      const SizedBox(height: 32),
      const Divider(),
      ListTile(
        contentPadding: EdgeInsets.zero,
        leading: Icon(Icons.delete_forever_outlined, color: theme.colorScheme.error),
        title: Text('Delete account', style: TextStyle(color: theme.colorScheme.error)),
        subtitle: const Text('Deletes your account, saved products and details for good'),
        onTap: () => showDialog<void>(context: context, builder: (_) => const _DeleteAccountDialog()),
      ),
      ListTile(
        contentPadding: EdgeInsets.zero,
        leading: const Icon(Icons.help_outline),
        title: const Text('Other ways to delete your data'),
        onTap: () => openExternal(context, deleteDataLink),
      ),
    ]);
  }
}

class _DeleteAccountDialog extends StatefulWidget {
  const _DeleteAccountDialog();
  @override
  State<_DeleteAccountDialog> createState() => _DeleteAccountDialogState();
}

class _DeleteAccountDialogState extends State<_DeleteAccountDialog> {
  final _password = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _password.dispose();
    super.dispose();
  }

  Future<void> _delete() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    try {
      await context.read<Session>().deleteAccount(_password.text);
      navigator.pop();
      messenger.showSnackBar(const SnackBar(content: Text('Your account is deleted.')));
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AlertDialog(
      title: const Text('Delete your account?'),
      content: SingleChildScrollView(
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text(
            'This deletes your Volt254 account, your saved products and your details, and takes your name and phone number '
            'off your orders. Stores keep the items and prices of past orders. It can\'t be undone.',
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _password,
            obscureText: true,
            decoration: const InputDecoration(labelText: 'Your password', border: OutlineInputBorder()),
          ),
          if (_error != null) ...[
            const SizedBox(height: 8),
            Text(_error!, style: TextStyle(color: theme.colorScheme.error)),
          ],
        ]),
      ),
      actions: [
        TextButton(onPressed: _busy ? null : () => Navigator.of(context).pop(), child: const Text('Keep account')),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: theme.colorScheme.error),
          onPressed: _busy ? null : _delete,
          child: Text(_busy ? 'Deleting…' : 'Delete for good'),
        ),
      ],
    );
  }
}

class _NameDialog extends StatefulWidget {
  const _NameDialog({required this.current});
  final String current;
  @override
  State<_NameDialog> createState() => _NameDialogState();
}

class _NameDialogState extends State<_NameDialog> {
  late final _name = TextEditingController(text: widget.current);
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_name.text.trim().length < 2) {
      setState(() => _error = 'Enter your name.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await context.read<Session>().changeName(_name.text);
      navigator.pop();
      messenger.showSnackBar(const SnackBar(persist: false, content: Text('Your name is changed.')));
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: const Text('Your name'),
        content: TextField(
          key: const Key('newName'),
          controller: _name,
          textCapitalization: TextCapitalization.words,
          decoration: InputDecoration(labelText: 'Name', errorText: _error, border: const OutlineInputBorder()),
        ),
        actions: [
          TextButton(onPressed: _busy ? null : () => Navigator.of(context).pop(), child: const Text('Back')),
          FilledButton(onPressed: _busy ? null : _save, child: Text(_busy ? 'Saving…' : 'Save')),
        ],
      );
}

class _PasswordDialog extends StatefulWidget {
  const _PasswordDialog();
  @override
  State<_PasswordDialog> createState() => _PasswordDialogState();
}

class _PasswordDialogState extends State<_PasswordDialog> {
  final _current = TextEditingController();
  final _next = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _current.dispose();
    _next.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_next.text.length < 8) {
      setState(() => _error = 'Use at least 8 characters for the new password.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await context.read<Session>().changePassword(_current.text, _next.text);
      navigator.pop();
      messenger.showSnackBar(const SnackBar(persist: false, content: Text('Your password is changed.')));
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: const Text('Change your password'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(
            key: const Key('currentPassword'),
            controller: _current,
            obscureText: true,
            autofillHints: const [AutofillHints.password],
            decoration: const InputDecoration(labelText: 'Current password', border: OutlineInputBorder()),
          ),
          const SizedBox(height: 12),
          TextField(
            key: const Key('nextPassword'),
            controller: _next,
            obscureText: true,
            autofillHints: const [AutofillHints.newPassword],
            decoration: const InputDecoration(labelText: 'New password', helperText: 'At least 8 characters', border: OutlineInputBorder()),
          ),
          if (_error != null) ...[
            const SizedBox(height: 8),
            Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
          ],
        ]),
        actions: [
          TextButton(onPressed: _busy ? null : () => Navigator.of(context).pop(), child: const Text('Back')),
          FilledButton(onPressed: _busy ? null : _save, child: Text(_busy ? 'Saving…' : 'Change password')),
        ],
      );
}


/// Notifications on this phone: on, off (with a button to turn them on), or off in the phone's settings.
/// Shown signed in and signed out, since news and offers reach everyone with the app.
class NotificationsTile extends StatelessWidget {
  const NotificationsTile({super.key});

  @override
  Widget build(BuildContext context) {
    final push = context.watch<PushNotifications>();
    final (String subtitle, Widget? trailing) = switch (push.state) {
      PushState.unavailable => ('Not available in this version of the app', null),
      PushState.on => (context.read<Session>().signedIn
          ? 'On: news, offers and updates on your orders'
          : 'On: news and offers. Sign in to also get updates on your orders', const Icon(Icons.check_circle, color: Colors.green)),
      PushState.off => ('Off', TextButton(onPressed: () => push.turnOn(), child: const Text('Turn on'))),
      PushState.blocked => ("Off in your phone's settings. Allow notifications for Volt254 there to get them.", TextButton(onPressed: () => push.turnOn(), child: const Text('Try again'))),
    };
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: const Icon(Icons.notifications_outlined),
      title: const Text('Notifications on this phone'),
      subtitle: Text(subtitle),
      trailing: trailing,
    );
  }
}
