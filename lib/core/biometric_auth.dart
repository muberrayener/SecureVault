import 'package:local_auth/local_auth.dart';

/// Biyometrik doğrulama (ADR-0008). Testlerde sahte uygulamayla değiştirilir.
abstract interface class BiometricAuth {
  /// Cihaz biyometriyi destekliyor ve kayıtlı bir parmak izi/yüz var mı.
  Future<bool> isAvailable();

  /// Kullanıcı doğrularsa true; iptal veya hata durumunda false.
  Future<bool> authenticate(String reason);
}

class LocalBiometricAuth implements BiometricAuth {
  final _auth = LocalAuthentication();

  @override
  Future<bool> isAvailable() async {
    try {
      return await _auth.isDeviceSupported() &&
          (await _auth.getAvailableBiometrics()).isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<bool> authenticate(String reason) async {
    try {
      return await _auth.authenticate(
        localizedReason: reason,
        biometricOnly: true,
      );
    } catch (_) {
      // Kilitlenme, iptal veya donanım hatası: Master Password'e dönülür.
      return false;
    }
  }
}
