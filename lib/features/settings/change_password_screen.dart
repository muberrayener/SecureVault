import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/vault_key_store.dart';
import '../account/account_providers.dart';
import '../setup/setup_screen.dart';
import '../vault/vault_controller.dart';

/// Master Password değiştirme (FR-04).
class ChangePasswordScreen extends ConsumerStatefulWidget {
  const ChangePasswordScreen({super.key});

  @override
  ConsumerState<ChangePasswordScreen> createState() =>
      _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends ConsumerState<ChangePasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _current = TextEditingController();
  final _new = TextEditingController();
  final _confirm = TextEditingController();
  bool _obscure = true;
  bool _busy = false;
  String? _currentError;

  @override
  void dispose() {
    _current.dispose();
    _new.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() => _currentError = null);
    if (!_formKey.currentState!.validate()) return;
    setState(() => _busy = true);
    try {
      await ref
          .read(vaultControllerProvider.notifier)
          .changeMasterPassword(_current.text, _new.text);
      if (!mounted) return;
      // Eski yedek eski Master Password ile açılır (veri_modeli.md, 8.5).
      final signedIn = ref.read(firebaseEnabledProvider) &&
          ref.read(authUserProvider).value != null;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          duration: const Duration(seconds: 8),
          content: Text(
            'Master Password değiştirildi. Biyometrik kilit açma kapatıldı; '
            'isterseniz yeniden açabilirsiniz.'
            '${signedIn ? ' Buluttaki yedeğiniz hâlâ eski Master Password '
                'ile açılır; yeni yedek almanız önerilir.' : ''}',
          ),
        ),
      );
      Navigator.of(context).pop();
    } on WrongPasswordException {
      if (mounted) {
        setState(() {
          _busy = false;
          _currentError = 'Mevcut Master Password yanlış.';
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() => _busy = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Master Password değiştirilemedi.')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    InputDecoration decoration(String label, {String? error}) =>
        InputDecoration(
          labelText: label,
          errorText: error,
        );

    return Scaffold(
      appBar: AppBar(title: const Text('Master Password\'ü değiştir')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: _current,
              obscureText: _obscure,
              enabled: !_busy,
              decoration:
                  decoration('Mevcut Master Password', error: _currentError),
              validator: (v) => (v ?? '').isEmpty
                  ? 'Mevcut Master Password\'ü girin.'
                  : null,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _new,
              obscureText: _obscure,
              enabled: !_busy,
              decoration: decoration('Yeni Master Password'),
              validator: (v) {
                if ((v ?? '').length < SetupScreen.minLength) {
                  return 'Master Password en az ${SetupScreen.minLength} '
                      'karakter olmalıdır.';
                }
                if (v == _current.text) {
                  return 'Yeni parola mevcut paroladan farklı olmalıdır.';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _confirm,
              obscureText: _obscure,
              enabled: !_busy,
              decoration: decoration('Yeni Master Password (tekrar)'),
              validator: (v) =>
                  v != _new.text ? 'Parolalar eşleşmiyor.' : null,
            ),
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              value: !_obscure,
              onChanged: (v) => setState(() => _obscure = !(v ?? false)),
              title: const Text('Parolaları göster'),
            ),
            const SizedBox(height: 8),
            FilledButton(
              onPressed: _busy ? null : _submit,
              child: _busy
                  ? const SizedBox.square(
                      dimension: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Değiştir'),
            ),
          ],
        ),
      ),
    );
  }
}
