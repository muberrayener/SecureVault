import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'copy_sensitive.dart';

/// Ayrıntı ekranlarında kopyalanabilir bir alan. [secret] true ise değer
/// varsayılan olarak gizlidir ve göster/gizle düğmesi eklenir (NFR-09).
class DetailField extends ConsumerStatefulWidget {
  const DetailField({
    super.key,
    required this.label,
    required this.value,
    this.secret = false,
  });

  final String label;
  final String value;
  final bool secret;

  @override
  ConsumerState<DetailField> createState() => _DetailFieldState();
}

class _DetailFieldState extends ConsumerState<DetailField> {
  bool _visible = false;

  @override
  Widget build(BuildContext context) {
    final hidden = widget.secret && !_visible;
    return ListTile(
      title: Text(widget.label),
      subtitle: Text(
        hidden ? '••••••••••••' : widget.value,
        style: widget.secret && !hidden
            ? const TextStyle(fontFamily: 'monospace')
            : null,
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (widget.secret)
            IconButton(
              tooltip: _visible ? 'Gizle' : 'Göster',
              icon: Icon(_visible ? Icons.visibility_off : Icons.visibility),
              onPressed: () => setState(() => _visible = !_visible),
            ),
          IconButton(
            tooltip: '${widget.label} kopyala',
            icon: const Icon(Icons.copy),
            onPressed: () =>
                copySensitive(context, ref, widget.value, label: widget.label),
          ),
        ],
      ),
    );
  }
}
