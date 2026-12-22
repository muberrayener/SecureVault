import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/vault_item.dart';
import '../../ui/copy_sensitive.dart';
import 'wifi_detail_screen.dart';

/// Wi-Fi kayıtlarının SSID'ye göre sıralı ve aranabilir listesi.
class WifiList extends ConsumerWidget {
  const WifiList({super.key, required this.items, required this.query});

  final List<VaultItem> items;
  final String query;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final q = query.toLowerCase();
    final entries = [
      for (final item in items)
        if (item.content case final WifiContent c
            when q.isEmpty || c.ssid.toLowerCase().contains(q))
          (item: item, content: c),
    ]..sort((a, b) =>
        a.content.ssid.toLowerCase().compareTo(b.content.ssid.toLowerCase()));

    if (entries.isEmpty) {
      return Center(
        child: Text(
          q.isEmpty
              ? 'Henüz Wi-Fi kaydı yok.\nEklemek için + düğmesine dokunun.'
              : 'Aramayla eşleşen kayıt yok.',
          textAlign: TextAlign.center,
        ),
      );
    }

    return ListView.builder(
      itemCount: entries.length,
      itemBuilder: (context, index) {
        final (:item, :content) = entries[index];
        final open = content.securityType == WifiSecurity.open;
        return ListTile(
          leading: Icon(open ? Icons.wifi : Icons.wifi_password),
          title: Text(content.ssid),
          subtitle: Text(content.securityType.label),
          trailing: open
              ? null
              : IconButton(
                  tooltip: 'Parolayı kopyala',
                  icon: const Icon(Icons.copy),
                  onPressed: () => copySensitive(
                      context, ref, content.password,
                      label: 'Wi-Fi parolası'),
                ),
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => WifiDetailScreen(itemId: item.id),
            ),
          ),
        );
      },
    );
  }
}
