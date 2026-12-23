import '../domain/vault_item.dart';
import 'qr_content_exception.dart';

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

/// Wi-Fi QR kodu okunamadığında veya desteklenmediğinde fırlatılır.
class WifiQrException extends QrContentException {
  const WifiQrException(super.message);
}

/// Telefonun Wi-Fi paylaşım ekranındaki QR kodunu WifiContent'e çevirir
/// (FR-26). Android: Ayarlar → Wi-Fi → ağ → Paylaş.
///
/// Alanlar herhangi bir sırada gelebilir. Tanınan türler:
/// `WPA` → WPA2, `SAE` → WPA3, `WEP`, `nopass` veya boş → Açık.
WifiContent parseWifiQr(String data) {
  final input = data.trim();
  if (!input.toUpperCase().startsWith('WIFI:')) {
    throw const WifiQrException('Bu QR kod bir Wi-Fi kodu değil.');
  }
  final fields = _parseFields(input.substring(5));

  if (fields.containsKey('E') || (fields['T'] ?? '').contains('EAP')) {
    throw const WifiQrException('Kurumsal (EAP) Wi-Fi ağları desteklenmiyor.');
  }
  final security = switch ((fields['T'] ?? '').toUpperCase()) {
    '' || 'NOPASS' => WifiSecurity.open,
    'WEP' => WifiSecurity.wep,
    'WPA' || 'WPA2' => WifiSecurity.wpa2,
    'SAE' || 'WPA3' => WifiSecurity.wpa3,
    final other => throw WifiQrException('Desteklenmeyen Wi-Fi türü: $other'),
  };

  final content = WifiContent(
    ssid: fields['S'] ?? '',
    password: security == WifiSecurity.open ? '' : fields['P'] ?? '',
    securityType: security,
  );
  final error = content.validate();
  if (error != null) throw WifiQrException(error);
  return content;
}

/// `K:değer;K:değer;;` biçimini kaçış karakterlerini çözerek ayrıştırır.
Map<String, String> _parseFields(String body) {
  final fields = <String, String>{};
  final buffer = StringBuffer();
  String? key;
  var escaped = false;

  for (final char in body.split('')) {
    if (escaped) {
      buffer.write(char);
      escaped = false;
    } else if (char == r'\') {
      escaped = true;
    } else if (key == null && char == ':') {
      key = buffer.toString().toUpperCase();
      buffer.clear();
    } else if (char == ';') {
      if (key != null) fields[key] = buffer.toString();
      key = null;
      buffer.clear();
    } else {
      buffer.write(char);
    }
  }
  return fields;
}
