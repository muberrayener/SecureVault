import 'package:flutter_test/flutter_test.dart';
import 'package:securevault/core/wifi_qr.dart';
import 'package:securevault/domain/vault_item.dart';

void main() {
  test('WPA2', () {
    expect(
      wifiQrData(const WifiContent(
        ssid: 'Ev_Agi',
        password: 'parola123',
        securityType: WifiSecurity.wpa2,
      )),
      'WIFI:T:WPA;S:Ev_Agi;P:parola123;;',
    );
  });

  test('WPA3 de WPA olarak yazılır, WEP', () {
    expect(
      wifiQrData(const WifiContent(
          ssid: 'A', password: 'b', securityType: WifiSecurity.wpa3)),
      'WIFI:T:WPA;S:A;P:b;;',
    );
    expect(
      wifiQrData(const WifiContent(
          ssid: 'A', password: 'b', securityType: WifiSecurity.wep)),
      'WIFI:T:WEP;S:A;P:b;;',
    );
  });

  test('açık ağda parola yazılmaz', () {
    expect(
      wifiQrData(const WifiContent(
          ssid: 'Kafe', password: 'yok', securityType: WifiSecurity.open)),
      'WIFI:T:nopass;S:Kafe;;',
    );
  });

  group('QR koddan okuma', () {
    test('Android paylaşım QR kodu (WPA)', () {
      final c = parseWifiQr('WIFI:S:Ev_Agi;T:WPA;P:parola123;H:false;;');
      expect(c.ssid, 'Ev_Agi');
      expect(c.password, 'parola123');
      expect(c.securityType, WifiSecurity.wpa2);
    });

    test('WPA3 (SAE), WEP ve açık ağ', () {
      expect(parseWifiQr('WIFI:T:SAE;S:A;P:b;;').securityType,
          WifiSecurity.wpa3);
      expect(parseWifiQr('WIFI:T:WEP;S:A;P:b;;').securityType,
          WifiSecurity.wep);
      final open = parseWifiQr('WIFI:T:nopass;S:Kafe;P:;;');
      expect(open.securityType, WifiSecurity.open);
      expect(open.password, '');
      expect(parseWifiQr('WIFI:S:Kafe;;').securityType, WifiSecurity.open);
    });

    test('kaçırılmış özel karakterler çözülür, kaçırılmamış : korunur', () {
      final c = parseWifiQr(r'WIFI:T:WPA;S:a\;b\,c\:d\"e\\f;P:p:1\;2;;');
      expect(c.ssid, r'a;b,c:d"e\f');
      expect(c.password, 'p:1;2');
    });

    test('ürettiğimiz QR kodu geri okunur', () {
      const original = WifiContent(
        ssid: r'Ev;Agi\5',
        password: r'p,a:s"s\;',
        securityType: WifiSecurity.wpa2,
      );
      final parsed = parseWifiQr(wifiQrData(original));
      expect(parsed.toJson(), original.toJson());
    });

    for (final (data, reason) in [
      ('https://ornek.com', 'Wi-Fi olmayan QR'),
      ('otpauth://totp/X?secret=JBSWY3DP', 'TOTP QR'),
      ('WIFI:T:WPA2-EAP;S:Kurum;E:PEAP;I:kullanici;P:x;;', 'kurumsal ağ'),
      ('WIFI:T:WPA;S:;P:x;;', 'boş SSID'),
      ('WIFI:T:WPA;S:Ev;;', 'WPA ama parola yok'),
      ('WIFI:T:XYZ;S:Ev;P:x;;', 'bilinmeyen tür'),
    ]) {
      test('reddedilir: $reason', () {
        expect(() => parseWifiQr(data), throwsA(isA<WifiQrException>()));
      });
    }
  });

  test('özel karakterler kaçırılır', () {
    expect(
      wifiQrData(const WifiContent(
        ssid: r'a;b,c:d"e\f',
        password: 'p;1',
        securityType: WifiSecurity.wpa2,
      )),
      r'WIFI:T:WPA;S:a\;b\,c\:d\"e\\f;P:p\;1;;',
    );
  });
}
