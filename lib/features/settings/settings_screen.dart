import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/vault_key_store.dart';
import '../vault/providers.dart';
import '../vault/vault_controller.dart';
import 'change_password_screen.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  Future<void> _toggleBiometrics(
    BuildContext context,
    WidgetRef ref,
    bool enable,
  ) async {
    final controller = ref.read(vaultControllerProvider.notifier);
    if (!enable) {
      await controller.disableBiometrics();
      return;
    }

    final password = await showDialog<String>(
      context: context,
      builder: (_) => const _MasterPasswordDialog(),
    );
    if (password == null || !context.mounted) return;

    String? message;
    try {
      final enabled = await controller.enableBiometrics(password);
      if (!enabled) message = 'Biyometrik doğrulama tamamlanmadı.';
    } on WrongPasswordException {
      message = 'Master Password yanlış.';
    } on BiometricUnavailableException {
      message = 'Bu cihazda kullanılabilir biyometri yok. Cihaz ayarlarından '
          'parmak izi veya yüz tanıma ekleyin.';
    }
    if (message != null && context.mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(vaultControllerProvider);
    final biometricEnabled =
        state is VaultUnlocked && state.biometricEnabled;
    final available = ref.watch(biometricAvailableProvider).value ?? false;

    return Scaffold(
      appBar: AppBar(title: const Text('Ayarlar')),
      body: ListView(
        children: [
          const _Header('Güvenlik'),
          SwitchListTile(
            secondary: const Icon(Icons.fingerprint),
            title: const Text('Biyometrik kilit açma'),
            subtitle: Text(
              available || biometricEnabled
                  ? 'Kasayı parmak izi veya yüz tanıma ile açın.'
                  : 'Bu cihazda kullanılabilir biyometri yok.',
            ),
            value: biometricEnabled,
            onChanged: available || biometricEnabled
                ? (v) => _toggleBiometrics(context, ref, v)
                : null,
          ),
          ListTile(
            leading: const Icon(Icons.password),
            title: const Text('Master Password\'ü değiştir'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const ChangePasswordScreen(),
              ),
            ),
          ),
          const ListTile(
            leading: Icon(Icons.timer_outlined),
            title: Text('Otomatik kilit'),
            subtitle: Text(
              'Uygulama arka plana alındığında ve 5 dakika işlem '
              'yapılmadığında kasa kilitlenir.',
            ),
          ),
        ],
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
      child: Text(
        text,
        style: Theme.of(context)
            .textTheme
            .titleSmall
            ?.copyWith(color: Theme.of(context).colorScheme.primary),
      ),
    );
  }
}

/// Biyometriyi açmadan önce Master Password'ü sorar (ADR-0008).
class _MasterPasswordDialog extends StatefulWidget {
  const _MasterPasswordDialog();

  @override
  State<_MasterPasswordDialog> createState() => _MasterPasswordDialogState();
}

class _MasterPasswordDialogState extends State<_MasterPasswordDialog> {
  final _password = TextEditingController();

  @override
  void dispose() {
    _password.dispose();
    super.dispose();
  }

  void _submit() {
    if (_password.text.isNotEmpty) Navigator.pop(context, _password.text);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Master Password'),
      content: TextField(
        controller: _password,
        obscureText: true,
        autofocus: true,
        onSubmitted: (_) => _submit(),
        decoration: const InputDecoration(
          labelText: 'Master Password',
          helperText: 'Biyometriyi açmak için gerekli.',
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Vazgeç'),
        ),
        FilledButton(onPressed: _submit, child: const Text('Devam')),
      ],
    );
  }
}
