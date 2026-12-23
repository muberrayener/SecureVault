import 'package:firebase_auth/firebase_auth.dart';

/// Oturum açmış kullanıcı.
class AuthUser {
  const AuthUser({required this.uid, required this.email});

  final String uid;
  final String email;
}

/// Hesap işlemlerindeki hatalar. [message] kullanıcıya gösterilir (NFR-10).
class AuthException implements Exception {
  const AuthException(this.message);

  final String message;

  @override
  String toString() => 'AuthException: $message';
}

/// Firebase hesabı (FR-20, FR-21, FR-25). Testlerde bellek içi bir
/// uygulamayla değiştirilebilmesi için arayüz olarak tanımlandı.
///
/// Firebase hesap parolası Master Password'den ayrıdır; yalnızca buluttaki
/// şifreli yedeğe erişimi korur.
abstract interface class AuthService {
  /// Oturum açılınca, kapanınca ve hesap silinince yeni değer verir.
  Stream<AuthUser?> userChanges();

  AuthUser? get currentUser;

  Future<void> signUp(String email, String password);

  Future<void> signIn(String email, String password);

  Future<void> signOut();

  /// Kayıtlı bir hesap yoksa da hata vermez (e-posta numaralandırma koruması).
  Future<void> sendPasswordReset(String email);

  /// Hesap silme gibi hassas işlemlerden önce parolayı yeniden doğrular.
  Future<void> reauthenticate(String password);

  /// Hesabı siler. Önce [reauthenticate] çağrılmalıdır.
  Future<void> deleteAccount();
}

class FirebaseAuthService implements AuthService {
  FirebaseAuthService([FirebaseAuth? auth])
      : _auth = auth ?? FirebaseAuth.instance {
    // Parola sıfırlama e-postası Türkçe gönderilir.
    _auth.setLanguageCode('tr');
  }

  final FirebaseAuth _auth;

  static AuthUser? _toUser(User? user) => user == null
      ? null
      : AuthUser(uid: user.uid, email: user.email ?? '');

  @override
  Stream<AuthUser?> userChanges() => _auth.authStateChanges().map(_toUser);

  @override
  AuthUser? get currentUser => _toUser(_auth.currentUser);

  @override
  Future<void> signUp(String email, String password) => _guard(
        () => _auth.createUserWithEmailAndPassword(
            email: email.trim(), password: password),
      );

  @override
  Future<void> signIn(String email, String password) => _guard(
        () => _auth.signInWithEmailAndPassword(
            email: email.trim(), password: password),
      );

  @override
  Future<void> signOut() => _guard(_auth.signOut);

  @override
  Future<void> sendPasswordReset(String email) =>
      _guard(() => _auth.sendPasswordResetEmail(email: email.trim()));

  @override
  Future<void> reauthenticate(String password) => _guard(() async {
        final user = _auth.currentUser;
        final email = user?.email;
        if (user == null || email == null) {
          throw const AuthException('Oturum açık değil.');
        }
        await user.reauthenticateWithCredential(
          EmailAuthProvider.credential(email: email, password: password),
        );
      });

  @override
  Future<void> deleteAccount() => _guard(() async {
        final user = _auth.currentUser;
        if (user == null) throw const AuthException('Oturum açık değil.');
        await user.delete();
      });

  /// Firebase hatalarını Türkçe mesajlara çevirir.
  static Future<void> _guard(Future<void> Function() action) async {
    try {
      await action();
    } on FirebaseAuthException catch (e) {
      throw AuthException(messageFor(e.code));
    }
  }

  static String messageFor(String code) => switch (code) {
        'invalid-email' => 'E-posta adresi geçersiz.',
        'email-already-in-use' =>
          'Bu e-posta adresiyle kayıtlı bir hesap zaten var.',
        'weak-password' => 'Hesap parolası çok zayıf.',
        'invalid-credential' ||
        'wrong-password' ||
        'user-not-found' ||
        'INVALID_LOGIN_CREDENTIALS' =>
          'E-posta veya parola hatalı.',
        'user-disabled' => 'Bu hesap devre dışı bırakılmış.',
        'too-many-requests' =>
          'Çok fazla deneme yapıldı. Bir süre sonra tekrar deneyin.',
        'network-request-failed' =>
          'İnternet bağlantısı yok. Bağlantınızı kontrol edip tekrar deneyin.',
        'requires-recent-login' =>
          'Güvenlik nedeniyle çıkış yapıp yeniden giriş yapmanız gerekiyor.',
        'operation-not-allowed' =>
          'E-posta ile giriş Firebase projesinde açık değil.',
        _ => 'İşlem tamamlanamadı. Tekrar deneyin.',
      };
}
