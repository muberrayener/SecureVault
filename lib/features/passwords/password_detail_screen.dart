import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/vault_item.dart';
import '../../ui/copy_sensitive.dart';
import '../vault/vault_controller.dart';
import 'password_form_screen.dart';

/// Parola kaydının ayrıntıları: göster/gizle, kopyala, düzenle, sil.
class PasswordDetailScreen extends ConsumerStatefulWidget {
  const PasswordDetailScreen({super.key, required this.itemId});

  final String itemId;

  @override
  ConsumerState<PasswordDetailScreen> createState() =>
      _PasswordDetailScreenState();
}

class _PasswordDetailScreenState extends ConsumerState<PasswordDetailScreen> {
  bool _showPassword = false;

  Future<void> _delete(VaultItem item) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Kaydı sil'),
        content: Text(
          '"${item.content.displayTitle}" kalıcı olarak silinecek.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Vazgeç'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
            ),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Sil'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await ref.read(vaultControllerProvider.notifier).delete(item.id);
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(vaultControllerProvider);
    final item = state is VaultUnlocked
        ? state.items.where((i) => i.id == widget.itemId).firstOrNull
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
            onPressed: () => _delete(item),
          ),
        ],
      ),
      body: ListView(
        children: [
          if (content.username.isNotEmpty)
            _Field(
              label: 'Kullanıcı adı',
              value: content.username,
              onCopy: () => copySensitive(
                  context, ref, content.username,
                  label: 'Kullanıcı adı'),
            ),
          _Field(
            label: 'Parola',
            value: _showPassword ? content.password : '••••••••••••',
            monospace: _showPassword,
            onCopy: () =>
                copySensitive(context, ref, content.password, label: 'Parola'),
            extra: IconButton(
              tooltip: _showPassword ? 'Gizle' : 'Göster',
              icon: Icon(
                  _showPassword ? Icons.visibility_off : Icons.visibility),
              onPressed: () => setState(() => _showPassword = !_showPassword),
            ),
          ),
          if (content.url.isNotEmpty)
            _Field(
              label: 'Web adresi',
              value: content.url,
              onCopy: () => copySensitive(context, ref, content.url,
                  label: 'Web adresi'),
            ),
          if (content.note.isNotEmpty)
            ListTile(
              title: const Text('Not'),
              subtitle: Text(content.note),
            ),
        ],
      ),
    );
  }
}

class _Field extends StatelessWidget {
  const _Field({
    required this.label,
    required this.value,
    required this.onCopy,
    this.extra,
    this.monospace = false,
  });

  final String label;
  final String value;
  final VoidCallback onCopy;
  final Widget? extra;
  final bool monospace;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      title: Text(label),
      subtitle: Text(
        value,
        style: monospace ? const TextStyle(fontFamily: 'monospace') : null,
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          ?extra,
          IconButton(
            tooltip: '$label kopyala',
            icon: const Icon(Icons.copy),
            onPressed: onCopy,
          ),
        ],
      ),
    );
  }
}
