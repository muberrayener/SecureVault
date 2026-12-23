import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../config/env.dart';
import '../../data/auth_service.dart';
import '../../data/backup_service.dart';
import '../../data/backup_store.dart';
import '../vault/providers.dart';

/// Firebase ayarları verildiyse true. Değilse hesap ve yedekleme seçenekleri
/// gizlenir ve Firebase sınıflarına hiç dokunulmaz.
final firebaseEnabledProvider =
    Provider<bool>((ref) => Env.firebaseOptions != null);

/// Testlerde bellek içi uygulamalarla değiştirilir.
final authServiceProvider =
    Provider<AuthService>((ref) => FirebaseAuthService());

final backupStoreProvider =
    Provider<BackupStore>((ref) => FirestoreBackupStore());

final backupServiceProvider = Provider<BackupService>(
  (ref) => BackupService(
    store: ref.watch(backupStoreProvider),
    keys: ref.watch(vaultKeyStoreProvider),
    repository: ref.watch(vaultRepositoryProvider),
    crypto: ref.watch(vaultCryptoProvider),
    secureStore: ref.watch(secureStoreProvider),
  ),
);

/// Oturum açmış kullanıcı; oturum yoksa null.
final authUserProvider = StreamProvider<AuthUser?>((ref) {
  if (!ref.watch(firebaseEnabledProvider)) return Stream.value(null);
  return ref.watch(authServiceProvider).userChanges();
});

/// Hesaptaki yedek belgesi; geri yükleme ekranı için. Yedek yoksa null.
/// Hata olursa otomatik yeniden denenmez; kullanıcı "Tekrar dene" der.
final backupDocumentProvider = FutureProvider.autoDispose
    .family<BackupDocument?, String>(
  (ref, uid) => ref.watch(backupServiceProvider).fetch(uid),
  retry: (_, _) => null,
);

/// Son başarılı yedeğin zamanı (FR-24). Yedek ve geri yüklemeden sonra
/// yenilenir (ref.invalidate).
final lastBackupAtProvider = FutureProvider<DateTime?>(
  (ref) => ref.watch(backupServiceProvider).lastBackupAt(),
);

/// Oturumu kapatır. Son yedek zamanı da silinir; başka bir hesapla giriş
/// yapılınca o hesabın yedeği sanılmasın. Cihazdaki kasa değişmez.
Future<void> signOut(WidgetRef ref) async {
  await ref.read(authServiceProvider).signOut();
  await ref.read(backupServiceProvider).clearLastBackupAt();
  ref.invalidate(lastBackupAtProvider);
}
