import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/wifi_qr.dart';
import '../../domain/vault_item.dart';
import '../../ui/qr_scan_screen.dart';
import '../vault/vault_controller.dart';

/// Wi-Fi kaydı ekleme ve düzenleme (FR-15, FR-16).
class WifiFormScreen extends ConsumerStatefulWidget {
  const WifiFormScreen({super.key, this.item});

  /// Düzenlenecek kayıt; null ise yeni kayıt.
  final VaultItem? item;

  @override
  ConsumerState<WifiFormScreen> createState() => _WifiFormScreenState();
}

class _WifiFormScreenState extends ConsumerState<WifiFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _ssid;
  late final TextEditingController _password;
  late final TextEditingController _note;
  late WifiSecurity _security;
  bool _obscure = true;
  bool _busy = false;

  bool get _isEdit => widget.item != null;
  bool get _isOpen => _security == WifiSecurity.open;

  @override
  void initState() {
    super.initState();
    final c = widget.item?.content as WifiContent?;
    _ssid = TextEditingController(text: c?.ssid);
    _password = TextEditingController(text: c?.password);
    _note = TextEditingController(text: c?.note);
    _security = c?.securityType ?? WifiSecurity.wpa2;
  }

  @override
  void dispose() {
    _ssid.dispose();
    _password.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _scan() async {
    final scanned = await Navigator.of(context).push<WifiContent>(
      MaterialPageRoute(
        builder: (_) => const QrScanScreen<WifiContent>(
          title: 'Wi-Fi QR kodunu tara',
          hint: 'Ağa bağlı bir telefonda Wi-Fi ayarlarından ağın paylaşım QR '
              'kodunu açın ve çerçeveye getirin.',
          parse: parseWifiQr,
        ),
      ),
    );
    if (scanned == null) return;
    setState(() {
      _ssid.text = scanned.ssid;
      _password.text = scanned.password;
      _security = scanned.securityType;
      _obscure = true;
    });
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final content = WifiContent(
      ssid: _ssid.text,
      // Açık ağda parola saklanmaz.
      password: _isOpen ? '' : _password.text,
      securityType: _security,
      note: _note.text.trim(),
    );
    setState(() => _busy = true);
    try {
      final controller = ref.read(vaultControllerProvider.notifier);
      final item = widget.item;
      if (item == null) {
        await controller.add(content);
      } else {
        await controller.edit(item, content);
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
        title: Text(_isEdit ? 'Wi-Fi kaydını düzenle' : 'Yeni Wi-Fi kaydı'),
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
                label: const Text('QR kodundan doldur'),
              ),
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  'Android: Ayarlar → Wi-Fi → ağ → Paylaş ekranındaki QR kodu.\n'
                  'iPhone (iOS 18+): Parolalar uygulaması → Wi-Fi → ağ → '
                  'Ağ QR Kodunu Göster.',
                  style: Theme.of(context).textTheme.bodySmall,
                  textAlign: TextAlign.center,
                ),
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
              controller: _ssid,
              autofocus: !_isEdit,
              autocorrect: false,
              decoration: const InputDecoration(
                labelText: 'Ağ adı (SSID)',
                border: OutlineInputBorder(),
              ),
              validator: (v) => checkLength(
                  v ?? '', 'Ağ adı (SSID)', WifiContent.maxSsid,
                  required: true),
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<WifiSecurity>(
              initialValue: _security,
              decoration: const InputDecoration(
                labelText: 'Güvenlik türü',
                border: OutlineInputBorder(),
              ),
              items: [
                for (final s in WifiSecurity.values)
                  DropdownMenuItem(value: s, child: Text(s.label)),
              ],
              onChanged: (v) => setState(() => _security = v!),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _password,
              enabled: !_isOpen,
              obscureText: _obscure,
              autocorrect: false,
              enableSuggestions: false,
              decoration: InputDecoration(
                labelText: 'Parola',
                helperText: _isOpen ? 'Açık ağlarda parola yoktur.' : null,
                border: const OutlineInputBorder(),
                suffixIcon: IconButton(
                  tooltip: _obscure ? 'Göster' : 'Gizle',
                  icon: Icon(
                      _obscure ? Icons.visibility : Icons.visibility_off),
                  onPressed: () => setState(() => _obscure = !_obscure),
                ),
              ),
              validator: (v) => _isOpen
                  ? null
                  : checkLength(v ?? '', 'Parola', WifiContent.maxPassword,
                      required: true),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _note,
              maxLines: 4,
              decoration: const InputDecoration(
                labelText: 'Not',
                border: OutlineInputBorder(),
              ),
              validator: (v) =>
                  checkLength(v ?? '', 'Not', WifiContent.maxNote),
            ),
          ],
        ),
      ),
    );
  }
}
