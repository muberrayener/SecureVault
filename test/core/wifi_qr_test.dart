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
