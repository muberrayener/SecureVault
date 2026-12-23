import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';

/// Yedekleme ve geri yüklemedeki hatalar. [message] kullanıcıya gösterilir
/// (NFR-10).
class BackupException implements Exception {
  const BackupException(this.message);

  final String message;

  @override
  String toString() => 'BackupException: $message';
}

/// Firestore'daki `backups/{uid}` belgesi (docs/veri_modeli.md, 7.1).
/// Alanların hepsi şifreli veya gizli olmayan bilgilerdir.
class BackupDocument {
  const BackupDocument({
    required this.formatVersion,
    required this.createdAt,
    required this.kdf,
    required this.salt,
    required this.encryptedVaultKey,
    required this.encryptedData,
  });

  final int formatVersion;
  final DateTime createdAt;

  /// KDF parametreleri, `KdfParams.toJson()` biçiminde.
  final Map<String, Object?> kdf;
  final String salt;
  final String encryptedVaultKey;
  final String encryptedData;

  /// Firestore'a özgü türler olmadan; boyut hesabı ve testler için.
  Map<String, Object?> toJson() => {
        'formatVersion': formatVersion,
        'createdAt': createdAt.toUtc().toIso8601String(),
        'kdf': kdf,
        'salt': salt,
        'encryptedVaultKey': encryptedVaultKey,
        'encryptedData': encryptedData,
      };
}

/// Buluttaki yedek belgesi. Testlerde bellek içi bir uygulamayla
/// değiştirilebilmesi için arayüz olarak tanımlandı.
abstract interface class BackupStore {
  /// Yedek yoksa null. Belge biçimi bozuksa [BackupException] fırlatır.
  Future<BackupDocument?> read(String uid);

  /// Varsa eski yedeğin üzerine yazar.
  Future<void> write(String uid, BackupDocument document);

  /// Yedek yoksa hata vermez.
  Future<void> delete(String uid);
}

class FirestoreBackupStore implements BackupStore {
  FirestoreBackupStore([FirebaseFirestore? firestore])
      : _firestore = firestore ?? FirebaseFirestore.instance {
    // Yedek cihazda önbelleğe alınmaz; geri yüklemede her zaman sunucudaki
    // güncel belge okunur. İlk Firestore kullanımından önce ayarlanmalıdır.
    _firestore.settings = const Settings(persistenceEnabled: false);
  }

  final FirebaseFirestore _firestore;

  static const timeout = Duration(seconds: 30);

  DocumentReference<Map<String, dynamic>> _doc(String uid) =>
      _firestore.collection('backups').doc(uid);

  @override
  Future<BackupDocument?> read(String uid) => _guard(() async {
        final snapshot = await _doc(uid)
            .get(const GetOptions(source: Source.server))
            .timeout(timeout);
        final data = snapshot.data();
        return data == null ? null : _parse(data);
      });

  @override
  Future<void> write(String uid, BackupDocument document) => _guard(
        () => _doc(uid).set({
          'formatVersion': document.formatVersion,
          'createdAt': Timestamp.fromDate(document.createdAt),
          'kdf': document.kdf,
          'salt': document.salt,
          'encryptedVaultKey': document.encryptedVaultKey,
          'encryptedData': document.encryptedData,
        }).timeout(timeout),
      );

  @override
  Future<void> delete(String uid) =>
      _guard(() => _doc(uid).delete().timeout(timeout));

  static BackupDocument _parse(Map<String, dynamic> data) {
    try {
      return BackupDocument(
        formatVersion: (data['formatVersion'] as num).toInt(),
        createdAt: (data['createdAt'] as Timestamp).toDate(),
        kdf: Map<String, Object?>.from(data['kdf'] as Map),
        salt: data['salt'] as String,
        encryptedVaultKey: data['encryptedVaultKey'] as String,
        encryptedData: data['encryptedData'] as String,
      );
    } on TypeError {
      throw const BackupException('Buluttaki yedek bozuk.');
    }
  }

  static Future<T> _guard<T>(Future<T> Function() action) async {
    try {
      return await action();
    } on TimeoutException {
      throw const BackupException(
          'Sunucuya ulaşılamadı. Bağlantınızı kontrol edip tekrar deneyin.');
    } on FirebaseException catch (e) {
      throw BackupException(switch (e.code) {
        'unavailable' || 'deadline-exceeded' =>
          'Sunucuya ulaşılamadı. Bağlantınızı kontrol edip tekrar deneyin.',
        'permission-denied' || 'unauthenticated' =>
          'Yedeğe erişim izni yok. Çıkış yapıp yeniden giriş yapmayı deneyin.',
        'resource-exhausted' =>
          'Firebase kullanım sınırına ulaşıldı. Daha sonra tekrar deneyin.',
        _ => 'Yedek işlemi tamamlanamadı. Tekrar deneyin.',
      });
    }
  }
}
