import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../colors.dart';

/// توضيح الوش والجنب: مقطع القطعة فوق الجمر. الناحية اللي على النار
/// بتنوّر بالبرتقالي، المحمّرة بتبقى بنّي، واللي لسه نيّة بتفضل وردي.
/// لما الناحية تتغيّر القطعة بتلف (Flip) بحركة سريعة.
class FlipIndicator extends StatefulWidget {
  final int faceCount; // 2 (وش/وش) أو 4 (نواحي)
  final int activeFace;
  final Set<int> doneFaces;
  final bool flipDue;
  final double size;
  final String semanticLabel;

  const FlipIndicator({
    super.key,
    required this.faceCount,
    required this.activeFace,
    required this.doneFaces,
    required this.semanticLabel,
    this.flipDue = false,
    this.size = 84,
  });

  @override
  State<FlipIndicator> createState() => _FlipIndicatorState();
}

class _FlipIndicatorState extends State<FlipIndicator>
    with TickerProviderStateMixin {
  late final AnimationController _flip = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 420));
  late final AnimationController _pulse = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 900))
    ..repeat(reverse: true);
  double _from = 0;
  double _to = 0;

  @override
  void didUpdateWidget(FlipIndicator old) {
    super.didUpdateWidget(old);
    if (old.activeFace != widget.activeFace) {
      final n = widget.faceCount;
      var steps = (widget.activeFace - old.activeFace) % n;
      if (steps == 0) steps = n;
      _from = _currentR;
      _to = _to + steps;
      _flip.forward(from: 0);
    }
  }

  double get _currentR =>
      _from + (_to - _from) * Curves.easeInOutBack.transform(_flip.value);

  @override
  void dispose() {
    _flip.dispose();
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: widget.semanticLabel,
      image: true,
      excludeSemantics: true,
      child: RepaintBoundary(
        child: AnimatedBuilder(
          animation: Listenable.merge([_flip, _pulse]),
          builder: (_, __) => CustomPaint(
            size: Size(widget.size, widget.size),
            painter: FlipIndicatorPainter(
              faceCount: widget.faceCount,
              rotation: _currentR,
              activeFace: widget.activeFace,
              doneFaces: widget.doneFaces,
              flipDue: widget.flipDue,
              pulse: _pulse.value,
            ),
          ),
        ),
      ),
    );
  }
}

class FlipIndicatorPainter extends CustomPainter {
  final int faceCount;
  final double rotation; // بعدد الأوجه (تراكمي)
  final int activeFace;
  final Set<int> doneFaces;
  final bool flipDue;
  final double pulse;

  FlipIndicatorPainter({
    required this.faceCount,
    required this.rotation,
    required this.activeFace,
    required this.doneFaces,
    required this.flipDue,
    required this.pulse,
  });

  Color _faceColor(int i) {
    if (i == activeFace) {
      return Color.lerp(RitColors.ember, RitColors.glow,
          flipDue ? pulse : 0.35)!;
    }
    if (doneFaces.contains(i)) return RitColors.browned;
    return RitColors.rawMeat;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final c = ui.Offset(w / 2, w * 0.40);
    final r = w * 0.27;

    // جمر تحت القطعة + قضبان الشبك
    final coalY = w * 0.86;
    canvas.drawRRect(
        RRect.fromRectAndRadius(
            Rect.fromLTWH(w * 0.08, coalY - 4, w * 0.84, 12), const Radius.circular(6)),
        Paint()
          ..color = RitColors.ember.withOpacity(0.5 + 0.3 * pulse)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5));
    final bar = Paint()
      ..color = const Color(0xFFC9C0B0)
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(ui.Offset(w * 0.06, w * 0.755), ui.Offset(w * 0.94, w * 0.755), bar);

    canvas.save();
    canvas.translate(c.dx, c.dy);
    if (faceCount == 4) {
      canvas.rotate(-rotation * math.pi / 2);
      final rect = Rect.fromCircle(center: ui.Offset.zero, radius: r);
      for (var k = 0; k < 4; k++) {
        final start = math.pi / 2 + k * math.pi / 2 - math.pi / 4;
        canvas.drawArc(
            rect,
            start + 0.03,
            math.pi / 2 - 0.06,
            false,
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = r * 0.62
              ..color = _faceColor(k));
      }
      canvas.drawCircle(
          ui.Offset.zero,
          r + r * 0.31,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 3
            ..color = RitColors.ink);
      canvas.drawCircle(
          ui.Offset.zero,
          r - r * 0.31,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 3
            ..color = RitColors.ink);
    } else {
      canvas.rotate(rotation * math.pi);
      final sw = r * 2.1;
      final sh = r * 0.95;
      final slab = RRect.fromRectAndRadius(
          Rect.fromCenter(center: ui.Offset.zero, width: sw, height: sh),
          Radius.circular(sh * 0.4));
      canvas.save();
      canvas.clipRRect(slab);
      // الوش ٠ تحت (الناحية اللي على النار) والوش ١ فوق
      canvas.drawRect(Rect.fromLTWH(-sw / 2, 0, sw, sh / 2), Paint()..color = _faceColor(0));
      canvas.drawRect(Rect.fromLTWH(-sw / 2, -sh / 2, sw, sh / 2), Paint()..color = _faceColor(1));
      canvas.restore();
      canvas.drawRRect(
          slab,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 3
            ..color = RitColors.ink);
    }
    canvas.restore();

    // سهم القلب (فوق القطعة)
    final arrow = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = flipDue ? 4 : 3
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..color = flipDue ? RitColors.glow : RitColors.cream.withOpacity(0.7);
    final ar = Rect.fromCircle(center: c, radius: r + r * 0.62);
    canvas.drawArc(ar, -math.pi * 0.85, math.pi * 0.7, false, arrow);
    final tipAngle = -math.pi * 0.15;
    final tip = c + ui.Offset(math.cos(tipAngle), math.sin(tipAngle)) * (r + r * 0.62);
    canvas.drawLine(tip, tip + const ui.Offset(-8, -1), arrow);
    canvas.drawLine(tip, tip + const ui.Offset(-2, -9), arrow);
  }

  @override
  bool shouldRepaint(FlipIndicatorPainter o) => true;
}
