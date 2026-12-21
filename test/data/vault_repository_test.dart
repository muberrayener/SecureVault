import 'package:flutter_test/flutter_test.dart';
import 'package:securevault/core/vault_crypto.dart';
import 'package:securevault/data/app_database.dart';
import 'package:securevault/data/vault_repository.dart';
import 'package:securevault/domain/vault_item.dart';

import '../support/fakes.dart';

void main() {
  late AppDatabase db;
  late VaultRepository repo;
  final crypto = VaultCrypto();
  final key = crypto.newVaultKey();

  setUp(() {
    db = memoryDatabase();
    repo = VaultRepository(db, crypto);
  });

  tearDown(() => db.close());

  const github = PasswordContent(
    title: 'GitHub',
    username: 'ornek@posta.com',
    password: 'cok-gizli-parola',
  );

  test('eklenen kayıt geri okunur', () async {
    final created = await repo.create(github, key);
    final items = await repo.loadAll(key);
    expect(items, hasLength(1));
    expect(items.single.id, created.id);
    expect(items.single.type, VaultItemType.password);
    expect(items.single.content.toJson(), github.toJson());
  });

  test('veritabanında içerik açık metin olarak bulunmaz', () async {
    await repo.create(github, key);
    final row = (await db.select(db.vaultItems).get()).single;
    expect(row.type, 'password');
    for (final secret in ['GitHub', 'ornek@posta.com', 'cok-gizli-parola']) {
      expect(row.encryptedContent, isNot(contains(secret)));
    }
  });

  test('güncelleme içeriği ve updatedAt değerini değiştirir', () async {
    var now = DateTime.utc(2026, 1, 1);
    repo = VaultRepository(db, crypto, clock: () => now);
    final created = await repo.create(github, key);

    now = DateTime.utc(2026, 1, 2);
    const changed = PasswordContent(title: 'GitHub', password: 'yeni');
    await repo.update(created, changed, key);

    final item = (await repo.loadAll(key)).single;
    expect((item.content as PasswordContent).password, 'yeni');
    expect(item.createdAt, DateTime.utc(2026, 1, 1));
    expect(item.updatedAt, DateTime.utc(2026, 1, 2));
  });

  test('kayıt türü değiştirilemez', () async {
    final created = await repo.create(github, key);
    expect(
      () => repo.update(
        created,
        const WifiContent(ssid: 'Ev', securityType: WifiSecurity.open),
        key,
      ),
      throwsArgumentError,
    );
  });

  test('geçersiz içerik kaydedilmez', () async {
    expect(
      () => repo.create(const PasswordContent(title: '', password: 'p'), key),
      throwsArgumentError,
    );
    expect(await repo.loadAll(key), isEmpty);
  });

  test('silme ve tümünü silme', () async {
    final a = await repo.create(github, key);
    await repo.create(
        const TotpContent(issuer: 'Google', secret: 'JBSWY3DP'), key);
    await repo.create(
        const WifiContent(ssid: 'Ev', securityType: WifiSecurity.open), key);

    await repo.delete(a.id);
    expect((await repo.loadAll(key)).map((i) => i.type),
        unorderedEquals([VaultItemType.totp, VaultItemType.wifi]));

    await repo.deleteAll();
    expect(await repo.loadAll(key), isEmpty);
  });

  test('yanlış anahtarla okuma hata verir', () async {
    await repo.create(github, key);
    expect(
      () => repo.loadAll(crypto.newVaultKey()),
      throwsA(isA<DecryptionException>()),
    );
  });
}
