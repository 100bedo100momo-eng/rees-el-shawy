import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../colors.dart';

/// شريط الفحم: صف قطع فحم؛ المنوّرة = اللي لسه باقي، والرمادية = اللي خلصت.
class CoalBarPainter extends CustomPainter {
  final double fraction; // المتبقي 0..1
  final double pulse;
  final bool rtl;
  final bool warning;
  CoalBarPainter(
      {required this.fraction,
      required this.pulse,
      required this.rtl,
      this.warning = false});

  static const _n = 12;

  @override
  void paint(Canvas canvas, Size size) {
    if (rtl) {
      canvas.translate(size.width, 0);
      canvas.scale(-1, 1);
    }
    final w = size.width / _n;
    final lit = (fraction.clamp(0.0, 1.0) * _n);
    for (var i = 0; i < _n; i++) {
      final cx = w * i + w / 2;
      final cy = size.height / 2 + (i.isEven ? -1.5 : 1.5);
      final r = w * 0.42;
      final on = i + 1 <= lit.ceil();
      final partial = (i + 1 == lit.ceil()) ? (lit - lit.floor()).clamp(0.2, 1.0) : 1.0;
      final base = on
          ? Color.lerp(const Color(0xFF3A2A20),
              warning ? RitColors.tomato : RitColors.glow,
              (on ? partial : 0) * (0.8 + 0.2 * math.sin(pulse * 2 * math.pi + i)))!
          : const Color(0xFF4A423A);
      final path = Path();
      for (var k = 0; k < 6; k++) {
        final a = k / 6 * 2 * math.pi + i * 0.7;
        final rr = r * (0.8 + 0.25 * ((i * 7 + k * 13) % 5) / 5);
        final p = ui.Offset(cx + math.cos(a) * rr, cy + math.sin(a) * rr * 0.9);
        if (k == 0) {
          path.moveTo(p.dx, p.dy);
        } else {
          path.lineTo(p.dx, p.dy);
        }
      }
      path.close();
      if (on) {
        canvas.drawPath(
            path,
            Paint()
              ..color = (warning ? RitColors.tomato : RitColors.ember).withOpacity(0.35)
              ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4));
      }
      canvas.drawPath(path, Paint()..color = base);
      canvas.drawPath(
          path,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.6
            ..strokeJoin = StrokeJoin.round
            ..color = RitColors.ink);
    }
  }

  @override
  bool shouldRepaint(CoalBarPainter o) =>
      o.fraction != fraction || o.pulse != pulse || o.warning != warning;
}
