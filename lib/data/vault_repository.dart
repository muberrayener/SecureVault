import 'dart:convert';

import 'package:cryptography/cryptography.dart';
import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../core/vault_crypto.dart';
import '../domain/vault_item.dart';
import 'app_database.dart';

/// `vault_items` tablosuna şifreli okuma ve yazma.
class VaultRepository {
  VaultRepository(this._db, this._crypto, {DateTime Function()? clock})
      : _clock = clock ?? DateTime.now;

  final AppDatabase _db;
  final VaultCrypto _crypto;
  final DateTime Function() _clock;

  Future<List<VaultItem>> loadAll(SecretKey key) async {
    final rows = await _db.select(_db.vaultItems).get();
    return [for (final row in rows) await _decode(row, key)];
  }

  Future<VaultItem> create(VaultContent content, SecretKey key) async {
    _validate(content);
    final now = _clock().toUtc();
    final item = VaultItem(
      id: const Uuid().v4(),
      createdAt: now,
      updatedAt: now,
      content: content,
    );
    await _db.into(_db.vaultItems).insert(
          VaultItemsCompanion.insert(
            id: item.id,
            type: content.type.name,
            encryptedContent: await _encode(content, key),
            createdAt: now.millisecondsSinceEpoch,
            updatedAt: now.millisecondsSinceEpoch,
          ),
        );
    return item;
  }

  Future<VaultItem> update(
    VaultItem item,
    VaultContent content,
    SecretKey key,
  ) async {
    if (content.type != item.type) {
      throw ArgumentError('Kayıt türü değiştirilemez.');
    }
    _validate(content);
    final now = _clock().toUtc();
    final updated = await (_db.update(_db.vaultItems)
          ..where((t) => t.id.equals(item.id)))
        .write(
      VaultItemsCompanion(
        encryptedContent: Value(await _encode(content, key)),
        updatedAt: Value(now.millisecondsSinceEpoch),
      ),
    );
    if (updated == 0) throw StateError('Kayıt bulunamadı: ${item.id}');
    return VaultItem(
      id: item.id,
      createdAt: item.createdAt,
      updatedAt: now,
      content: content,
    );
  }

  Future<void> delete(String id) =>
      (_db.delete(_db.vaultItems)..where((t) => t.id.equals(id))).go();

  Future<void> deleteAll() => _db.delete(_db.vaultItems).go();

  // --- Yedekleme (docs/veri_modeli.md, 7.2 ve 8.6–8.7) ---

  /// Satırlar olduğu gibi, içerikleri çözülmeden.
  Future<List<VaultItemRow>> exportRows() =>
      _db.select(_db.vaultItems).get();

  /// Satırları çözer. Anahtar yanlışsa veya bir satır bozuksa hata fırlatır;
  /// geri yüklemede veritabanına yazmadan önce yedeği doğrulamak için.
  Future<List<VaultItem>> decodeRows(List<VaultItemRow> rows, SecretKey key) async =>
      [for (final row in rows) await _decode(row, key)];

  /// Tüm kayıtları tek bir işlemde [rows] ile değiştirir. Hata olursa
  /// veritabanı değişmez.
  Future<void> replaceAllRows(List<VaultItemRow> rows) =>
      _db.transaction(() async {
        await _db.delete(_db.vaultItems).go();
        await _db.batch((b) => b.insertAll(_db.vaultItems, rows));
      });

  void _validate(VaultContent content) {
    final error = content.validate();
    if (error != null) throw ArgumentError(error);
  }

  Future<String> _encode(VaultContent content, SecretKey key) =>
      _crypto.encryptString(jsonEncode(content.toJson()), key);

  Future<VaultItem> _decode(VaultItemRow row, SecretKey key) async {
    final type = VaultItemType.values.byName(row.type);
    final json = jsonDecode(await _crypto.decryptString(row.encryptedContent, key))
        as Map<String, dynamic>;
    return VaultItem(
      id: row.id,
      createdAt:
          DateTime.fromMillisecondsSinceEpoch(row.createdAt, isUtc: true),
      updatedAt:
          DateTime.fromMillisecondsSinceEpoch(row.updatedAt, isUtc: true),
      content: VaultContent.fromJson(type, json),
    );
  }
}
