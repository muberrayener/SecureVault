import 'dart:convert';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter_test/flutter_test.dart';
import 'package:securevault/core/vault_crypto.dart';
import 'package:securevault/data/app_database.dart';
import 'package:securevault/data/backup_service.dart';
import 'package:securevault/data/backup_store.dart';
import 'package:securevault/data/secure_store.dart';
import 'package:securevault/data/vault_key_store.dart';
import 'package:securevault/data/vault_repository.dart';
import 'package:securevault/domain/vault_item.dart';

import '../support/fakes.dart';

/// Bir cihazın yerel kasası: güvenli depolama ve veritabanı.
class Device {
  Device(this.backups)
      : store = InMemorySecureStore(),
        db = memoryDatabase() {
    keys = VaultKeyStore(store, crypto, kdfParams: testKdf);
    repository = VaultRepository(db, crypto);
    service = BackupService(
      store: backups,
      keys: keys,
      repository: repository,
      crypto: crypto,
      secureStore: store,
      clock: () => DateTime.utc(2026, 12, 24, 10, 30),
    );
  }

  final FakeBackupStore backups;
  final InMemorySecureStore store;
  final AppDatabase db;
  final crypto = VaultCrypto();
  late final VaultKeyStore keys;
  late final VaultRepository repository;
  late final BackupService service;
}

