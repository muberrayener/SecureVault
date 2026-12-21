import 'package:drift/native.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:securevault/core/vault_crypto.dart';
import 'package:securevault/data/app_database.dart';
import 'package:securevault/data/secure_store.dart';
import 'package:securevault/data/vault_key_store.dart';
import 'package:securevault/features/vault/providers.dart';

/// Testlerde hız için çok düşük Argon2id ayarları. Uygulamada kullanılmaz.
const testKdf = KdfParams(memoryKiB: 64, iterations: 1, parallelism: 1);

class InMemorySecureStore implements SecureStore {
  final values = <String, String>{};

  @override
  Future<String?> read(String key) async => values[key];

  @override
  Future<void> write(String key, String value) async => values[key] = value;

  @override
  Future<void> delete(String key) async => values.remove(key);

  @override
  Future<void> deleteAll() async => values.clear();
}

AppDatabase memoryDatabase() => AppDatabase(NativeDatabase.memory());

/// Bellek içi depolama ve veritabanı kullanan provider değişiklikleri.
List<Override> testOverrides({
  required InMemorySecureStore store,
  required AppDatabase db,
}) =>
    [
      secureStoreProvider.overrideWithValue(store),
      appDatabaseProvider.overrideWithValue(db),
      vaultKeyStoreProvider.overrideWith(
        (ref) => VaultKeyStore(
          ref.watch(secureStoreProvider),
          ref.watch(vaultCryptoProvider),
          kdfParams: testKdf,
        ),
      ),
    ];
