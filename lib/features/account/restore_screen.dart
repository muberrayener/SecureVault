import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/auth_service.dart';
import '../../data/backup_service.dart';
import '../../data/backup_store.dart';
import '../../data/vault_key_store.dart';
import '../../ui/format.dart';
import '../vault/vault_controller.dart';
import 'account_providers.dart';
import 'account_screen.dart';

/// Buluttaki yedeği indirip Master Password ile açar ve cihaza yazar (FR-23).
///
/// Hem ayarlardan (cihazdaki kasanın yerine geçer) hem de kurulum ekranından
/// (yeni cihaz) açılır.
class RestoreScreen extends ConsumerWidget {
  const RestoreScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authUserProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Yedekten geri yükle')),
      body: switch (user) {
        AsyncData(value: final AuthUser user) => _BackupView(user: user),
        AsyncData() => const _SignInPrompt(),
        AsyncError() => const _Message(
            icon: Icons.error_outline,
            text: 'Hesap bilgisi okunamadı. Tekrar deneyin.',
          ),
        _ => const Center(child: CircularProgressIndicator()),
      },
    );
  }
}

class _SignInPrompt extends StatelessWidget {
  const _SignInPrompt();

  @override
  Widget build(BuildContext context) {
    return _Message(
      icon: Icons.cloud_outlined,
      text: 'Yedeğinize ulaşmak için yedeği aldığınız hesapla giriş yapın.',
      action: FilledButton(
        onPressed: () => Navigator.of(context).push(
          MaterialPageRoute<bool>(builder: (_) => const AccountScreen()),
        ),
        child: const Text('Giriş yap'),
      ),
    );
  }
}

class _BackupView extends ConsumerWidget {
  const _BackupView({required this.user});

  final AuthUser user;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final document = ref.watch(backupDocumentProvider(user.uid));
    final switchAccount = TextButton(
      onPressed: () => signOut(ref),
      child: const Text('Farklı bir hesapla giriş yap'),
    );

    return switch (document) {
      AsyncData(value: final BackupDocument document) =>
        _RestoreForm(user: user, document: document),
      AsyncData() => _Message(
          icon: Icons.cloud_off_outlined,
          text: '${user.email} hesabında yedek bulunamadı.',
          action: switchAccount,
        ),
      AsyncError(:final error) => _Message(
          icon: Icons.error_outline,
          text: error is BackupException
              ? error.message
              : 'Yedek indirilemedi. Tekrar deneyin.',
          action: Column(
            children: [
              FilledButton(
                onPressed: () =>
                    ref.invalidate(backupDocumentProvider(user.uid)),
                child: const Text('Tekrar dene'),
              ),
              switchAccount,
            ],
          ),
        ),
      _ => const Center(child: CircularProgressIndicator()),
    };
  }
}

class _RestoreForm extends ConsumerStatefulWidget {
  const _RestoreForm({required this.user, required this.document});

  final AuthUser user;
  final BackupDocument document;

  @override
  ConsumerState<_RestoreForm> createState() => _RestoreFormState();
}

class _RestoreFormState extends ConsumerState<_RestoreForm> {
  final _password = TextEditingController();
  bool _busy = false;
  String? _passwordError;

  @override
  void dispose() {
    _password.dispose();
    super.dispose();
  }

  Future<bool> _confirmReplace(int current, int incoming) async {
    final colors = Theme.of(context).colorScheme;
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Cihazdaki kasa silinecek'),
        content: Text(
          'Cihazdaki $current kayıt silinecek ve yerine yedekteki $incoming '
          'kayıt yazılacak. Bu işlem geri alınamaz.\n\n'
          'Kasa bundan sonra yedeğin Master Password\'ü ile açılır.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Vazgeç'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: colors.error,
              foregroundColor: colors.onError,
            ),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Geri Yükle'),
          ),
        ],
      ),
    );
    return ok ?? false;
  }

  Future<void> _submit() async {
    if (_password.text.isEmpty) {
      setState(() => _passwordError = 'Master Password\'ü girin.');
      return;
    }
    setState(() {
      _busy = true;
      _passwordError = null;
    });

    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    String? error;
    try {
      final RestoredVault restored = await ref
          .read(backupServiceProvider)
          .decrypt(widget.document, _password.text);
      if (!mounted) return;

      final current = ref.read(vaultControllerProvider);
      if (current is VaultUnlocked &&
          !await _confirmReplace(current.items.length, restored.items.length)) {
        if (mounted) setState(() => _busy = false);
        return;
      }

      await ref.read(vaultControllerProvider.notifier).restore(restored);
      navigator.popUntil((route) => route.isFirst);
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            'Yedek geri yüklendi (${restored.items.length} kayıt). '
            'Biyometrik kilit açma kapalı; isterseniz ayarlardan açabilirsiniz.',
          ),
        ),
      );
      return;
    } on WrongPasswordException {
      if (mounted) {
        setState(() {
          _busy = false;
          _passwordError = 'Master Password yanlış. Yedeği aldığınız sırada '
              'geçerli olan Master Password\'ü girin.';
        });
      }
      return;
    } on BackupException catch (e) {
      error = e.message;
    } catch (_) {
      error = 'Geri yükleme tamamlanamadı. Cihazdaki kasanız değişmedi.';
    }
    if (mounted) {
      setState(() => _busy = false);
      messenger.showSnackBar(SnackBar(content: Text(error)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final replacing = ref.watch(vaultControllerProvider) is VaultUnlocked;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.cloud_done_outlined),
          title: Text('Yedek tarihi: ${formatDateTime(widget.document.createdAt)}'),
          subtitle: Text('Hesap: ${widget.user.email}'),
        ),
        const SizedBox(height: 8),
        Text(
          replacing
              ? 'Yedek, cihazdaki kasanın yerine geçer. Yedeği açmak için, '
                  'yedeği aldığınız sırada geçerli olan Master Password\'ü girin.'
              : 'Yedeği açmak için, yedeği aldığınız sırada geçerli olan '
                  'Master Password\'ü girin.',
          style: theme.textTheme.bodyMedium,
        ),
        const SizedBox(height: 16),
        TextField(
          controller: _password,
          enabled: !_busy,
          obscureText: true,
          onSubmitted: (_) => _submit(),
          decoration: InputDecoration(
            labelText: 'Master Password',
            errorText: _passwordError,
            errorMaxLines: 3,
          ),
        ),
        const SizedBox(height: 24),
        FilledButton(
          onPressed: _busy ? null : _submit,
          child: _busy
              ? const SizedBox.square(
                  dimension: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('Geri Yükle'),
        ),
        TextButton(
          onPressed:
              _busy ? null : () => signOut(ref),
          child: const Text('Farklı bir hesapla giriş yap'),
        ),
      ],
    );
  }
}

class _Message extends StatelessWidget {
  const _Message({required this.icon, required this.text, this.action});

  final IconData icon;
  final String text;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 48, color: Theme.of(context).colorScheme.primary),
            const SizedBox(height: 16),
            Text(text, textAlign: TextAlign.center),
            if (action != null) ...[
              const SizedBox(height: 16),
              action!,
            ],
          ],
        ),
      ),
    );
  }
}
