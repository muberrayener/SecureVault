import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/biometric_auth.dart';
import '../../core/clipboard_service.dart';
import '../../core/vault_crypto.dart';
import '../../data/app_database.dart';
import '../../data/secure_store.dart';
import '../../data/vault_key_store.dart';
import '../../data/vault_repository.dart';

/// Testlerde bellek içi uygulamalarla değiştirilir (overrideWithValue).
final secureStoreProvider = Provider<SecureStore>((ref) => FlutterSecureStore());

final vaultCryptoProvider = Provider<VaultCrypto>((ref) => VaultCrypto());

final appDatabaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase();
  ref.onDispose(db.close);
  return db;
});

final vaultKeyStoreProvider = Provider<VaultKeyStore>(
  (ref) => VaultKeyStore(
    ref.watch(secureStoreProvider),
    ref.watch(vaultCryptoProvider),
  ),
);

final vaultRepositoryProvider = Provider<VaultRepository>(
  (ref) => VaultRepository(
    ref.watch(appDatabaseProvider),
    ref.watch(vaultCryptoProvider),
  ),
);

final biometricAuthProvider =
    Provider<BiometricAuth>((ref) => LocalBiometricAuth());

/// Ayarlar ekranında biyometri seçeneğini göstermek için.
final biometricAvailableProvider = FutureProvider<bool>(
  (ref) => ref.watch(biometricAuthProvider).isAvailable(),
);

final clipboardServiceProvider = Provider<ClipboardService>((ref) {
  final service = ClipboardService();
  ref.onDispose(service.dispose);
  return service;
});
