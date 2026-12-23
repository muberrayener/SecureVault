import 'dart:convert';

import 'package:cryptography/cryptography.dart';

import '../core/vault_crypto.dart';
import 'secure_store.dart';

/// Master Password yanlış girildiğinde fırlatılır.
class WrongPasswordException implements Exception {
  const WrongPasswordException();
}

/// Kasa Anahtarını açmak için gereken, Master Password dışındaki her şey.
/// Cihazda güvenli depolamada, yedekte belgenin içinde durur
/// (docs/veri_modeli.md, Bölüm 4 ve 7.1).
class KeyMaterial {
  const KeyMaterial({
    required this.salt,
    required this.kdf,
    required this.encryptedKey,
  });

  /// base64
  final String salt;
  final KdfParams kdf;

  /// EncryptedBlob: Sarmalama Anahtarı ile şifrelenmiş Kasa Anahtarı.
  final String encryptedKey;
}

/// Kasa Anahtarının oluşturulması, Master Password ile sarmalanması ve
/// açılması. Ayrıntılar: docs/veri_modeli.md, Bölüm 3 ve 8.
class VaultKeyStore {
  VaultKeyStore(
    this._store,
    this._crypto, {
    this.kdfParams = KdfParams.defaults,
  });

  final SecureStore _store;
  final VaultCrypto _crypto;

  /// Yeni kurulumda ve Master Password değişikliğinde kullanılan parametreler.
  /// Kasayı açarken her zaman saklanan parametreler kullanılır.
  final KdfParams kdfParams;

  Future<bool> isSetUp() async =>
      await _store.read(StoreKeys.encryptedKey) != null;

  /// Yeni bir Kasa Anahtarı üretir, [masterPassword] ile sarmalayıp saklar.
  Future<SecretKey> create(String masterPassword) async {
    final vaultKey = _crypto.newVaultKey();
    await _wrapAndStore(vaultKey, masterPassword);
    return vaultKey;
  }

  /// Kasa Anahtarını açar. Parola yanlışsa [WrongPasswordException] fırlatır.
  Future<SecretKey> unlock(String masterPassword) async =>
      unwrap(await readKeyMaterial(), masterPassword);

  /// Cihazdaki anahtar bilgisi; yedeğe konur.
  Future<KeyMaterial> readKeyMaterial() async {
    final salt = await _store.read(StoreKeys.salt);
    final kdf = await _store.read(StoreKeys.kdf);
    final encryptedKey = await _store.read(StoreKeys.encryptedKey);
    if (salt == null || kdf == null || encryptedKey == null) {
      throw StateError('Kasa kurulmamış.');
    }
    return KeyMaterial(
      salt: salt,
      kdf: KdfParams.fromJson(jsonDecode(kdf) as Map<String, dynamic>),
      encryptedKey: encryptedKey,
    );
  }

  /// [material] içindeki Kasa Anahtarını açar; cihazdaki kayıtlara dokunmaz.
  /// Yedekten geri yüklemede de kullanılır. Parola yanlışsa
  /// [WrongPasswordException] fırlatır.
  Future<SecretKey> unwrap(KeyMaterial material, String masterPassword) async {
    final wrappingKey = await _crypto.deriveWrappingKey(
      masterPassword,
      base64Decode(material.salt),
      material.kdf,
    );
    try {
      return SecretKey(
          await _crypto.decrypt(material.encryptedKey, wrappingKey));
    } on DecryptionException {
      throw const WrongPasswordException();
    }
  }

  /// Geri yüklemede cihazdaki anahtar bilgisini yedektekiyle değiştirir.
  /// Biyometrideki anahtar eski kasaya ait olduğu için biyometri kapatılır
  /// (veri_modeli.md, 8.7).
  Future<void> replaceKeyMaterial(KeyMaterial material) async {
    await disableBiometric();
    await _store.write(StoreKeys.salt, material.salt);
    await _store.write(StoreKeys.kdf, jsonEncode(material.kdf.toJson()));
    // En son yazılır: isSetUp() bu kayda bakar.
    await _store.write(StoreKeys.encryptedKey, material.encryptedKey);
  }

  /// Aynı Kasa Anahtarını yeni Master Password ile yeniden sarmalar.
  /// Biyometri kapatılır; kullanıcı isterse yeniden açar (veri_modeli.md, 8.5).
  Future<void> changeMasterPassword(
    SecretKey vaultKey,
    String newMasterPassword,
  ) async {
    await _wrapAndStore(vaultKey, newMasterPassword);
    await disableBiometric();
  }

  // --- Biyometri (ADR-0008) ---

  Future<bool> isBiometricEnabled() async =>
      await _store.read(StoreKeys.biometricEnabled) == 'true' &&
      await _store.read(StoreKeys.biometricKey) != null;

  /// Açık Kasa Anahtarını Keystore/Keychain korumalı depoya yazar.
  Future<void> enableBiometric(SecretKey vaultKey) async {
    await _store.write(
      StoreKeys.biometricKey,
      base64Encode(await vaultKey.extractBytes()),
    );
    await _store.write(StoreKeys.biometricEnabled, 'true');
  }

  Future<void> disableBiometric() async {
    await _store.delete(StoreKeys.biometricKey);
    await _store.delete(StoreKeys.biometricEnabled);
  }

  /// Biyometrik doğrulamadan sonra çağrılır. Biyometri kapalıysa null.
  Future<SecretKey?> readBiometricKey() async {
    if (!await isBiometricEnabled()) return null;
    final value = await _store.read(StoreKeys.biometricKey);
    return value == null ? null : SecretKey(base64Decode(value));
  }

  /// Güvenli depolamadaki tüm kayıtları siler.
  Future<void> clear() => _store.deleteAll();

  Future<void> _wrapAndStore(SecretKey vaultKey, String masterPassword) async {
    final salt = _crypto.randomBytes(VaultCrypto.saltLength);
    final wrappingKey =
        await _crypto.deriveWrappingKey(masterPassword, salt, kdfParams);
    final encryptedKey =
        await _crypto.encrypt(await vaultKey.extractBytes(), wrappingKey);

    await _store.write(StoreKeys.salt, base64Encode(salt));
    await _store.write(StoreKeys.kdf, jsonEncode(kdfParams.toJson()));
    // En son yazılır: isSetUp() bu kayda bakar.
    await _store.write(StoreKeys.encryptedKey, encryptedKey);
  }
}
