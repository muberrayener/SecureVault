import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/vault_item.dart';
import '../../ui/copy_sensitive.dart';
import 'password_detail_screen.dart';

/// Parola kayıtlarının başlığa göre sıralı ve aranabilir listesi.
class PasswordList extends ConsumerWidget {
  const PasswordList({super.key, required this.items, required this.query});

  final List<VaultItem> items;
  final String query;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final q = query.toLowerCase();
    final passwords = [
      for (final item in items)
        if (item.content case final PasswordContent c
            when q.isEmpty || c.title.toLowerCase().contains(q))
          (item: item, content: c),
    ]..sort((a, b) =>
        a.content.title.toLowerCase().compareTo(b.content.title.toLowerCase()));

    if (passwords.isEmpty) {
      return Center(
        child: Text(
          q.isEmpty
              ? 'Henüz parola kaydı yok.\nEklemek için + düğmesine dokunun.'
              : 'Aramayla eşleşen kayıt yok.',
          textAlign: TextAlign.center,
        ),
      );
    }

    return ListView.builder(
      itemCount: passwords.length,
      itemBuilder: (context, index) {
        final (:item, :content) = passwords[index];
        return ListTile(
          leading: CircleAvatar(
            child: Text(
              content.title.characters.first.toUpperCase(),
            ),
          ),
          title: Text(content.title),
          subtitle: content.username.isEmpty ? null : Text(content.username),
          trailing: IconButton(
            tooltip: 'Parolayı kopyala',
            icon: const Icon(Icons.copy),
            onPressed: () =>
                copySensitive(context, ref, content.password, label: 'Parola'),
          ),
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => PasswordDetailScreen(itemId: item.id),
            ),
          ),
        );
      },
    );
  }
}
