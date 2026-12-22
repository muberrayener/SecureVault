import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:securevault/core/totp.dart';

/// RFC 4648 Base32 (test için basit kodlayıcı).
String base32(List<int> bytes) {
  const alphabet = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ234567';
  var bits = 0, value = 0;
  final out = StringBuffer();
  for (final b in bytes) {
    value = (value << 8) | b;
    bits += 8;
    while (bits >= 5) {
      out.write(alphabet[(value >> (bits - 5)) & 31]);
      bits -= 5;
    }
  }
  if (bits > 0) out.write(alphabet[(value << (5 - bits)) & 31]);
  return out.toString();
}

void main() {
  // RFC 6238, Ek B: SHA1 anahtarı "12345678901234567890" (ASCII).
  // RFC 8 haneli kod verir; 6 haneli kod son 6 hanedir.
  final secret = base32(ascii.encode('12345678901234567890'));

  test('Base32 anahtar beklenen değer', () {
    expect(secret, 'GEZDGNBVGY3TQOJQGEZDGNBVGY3TQOJQ');
  });

  const vectors = {
    59: '94287082',
    1111111109: '07081804',
    1111111111: '14050471',
    1234567890: '89005924',
    2000000000: '69279037',
    20000000000: '65353130',
  };

  for (final MapEntry(key: seconds, value: rfcCode) in vectors.entries) {
    test('RFC 6238 SHA1, T=$seconds', () {
      final time =
          DateTime.fromMillisecondsSinceEpoch(seconds * 1000, isUtc: true);
      expect(Totp.code(secret, time), rfcCode.substring(2));
    });
  }

  test('kalan süre 1–30 arasında', () {
    DateTime at(int s) =>
        DateTime.fromMillisecondsSinceEpoch(s * 1000, isUtc: true);
    expect(Totp.remainingSeconds(at(0)), 30);
    expect(Totp.remainingSeconds(at(1)), 29);
    expect(Totp.remainingSeconds(at(29)), 1);
    expect(Totp.remainingSeconds(at(30)), 30);
  });

  test('kod biçimi', () {
    expect(Totp.format('287082'), '287 082');
  });
}
