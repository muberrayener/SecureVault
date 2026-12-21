// Drift, check() içinde sütunun kendisine başvurulmasını bekler (VaultItems.type).
// ignore_for_file: recursive_getters

import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

part 'app_database.g.dart';

/// Kasa kayıtları. Ayrıntılar: docs/veri_modeli.md, Bölüm 5.
@DataClassName('VaultItemRow')
class VaultItems extends Table {
  /// UUID v4
  TextColumn get id => text()();

  /// password / totp / wifi
  TextColumn get type =>
      text().check(type.isIn(const ['password', 'totp', 'wifi']))();

  /// Kayıt içeriğinin şifreli hali (EncryptedBlob, base64).
  TextColumn get encryptedContent => text()();

  /// UTC, Unix milisaniye
  IntColumn get createdAt => integer()();

  /// UTC, Unix milisaniye
  IntColumn get updatedAt => integer()();

  @override
  Set<Column> get primaryKey => {id};
}

@DriftDatabase(tables: [VaultItems])
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor])
      : super(executor ?? driftDatabase(name: name));

  /// Dosya adı: belgeler klasöründe `securevault.sqlite`.
  static const name = 'securevault';

  @override
  int get schemaVersion => 1;
}
