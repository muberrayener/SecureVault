import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'features/home/home_screen.dart';
import 'features/setup/setup_screen.dart';
import 'features/unlock/unlock_screen.dart';
import 'features/vault/auto_lock.dart';
import 'features/vault/vault_controller.dart';
import 'ui/app_logo.dart';
import 'ui/privacy_cover.dart';
import 'ui/theme.dart';

class SecureVaultApp extends ConsumerStatefulWidget {
  const SecureVaultApp({super.key, this.autoLockTimeout});

  /// Testler için; varsayılan 5 dakika.
  final Duration? autoLockTimeout;

  @override
  ConsumerState<SecureVaultApp> createState() => _SecureVaultAppState();
}

class _SecureVaultAppState extends ConsumerState<SecureVaultApp> {
  final _navigatorKey = GlobalKey<NavigatorState>();

  @override
  Widget build(BuildContext context) {
    // Kasa kilitlenince açık kalan tüm ekranlar ve diyaloglar kapatılır.
    ref.listen(vaultControllerProvider, (previous, next) {
      if (previous is VaultUnlocked && next is! VaultUnlocked) {
        _navigatorKey.currentState?.popUntil((route) => route.isFirst);
      }
    });

    return MaterialApp(
      title: 'SecureVault',
      navigatorKey: _navigatorKey,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: ThemeMode.system,
      builder: (context, child) => PrivacyCover(
        child: widget.autoLockTimeout == null
            ? AutoLock(child: child!)
            : AutoLock(timeout: widget.autoLockTimeout!, child: child!),
      ),
      home: const VaultGate(),
    );
  }
}

/// Kasanın durumuna göre kurulum, kilit veya ana ekranı gösterir.
class VaultGate extends ConsumerWidget {
  const VaultGate({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return switch (ref.watch(vaultControllerProvider)) {
      VaultLoading() => const Scaffold(
          backgroundColor: BrandColors.navy,
          body: Center(child: AppLogo(size: 96, withBackground: false)),
        ),
      VaultNotSetUp() => const SetupScreen(),
      VaultLocked() => const UnlockScreen(),
      VaultUnlocked() => const HomeScreen(),
    };
  }
}
