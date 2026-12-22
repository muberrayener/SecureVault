import '../domain/vault_item.dart';

/// `otpauth://` URI'si okunamadığında veya desteklenmediğinde fırlatılır.
class OtpAuthException implements Exception {
  const OtpAuthException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// QR koddaki `otpauth://totp/...` URI'sini TotpContent'e çevirir (FR-11).
///
/// Biçim: `otpauth://totp/Issuer:hesap?secret=...&issuer=...`
/// Yalnızca SHA1, 6 hane ve 30 saniye desteklenir (docs/veri_modeli.md, 6.2).
TotpContent parseOtpAuthUri(String input) {
  final Uri uri;
  try {
    uri = Uri.parse(input.trim());
  } on FormatException {
    throw const OtpAuthException('Bu QR kod bir TOTP kodu değil.');
  }
  if (uri.scheme.toLowerCase() != 'otpauth') {
    throw const OtpAuthException('Bu QR kod bir TOTP kodu değil.');
  }
  if (uri.host.toLowerCase() != 'totp') {
    throw const OtpAuthException(
        'Yalnızca zamana dayalı (TOTP) kodlar desteklenir.');
  }

  final params = uri.queryParameters;
  final algorithm = (params['algorithm'] ?? 'SHA1').toUpperCase();
  final digits = params['digits'] ?? '6';
  final period = params['period'] ?? '30';
  if (algorithm != 'SHA1' || digits != '6' || period != '30') {
    throw const OtpAuthException(
      'Desteklenmeyen TOTP ayarı. Yalnızca SHA1, 6 haneli ve 30 saniyelik '
      'kodlar desteklenir.',
    );
  }

  final secret = TotpContent.normalizeSecret(params['secret'] ?? '');
  if (secret.isEmpty) {
    throw const OtpAuthException('QR kodda gizli anahtar bulunamadı.');
  }

  // Etiket: "Issuer:hesap" veya yalnızca "hesap".
  final label = Uri.decodeComponent(
    uri.path.startsWith('/') ? uri.path.substring(1) : uri.path,
  );
  final separator = label.indexOf(':');
  final labelIssuer =
      separator >= 0 ? label.substring(0, separator).trim() : '';
  final account =
      (separator >= 0 ? label.substring(separator + 1) : label).trim();
  final issuer = (params['issuer'] ?? '').trim().isNotEmpty
      ? params['issuer']!.trim()
      : labelIssuer.isNotEmpty
          ? labelIssuer
          : account;

  final content = TotpContent(
    issuer: issuer,
    accountName: account == issuer ? '' : account,
    secret: secret,
  );
  final error = content.validate();
  if (error != null) throw OtpAuthException(error);
  return content;
}