void main() {
  // Testler iki ayrı cihazı, yani iki ayrı bellek içi veritabanını taklit eder.
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  const uid = 'kullanici-1';
  const master = 'master-parola-123';
  const github = PasswordContent(
      title: 'GitHub', username: 'ornek', password: 'cok-gizli-parola');
  const wifi = WifiContent(
      ssid: 'Ev_Agi',
      password: 'wifi-parolasi',
      securityType: WifiSecurity.wpa2);

  late FakeBackupStore backups;
  late Device phone;

  setUp(() {
    backups = FakeBackupStore();
    phone = Device(backups);
  });

  tearDown(() => phone.db.close());

  Future<void> backupPhone() async {
    final key = await phone.keys.create(master);
    await phone.repository.create(github, key);
    await phone.repository.create(wifi, key);
    await phone.service.backup(uid, key);
  }

  test('yedek yeni bir cihaza geri yüklenir', () async {
    await backupPhone();

    final newPhone = Device(backups);
    addTearDown(newPhone.db.close);
    expect(await newPhone.keys.isSetUp(), isFalse);

    final document = await newPhone.service.fetch(uid);
    final restored = await newPhone.service.decrypt(document!, master);
    expect(restored.items.map((i) => i.content.displayTitle),
        unorderedEquals(['GitHub', 'Ev_Agi']));

    await newPhone.service.apply(restored);
    expect(await newPhone.keys.isSetUp(), isTrue);

    // Yeni cihazdaki kasa aynı Master Password ile açılır.
    final key = await newPhone.keys.unlock(master);
    final items = await newPhone.repository.loadAll(key);
    final password =
        items.map((i) => i.content).whereType<PasswordContent>().single;
    expect(password.password, 'cok-gizli-parola');
    expect(await newPhone.service.lastBackupAt(),
        DateTime.utc(2026, 12, 24, 10, 30));
  });

  test('yedek belgesi düz metin içermez', () async {
    await backupPhone();
    final json = jsonEncode(backups.documents[uid]!.toJson());
    for (final secret in [
      'GitHub',
      'ornek',
      'cok-gizli-parola',
      'Ev_Agi',
      'wifi-parolasi',
      master,
      'password',
      'wifi',
    ]) {
      expect(json, isNot(contains(secret)), reason: secret);
    }
    final document = backups.documents[uid]!;
    expect(document.formatVersion, 1);
    expect(document.kdf['algorithm'], 'argon2id');
  });

  test('yedek alınınca son yedek zamanı kaydedilir', () async {
    expect(await phone.service.lastBackupAt(), isNull);
    await backupPhone();
    expect(await phone.service.lastBackupAt(),
        DateTime.utc(2026, 12, 24, 10, 30));
  });

  test('yedek yoksa null döner', () async {
    expect(await phone.service.fetch(uid), isNull);
  });

  test('yanlış Master Password yedeği açmaz', () async {
    await backupPhone();
    final document = await phone.service.fetch(uid);
    await expectLater(
      phone.service.decrypt(document!, 'yanlis-parola-123'),
      throwsA(isA<WrongPasswordException>()),
    );
  });

  test('daha yeni sürümdeki yedek reddedilir', () async {
    await backupPhone();
    final d = backups.documents[uid]!;
    backups.documents[uid] = BackupDocument(
      formatVersion: 2,
      createdAt: d.createdAt,
      kdf: d.kdf,
      salt: d.salt,
      encryptedVaultKey: d.encryptedVaultKey,
      encryptedData: d.encryptedData,
    );
    await expectLater(
      phone.service.fetch(uid),
      throwsA(isA<BackupException>().having(
          (e) => e.message, 'message', contains('daha yeni bir sürümüyle'))),
    );
  });

  test('bozuk yedek BackupException verir', () async {
    await backupPhone();
    final d = backups.documents[uid]!;
    final tampered = BackupDocument(
      formatVersion: d.formatVersion,
      createdAt: d.createdAt,
      kdf: d.kdf,
      salt: d.salt,
      encryptedVaultKey: d.encryptedVaultKey,
      encryptedData: base64Encode(List<int>.filled(64, 7)),
    );
    await expectLater(
      phone.service.decrypt(tampered, master),
      throwsA(isA<BackupException>()),
    );
  });

  test('900 KiB sınırını aşan kasa yedeklenmez', () async {
    final key = await phone.keys.create(master);
    await phone.repository.replaceAllRows([
      for (var i = 0; i < 10; i++)
        VaultItemRow(
          id: 'id-$i',
          type: 'password',
          encryptedContent: 'A' * (100 * 1024),
          createdAt: 0,
          updatedAt: 0,
        ),
    ]);
    await expectLater(
      phone.service.backup(uid, key),
      throwsA(isA<BackupException>()),
    );
    expect(backups.documents, isEmpty);
    expect(await phone.service.lastBackupAt(), isNull);
  });

  test('geri yükleme mevcut kasanın yerine geçer ve biyometriyi kapatır',
      () async {
    await backupPhone();

    final other = Device(backups);
    addTearDown(other.db.close);
    final otherKey = await other.keys.create('baska-master-parola');
    await other.repository
        .create(const PasswordContent(title: 'Eski', password: 'x'), otherKey);
    await other.keys.enableBiometric(otherKey);

    final restored =
        await other.service.decrypt((await other.service.fetch(uid))!, master);
    await other.service.apply(restored);

    expect(await other.keys.isBiometricEnabled(), isFalse);
    await expectLater(other.keys.unlock('baska-master-parola'),
        throwsA(isA<WrongPasswordException>()));
    final key = await other.keys.unlock(master);
    final titles = (await other.repository.loadAll(key))
        .map((i) => i.content.displayTitle);
    expect(titles, unorderedEquals(['GitHub', 'Ev_Agi']));
  });

  test('geri yükleme yarıda kalırsa cihazdaki kasa değişmez', () async {
    final key = await phone.keys.create(master);
    await phone.repository.create(github, key);
    final saltBefore = await phone.store.read(StoreKeys.salt);

    final broken = RestoredVault(
      createdAt: DateTime.utc(2026),
      keyMaterial: const KeyMaterial(
        salt: 'yeni-salt',
        kdf: KdfParams.defaults,
        encryptedKey: 'yeni-anahtar',
      ),
      key: key,
      rows: const [
        VaultItemRow(
          id: 'a',
          type: 'gecersiz-tur',
          encryptedContent: 'x',
          createdAt: 0,
          updatedAt: 0,
        ),
      ],
      items: const [],
    );
    await expectLater(phone.service.apply(broken), throwsA(anything));

    expect(await phone.store.read(StoreKeys.salt), saltBefore);
    final items = await phone.repository.loadAll(await phone.keys.unlock(master));
    expect(items.single.content.displayTitle, 'GitHub');
  });

  test('yedek silinince belge ve son yedek zamanı silinir', () async {
    await backupPhone();
    await phone.service.deleteBackup(uid);
    expect(backups.documents, isEmpty);
    expect(await phone.service.lastBackupAt(), isNull);
  });

  test('ağ hatasında yedek zamanı güncellenmez', () async {
    final key = await phone.keys.create(master);
    backups.nextError = const BackupException('Sunucuya ulaşılamadı.');
    await expectLater(
      phone.service.backup(uid, key),
      throwsA(isA<BackupException>()),
    );
    expect(await phone.service.lastBackupAt(), isNull);
  });
}
