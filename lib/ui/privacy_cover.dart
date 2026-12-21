import 'package:flutter/material.dart';

/// Uygulama ön planda değilken içeriği bir örtüyle gizler.
///
/// İşletim sistemi son uygulamalar ekranı için görüntüyü uygulama arka plana
/// geçerken alır. Android'de FLAG_SECURE bunu zaten engeller; iOS'ta ekran
/// görüntüsü engellenemediği için bu örtü kullanılır (NFR-05).
class PrivacyCover extends StatefulWidget {
  const PrivacyCover({super.key, required this.child});

  final Widget child;

  @override
  State<PrivacyCover> createState() => _PrivacyCoverState();
}

class _PrivacyCoverState extends State<PrivacyCover>
    with WidgetsBindingObserver {
  bool _covered = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final covered = state != AppLifecycleState.resumed;
    if (covered != _covered) setState(() => _covered = covered);
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      textDirection: TextDirection.ltr,
      children: [
        widget.child,
        if (_covered)
          Positioned.fill(
            child: ColoredBox(
              color: Theme.of(context).colorScheme.surface,
              child: const Center(child: Icon(Icons.lock, size: 64)),
            ),
          ),
      ],
    );
  }
}
