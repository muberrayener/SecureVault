import 'package:otp/otp.dart';

/// RFC 6238 TOTP: HMAC-SHA1, 6 hane, 30 saniye (FR-13). Bu değerler sabittir.
abstract final class Totp {
  static const digits = 6;
  static const period = 30;

  /// [secret] Base32 olmalıdır (TotpContent.normalizeSecret).
  static String code(String secret, DateTime now) =>
      OTP.generateTOTPCodeString(
        secret,
        now.millisecondsSinceEpoch,
        length: digits,
        interval: period,
        // otp paketinin varsayılanı SHA256'dır; SHA1 açıkça seçilmelidir.
        algorithm: Algorithm.SHA1,
        // Base32 anahtarı doğrudan kullanır (Google Authenticator uyumlu).
        isGoogle: true,
      );

  /// Geçerli kodun kaç saniye daha geçerli olduğu (1–30).
  static int remainingSeconds(DateTime now) =>
      period - (now.millisecondsSinceEpoch ~/ 1000) % period;

  /// "123456" → "123 456"
  static String format(String code) =>
      '${code.substring(0, 3)} ${code.substring(3)}';
}
