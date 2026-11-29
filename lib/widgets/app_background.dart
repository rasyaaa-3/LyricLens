import 'dart:ui' show PointMode;

import 'package:flutter/material.dart';

import '../theme.dart';

/// Latar belakang dekoratif (tidak polos): cahaya warna di sudut, titik-titik halus,
/// dan lingkaran konsentris seperti piringan hitam. Dipakai di semua halaman.
class AppBackground extends StatelessWidget {
  final Widget child;
  const AppBackground({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        const Positioned.fill(
          child: RepaintBoundary(child: CustomPaint(painter: _BackgroundPainter())),
        ),
        // Material transparan supaya efek InkWell tetap terlihat di atas latar.
        Material(type: MaterialType.transparency, child: child),
      ],
    );
  }
}

class _BackgroundPainter extends CustomPainter {
  const _BackgroundPainter();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = AppColors.bg);

    final longest = size.longestSide;

    void glow(Offset c, double r, Color color) {
      final rect = Rect.fromCircle(center: c, radius: r);
      canvas.drawCircle(
        c,
        r,
        Paint()
          ..shader = RadialGradient(
            colors: [color, color.withValues(alpha: 0)],
          ).createShader(rect),
      );
    }

    glow(Offset(size.width * 0.08, size.height * 0.04), longest * 0.38,
        const Color(0xFFD2F55A).withValues(alpha: 0.10));
    glow(Offset(size.width * 0.96, size.height * 0.18), longest * 0.42,
        const Color(0xFF7C3AED).withValues(alpha: 0.24));
    glow(Offset(size.width * 0.12, size.height * 0.98), longest * 0.36,
        const Color(0xFFF97316).withValues(alpha: 0.13));

    // Lingkaran konsentris (motif piringan hitam) di pojok kanan bawah.
    final ring = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..color = Colors.white.withValues(alpha: 0.05);
    final rc = Offset(size.width * 0.9, size.height * 0.95);
    for (var i = 1; i <= 8; i++) {
      canvas.drawCircle(rc, 70.0 * i, ring);
    }

    // Titik-titik halus.
    final points = <Offset>[];
    for (double x = 14; x < size.width; x += 28) {
      for (double y = 14; y < size.height; y += 28) {
        points.add(Offset(x, y));
      }
    }
    canvas.drawPoints(
      PointMode.points,
      points,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.055)
        ..strokeWidth = 2
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
