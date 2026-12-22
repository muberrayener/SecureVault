import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/vault_item.dart';
import '../../ui/confirm_delete.dart';
import '../../ui/detail_field.dart';
import '../vault/vault_controller.dart';
import 'password_form_screen.dart';

/// Parola kaydının ayrıntıları: göster/gizle, kopyala, düzenle, sil.
class PasswordDetailScreen extends ConsumerWidget {
  const PasswordDetailScreen({super.key, required this.itemId});

  final String itemId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(vaultControllerProvider);
    final item = state is VaultUnlocked
        ? state.items.where((i) => i.id == itemId).firstOrNull
        : null;
    final content = item?.content;
    if (item == null || content is! PasswordContent) {
      // Kayıt silindi veya kasa kilitlendi.
      return const Scaffold();
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(content.title),
        actions: [
          IconButton(
            tooltip: 'Düzenle',
            icon: const Icon(Icons.edit),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => PasswordFormScreen(item: item),
              ),
            ),
          ),
          IconButton(
            tooltip: 'Sil',
            icon: const Icon(Icons.delete),
            onPressed: () async {
              if (!await confirmDelete(context, content.title)) return;
              await ref.read(vaultControllerProvider.notifier).delete(item.id);
              if (context.mounted) Navigator.of(context).pop();
            },
          ),
        ],
      ),
      body: ListView(
        children: [
          if (content.username.isNotEmpty)
            DetailField(label: 'Kullanıcı adı', value: content.username),
          DetailField(label: 'Parola', value: content.password, secret: true),
          if (content.url.isNotEmpty)
            DetailField(label: 'Web adresi', value: content.url),
          if (content.note.isNotEmpty)
            ListTile(title: const Text('Not'), subtitle: Text(content.note)),
        ],
      ),
    );
  }
}
