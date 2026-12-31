import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../api/api_client.dart';
import '../state/session.dart';

/// Forgotten password: the email gets a six-digit code, then the code and a new password sign in.
class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key, this.email = ''});
  final String email;

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _form = GlobalKey<FormState>();
  late final _email = TextEditingController(text: widget.email);
  final _code = TextEditingController();
  final _password = TextEditingController();
  final _again = TextEditingController();
  String? _sentNote;
  String? _error;
  bool _busy = false;

  @override
  void dispose() {
    for (final c in [_email, _code, _password, _again]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _askForCode() async {
    if (!RegExp(r'^\S+@\S+\.\S+$').hasMatch(_email.text.trim())) {
      setState(() => _error = 'Enter your email address.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final note = await context.read<ApiClient>().forgotPassword(_email.text);
      if (mounted) setState(() => _sentNote = note);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _reset() async {
    if (!_form.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    try {
      await context.read<Session>().resetPassword(_email.text, _code.text, _password.text);
      navigator.pop(true);
      messenger.showSnackBar(const SnackBar(persist: false, content: Text('Your password is changed and you are signed in.')));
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
    final sent = _sentNote != null;
    return Scaffold(
      appBar: AppBar(title: const Text('Reset your password')),
      body: Form(
        key: _form,
        child: ListView(padding: const EdgeInsets.all(16), children: [
          Text(sent ? '$_sentNote Check spam if it hasn\'t arrived in a few minutes.' : 'We\'ll email you a code to set a new password.',
              style: theme.textTheme.bodyMedium),
          const SizedBox(height: 16),
          TextFormField(
            key: const Key('resetEmail'),
            controller: _email,
            enabled: !sent,
            decoration: const InputDecoration(labelText: 'Email address', border: OutlineInputBorder()),
            keyboardType: TextInputType.emailAddress,
            autofillHints: const [AutofillHints.email],
          ),
          if (sent) ...[
            gap,
            TextFormField(
              key: const Key('resetCode'),
              controller: _code,
              decoration: const InputDecoration(labelText: 'Code from the email', border: OutlineInputBorder()),
              keyboardType: TextInputType.number,
              autofillHints: const [AutofillHints.oneTimeCode],
              validator: (v) => RegExp(r'^\d{6}$').hasMatch((v ?? '').replaceAll(RegExp(r'\s'), '')) ? null : 'Enter the 6-digit code.',
            ),
            gap,
            TextFormField(
              key: const Key('resetPassword'),
              controller: _password,
              obscureText: true,
              decoration: const InputDecoration(labelText: 'New password', helperText: 'At least 8 characters', border: OutlineInputBorder()),
              autofillHints: const [AutofillHints.newPassword],
              validator: (v) => (v ?? '').length < 8 ? 'Use at least 8 characters.' : null,
            ),
            gap,
            TextFormField(
              key: const Key('resetAgain'),
              controller: _again,
              obscureText: true,
              decoration: const InputDecoration(labelText: 'New password again', border: OutlineInputBorder()),
              validator: (v) => v != _password.text ? 'The two passwords are not the same.' : null,
              onFieldSubmitted: (_) => _reset(),
            ),
          ],
          if (_error != null) ...[
            gap,
            Text(_error!, style: TextStyle(color: theme.colorScheme.error)),
          ],
          const SizedBox(height: 16),
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
            onPressed: _busy ? null : (sent ? _reset : _askForCode),
            child: Text(_busy ? 'Please wait…' : (sent ? 'Set new password' : 'Email me a code')),
          ),
          if (sent)
            TextButton(onPressed: _busy ? null : _askForCode, child: const Text('Send a new code')),
        ]),
      ),
    );
  }
}
