import 'package:flutter_test/flutter_test.dart';
import 'package:securevault/core/password_generator.dart';

void main() {
  test('istenen uzunlukta parola üretir', () {
    for (final length in [8, 20, 64]) {
      expect(
        generatePassword(PasswordGeneratorOptions(length: length)).length,
        length,
      );
    }
  });

  test('seçilen her karakter türünden en az bir karakter içerir', () {
    for (var i = 0; i < 200; i++) {
      final p = generatePassword(const PasswordGeneratorOptions(length: 8));
      expect(p, matches(RegExp('[A-Z]')));
      expect(p, matches(RegExp('[a-z]')));
      expect(p, matches(RegExp('[0-9]')));
      expect(p, matches(RegExp(r'[^A-Za-z0-9]')));
    }
  });

  test('seçilmeyen karakter türlerini içermez', () {
    final p = generatePassword(const PasswordGeneratorOptions(
      length: 64,
      uppercase: false,
      symbols: false,
    ));
    expect(p, matches(RegExp(r'^[a-z0-9]+$')));
  });

  test('geçersiz seçeneklerde hata verir', () {
    expect(
      () => generatePassword(const PasswordGeneratorOptions(
        uppercase: false,
        lowercase: false,
        digits: false,
        symbols: false,
      )),
      throwsArgumentError,
    );
    expect(
      () => generatePassword(const PasswordGeneratorOptions(length: 4)),
      throwsArgumentError,
    );
  });
}
