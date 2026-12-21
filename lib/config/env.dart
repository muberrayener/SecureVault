import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

/// Derleme sırasında `--dart-define-from-file=.env` ile verilen değerler.
/// Örnek ve açıklamalar için kök dizindeki .env.example dosyasına bakın.
abstract final class Env {
  // Ortak
  static const _messagingSenderId =
      String.fromEnvironment('FIREBASE_MESSAGING_SENDER_ID');
  static const _projectId = String.fromEnvironment('FIREBASE_PROJECT_ID');

  // Android
  static const _androidApiKey =
      String.fromEnvironment('FIREBASE_ANDROID_API_KEY');
  static const _androidAppId = String.fromEnvironment('FIREBASE_ANDROID_APP_ID');

  // iOS
  static const _iosApiKey = String.fromEnvironment('FIREBASE_IOS_API_KEY');
  static const _iosAppId = String.fromEnvironment('FIREBASE_IOS_APP_ID');
  static const _iosBundleId = String.fromEnvironment('FIREBASE_IOS_BUNDLE_ID');

  /// Çalışılan platform için Firebase ayarları. Değerler eksikse veya platform
  /// desteklenmiyorsa null döner; uygulama Firebase olmadan çalışır.
  static FirebaseOptions? get firebaseOptions {
    if (kIsWeb || _messagingSenderId.isEmpty || _projectId.isEmpty) {
      return null;
    }
    return switch (defaultTargetPlatform) {
      TargetPlatform.android
          when _androidApiKey.isNotEmpty && _androidAppId.isNotEmpty =>
        const FirebaseOptions(
          apiKey: _androidApiKey,
          appId: _androidAppId,
          messagingSenderId: _messagingSenderId,
          projectId: _projectId,
        ),
      TargetPlatform.iOS
          when _iosApiKey.isNotEmpty &&
              _iosAppId.isNotEmpty &&
              _iosBundleId.isNotEmpty =>
        const FirebaseOptions(
          apiKey: _iosApiKey,
          appId: _iosAppId,
          messagingSenderId: _messagingSenderId,
          projectId: _projectId,
          iosBundleId: _iosBundleId,
        ),
      _ => null,
    };
  }
}
