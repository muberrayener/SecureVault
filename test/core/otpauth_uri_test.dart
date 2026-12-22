import 'package:flutter_test/flutter_test.dart';
import 'package:securevault/core/otpauth_uri.dart';

void main() {
  test('issuer parametresi ve etiket', () {
    final c = parseOtpAuthUri(
      'otpauth://totp/Google:ornek%40posta.com?secret=JBSWY3DPEHPK3PXP&issuer=Google',
    );
    expect(c.issuer, 'Google');
    expect(c.accountName, 'ornek@posta.com');
    expect(c.secret, 'JBSWY3DPEHPK3PXP');
  });

  test('issuer yalnızca etikette', () {
    final c = parseOtpAuthUri(
        'otpauth://totp/GitHub:kullanici?secret=jbswy3dpehpk3pxp');
    expect(c.issuer, 'GitHub');
    expect(c.accountName, 'kullanici');
    expect(c.secret, 'JBSWY3DPEHPK3PXP');
  });

  test('issuer parametresi etiketten önceliklidir, boşluklu etiket', () {
    final c = parseOtpAuthUri(
      'otpauth://totp/Eski%20Ad:%20hesap?secret=JBSWY3DP&issuer=Yeni%20Ad',
    );
    expect(c.issuer, 'Yeni Ad');
    expect(c.accountName, 'hesap');
  });

  test('yalnızca hesap adı varsa hizmet adı olarak kullanılır', () {
    final c = parseOtpAuthUri('otpauth://totp/hesap?secret=JBSWY3DP');
    expect(c.issuer, 'hesap');
    expect(c.accountName, '');
  });

  test('varsayılan değerlerin açıkça yazılması kabul edilir', () {
    expect(
      () => parseOtpAuthUri(
        'otpauth://totp/X?secret=JBSWY3DP&algorithm=sha1&digits=6&period=30',
      ),
      returnsNormally,
    );
  });

  for (final (uri, reason) in [
    ('https://ornek.com', 'TOTP olmayan QR'),
    ('otpauth://hotp/X?secret=JBSWY3DP&counter=0', 'HOTP'),
    ('otpauth://totp/X?secret=JBSWY3DP&algorithm=SHA256', 'SHA256'),
    ('otpauth://totp/X?secret=JBSWY3DP&digits=8', '8 hane'),
    ('otpauth://totp/X?secret=JBSWY3DP&period=60', '60 saniye'),
    ('otpauth://totp/X', 'anahtar yok'),
    ('otpauth://totp/X?secret=ABC189', 'geçersiz Base32'),
  ]) {
    test('reddedilir: $reason', () {
      expect(() => parseOtpAuthUri(uri), throwsA(isA<OtpAuthException>()));
    });
  }
}
