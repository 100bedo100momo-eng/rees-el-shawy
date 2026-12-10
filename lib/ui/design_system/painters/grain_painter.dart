import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

/// ملمس خفيف (Grain) على الخلفيات. نقاط ثابتة (Seed) بدون إعادة رسم.
class GrainPainter extends CustomPainter {
  final Color color;
  final double density;
  GrainPainter({this.color = const Color(0x14FFFFFF), this.density = 0.0016});

  @override
  void paint(Canvas canvas, Size size) {
    final n = (size.width * size.height * density).clamp(200, 4000).toInt();
    final rnd = math.Random(7);
    final pts = Float32List(n * 2);
    for (var i = 0; i < n; i++) {
      pts[i * 2] = rnd.nextDouble() * size.width;
      pts[i * 2 + 1] = rnd.nextDouble() * size.height;
    }
    canvas.drawRawPoints(
        ui.PointMode.points,
        pts,
        Paint()
          ..color = color
          ..strokeWidth = 1.3
          ..strokeCap = StrokeCap.round);
    // بقع أغمق قليلة لإحساس الخامة
    final dark = Float32List(n);
    for (var i = 0; i < n ~/ 2; i++) {
      dark[i * 2] = rnd.nextDouble() * size.width;
      dark[i * 2 + 1] = rnd.nextDouble() * size.height;
    }
    canvas.drawRawPoints(
        ui.PointMode.points,
        dark,
        Paint()
          ..color = const Color(0x16000000)
          ..strokeWidth = 1.8
          ..strokeCap = StrokeCap.round);
  }

  @override
  bool shouldRepaint(GrainPainter o) => false;
}

/// خلفية الشاشات: لون + Grain + وهج جمر خفيف من تحت.
class RitBackground extends StatelessWidget {
  final Widget child;
  final Color color;
  final Color grain;
  final double emberGlow; // 0..1 شدة وهج الجمر من تحت
  const RitBackground({
    super.key,
    required this.child,
    required this.color,
    this.grain = const Color(0x14FFFFFF),
    this.emberGlow = 0.0,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        ColoredBox(color: color),
        if (emberGlow > 0)
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                center: const Alignment(0.3, 1.25),
                radius: 1.1,
                colors: [
                  const Color(0xFFE8561C).withOpacity(0.22 * emberGlow),
                  const Color(0x00E8561C),
                ],
              ),
            ),
          ),
        RepaintBoundary(
          child: CustomPaint(painter: GrainPainter(color: grain)),
        ),
        child,
      ],
    );
  }
}
