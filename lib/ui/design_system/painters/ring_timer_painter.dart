import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../colors.dart';

/// مؤقت دائري كبير: حلقة بعلامات (Ticks) + قوس الجمر.
/// [urgent] بيخلّي الحلقة تتوهّج (لحظة التقليب).
class RingTimerPainter extends CustomPainter {
  final double fraction; // المتبقي 0..1
  final bool urgent;
  final double pulse; // 0..1
  final Color track;
  final Color arc;
  final Color urgentColor;

  RingTimerPainter({
    required this.fraction,
    required this.urgent,
    required this.pulse,
    required this.track,
    this.arc = RitColors.ember,
    this.urgentColor = RitColors.glow,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(ui.Offset.zero);
    final r = math.min(size.width, size.height) / 2 - 15;
    final stroke = r * 0.13;
    final rect = Rect.fromCircle(center: c, radius: r);

    if (urgent) {
      final a = 0.25 + 0.35 * (0.5 + 0.5 * math.sin(pulse * 2 * math.pi));
      canvas.drawCircle(
          c,
          r,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = stroke * 1.8
            ..color = urgentColor.withOpacity(a)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12));
    }

    canvas.drawCircle(
        c,
        r,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = stroke
          ..color = track);

    // علامات حوالين الحلقة
    final tick = Paint()
      ..color = RitColors.ash.withOpacity(0.55)
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < 60; i++) {
      final a = i / 60 * 2 * math.pi - math.pi / 2;
      final len = i % 5 == 0 ? 8.0 : 4.0;
      final dir = ui.Offset(math.cos(a), math.sin(a));
      final p1 = c + dir * (r + stroke / 2 + 3);
      final p2 = c + dir * (r + stroke / 2 + 3 + len);
      canvas.drawLine(p1, p2, tick);
    }

    final f = fraction.clamp(0.0, 1.0).toDouble();
    if (f > 0) {
      canvas.drawArc(
          rect,
          -math.pi / 2,
          -2 * math.pi * f, // عكس عقارب الساعة: بيفضى من اليسار لليمين
          false,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = stroke
            ..strokeCap = StrokeCap.round
            ..color = urgent ? urgentColor : arc);
    }
  }

  @override
  bool shouldRepaint(RingTimerPainter o) =>
      o.fraction != fraction || o.urgent != urgent || o.pulse != pulse;
}
