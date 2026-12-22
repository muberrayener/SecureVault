import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/totp.dart';
import '../../domain/vault_item.dart';
import '../../ui/confirm_delete.dart';
import '../../ui/copy_sensitive.dart';
import '../vault/vault_controller.dart';
import 'totp_form_screen.dart';

/// TOTP kodlarının listesi; kodlar ve kalan süre her saniye güncellenir.
class TotpList extends ConsumerStatefulWidget {
  const TotpList({
    super.key,
    required this.items,
    required this.query,
    this.clock = DateTime.now,
  });

  final List<VaultItem> items;
  final String query;
  final DateTime Function() clock;

  @override
  ConsumerState<TotpList> createState() => _TotpListState();
}

class _TotpListState extends ConsumerState<TotpList> {
  late final Timer _ticker;

  @override
  void initState() {
    super.initState();
    _ticker = Timer.periodic(
      const Duration(seconds: 1),
      (_) => setState(() {}),
    );
  }

  @override
  void dispose() {
    _ticker.cancel();
    super.dispose();
  }

  Future<void> _onMenu(_Action action, VaultItem item, TotpContent c) async {
    switch (action) {
      case _Action.edit:
        await Navigator.of(context).push(
          MaterialPageRoute<void>(builder: (_) => TotpFormScreen(item: item)),
        );
      case _Action.delete:
        if (await confirmDelete(context, c.issuer)) {
          await ref.read(vaultControllerProvider.notifier).delete(item.id);
        }
    }
  }

  @override
  Widget build(BuildContext context) {
    final q = widget.query.toLowerCase();
    final entries = [
      for (final item in widget.items)
        if (item.content case final TotpContent c
            when q.isEmpty ||
                c.issuer.toLowerCase().contains(q) ||
                c.accountName.toLowerCase().contains(q))
          (item: item, content: c),
    ]..sort((a, b) => a.content.issuer
        .toLowerCase()
        .compareTo(b.content.issuer.toLowerCase()));

    if (entries.isEmpty) {
      return Center(
        child: Text(
          q.isEmpty
              ? 'Henüz TOTP hesabı yok.\nEklemek için + düğmesine dokunun.'
              : 'Aramayla eşleşen kayıt yok.',
          textAlign: TextAlign.center,
        ),
      );
    }

    final now = widget.clock();
    final remaining = Totp.remainingSeconds(now);
    final theme = Theme.of(context);

    return ListView.builder(
      itemCount: entries.length,
      itemBuilder: (context, index) {
        final (:item, :content) = entries[index];
        final code = Totp.code(content.secret, now);
        return ListTile(
          title: Text(content.issuer),
          subtitle: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (content.accountName.isNotEmpty) Text(content.accountName),
              Text(
                Totp.format(code),
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontFamily: 'monospace',
                  color: theme.colorScheme.primary,
                ),
              ),
            ],
          ),
          leading: SizedBox.square(
            dimension: 36,
            child: Stack(
              alignment: Alignment.center,
              children: [
                CircularProgressIndicator(
                  value: remaining / Totp.period,
                  color: remaining <= 5 ? theme.colorScheme.error : null,
                ),
                Text('$remaining'),
              ],
            ),
          ),
          trailing: PopupMenuButton<_Action>(
            tooltip: 'Seçenekler',
            onSelected: (action) => _onMenu(action, item, content),
            itemBuilder: (_) => const [
              PopupMenuItem(value: _Action.edit, child: Text('Düzenle')),
              PopupMenuItem(value: _Action.delete, child: Text('Sil')),
            ],
          ),
          onTap: () => copySensitive(context, ref, code, label: 'TOTP kodu'),
        );
      },
    );
  }
}

enum _Action { edit, delete }
