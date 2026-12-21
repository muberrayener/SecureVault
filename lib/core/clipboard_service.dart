import 'dart:async';

import 'package:flutter/services.dart';

/// Hassas veriyi panoya kopyalar ve belirli süre sonra temizler (FR-19).
class ClipboardService {
  ClipboardService({this.clearAfter = const Duration(seconds: 30)});

  final Duration clearAfter;
  Timer? _timer;

  Future<void> copySensitive(String text) async {
    await Clipboard.setData(ClipboardData(text: text));
    _timer?.cancel();
    _timer = Timer(clearAfter, () => _clearIfUnchanged(text));
  }

  /// Kullanıcı bu arada başka bir şey kopyaladıysa ona dokunmaz.
  Future<void> _clearIfUnchanged(String text) async {
    final current = await Clipboard.getData(Clipboard.kTextPlain);
    if (current?.text == text) {
      await Clipboard.setData(const ClipboardData(text: ''));
    }
  }

  void dispose() => _timer?.cancel();
}
