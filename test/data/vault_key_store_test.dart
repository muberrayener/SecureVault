import 'package:flutter_test/flutter_test.dart';
import 'package:securevault/core/vault_crypto.dart';
import 'package:securevault/data/secure_store.dart';
import 'package:securevault/data/vault_key_store.dart';

import '../support/fakes.dart';

void main() {
  late InMemorySecureStore store;
  late VaultKeyStore keys;

  setUp(() {
    store = InMemorySecureStore();
    keys = VaultKeyStore(store, VaultCrypto(), kdfParams: testKdf);
  });

  test('kurulumdan önce isSetUp false, sonra true', () async {
    expect(await keys.isSetUp(), isFalse);
    await keys.create('dogru-parola-123');
    expect(await keys.isSetUp(), isTrue);
  });

  test('doğru parola aynı Kasa Anahtarını açar', () async {
    final created = await keys.create('dogru-parola-123');
    final unlocked = await keys.unlock('dogru-parola-123');
    expect(await unlocked.extractBytes(), await created.extractBytes());
  });

  test('yanlış parola WrongPasswordException fırlatır', () async {
    await keys.create('dogru-parola-123');
    expect(
      () => keys.unlock('yanlis-parola-123'),
      throwsA(isA<WrongPasswordException>()),
    );
  });

  test('Master Password ve açık Kasa Anahtarı saklanmaz', () async {
    final key = await keys.create('dogru-parola-123');
    final keyBytes = (await key.extractBytes()).join(',');
    for (final value in store.values.values) {
      expect(value, isNot(contains('dogru-parola-123')));
      expect(value, isNot(contains(keyBytes)));
    }
    expect(store.values.keys, containsAll(
        [StoreKeys.salt, StoreKeys.kdf, StoreKeys.encryptedKey]));
  });

  test('Master Password değişince eski parola çalışmaz, anahtar aynı kalır',
      () async {
    final key = await keys.create('eski-parola-1234');
    final oldSalt = store.values[StoreKeys.salt];
    await keys.changeMasterPassword(key, 'yeni-parola-1234');

    expect(store.values[StoreKeys.salt], isNot(oldSalt));
    expect(
      () => keys.unlock('eski-parola-1234'),
      throwsA(isA<WrongPasswordException>()),
    );
    final unlocked = await keys.unlock('yeni-parola-1234');
    expect(await unlocked.extractBytes(), await key.extractBytes());
  });

  test('saklanan KDF parametreleriyle açılır', () async {
    await keys.create('dogru-parola-123');
    // Varsayılan parametreler değişse bile eski kurulum açılmaya devam eder.
    final otherDefaults = VaultKeyStore(
      store,
      VaultCrypto(),
      kdfParams: const KdfParams(memoryKiB: 128, iterations: 2, parallelism: 1),
    );
    await otherDefaults.unlock('dogru-parola-123');
  });

  group('biyometri', () {
    test('açılınca Kasa Anahtarı okunabilir, kapatılınca silinir', () async {
      final key = await keys.create('dogru-parola-123');
      expect(await keys.isBiometricEnabled(), isFalse);
      expect(await keys.readBiometricKey(), isNull);

      await keys.enableBiometric(key);
      expect(await keys.isBiometricEnabled(), isTrue);
      expect(await (await keys.readBiometricKey())!.extractBytes(),
          await key.extractBytes());

      await keys.disableBiometric();
      expect(await keys.isBiometricEnabled(), isFalse);
      expect(store.values.containsKey(StoreKeys.biometricKey), isFalse);
    });

    test('Master Password değişince biyometri kapanır', () async {
      final key = await keys.create('eski-parola-1234');
      await keys.enableBiometric(key);
      await keys.changeMasterPassword(key, 'yeni-parola-1234');
      expect(await keys.isBiometricEnabled(), isFalse);
      expect(await keys.readBiometricKey(), isNull);
    });
  });

  test('clear tüm kayıtları siler', () async {
    await keys.create('dogru-parola-123');
    await keys.clear();
    expect(await keys.isSetUp(), isFalse);
    expect(store.values, isEmpty);
  });
}
