import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../core/qr_content_exception.dart';

/// QR kod tarar; [parse] ile çözülen değerle kapanır.
///
/// [parse] kod beklenen türde değilse [QrContentException] fırlatmalıdır;
/// mesajı kullanıcıya gösterilir ve tarama sürer.
class QrScanScreen<T> extends StatefulWidget {
  const QrScanScreen({
    super.key,
    required this.title,
    required this.hint,
    required this.parse,
  });

  final String title;

  /// Kameranın altında gösterilen yönerge.
  final String hint;
  final T Function(String raw) parse;

  @override
  State<QrScanScreen<T>> createState() => _QrScanScreenState<T>();
}

class _QrScanScreenState<T> extends State<QrScanScreen<T>> {
  final _controller = MobileScannerController(
    formats: const [BarcodeFormat.qrCode],
  );
  bool _done = false;
  String? _lastError;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onDetect(BarcodeCapture capture) {
    if (_done) return;
    final value = capture.barcodes.firstOrNull?.rawValue;
    if (value == null) return;
    try {
      final result = widget.parse(value);
      _done = true;
      Navigator.of(context).pop(result);
    } on QrContentException catch (e) {
      // Aynı hatalı kod her karede tekrar okunur; mesajı bir kez göster.
      if (e.message == _lastError) return;
      _lastError = e.message;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.title)),
      body: Stack(
        children: [
          MobileScanner(
            controller: _controller,
            onDetect: _onDetect,
            errorBuilder: (context, error) => Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  error.errorCode == MobileScannerErrorCode.permissionDenied
                      ? 'Kamera izni verilmedi. Ayarlardan izin verin veya '
                          'bilgileri elle girin.'
                      : 'Kamera açılamadı. Bilgileri elle girebilirsiniz.',
                  textAlign: TextAlign.center,
                ),
              ),
            ),
          ),
          Align(
            alignment: Alignment.bottomCenter,
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Text(widget.hint, textAlign: TextAlign.center),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
