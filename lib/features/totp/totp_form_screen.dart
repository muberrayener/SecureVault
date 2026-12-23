import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/otpauth_uri.dart';
import '../../domain/vault_item.dart';
import '../../ui/qr_scan_screen.dart';
import '../vault/vault_controller.dart';

/// TOTP hesabı ekleme ve düzenleme (FR-11, FR-12, FR-14).
class TotpFormScreen extends ConsumerStatefulWidget {
  const TotpFormScreen({super.key, this.item});

  /// Düzenlenecek kayıt; null ise yeni kayıt.
  final VaultItem? item;

  @override
  ConsumerState<TotpFormScreen> createState() => _TotpFormScreenState();
}

class _TotpFormScreenState extends ConsumerState<TotpFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _issuer;
  late final TextEditingController _account;
  late final TextEditingController _secret;
  bool _obscure = true;
  bool _busy = false;

  bool get _isEdit => widget.item != null;

  @override
  void initState() {
    super.initState();
    final c = widget.item?.content as TotpContent?;
    _issuer = TextEditingController(text: c?.issuer);
    _account = TextEditingController(text: c?.accountName);
    _secret = TextEditingController(text: c?.secret);
    // Yeni kayıtta kullanıcı anahtarı yazarken görebilmeli.
    _obscure = _isEdit;
  }

  @override
  void dispose() {
    _issuer.dispose();
    _account.dispose();
    _secret.dispose();
    super.dispose();
  }

  Future<void> _scan() async {
    final scanned = await Navigator.of(context).push<TotpContent>(
      MaterialPageRoute(
        builder: (_) => const QrScanScreen<TotpContent>(
          title: 'TOTP QR kodunu tara',
          hint: 'Hizmetin iki adımlı doğrulama ekranındaki QR kodu '
              'çerçeveye getirin.',
          parse: parseOtpAuthUri,
        ),
      ),
    );
    if (scanned == null) return;
    setState(() {
      _issuer.text = scanned.issuer;
      _account.text = scanned.accountName;
      _secret.text = scanned.secret;
      _obscure = true;
    });
  }

  TotpContent _content() => TotpContent(
        issuer: _issuer.text.trim(),
        accountName: _account.text.trim(),
        secret: TotpContent.normalizeSecret(_secret.text),
      );

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _busy = true);
    try {
      final controller = ref.read(vaultControllerProvider.notifier);
      final item = widget.item;
      if (item == null) {
        await controller.add(_content());
      } else {
        await controller.edit(item, _content());
      }
      if (mounted) Navigator.of(context).pop();
    } catch (_) {
      if (mounted) {
        setState(() => _busy = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Kayıt kaydedilemedi.')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_isEdit ? 'TOTP hesabını düzenle' : 'Yeni TOTP hesabı'),
        actions: [
          TextButton(
            onPressed: _busy ? null : _save,
            child: const Text('Kaydet'),
          ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (!_isEdit) ...[
              FilledButton.tonalIcon(
                onPressed: _busy ? null : _scan,
                icon: const Icon(Icons.qr_code_scanner),
                label: const Text('QR kodu tara'),
              ),
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 16),
                child: Text(
                  'veya bilgileri elle girin',
                  textAlign: TextAlign.center,
                ),
              ),
            ],
            TextFormField(
              controller: _issuer,
              decoration: const InputDecoration(
                labelText: 'Hizmet adı',
                hintText: 'ör. Google',
                border: OutlineInputBorder(),
              ),
              validator: (v) => checkLength(
                  v ?? '', 'Hizmet adı', TotpContent.maxIssuer,
                  required: true),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _account,
              autocorrect: false,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(
                labelText: 'Hesap adı',
                hintText: 'ör. ornek@posta.com',
                border: OutlineInputBorder(),
              ),
              validator: (v) => checkLength(
                  v ?? '', 'Hesap adı', TotpContent.maxAccountName),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _secret,
              obscureText: _obscure,
              autocorrect: false,
              enableSuggestions: false,
              decoration: InputDecoration(
                labelText: 'Gizli anahtar',
                helperText: 'Hizmetin verdiği Base32 anahtar (A–Z, 2–7)',
                border: const OutlineInputBorder(),
                suffixIcon: IconButton(
                  tooltip: _obscure ? 'Göster' : 'Gizle',
                  icon: Icon(
                      _obscure ? Icons.visibility : Icons.visibility_off),
                  onPressed: () => setState(() => _obscure = !_obscure),
                ),
              ),
              validator: (v) => TotpContent(
                issuer: 'x',
                secret: TotpContent.normalizeSecret(v ?? ''),
              ).validate(),
            ),
            const SizedBox(height: 16),
            Text(
              'Desteklenen ayar: HMAC-SHA1, 6 hane, 30 saniye.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}
