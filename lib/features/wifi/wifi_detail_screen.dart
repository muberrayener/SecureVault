import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../core/wifi_qr.dart';
import '../../domain/vault_item.dart';
import '../../ui/confirm_delete.dart';
import '../../ui/detail_field.dart';
import '../vault/vault_controller.dart';
import 'wifi_form_screen.dart';

/// Wi-Fi kaydının ayrıntıları ve bağlantı QR kodu (FR-16, FR-17).
class WifiDetailScreen extends ConsumerStatefulWidget {
  const WifiDetailScreen({super.key, required this.itemId});

  final String itemId;

  @override
  ConsumerState<WifiDetailScreen> createState() => _WifiDetailScreenState();
}

class _WifiDetailScreenState extends ConsumerState<WifiDetailScreen> {
  bool _showQr = false;

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(vaultControllerProvider);
    final item = state is VaultUnlocked
        ? state.items.where((i) => i.id == widget.itemId).firstOrNull
        : null;
    final content = item?.content;
    if (item == null || content is! WifiContent) {
      // Kayıt silindi veya kasa kilitlendi.
      return const Scaffold();
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(content.ssid),
        actions: [
          IconButton(
            tooltip: 'Düzenle',
            icon: const Icon(Icons.edit),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => WifiFormScreen(item: item),
              ),
            ),
          ),
          IconButton(
            tooltip: 'Sil',
            icon: const Icon(Icons.delete),
            onPressed: () async {
              if (!await confirmDelete(context, content.ssid)) return;
              await ref.read(vaultControllerProvider.notifier).delete(item.id);
              if (context.mounted) Navigator.of(context).pop();
            },
          ),
        ],
      ),
      body: ListView(
        children: [
          DetailField(label: 'Ağ adı (SSID)', value: content.ssid),
          ListTile(
            title: const Text('Güvenlik türü'),
            subtitle: Text(content.securityType.label),
          ),
          if (content.securityType != WifiSecurity.open)
            DetailField(
              label: 'Wi-Fi parolası',
              value: content.password,
              secret: true,
            ),
          if (content.note.isNotEmpty)
            ListTile(title: const Text('Not'), subtitle: Text(content.note)),
          const Divider(),
          // QR kod parolayı içerdiği için varsayılan olarak gizlidir.
          if (!_showQr)
            Padding(
              padding: const EdgeInsets.all(16),
              child: OutlinedButton.icon(
                icon: const Icon(Icons.qr_code),
                label: const Text('Bağlantı QR kodunu göster'),
                onPressed: () => setState(() => _showQr = true),
              ),
            )
          else
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  Container(
                    color: Colors.white,
                    padding: const EdgeInsets.all(16),
                    child: QrImageView(
                      data: wifiQrData(content),
                      size: 240,
                      backgroundColor: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Başka bir telefon bu kodu kamerasıyla tarayarak ağa '
                    'bağlanabilir.',
                    textAlign: TextAlign.center,
                  ),
                  TextButton(
                    onPressed: () => setState(() => _showQr = false),
                    child: const Text('QR kodunu gizle'),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
