import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../core/otpauth_uri.dart';
import '../../domain/vault_item.dart';

/// TOTP QR kodunu tarar ve okunan [TotpContent] ile kapanır (FR-11).
class QrScanScreen extends StatefulWidget {
  const QrScanScreen({super.key});

  @override
  State<QrScanScreen> createState() => _QrScanScreenState();
}

class _QrScanScreenState extends State<QrScanScreen> {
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
      final content = parseOtpAuthUri(value);
      _done = true;
      Navigator.of(context).pop(content);
    } on OtpAuthException catch (e) {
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
      appBar: AppBar(title: const Text('QR kodu tara')),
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
                          'gizli anahtarı elle girin.'
                      : 'Kamera açılamadı. Gizli anahtarı elle girebilirsiniz.',
                  textAlign: TextAlign.center,
                ),
              ),
            ),
          ),
          const Align(
            alignment: Alignment.bottomCenter,
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Card(
                child: Padding(
                  padding: EdgeInsets.all(12),
                  child: Text(
                    'Hizmetin iki adımlı doğrulama ekranındaki QR kodu '
                    'çerçeveye getirin.',
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
