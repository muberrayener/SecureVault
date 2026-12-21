import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app.dart';
import 'bootstrap.dart';
import 'config/env.dart';
import 'data/secure_store.dart';
import 'features/vault/providers.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final firebaseOptions = Env.firebaseOptions;
  if (firebaseOptions != null) {
    await Firebase.initializeApp(options: firebaseOptions);
  }

  final secureStore = FlutterSecureStore();
  await clearSecureStoreIfDatabaseMissing(secureStore);

  runApp(
    ProviderScope(
      overrides: [secureStoreProvider.overrideWithValue(secureStore)],
      child: const SecureVaultApp(),
    ),
  );
}
