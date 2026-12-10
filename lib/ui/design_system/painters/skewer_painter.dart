import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../colors.dart';

/// شريط تقدّم على شكل سيخ: الجزء المتملّي لونه بيتحوّل من نيّه لمحمّر
/// مع تقدّم الشوي. بيتملي من اتجاه القراءة (يمين في RTL).
class SkewerProgressPainter extends CustomPainter {
  final double progress; // 0..1
  final bool rtl;
  final Color track;
  final Color metal;

  SkewerProgressPainter({
    required this.progress,
    required this.rtl,
    this.track = const Color(0xFF3A3028),
    this.metal = const Color(0xFFC9C0B0),
  });

  @override
  void paint(Canvas canvas, Size size) {
    final h = size.height;
    final cy = h / 2;
    final bodyH = h * 0.62;
    if (rtl) {
      canvas.translate(size.width, 0);
      canvas.scale(-1, 1);
    }
    // السيخ المعدن (بيبرز طرفين)
    final stick = Paint()
      ..color = metal
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(ui.Offset(2, cy), ui.Offset(size.width - 8, cy), stick);
    // الحلقة في الطرف
    canvas.drawCircle(
        ui.Offset(size.width - 6, cy),
        4,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.2
          ..color = metal);
    // السن المدبّب
    final tip = Path()
      ..moveTo(0, cy)
      ..lineTo(9, cy - 3.5)
      ..lineTo(9, cy + 3.5)
      ..close();
    canvas.drawPath(tip, Paint()..color = metal);

    // جسم اللحمة (الخلفية = نيّة)
    final body = RRect.fromRectAndRadius(
        Rect.fromLTWH(14, cy - bodyH / 2, size.width - 36, bodyH),
        Radius.circular(bodyH / 2.4));
    canvas.drawRRect(body, Paint()..color = track);
    canvas.drawRRect(
        body,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5
          ..color = RitColors.ink);

    final p = progress.clamp(0.0, 1.0).toDouble();
    if (p > 0) {
      canvas.save();
      canvas.clipRRect(body);
      final w = body.width * p;
      final fill = Rect.fromLTWH(body.left, body.top, w, body.height);
      final cooked = Color.lerp(RitColors.rawMeat, RitColors.browned, p)!;
      canvas.drawRect(
          fill,
          Paint()
            ..shader = ui.Gradient.linear(
              ui.Offset(fill.left, 0),
              ui.Offset(fill.right, 0),
              [RitColors.browned, cooked],
            ));
      // علامات الشبك على الجزء المحمّر
      final mark = Paint()
        ..color = Colors.black.withOpacity(0.28)
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round;
      for (var x = fill.left + 10; x < fill.right - 4; x += 16) {
        canvas.drawLine(ui.Offset(x, body.top + 5),
            ui.Offset(x - 5, body.bottom - 5), mark);
      }
      // نقطة توهّج عند حافة الشوي
      canvas.drawCircle(
          ui.Offset(fill.right, cy),
          bodyH * 0.55,
          Paint()
            ..shader = ui.Gradient.radial(ui.Offset(fill.right, cy), bodyH * 0.6, [
              RitColors.glow.withOpacity(0.35),
              RitColors.glow.withOpacity(0),
            ]));
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(SkewerProgressPainter o) =>
      o.progress != progress || o.rtl != rtl;
}

class SkewerProgress extends StatelessWidget {
  final double progress;
  final double height;
  final String semanticLabel;
  const SkewerProgress(
      {super.key,
      required this.progress,
      this.height = 30,
      required this.semanticLabel});

  @override
  Widget build(BuildContext context) {
    final rtl = Directionality.of(context) == TextDirection.rtl;
    return Semantics(
      label: semanticLabel,
      value: '${(progress * 100).round()}%',
      child: ExcludeSemantics(
        child: SizedBox(
          height: height,
          width: double.infinity,
          child: CustomPaint(
              painter: SkewerProgressPainter(progress: progress, rtl: rtl)),
        ),
      ),
    );
  }
}
