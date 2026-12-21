import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'vault_controller.dart';

/// Kasayı arka plana alınınca ve [timeout] süre dokunulmayınca kilitler (FR-05).
class AutoLock extends ConsumerStatefulWidget {
  const AutoLock({
    super.key,
    required this.child,
    this.timeout = const Duration(minutes: 5),
  });

  final Widget child;
  final Duration timeout;

  @override
  ConsumerState<AutoLock> createState() => _AutoLockState();
}

class _AutoLockState extends ConsumerState<AutoLock>
    with WidgetsBindingObserver {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    _timer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // inactive kilitlemez: biyometri penceresi ve sistem diyalogları da
    // uygulamayı kısa süre inactive yapar.
    if (state == AppLifecycleState.hidden ||
        state == AppLifecycleState.paused) {
      _lock();
    }
  }

  void _restartTimer() {
    _timer?.cancel();
    if (ref.read(vaultControllerProvider) is VaultUnlocked) {
      _timer = Timer(widget.timeout, _lock);
    }
  }

  void _lock() {
    _timer?.cancel();
    ref.read(vaultControllerProvider.notifier).lock();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(vaultControllerProvider, (previous, next) {
      if (next is VaultUnlocked && previous is! VaultUnlocked) {
        _restartTimer();
      } else if (next is! VaultUnlocked) {
        _timer?.cancel();
      }
    });
    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: (_) => _restartTimer(),
      child: widget.child,
    );
  }
}
