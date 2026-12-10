import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

/// شريط زخرفة مستوحى من الأرابيسك: خط مزدوج ونجمة تمانية بين معيّنات صغيرة.
/// من غير مبالغة: بيتحط على الفواصل بس.
class ArabesqueDivider extends StatelessWidget {
  final Color color;
  final double height;
  const ArabesqueDivider({super.key, required this.color, this.height = 18});

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
        child: SizedBox(
          height: height,
          width: double.infinity,
          child: CustomPaint(painter: ArabesquePainter(color)),
        ),
      );
}

class ArabesquePainter extends CustomPainter {
  final Color color;
  ArabesquePainter(this.color);

  void _star(Canvas canvas, ui.Offset c, double r, Paint p) {
    for (final rot in [0.0, math.pi / 4]) {
      final path = Path();
      for (var k = 0; k < 4; k++) {
        final a = rot + k * math.pi / 2 + math.pi / 4;
        final pt = ui.Offset(c.dx + math.cos(a) * r, c.dy + math.sin(a) * r);
        if (k == 0) {
          path.moveTo(pt.dx, pt.dy);
        } else {
          path.lineTo(pt.dx, pt.dy);
        }
      }
      path.close();
      canvas.drawPath(path, p);
    }
  }

  @override
  void paint(Canvas canvas, Size size) {
    final line = Paint()
      ..color = color.withOpacity(0.55)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..strokeJoin = StrokeJoin.round;
    final fill = Paint()..color = color.withOpacity(0.75);
    final cy = size.height / 2;
    final r = size.height * 0.36;
    const gap = 46.0;
    final n = (size.width / gap).floor();
    final start = (size.width - (n - 1) * gap) / 2;

    // خطّين رفيعين بيتقطعوا عند النجوم
    final faint = Paint()
      ..color = color.withOpacity(0.28)
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round;
    var seg = 0.0;
    for (var i = 0; i < n; i += 2) {
      final x = start + i * gap;
      for (final dy in [-2.5, 2.5]) {
        canvas.drawLine(ui.Offset(seg, cy + dy),
            ui.Offset(math.max(seg, x - r * 1.5), cy + dy), faint);
      }
      seg = x + r * 1.5;
    }
    for (final dy in [-2.5, 2.5]) {
      canvas.drawLine(ui.Offset(seg, cy + dy),
          ui.Offset(size.width, cy + dy), faint);
    }
    line.color = color.withOpacity(0.7);
    for (var i = 0; i < n; i++) {
      final x = start + i * gap;
      if (i.isEven) {
        _star(canvas, ui.Offset(x, cy), r, line);
      } else {
        final d = Path()
          ..moveTo(x, cy - r * 0.6)
          ..lineTo(x + r * 0.6, cy)
          ..lineTo(x, cy + r * 0.6)
          ..lineTo(x - r * 0.6, cy)
          ..close();
        canvas.drawPath(d, fill);
      }
    }
  }

  @override
  bool shouldRepaint(ArabesquePainter o) => o.color != color;
}
