import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../features/vault/providers.dart';

/// Hassas değeri panoya kopyalar ve kullanıcıya bilgi verir (FR-19).
Future<void> copySensitive(
  BuildContext context,
  WidgetRef ref,
  String value, {
  required String label,
}) async {
  final service = ref.read(clipboardServiceProvider);
  await service.copySensitive(value);
  if (!context.mounted) return;
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(
          '$label kopyalandı. ${service.clearAfter.inSeconds} saniye sonra '
          'panodan silinecek.',
        ),
      ),
    );
}
