import 'dart:convert';

import 'package:cryptography/cryptography.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:securevault/core/vault_crypto.dart';

import '../support/fakes.dart';

void main() {
  final crypto = VaultCrypto();

  group('AES-256-GCM', () {
    test('şifrelenen veri aynı anahtarla geri çözülür', () async {
      final key = crypto.newVaultKey();
      final blob = await crypto.encryptString('gizli parola', key);
      expect(await crypto.decryptString(blob, key), 'gizli parola');
    });

    test('blob biçimi nonce + ciphertext + mac', () async {
      final key = crypto.newVaultKey();
      final blob = await crypto.encrypt([1, 2, 3], key);
      expect(base64Decode(blob).length,
          VaultCrypto.nonceLength + 3 + VaultCrypto.macLength);
    });

    test('aynı veri her seferinde farklı nonce ile şifrelenir', () async {
      final key = crypto.newVaultKey();
      final a = await crypto.encryptString('aynı', key);
      final b = await crypto.encryptString('aynı', key);
      expect(a, isNot(b));
    });

    test('yanlış anahtar DecryptionException fırlatır', () async {
      final blob =
          await crypto.encryptString('veri', crypto.newVaultKey());
      expect(
        () => crypto.decryptString(blob, crypto.newVaultKey()),
        throwsA(isA<DecryptionException>()),
      );
    });

    test('değiştirilmiş veri DecryptionException fırlatır', () async {
      final key = crypto.newVaultKey();
      final bytes =
          base64Decode(await crypto.encryptString('veri', key)).toList();
      bytes[VaultCrypto.nonceLength] ^= 1;
      expect(
        () => crypto.decrypt(base64Encode(bytes), key),
        throwsA(isA<DecryptionException>()),
      );
    });

    test('bozuk base64 DecryptionException fırlatır', () async {
      expect(
        () => crypto.decrypt('bu-base64-değil', crypto.newVaultKey()),
        throwsA(isA<DecryptionException>()),
      );
    });
  });

  group('Argon2id', () {
    test('aynı parola ve salt aynı anahtarı üretir', () async {
      final salt = crypto.randomBytes(VaultCrypto.saltLength);
      final a = await crypto.deriveWrappingKey('parola', salt, testKdf);
      final b = await crypto.deriveWrappingKey('parola', salt, testKdf);
      expect(await a.extractBytes(), await b.extractBytes());
      expect((await a.extractBytes()).length, VaultCrypto.keyLength);
    });

    test('farklı salt farklı anahtar üretir', () async {
      final a = await crypto.deriveWrappingKey(
          'parola', crypto.randomBytes(16), testKdf);
      final b = await crypto.deriveWrappingKey(
          'parola', crypto.randomBytes(16), testKdf);
      expect(await a.extractBytes(), isNot(await b.extractBytes()));
    });

    test('RFC 9106 test vektörüyle uyumlu (sürüm 0x13)', () async {
      // RFC 9106, Bölüm 5.3: Argon2id, secret ve associated data ile.
      final algorithm = Argon2id(
        parallelism: 4,
        memory: 32,
        iterations: 3,
        hashLength: 32,
      );
      final key = await algorithm.deriveKey(
        secretKey: SecretKey(List.filled(32, 0x01)),
        nonce: List.filled(16, 0x02),
        optionalSecret: List.filled(8, 0x03),
        associatedData: List.filled(12, 0x04),
      );
      final hex = (await key.extractBytes())
          .map((b) => b.toRadixString(16).padLeft(2, '0'))
          .join();
      expect(hex,
          '0d640df58d78766c08c037a34a8b53c9d01ef0452d75b65eb52520e96b01e659');
    });
  });

  test('KdfParams JSON gidiş-dönüş', () {
    final json = KdfParams.defaults.toJson();
    expect(json['algorithm'], 'argon2id');
    final parsed = KdfParams.fromJson(json);
    expect(parsed.memoryKiB, 19456);
    expect(parsed.iterations, 2);
    expect(parsed.parallelism, 1);
    expect(
      () => KdfParams.fromJson({...json, 'algorithm': 'pbkdf2'}),
      throwsFormatException,
    );
  });
}
