import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Marka renkleri. Uygulama simgesi ve açılış ekranı da bu renkleri kullanır
/// (tool/generate_branding_test.dart).
abstract final class BrandColors {
  static const navy = Color(0xFF0B1F3A);
  static const navyLight = Color(0xFF16365F);
  static const teal = Color(0xFF2EC4B6);
  static const white = Color(0xFFFFFFFF);
}

/// SecureVault logosu: içinde anahtar deliği olan kalkan.
///
/// [withBackground] true ise lacivert yuvarlatılmış kare zemin üzerinde
/// çizilir (uygulama simgesi görünümü).
class AppLogo extends StatelessWidget {
  const AppLogo({super.key, this.size = 72, this.withBackground = true});

  final double size;
  final bool withBackground;

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: size,
      child: CustomPaint(
        painter: AppLogoPainter(withBackground: withBackground),
      ),
    );
  }
}

class AppLogoPainter extends CustomPainter {
  const AppLogoPainter({
    this.withBackground = true,
    this.markScale = 0.62,
    this.cornerRadius = 0.22,
  });

  final bool withBackground;

  /// Kalkanın, kenar uzunluğuna oranı.
  final double markScale;

  /// Zemin köşe yarıçapının kenar uzunluğuna oranı. Uygulama simgesi
  /// dosyalarında 0'dır; köşeleri işletim sistemi yuvarlatır.
  final double cornerRadius;

  @override
  void paint(Canvas canvas, Size size) {
    final s = math.min(size.width, size.height);
    final center = size.center(Offset.zero);

    if (withBackground) {
      final rect = Rect.fromCenter(center: center, width: s, height: s);
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, Radius.circular(s * cornerRadius)),
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [BrandColors.navyLight, BrandColors.navy],
          ).createShader(rect),
      );
    }

    // Kalkan: üstü düz, yanları hafif kavisli, altı sivri.
    final w = s * markScale * 0.82;
    final h = s * markScale;
    final top = center.dy - h / 2;
    final left = center.dx - w / 2;
    final right = center.dx + w / 2;
    final bottom = center.dy + h / 2;
    final shield = Path()
      ..moveTo(center.dx, top)
      ..quadraticBezierTo(center.dx + w * 0.28, top + h * 0.10, right, top + h * 0.12)
      ..lineTo(right, top + h * 0.46)
      ..cubicTo(right, top + h * 0.74, center.dx + w * 0.22, bottom - h * 0.08,
          center.dx, bottom)
      ..cubicTo(center.dx - w * 0.22, bottom - h * 0.08, left, top + h * 0.74,
          left, top + h * 0.46)
      ..lineTo(left, top + h * 0.12)
      ..quadraticBezierTo(center.dx - w * 0.28, top + h * 0.10, center.dx, top)
      ..close();

    canvas.drawPath(shield, Paint()..color = BrandColors.white);

    // Anahtar deliği: daire + aşağı genişleyen gövde. Üst üste binen
    // kısımda boşluk kalmaması için iki şekil ayrı çizilir.
    final keyholePaint = Paint()..color = BrandColors.teal;
    final holeCenter = Offset(center.dx, top + h * 0.42);
    final r = w * 0.15;
    canvas.drawCircle(holeCenter, r, keyholePaint);
    canvas.drawPath(
      Path()
        ..moveTo(center.dx - r * 0.45, holeCenter.dy)
        ..lineTo(center.dx - r * 0.75, top + h * 0.74)
        ..lineTo(center.dx + r * 0.75, top + h * 0.74)
        ..lineTo(center.dx + r * 0.45, holeCenter.dy)
        ..close(),
      keyholePaint,
    );
  }

  @override
  bool shouldRepaint(AppLogoPainter oldDelegate) =>
      oldDelegate.withBackground != withBackground ||
      oldDelegate.markScale != markScale ||
      oldDelegate.cornerRadius != cornerRadius;
}
