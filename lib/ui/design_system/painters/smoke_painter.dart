import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

/// دخان خفيف طالع من الشوّاية: بقع ناعمة بتكبر وتختفي وهي طالعة.
class SmokePainter extends CustomPainter {
  final double t; // 0..1 (دورة كاملة)
  final Color color;
  final int puffs;

  SmokePainter(this.t, {this.color = const Color(0xFFBFB3A3), this.puffs = 9});

  @override
  void paint(Canvas canvas, Size size) {
    for (var i = 0; i < puffs; i++) {
      final phase = (t + i / puffs) % 1.0;
      final seed = (i * 7919) % 13 / 13.0;
      final x = size.width * (0.28 + 0.44 * seed) +
          math.sin((phase * 2 + seed) * math.pi) * size.width * 0.07;
      final y = size.height * (1.0 - phase);
      final r = size.width * (0.05 + 0.10 * phase);
      final alpha = (math.sin(phase * math.pi)) * 0.24;
      canvas.drawCircle(
          ui.Offset(x, y),
          r,
          Paint()
            ..color = color.withOpacity(alpha.clamp(0.0, 1.0).toDouble())
            ..maskFilter = MaskFilter.blur(BlurStyle.normal, r * 0.7));
    }
  }

  @override
  bool shouldRepaint(SmokePainter o) => o.t != t;
}

/// ويدجت الدخان المتحرك (دورة ٩ ثواني).
class SmokeLayer extends StatefulWidget {
  final double width;
  final double height;
  const SmokeLayer({super.key, required this.width, required this.height});

  @override
  State<SmokeLayer> createState() => _SmokeLayerState();
}

class _SmokeLayerState extends State<SmokeLayer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
      vsync: this, duration: const Duration(seconds: 9))
    ..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => IgnorePointer(
        child: ExcludeSemantics(
          child: RepaintBoundary(
            child: AnimatedBuilder(
              animation: _c,
              builder: (_, __) => CustomPaint(
                size: Size(widget.width, widget.height),
                painter: SmokePainter(_c.value),
              ),
            ),
          ),
        ),
      );
}
