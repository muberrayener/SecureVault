import 'dart:convert';
import 'dart:isolate';
import 'dart:math';

import 'package:cryptography/cryptography.dart';

/// Argon2id parametreleri. Ayrıntılar: docs/veri_modeli.md, Bölüm 3.
class KdfParams {
  const KdfParams({
    required this.memoryKiB,
    required this.iterations,
    required this.parallelism,
  });

  /// OWASP'nin önerdiği alt sınır (ADR-0004).
  static const defaults =
      KdfParams(memoryKiB: 19456, iterations: 2, parallelism: 1);

  final int memoryKiB;
  final int iterations;
  final int parallelism;

  Map<String, Object> toJson() => {
        'algorithm': 'argon2id',
        'memoryKiB': memoryKiB,
        'iterations': iterations,
        'parallelism': parallelism,
      };

  factory KdfParams.fromJson(Map<String, dynamic> json) {
    if (json['algorithm'] != 'argon2id') {
      throw FormatException('Desteklenmeyen KDF: ${json['algorithm']}');
    }
    return KdfParams(
      memoryKiB: json['memoryKiB'] as int,
      iterations: json['iterations'] as int,
      parallelism: json['parallelism'] as int,
    );
  }
}

/// Şifreli veri çözülemediğinde fırlatılır: anahtar yanlış veya veri bozuk.
class DecryptionException implements Exception {
  const DecryptionException();

  @override
  String toString() => 'DecryptionException: veri çözülemedi';
}

/// AES-256-GCM şifreleme ve Argon2id anahtar türetme (ADR-0004).
///
/// Şifreli veri biçimi (EncryptedBlob):
/// `base64( nonce (12 bayt) || ciphertext || mac (16 bayt) )`
class VaultCrypto {
  VaultCrypto({Random? random}) : _random = random ?? Random.secure();

  static const keyLength = 32;
  static const nonceLength = 12;
  static const macLength = 16;
  static const saltLength = 16;

  final Random _random;
  final _aes = AesGcm.with256bits();

  List<int> randomBytes(int length) =>
      List<int>.generate(length, (_) => _random.nextInt(256));

  /// Rastgele 256 bitlik Kasa Anahtarı.
  SecretKey newVaultKey() => SecretKey(randomBytes(keyLength));

  /// Master Password'den Sarmalama Anahtarı türetir. Argon2id yavaş olduğu
  /// için arayüzü dondurmamak amacıyla ayrı bir isolate'te çalışır.
  Future<SecretKey> deriveWrappingKey(
    String password,
    List<int> salt,
    KdfParams params,
  ) async {
    final bytes = await Isolate.run(() => _argon2id(password, salt, params));
    return SecretKey(bytes);
  }

  static Future<List<int>> _argon2id(
    String password,
    List<int> salt,
    KdfParams params,
  ) async {
    final algorithm = Argon2id(
      parallelism: params.parallelism,
      memory: params.memoryKiB,
      iterations: params.iterations,
      hashLength: keyLength,
    );
    final key = await algorithm.deriveKey(
      secretKey: SecretKey(utf8.encode(password)),
      nonce: salt,
    );
    return key.extractBytes();
  }

  /// Her çağrıda yeni rastgele nonce kullanır.
  Future<String> encrypt(List<int> clearText, SecretKey key) async {
    final box = await _aes.encrypt(clearText, secretKey: key);
    return base64Encode(box.concatenation());
  }

  /// MAC doğrulanamazsa [DecryptionException] fırlatır.
  Future<List<int>> decrypt(String blob, SecretKey key) async {
    try {
      final box = SecretBox.fromConcatenation(
        base64Decode(blob),
        nonceLength: nonceLength,
        macLength: macLength,
      );
      return await _aes.decrypt(box, secretKey: key);
    } on SecretBoxAuthenticationError {
      throw const DecryptionException();
    } on FormatException {
      throw const DecryptionException();
    } on ArgumentError {
      throw const DecryptionException();
    }
  }

  Future<String> encryptString(String clearText, SecretKey key) =>
      encrypt(utf8.encode(clearText), key);

  Future<String> decryptString(String blob, SecretKey key) async =>
      utf8.decode(await decrypt(blob, key));
}
