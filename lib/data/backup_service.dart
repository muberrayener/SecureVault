import 'dart:convert';

import 'package:cryptography/cryptography.dart';

import '../core/vault_crypto.dart';
import '../domain/vault_item.dart';
import 'app_database.dart';
import 'backup_store.dart';
import 'secure_store.dart';
import 'vault_key_store.dart';
import 'vault_repository.dart';

/// Yedekten çözülmüş, henüz cihaza yazılmamış kasa.
class RestoredVault {
  const RestoredVault({
    required this.createdAt,
    required this.keyMaterial,
    required this.key,
    required this.rows,
    required this.items,
  });

  final DateTime createdAt;
  final KeyMaterial keyMaterial;
  final SecretKey key;
  final List<VaultItemRow> rows;

  /// Çözülmüş kayıtlar; kasa açıldığında belleğe alınır.
  final List<VaultItem> items;
}

/// Şifreli bulut yedeği: oluşturma, indirme, çözme ve cihaza yazma
/// (docs/veri_modeli.md, Bölüm 7 ve 8.6–8.7).
///
/// Firebase'e yalnızca şifreli belge gider; Master Password ve Kasa Anahtarı
/// cihazdan çıkmaz (NFR-02, NFR-03).
class BackupService {
  BackupService({
    required this._store,
    required this._keys,
    required this._repository,
    required this._crypto,
    required this._secureStore,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  final BackupStore _store;
  final VaultKeyStore _keys;
  final VaultRepository _repository;
  final VaultCrypto _crypto;
  final SecureStore _secureStore;
  final DateTime Function() _clock;

  static const formatVersion = 1;

  /// Firestore belgesi en fazla 1 MiB olabilir; pay bırakılır (7.3).
  static const maxDocumentBytes = 900 * 1024;

  /// Kasanın şifreli kopyasını yükler; eski yedeğin yerine geçer (FR-22).
  /// Yedek zamanını döndürür.
  Future<DateTime> backup(String uid, SecretKey vaultKey) async {
    final rows = await _repository.exportRows();
    final data = jsonEncode({
      'items': [for (final row in rows) _rowToJson(row)],
    });
    final material = await _keys.readKeyMaterial();
    final createdAt = _clock().toUtc();
    final document = BackupDocument(
      formatVersion: formatVersion,
      createdAt: createdAt,
      kdf: material.kdf.toJson(),
      salt: material.salt,
      encryptedVaultKey: material.encryptedKey,
      encryptedData: await _crypto.encryptString(data, vaultKey),
    );

    if (utf8.encode(jsonEncode(document.toJson())).length > maxDocumentBytes) {
      throw const BackupException(
        'Kasa bulut yedeği için çok büyük. Kullanmadığınız kayıtları silip '
        'tekrar deneyin.',
      );
    }

    await _store.write(uid, document);
    await _secureStore.write(
        StoreKeys.lastBackupAt, createdAt.toIso8601String());
    return createdAt;
  }

  /// Yedeği indirir. Yedek yoksa null döner. Biçim desteklenmiyorsa
  /// [BackupException] fırlatır.
  Future<BackupDocument?> fetch(String uid) async {
    final document = await _store.read(uid);
    if (document == null) return null;
    if (document.formatVersion > formatVersion) {
      throw const BackupException(
        'Bu yedek uygulamanın daha yeni bir sürümüyle alınmış. Uygulamayı '
        'güncelleyip tekrar deneyin.',
      );
    }
    if (document.formatVersion < 1) {
      throw const BackupException('Buluttaki yedek bozuk.');
    }
    return document;
  }

  /// Yedeği Master Password ile çözer ve tüm kayıtları doğrular. Cihazdaki
  /// kasaya dokunmaz. Parola yanlışsa [WrongPasswordException], yedek
  /// bozuksa [BackupException] fırlatır.
  Future<RestoredVault> decrypt(
    BackupDocument document,
    String masterPassword,
  ) async {
    final KeyMaterial material;
    try {
      material = KeyMaterial(
        salt: document.salt,
        kdf: KdfParams.fromJson(Map<String, dynamic>.from(document.kdf)),
        encryptedKey: document.encryptedVaultKey,
      );
    } on Object {
      throw const BackupException('Buluttaki yedek bozuk.');
    }

    final key = await _keys.unwrap(material, masterPassword);
    try {
      final json = jsonDecode(
              await _crypto.decryptString(document.encryptedData, key))
          as Map<String, dynamic>;
      final rows = [
        for (final item in json['items'] as List)
          _rowFromJson(item as Map<String, dynamic>),
      ];
      final items = await _repository.decodeRows(rows, key);
      return RestoredVault(
        createdAt: document.createdAt,
        keyMaterial: material,
        key: key,
        rows: rows,
        items: items,
      );
    } on Object {
      // MAC hatası, bozuk JSON veya geçersiz kayıt.
      throw const BackupException('Buluttaki yedek bozuk.');
    }
  }

  /// Çözülmüş yedeği cihaza yazar; cihazdaki kasanın yerine geçer (FR-23).
  ///
  /// Önce kayıtlar tek bir işlemde, sonra anahtar bilgisi yazılır. Kayıtlar
  /// yazılamazsa cihazdaki kasa değişmez. Veritabanı dosyası anahtardan önce
  /// oluştuğu için yeni cihazda yarıda kalan bir geri yükleme de açılıştaki
  /// temizlik kuralıyla sıfırlanır (veri_modeli.md, Bölüm 4).
  Future<void> apply(RestoredVault vault) async {
    await _repository.replaceAllRows(vault.rows);
    await _keys.replaceKeyMaterial(vault.keyMaterial);
    await _secureStore.write(
        StoreKeys.lastBackupAt, vault.createdAt.toUtc().toIso8601String());
  }

  /// Hesap silinirken çağrılır (FR-25).
  Future<void> deleteBackup(String uid) async {
    await _store.delete(uid);
    await clearLastBackupAt();
  }

  /// Son başarılı yedeğin zamanı (FR-24). Bu cihazda yedek alınmadıysa null.
  Future<DateTime?> lastBackupAt() async {
    final value = await _secureStore.read(StoreKeys.lastBackupAt);
    return value == null ? null : DateTime.tryParse(value);
  }

  /// Çıkışta çağrılır: kayıt başka bir hesabın yedeğini göstermesin.
  Future<void> clearLastBackupAt() =>
      _secureStore.delete(StoreKeys.lastBackupAt);

  static Map<String, Object?> _rowToJson(VaultItemRow row) => {
        'id': row.id,
        'type': row.type,
        'encryptedContent': row.encryptedContent,
        'createdAt': row.createdAt,
        'updatedAt': row.updatedAt,
      };

  static VaultItemRow _rowFromJson(Map<String, dynamic> json) => VaultItemRow(
        id: json['id'] as String,
        type: json['type'] as String,
        encryptedContent: json['encryptedContent'] as String,
        createdAt: json['createdAt'] as int,
        updatedAt: json['updatedAt'] as int,
      );
}
