import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/auth_service.dart';
import 'account_providers.dart';

/// Firebase hesabıyla giriş ve hesap oluşturma (FR-20), parola sıfırlama
/// (FR-21). Başarılı olunca `true` ile kapanır.
class AccountScreen extends ConsumerStatefulWidget {
  const AccountScreen({super.key});

  /// Firebase en az 6 karakter ister; yedeğe erişimi koruduğu için daha
  /// uzun bir parola istenir.
  static const minPasswordLength = 8;

  @override
  ConsumerState<AccountScreen> createState() => _AccountScreenState();
}

class _AccountScreenState extends ConsumerState<AccountScreen> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  bool _signUp = false;
  bool _obscure = true;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  static String? _validateEmail(String? value) {
    final v = (value ?? '').trim();
    if (v.isEmpty) return 'E-posta adresini girin.';
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(v)) {
      return 'E-posta adresi geçersiz.';
    }
    return null;
  }

  Future<void> _submit() async {
    setState(() => _error = null);
    if (!_formKey.currentState!.validate()) return;
    setState(() => _busy = true);
    final auth = ref.read(authServiceProvider);
    try {
      if (_signUp) {
        await auth.signUp(_email.text, _password.text);
      } else {
        await auth.signIn(_email.text, _password.text);
      }
      if (mounted) Navigator.of(context).pop(true);
    } on AuthException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'İşlem tamamlanamadı. Tekrar deneyin.');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _resetPassword() async {
    final email = await showDialog<String>(
      context: context,
      builder: (_) => _ResetPasswordDialog(initialEmail: _email.text.trim()),
    );
    if (email == null || !mounted) return;

    final messenger = ScaffoldMessenger.of(context);
    try {
      await ref.read(authServiceProvider).sendPasswordReset(email);
      messenger.showSnackBar(
        const SnackBar(
          content: Text(
            'Bu adrese kayıtlı bir hesap varsa parola sıfırlama bağlantısı '
            'gönderildi. Bu işlem Master Password\'ü değiştirmez.',
          ),
        ),
      );
    } on AuthException catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(_signUp ? 'Hesap oluştur' : 'Giriş yap')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            SegmentedButton<bool>(
              segments: const [
                ButtonSegment(value: false, label: Text('Giriş yap')),
                ButtonSegment(value: true, label: Text('Hesap oluştur')),
              ],
              selected: {_signUp},
              onSelectionChanged: _busy
                  ? null
                  : (s) => setState(() {
                        _signUp = s.single;
                        _error = null;
                      }),
            ),
            const SizedBox(height: 16),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.info_outline, color: theme.colorScheme.primary),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Text(
                        'Bu hesap yalnızca kasanızın şifreli yedeğini saklamak '
                        'içindir. Hesap parolası Master Password\'den ayrıdır; '
                        'Master Password hiçbir zaman cihazdan çıkmaz.',
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _email,
              enabled: !_busy,
              keyboardType: TextInputType.emailAddress,
              autocorrect: false,
              autofillHints: const [AutofillHints.email],
              decoration: const InputDecoration(labelText: 'E-posta'),
              validator: _validateEmail,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _password,
              enabled: !_busy,
              obscureText: _obscure,
              decoration: InputDecoration(
                labelText: 'Hesap parolası',
                helperText: _signUp
                    ? 'En az ${AccountScreen.minPasswordLength} karakter. '
                        'Master Password\'ünüzü kullanmayın.'
                    : null,
                suffixIcon: IconButton(
                  tooltip: _obscure ? 'Göster' : 'Gizle',
                  icon: Icon(
                      _obscure ? Icons.visibility : Icons.visibility_off),
                  onPressed: () => setState(() => _obscure = !_obscure),
                ),
              ),
              validator: (v) {
                if ((v ?? '').isEmpty) return 'Hesap parolasını girin.';
                if (_signUp &&
                    v!.length < AccountScreen.minPasswordLength) {
                  return 'Hesap parolası en az '
                      '${AccountScreen.minPasswordLength} karakter olmalıdır.';
                }
                return null;
              },
            ),
            if (_signUp) ...[
              const SizedBox(height: 16),
              TextFormField(
                controller: _confirm,
                enabled: !_busy,
                obscureText: _obscure,
                decoration:
                    const InputDecoration(labelText: 'Hesap parolası (tekrar)'),
                validator: (v) =>
                    v != _password.text ? 'Parolalar eşleşmiyor.' : null,
              ),
            ],
            if (_error != null) ...[
              const SizedBox(height: 16),
              Text(
                _error!,
                style: TextStyle(color: theme.colorScheme.error),
              ),
            ],
            const SizedBox(height: 24),
            FilledButton(
              onPressed: _busy ? null : _submit,
              child: _busy
                  ? const SizedBox.square(
                      dimension: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text(_signUp ? 'Hesap oluştur' : 'Giriş yap'),
            ),
            if (!_signUp)
              TextButton(
                onPressed: _busy ? null : _resetPassword,
                child: const Text('Hesap parolamı unuttum'),
              ),
          ],
        ),
      ),
    );
  }
}

class _ResetPasswordDialog extends StatefulWidget {
  const _ResetPasswordDialog({required this.initialEmail});

  final String initialEmail;

  @override
  State<_ResetPasswordDialog> createState() => _ResetPasswordDialogState();
}

class _ResetPasswordDialogState extends State<_ResetPasswordDialog> {
  final _formKey = GlobalKey<FormState>();
  late final _email = TextEditingController(text: widget.initialEmail);

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  void _submit() {
    if (_formKey.currentState!.validate()) {
      Navigator.pop(context, _email.text.trim());
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Hesap parolasını sıfırla'),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'E-posta adresinize bir sıfırlama bağlantısı gönderilir. '
              'Master Password\'ünüz ve kasanız değişmez.',
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _email,
              autofocus: true,
              keyboardType: TextInputType.emailAddress,
              autocorrect: false,
              decoration: const InputDecoration(labelText: 'E-posta'),
              validator: _AccountScreenState._validateEmail,
              onFieldSubmitted: (_) => _submit(),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Vazgeç'),
        ),
        FilledButton(onPressed: _submit, child: const Text('Gönder')),
      ],
    );
  }
}
