import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Güvenli depolamadaki anahtar adları. Ayrıntılar: docs/veri_modeli.md, Bölüm 4.
abstract final class StoreKeys {
  static const salt = 'vault.salt';
  static const kdf = 'vault.kdf';
  static const encryptedKey = 'vault.encryptedKey';
  static const biometricKey = 'vault.biometricKey';
  static const biometricEnabled = 'settings.biometricEnabled';
  static const lastBackupAt = 'settings.lastBackupAt';
}

/// Anahtar-değer biçiminde güvenli depolama. Testlerde bellek içi bir
/// uygulamayla değiştirilebilmesi için arayüz olarak tanımlandı.
abstract interface class SecureStore {
  Future<String?> read(String key);
  Future<void> write(String key, String value);
  Future<void> delete(String key);
  Future<void> deleteAll();
}

/// Android Keystore / iOS Keychain ile korunan depolama.
class FlutterSecureStore implements SecureStore {
  FlutterSecureStore()
      : _storage = const FlutterSecureStorage(
          // iCloud Anahtar Zinciri'ne ve başka cihazlara taşınmaz (ADR-0009).
          iOptions: IOSOptions(
            accessibility: KeychainAccessibility.first_unlock_this_device,
          ),
        );

  final FlutterSecureStorage _storage;

  @override
  Future<String?> read(String key) => _storage.read(key: key);

  @override
  Future<void> write(String key, String value) =>
      _storage.write(key: key, value: value);

  @override
  Future<void> delete(String key) => _storage.delete(key: key);

  @override
  Future<void> deleteAll() => _storage.deleteAll();
}
