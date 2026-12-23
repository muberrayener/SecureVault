import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/vault_key_store.dart';
import '../../ui/password_dialog.dart';
import '../../ui/section_header.dart';
import '../account/account_section.dart';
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

    final password = await showPasswordDialog(
      context,
      title: 'Master Password',
      label: 'Master Password',
      helperText: 'Biyometriyi açmak için gerekli.',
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
          const SectionHeader('Güvenlik'),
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
          const AccountSection(),
        ],
      ),
    );
  }
}
