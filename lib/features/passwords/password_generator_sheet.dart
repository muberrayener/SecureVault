import 'package:flutter/material.dart';

import '../../core/password_generator.dart';

/// Parola üretici. Seçilen parolayı `Navigator.pop` ile döndürür (FR-10).
class PasswordGeneratorSheet extends StatefulWidget {
  const PasswordGeneratorSheet({super.key});

  @override
  State<PasswordGeneratorSheet> createState() => _PasswordGeneratorSheetState();
}

class _PasswordGeneratorSheetState extends State<PasswordGeneratorSheet> {
  var _options = const PasswordGeneratorOptions();
  late String _password = generatePassword(_options);

  void _update(PasswordGeneratorOptions options) {
    // Son açık karakter türü kapatılamaz.
    if (!options.hasAnyCharacterSet) return;
    setState(() {
      _options = options;
      _password = generatePassword(options);
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Parola üret', style: theme.textTheme.titleLarge),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: theme.colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(8),
              ),
              child: SelectableText(
                _password,
                style: const TextStyle(fontFamily: 'monospace', fontSize: 16),
              ),
            ),
            const SizedBox(height: 8),
            Text('Uzunluk: ${_options.length}'),
            Slider(
              value: _options.length.toDouble(),
              min: PasswordGeneratorOptions.minLength.toDouble(),
              max: PasswordGeneratorOptions.maxLength.toDouble(),
              divisions: PasswordGeneratorOptions.maxLength -
                  PasswordGeneratorOptions.minLength,
              label: '${_options.length}',
              onChanged: (v) => _update(_options.copyWith(length: v.round())),
            ),
            SwitchListTile(
              title: const Text('Büyük harf (A-Z)'),
              value: _options.uppercase,
              onChanged: (v) => _update(_options.copyWith(uppercase: v)),
            ),
            SwitchListTile(
              title: const Text('Küçük harf (a-z)'),
              value: _options.lowercase,
              onChanged: (v) => _update(_options.copyWith(lowercase: v)),
            ),
            SwitchListTile(
              title: const Text('Rakam (0-9)'),
              value: _options.digits,
              onChanged: (v) => _update(_options.copyWith(digits: v)),
            ),
            SwitchListTile(
              title: const Text('Sembol (!@#...)'),
              value: _options.symbols,
              onChanged: (v) => _update(_options.copyWith(symbols: v)),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    icon: const Icon(Icons.refresh),
                    label: const Text('Yenile'),
                    onPressed: () => _update(_options),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton(
                    onPressed: () => Navigator.pop(context, _password),
                    child: const Text('Kullan'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
