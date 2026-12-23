import 'dart:async';

import 'package:drift/native.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:securevault/core/biometric_auth.dart';
import 'package:securevault/core/vault_crypto.dart';
import 'package:securevault/data/app_database.dart';
import 'package:securevault/data/auth_service.dart';
import 'package:securevault/data/backup_store.dart';
import 'package:securevault/data/secure_store.dart';
import 'package:securevault/data/vault_key_store.dart';
import 'package:securevault/features/account/account_providers.dart';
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

class FakeBiometricAuth implements BiometricAuth {
  bool available = true;

  /// Bir sonraki doğrulamanın sonucu (kullanıcı onayladı mı).
  bool succeeds = true;
  int prompts = 0;

  @override
  Future<bool> isAvailable() async => available;

  @override
  Future<bool> authenticate(String reason) async {
    prompts++;
    return available && succeeds;
  }
}

AppDatabase memoryDatabase() => AppDatabase(NativeDatabase.memory());

/// Firebase Authentication yerine: hesaplar bellekte tutulur.
class FakeAuthService implements AuthService {
  /// e-posta -> parola
  final accounts = <String, String>{};
  final resetRequests = <String>[];
  final _controller = StreamController<AuthUser?>.broadcast();
  AuthUser? _user;
  bool _recentlyAuthenticated = false;

  @override
  Stream<AuthUser?> userChanges() async* {
    yield _user;
    yield* _controller.stream;
  }

  @override
  AuthUser? get currentUser => _user;

  void _set(AuthUser? user) {
    _user = user;
    _controller.add(user);
  }

  static String uidFor(String email) => 'uid-$email';

  @override
  Future<void> signUp(String email, String password) async {
    if (accounts.containsKey(email)) {
      throw const AuthException(
          'Bu e-posta adresiyle kayıtlı bir hesap zaten var.');
    }
    accounts[email] = password;
    _recentlyAuthenticated = true;
    _set(AuthUser(uid: uidFor(email), email: email));
  }

  @override
  Future<void> signIn(String email, String password) async {
    if (accounts[email] != password) {
      throw const AuthException('E-posta veya parola hatalı.');
    }
    _recentlyAuthenticated = true;
    _set(AuthUser(uid: uidFor(email), email: email));
  }

  @override
  Future<void> signOut() async {
    _recentlyAuthenticated = false;
    _set(null);
  }

  @override
  Future<void> sendPasswordReset(String email) async =>
      resetRequests.add(email);

  @override
  Future<void> reauthenticate(String password) async {
    final user = _user;
    if (user == null) throw const AuthException('Oturum açık değil.');
    if (accounts[user.email] != password) {
      throw const AuthException('E-posta veya parola hatalı.');
    }
    _recentlyAuthenticated = true;
  }

  @override
  Future<void> deleteAccount() async {
    final user = _user;
    if (user == null) throw const AuthException('Oturum açık değil.');
    if (!_recentlyAuthenticated) {
      throw const AuthException(
          'Güvenlik nedeniyle çıkış yapıp yeniden giriş yapmanız gerekiyor.');
    }
    accounts.remove(user.email);
    _set(null);
  }

  Future<void> dispose() => _controller.close();
}

/// Firestore yerine: belgeler bellekte tutulur.
class FakeBackupStore implements BackupStore {
  final documents = <String, BackupDocument>{};

  /// Doluysa bir sonraki işlem bu hatayla başarısız olur.
  BackupException? nextError;

  void _maybeFail() {
    final error = nextError;
    nextError = null;
    if (error != null) throw error;
  }

  @override
  Future<BackupDocument?> read(String uid) async {
    _maybeFail();
    return documents[uid];
  }

  @override
  Future<void> write(String uid, BackupDocument document) async {
    _maybeFail();
    documents[uid] = document;
  }

  @override
  Future<void> delete(String uid) async {
    _maybeFail();
    documents.remove(uid);
  }
}

/// Bellek içi depolama ve veritabanı kullanan provider değişiklikleri.
/// [auth] verilirse Firebase etkin sayılır ve hesap/yedek seçenekleri görünür.
List<Override> testOverrides({
  required InMemorySecureStore store,
  required AppDatabase db,
  FakeBiometricAuth? biometric,
  FakeAuthService? auth,
  FakeBackupStore? backups,
}) =>
    [
      secureStoreProvider.overrideWithValue(store),
      appDatabaseProvider.overrideWithValue(db),
      biometricAuthProvider.overrideWithValue(biometric ?? FakeBiometricAuth()),
      vaultKeyStoreProvider.overrideWith(
        (ref) => VaultKeyStore(
          ref.watch(secureStoreProvider),
          ref.watch(vaultCryptoProvider),
          kdfParams: testKdf,
        ),
      ),
      firebaseEnabledProvider.overrideWithValue(auth != null),
      // Firebase etkin değilken de gerçek Firebase sınıflarına dokunulmasın.
      authServiceProvider.overrideWithValue(auth ?? FakeAuthService()),
      backupStoreProvider.overrideWithValue(backups ?? FakeBackupStore()),
    ];
