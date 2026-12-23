import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/auth_service.dart';
import '../../data/backup_store.dart';
import '../../ui/format.dart';
import '../../ui/password_dialog.dart';
import '../../ui/section_header.dart';
import '../vault/vault_controller.dart';
import 'account_providers.dart';
import 'account_screen.dart';
import 'restore_screen.dart';

/// Ayarlardaki "Hesap ve Yedekleme" bölümü (FR-20 – FR-25). Firebase
/// ayarları verilmediyse hiç gösterilmez.
class AccountSection extends ConsumerStatefulWidget {
  const AccountSection({super.key});

  @override
  ConsumerState<AccountSection> createState() => _AccountSectionState();
}

class _AccountSectionState extends ConsumerState<AccountSection> {
  bool _busy = false;

  /// Önceki mesaj ekrandaysa kapatılır; yeni mesaj sırada beklemez.
  void _show(String message) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));

  /// [action] sürerken düğmeler kapatılır; hata mesajı gösterilir.
  Future<void> _run(Future<String?> Function() action) async {
    setState(() => _busy = true);
    String? message;
    try {
      message = await action();
    } on AuthException catch (e) {
      message = e.message;
    } on BackupException catch (e) {
      message = e.message;
    } catch (_) {
      message = 'İşlem tamamlanamadı. Tekrar deneyin.';
    } finally {
      if (mounted) setState(() => _busy = false);
    }
    if (message != null && mounted) _show(message);
  }

  Future<void> _backup(AuthUser user) => _run(() async {
        await ref.read(vaultControllerProvider.notifier).backup(user.uid);
        return 'Kasanızın şifreli yedeği alındı.';
      });

  Future<void> _signOut() => _run(() async {
        await signOut(ref);
        return 'Çıkış yapıldı. Cihazdaki kasanız değişmedi.';
      });

  Future<void> _deleteAccount(AuthUser user) async {
    final password = await showPasswordDialog(
      context,
      title: 'Hesabı sil',
      message: '${user.email} hesabı ve buluttaki yedeğiniz kalıcı olarak '
          'silinecek. Cihazdaki kasanız değişmez.',
      label: 'Hesap parolası',
      helperText: 'Güvenlik için hesap parolanızı yeniden girin '
          '(Master Password değil).',
      confirmText: 'Hesabı sil',
      destructive: true,
    );
    if (password == null || !mounted) return;

    await _run(() async {
      final auth = ref.read(authServiceProvider);
      // Önce parola doğrulanır: yedek silinip hesap silinemezse yarım kalmasın.
      await auth.reauthenticate(password);
      // Sıra: önce yedek, sonra hesap (veri_modeli.md, Bölüm 9).
      await ref.read(backupServiceProvider).deleteBackup(user.uid);
      await auth.deleteAccount();
      ref.invalidate(lastBackupAtProvider);
      return 'Hesabınız ve buluttaki yedeğiniz silindi. Cihazdaki kasanız '
          'değişmedi.';
    });
  }

  void _push(Widget screen) => Navigator.of(context)
      .push(MaterialPageRoute<void>(builder: (_) => screen));

  @override
  Widget build(BuildContext context) {
    if (!ref.watch(firebaseEnabledProvider)) return const SizedBox.shrink();
    final user = ref.watch(authUserProvider).value;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionHeader('Hesap ve Yedekleme'),
        if (_busy) const LinearProgressIndicator(),
        if (user == null)
          ListTile(
            leading: const Icon(Icons.cloud_outlined),
            title: const Text('Giriş yap veya hesap oluştur'),
            subtitle: const Text(
                'Kasanızın şifreli yedeğini bulutta saklamak için.'),
            trailing: const Icon(Icons.chevron_right),
            enabled: !_busy,
            onTap: () => _push(const AccountScreen()),
          )
        else
          ..._signedIn(context, user),
      ],
    );
  }

  List<Widget> _signedIn(BuildContext context, AuthUser user) {
    final lastBackup = ref.watch(lastBackupAtProvider).value;
    final error = Theme.of(context).colorScheme.error;
    return [
      ListTile(
        leading: const Icon(Icons.account_circle_outlined),
        title: Text(user.email),
        subtitle: const Text('Firebase hesabı'),
      ),
      ListTile(
        leading: const Icon(Icons.cloud_upload_outlined),
        title: const Text('Yedekle'),
        subtitle: Text(
          lastBackup == null
              ? 'Bu cihazdan henüz yedek alınmadı.'
              : 'Son yedek: ${formatDateTime(lastBackup)}',
        ),
        enabled: !_busy,
        onTap: () => _backup(user),
      ),
      ListTile(
        leading: const Icon(Icons.cloud_download_outlined),
        title: const Text('Geri Yükle'),
        subtitle: const Text('Buluttaki yedek cihazdaki kasanın yerine geçer.'),
        trailing: const Icon(Icons.chevron_right),
        enabled: !_busy,
        onTap: () => _push(const RestoreScreen()),
      ),
      ListTile(
        leading: const Icon(Icons.logout),
        title: const Text('Çıkış yap'),
        enabled: !_busy,
        onTap: _signOut,
      ),
      ListTile(
        leading: Icon(Icons.delete_forever_outlined, color: error),
        title: Text('Hesabı sil', style: TextStyle(color: error)),
        subtitle: const Text('Hesap ve buluttaki yedek silinir.'),
        enabled: !_busy,
        onTap: () => _deleteAccount(user),
      ),
    ];
  }
}
