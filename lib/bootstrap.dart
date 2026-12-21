import 'dart:io';

import 'package:path_provider/path_provider.dart';

import 'data/app_database.dart';
import 'data/secure_store.dart';

/// Veritabanı dosyası yoksa (ilk kurulum veya yeniden kurulum) güvenli
/// depolamayı temizler. iOS'ta Keychain kayıtları uygulama silindikten sonra
/// da kaldığı için gereklidir (ADR-0009, docs/veri_modeli.md Bölüm 4).
Future<void> clearSecureStoreIfDatabaseMissing(SecureStore store) async {
  final dir = await getApplicationDocumentsDirectory();
  final file =
      File('${dir.path}${Platform.pathSeparator}${AppDatabase.name}.sqlite');
  if (!await file.exists()) {
    await store.deleteAll();
  }
}
