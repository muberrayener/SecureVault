import '../domain/vault_item.dart';

/// Telefon kameralarının tanıdığı Wi-Fi bağlantı QR kodu metni (FR-17).
///
/// Biçim: `WIFI:T:<WPA|WEP|nopass>;S:<ssid>;P:<parola>;;`
/// `\ ; , : "` karakterleri ters eğik çizgiyle kaçırılır.
String wifiQrData(WifiContent wifi) {
  final type = switch (wifi.securityType) {
    WifiSecurity.open => 'nopass',
    WifiSecurity.wep => 'WEP',
    WifiSecurity.wpa2 || WifiSecurity.wpa3 => 'WPA',
  };
  final password =
      wifi.securityType == WifiSecurity.open ? '' : 'P:${_escape(wifi.password)};';
  return 'WIFI:T:$type;S:${_escape(wifi.ssid)};$password;';
}

String _escape(String value) =>
    value.replaceAllMapped(RegExp(r'[\\;,:"]'), (m) => '\\${m[0]}');
