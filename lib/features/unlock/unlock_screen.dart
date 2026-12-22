import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/vault_key_store.dart';
import '../vault/vault_controller.dart';

/// Kasayı Master Password ile açma (FR-03).
class UnlockScreen extends ConsumerStatefulWidget {
  const UnlockScreen({super.key});

  @override
  ConsumerState<UnlockScreen> createState() => _UnlockScreenState();
}

class _UnlockScreenState extends ConsumerState<UnlockScreen>
    with WidgetsBindingObserver {
  final _password = TextEditingController();
  bool _obscure = true;
  bool _busy = false;
  String? _error;

  /// Biyometri penceresi uygulamayı kısa süre inactive yapar. Kullanıcı
  /// iptal edince pencerenin tekrar tekrar açılmaması için otomatik deneme
  /// uygulama her ön plana geldiğinde yalnızca bir kez yapılır.
  bool _autoPrompted = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (WidgetsBinding.instance.lifecycleState ==
          AppLifecycleState.resumed) {
        _autoPromptBiometrics();
      }
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _password.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.hidden ||
        state == AppLifecycleState.paused) {
      _autoPrompted = false;
    } else if (state == AppLifecycleState.resumed) {
      _autoPromptBiometrics();
    }
  }

  bool get _biometricEnabled {
    final state = ref.read(vaultControllerProvider);
    return state is VaultLocked && state.biometricEnabled;
  }

  void _autoPromptBiometrics() {
    if (_autoPrompted || !mounted || !_biometricEnabled) return;
    _autoPrompted = true;
    _unlockWithBiometrics();
  }

  Future<void> _unlockWithBiometrics() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref.read(vaultControllerProvider.notifier).unlockWithBiometrics();
    } catch (_) {
      if (mounted) setState(() => _error = 'Kasa açılamadı.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _unlock() async {
    if (_password.text.isEmpty || _busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref.read(vaultControllerProvider.notifier).unlock(_password.text);
    } on WrongPasswordException {
      if (mounted) setState(() => _error = 'Master Password yanlış.');
    } catch (_) {
      if (mounted) setState(() => _error = 'Kasa açılamadı.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _confirmReset() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Kasayı sıfırla'),
        content: const Text(
          'Master Password olmadan kasa açılamaz ve veriler kurtarılamaz.\n\n'
          'Kasayı sıfırlarsanız bu cihazdaki tüm kayıtlar kalıcı olarak '
          'silinir ve yeni bir kasa kurarsınız.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Vazgeç'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
            ),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Kasayı Sil'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await ref.read(vaultControllerProvider.notifier).reset();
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
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Icon(Icons.lock_outline,
                    size: 64, color: theme.colorScheme.primary),
                const SizedBox(height: 16),
                Text(
                  'Kasa kilitli',
                  style: theme.textTheme.headlineSmall,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 24),
                TextField(
                  controller: _password,
                  obscureText: _obscure,
                  enabled: !_busy,
                  autofocus: true,
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) => _unlock(),
                  decoration: InputDecoration(
                    labelText: 'Master Password',
                    border: const OutlineInputBorder(),
                    errorText: _error,
                    suffixIcon: IconButton(
                      tooltip: _obscure ? 'Göster' : 'Gizle',
                      icon: Icon(
                          _obscure ? Icons.visibility : Icons.visibility_off),
                      onPressed: () => setState(() => _obscure = !_obscure),
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                FilledButton(
                  onPressed: _busy ? null : _unlock,
                  child: _busy
                      ? const SizedBox.square(
                          dimension: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Text('Kilidi Aç'),
                ),
                if (ref.watch(vaultControllerProvider)
                    case VaultLocked(biometricEnabled: true)) ...[
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: _busy ? null : _unlockWithBiometrics,
                    icon: const Icon(Icons.fingerprint),
                    label: const Text('Biyometri ile aç'),
                  ),
                ],
                const SizedBox(height: 8),
                TextButton(
                  onPressed: _busy ? null : _confirmReset,
                  child: const Text('Master Password\'ümü unuttum'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
