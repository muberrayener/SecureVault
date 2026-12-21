import 'package:flutter_test/flutter_test.dart';
import 'package:securevault/domain/vault_item.dart';

void main() {
  group('JSON gidiş-dönüş', () {
    test('parola', () {
      const c = PasswordContent(
        title: 'GitHub',
        username: 'ornek@posta.com',
        password: 'x7#kP2',
        url: 'https://github.com',
        note: 'not',
      );
      final parsed = VaultContent.fromJson(VaultItemType.password, c.toJson())
          as PasswordContent;
      expect(parsed.toJson(), c.toJson());
    });

    test('TOTP', () {
      const c = TotpContent(
        issuer: 'Google',
        accountName: 'ornek@posta.com',
        secret: 'JBSWY3DPEHPK3PXP',
      );
      expect(
        VaultContent.fromJson(VaultItemType.totp, c.toJson()).toJson(),
        c.toJson(),
      );
    });

    test('Wi-Fi', () {
      const c = WifiContent(
        ssid: 'Ev_Agi',
        password: 'parola123',
        securityType: WifiSecurity.wpa2,
      );
      final json = c.toJson();
      expect(json['securityType'], 'wpa2');
      expect(VaultContent.fromJson(VaultItemType.wifi, json).toJson(), json);
    });
  });

  group('doğrulama', () {
    test('parola: başlık ve parola zorunlu, uzunluk sınırları', () {
      expect(const PasswordContent(title: 'A', password: 'p').validate(),
          isNull);
      expect(const PasswordContent(title: ' ', password: 'p').validate(),
          'Başlık boş olamaz.');
      expect(const PasswordContent(title: 'A', password: '').validate(),
          'Parola boş olamaz.');
      expect(
        PasswordContent(title: 'A' * 101, password: 'p').validate(),
        'Başlık en fazla 100 karakter olabilir.',
      );
    });

    test('TOTP: gizli anahtar Base32 olmalı', () {
      expect(const TotpContent(issuer: 'G', secret: 'JBSWY3DP').validate(),
          isNull);
      expect(const TotpContent(issuer: 'G', secret: 'jbswy3dp').validate(),
          isNotNull);
      expect(const TotpContent(issuer: 'G', secret: 'ABC1').validate(),
          isNotNull);
      expect(TotpContent.normalizeSecret('jbsw y3dp-ehpk'), 'JBSWY3DPEHPK');
    });

    test('Wi-Fi: açık ağda parola zorunlu değil, SSID en fazla 32', () {
      expect(
        const WifiContent(ssid: 'Kafe', securityType: WifiSecurity.open)
            .validate(),
        isNull,
      );
      expect(
        const WifiContent(ssid: 'Ev', securityType: WifiSecurity.wpa2)
            .validate(),
        'Parola boş olamaz.',
      );
      expect(
        WifiContent(
          ssid: 'A' * 33,
          securityType: WifiSecurity.open,
        ).validate(),
        isNotNull,
      );
    });
  });
}
