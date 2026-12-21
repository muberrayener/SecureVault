import 'dart:math';

/// Parola üretici seçenekleri (FR-10).
class PasswordGeneratorOptions {
  const PasswordGeneratorOptions({
    this.length = 20,
    this.uppercase = true,
    this.lowercase = true,
    this.digits = true,
    this.symbols = true,
  });

  static const minLength = 8;
  static const maxLength = 64;

  final int length;
  final bool uppercase;
  final bool lowercase;
  final bool digits;
  final bool symbols;

  bool get hasAnyCharacterSet => uppercase || lowercase || digits || symbols;

  PasswordGeneratorOptions copyWith({
    int? length,
    bool? uppercase,
    bool? lowercase,
    bool? digits,
    bool? symbols,
  }) =>
      PasswordGeneratorOptions(
        length: length ?? this.length,
        uppercase: uppercase ?? this.uppercase,
        lowercase: lowercase ?? this.lowercase,
        digits: digits ?? this.digits,
        symbols: symbols ?? this.symbols,
      );
}

const _uppercase = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ';
const _lowercase = 'abcdefghijklmnopqrstuvwxyz';
const _digits = '0123456789';
const _symbols = r'!@#$%^&*()-_=+[]{};:,.?';

/// Seçilen her karakter türünden en az bir karakter içeren rastgele parola.
String generatePassword(PasswordGeneratorOptions options, {Random? random}) {
  final rng = random ?? Random.secure();
  final sets = [
    if (options.uppercase) _uppercase,
    if (options.lowercase) _lowercase,
    if (options.digits) _digits,
    if (options.symbols) _symbols,
  ];
  if (sets.isEmpty) {
    throw ArgumentError('En az bir karakter türü seçilmelidir.');
  }
  if (options.length < sets.length ||
      options.length < PasswordGeneratorOptions.minLength ||
      options.length > PasswordGeneratorOptions.maxLength) {
    throw ArgumentError('Geçersiz parola uzunluğu: ${options.length}');
  }

  String pick(String chars) => chars[rng.nextInt(chars.length)];

  final all = sets.join();
  final chars = [
    for (final set in sets) pick(set),
    for (var i = sets.length; i < options.length; i++) pick(all),
  ]..shuffle(rng);
  return chars.join();
}
