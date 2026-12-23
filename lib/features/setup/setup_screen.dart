import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../ui/app_logo.dart';
import '../account/account_providers.dart';
import '../account/restore_screen.dart';
import '../vault/vault_controller.dart';

/// İlk kurulum: Master Password belirleme (FR-01, FR-02) veya yeni cihazda
/// buluttaki yedekten geri yükleme (FR-23).
class SetupScreen extends ConsumerStatefulWidget {
  const SetupScreen({super.key});

  static const minLength = 12;

  @override
  ConsumerState<SetupScreen> createState() => _SetupScreenState();
}

class _SetupScreenState extends ConsumerState<SetupScreen> {
  final _formKey = GlobalKey<FormState>();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  bool _obscure = true;
  bool _accepted = false;
  bool _busy = false;

  @override
  void dispose() {
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _busy = true);
    try {
      await ref.read(vaultControllerProvider.notifier).setUp(_password.text);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Kasa oluşturulamadı. Tekrar deneyin.')),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Center(child: AppLogo(size: 80)),
                  const SizedBox(height: 16),
                  Text(
                    'Kasanızı oluşturun',
                    style: theme.textTheme.headlineSmall,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Master Password kasanızı açan tek anahtardır. '
                    'En az ${SetupScreen.minLength} karakter olmalıdır.',
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 24),
                  TextFormField(
                    controller: _password,
                    obscureText: _obscure,
                    enabled: !_busy,
                    decoration: InputDecoration(
                      labelText: 'Master Password',
                      suffixIcon: IconButton(
                        tooltip: _obscure ? 'Göster' : 'Gizle',
                        icon: Icon(
                            _obscure ? Icons.visibility : Icons.visibility_off),
                        onPressed: () => setState(() => _obscure = !_obscure),
                      ),
                    ),
                    validator: (value) =>
                        (value ?? '').length < SetupScreen.minLength
                            ? 'Master Password en az ${SetupScreen.minLength} '
                                'karakter olmalıdır.'
                            : null,
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _confirm,
                    obscureText: _obscure,
                    enabled: !_busy,
                    decoration: const InputDecoration(
                      labelText: 'Master Password (tekrar)',
                    ),
                    validator: (value) => value != _password.text
                        ? 'Parolalar eşleşmiyor.'
                        : null,
                  ),
                  const SizedBox(height: 16),
                  Card(
                    color: theme.colorScheme.errorContainer,
                    child: CheckboxListTile(
                      value: _accepted,
                      onChanged: _busy
                          ? null
                          : (v) => setState(() => _accepted = v ?? false),
                      title: Text(
                        'Master Password\'ümü unutursam verilerimin '
                        'kurtarılamayacağını anlıyorum.',
                        style: TextStyle(
                            color: theme.colorScheme.onErrorContainer),
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  FilledButton(
                    onPressed: _accepted && !_busy ? _submit : null,
                    child: _busy
                        ? const SizedBox.square(
                            dimension: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Text('Kasayı Oluştur'),
                  ),
                  if (ref.watch(firebaseEnabledProvider)) ...[
                    const SizedBox(height: 24),
                    const Text(
                      'Daha önce yedek aldınız mı?',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 8),
                    OutlinedButton.icon(
                      icon: const Icon(Icons.cloud_download_outlined),
                      label: const Text('Yedekten geri yükle'),
                      onPressed: _busy
                          ? null
                          : () => Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) => const RestoreScreen(),
                                ),
                              ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
