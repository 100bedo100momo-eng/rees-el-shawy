import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../colors.dart';

enum GrillShapeKind { round, rect, barrel, table }

/// منظر علوي (Top View) للشوّاية. الفحم بيتوهّج حسب [heat] (٠..١)،
/// و[pulse] (٠..١) بيخلّي الجمر "يتنفّس" ببطء.
/// [twoZone]: الفحم متكوّم على جنب (منطقة مباشرة يمين الشاشة في RTL).
class GrillPainter extends CustomPainter {
  final GrillShapeKind shape;
  final double heat;
  final double pulse;
  final bool twoZone;
  final int coalCount;
  final double ashLevel;
  final bool showGrate;
  final bool showZones;
  final Color rimColor;

  GrillPainter({
    this.shape = GrillShapeKind.round,
    this.heat = 0.6,
    this.pulse = 0,
    this.twoZone = true,
    this.coalCount = 34,
    this.ashLevel = 0.6,
    this.showGrate = true,
    this.showZones = false,
    this.rimColor = const Color(0xFF4A3F34),
  });

  static int _hash(int i) => ((i * 2654435761) & 0xFFFFFFFF);
  static double _h01(int i, int salt) =>
      (_hash(i * 31 + salt) % 100000) / 100000.0;

  /// تسلسل R2 منخفض التباين: توزيع منتظم بدون تكتلات وبدون Random (نفس الشكل كل مرة).
  static ui.Offset coalUnit(int i) {
    const a1 = 0.7548776662466927;
    const a2 = 0.5698402909980532;
    return ui.Offset((0.5 + a1 * (i + 1)) % 1.0, (0.5 + a2 * (i + 1)) % 1.0);
  }

  Rect _body(Size s) {
    switch (shape) {
      case GrillShapeKind.round:
        final d = math.min(s.width, s.height);
        return Rect.fromCenter(
            center: s.center(ui.Offset.zero), width: d, height: d);
      case GrillShapeKind.rect:
        return Rect.fromCenter(
            center: s.center(ui.Offset.zero),
            width: s.width,
            height: s.width * 0.66);
      case GrillShapeKind.barrel:
        return Rect.fromCenter(
            center: s.center(ui.Offset.zero),
            width: s.width,
            height: s.width * 0.42);
      case GrillShapeKind.table:
        final d = math.min(s.width, s.height) * 0.72;
        return Rect.fromCenter(
            center: s.center(ui.Offset.zero), width: d, height: d);
    }
  }

  RRect _rrect(Rect r) {
    switch (shape) {
      case GrillShapeKind.round:
        return RRect.fromRectAndRadius(r, Radius.circular(r.width / 2));
      case GrillShapeKind.rect:
        return RRect.fromRectAndRadius(r, const Radius.circular(18));
      case GrillShapeKind.barrel:
        return RRect.fromRectAndRadius(r, Radius.circular(r.height / 2.6));
      case GrillShapeKind.table:
        return RRect.fromRectAndRadius(r, Radius.circular(r.width * 0.22));
    }
  }

  @override
  void paint(Canvas canvas, Size size) {
    final body = _body(size);
    final rr = _rrect(body);
    final breathe = 1.0 + 0.05 * math.sin(pulse * 2 * math.pi);

    // ظل أرضي
    canvas.drawRRect(
        rr.shift(const ui.Offset(0, 6)),
        Paint()
          ..color = const Color(0x66000000)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10));

    // جسم الشوّاية (حديد مطفي) + حلقة ثقيلة
    canvas.drawRRect(rr, Paint()..color = const Color(0xFF14100D));
    canvas.drawRRect(
        rr,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = body.shortestSide * 0.06
          ..color = rimColor);
    canvas.drawRRect(
        rr.deflate(body.shortestSide * 0.03),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5
          ..color = const Color(0x55000000));

    final inner = rr.deflate(body.shortestSide * 0.07);
    canvas.save();
    canvas.clipRRect(inner);

    // منطقة الفحم
    final coalRect = twoZone
        ? Rect.fromLTWH(inner.right - inner.width * 0.56, inner.top,
            inner.width * 0.56, inner.height)
        : inner.outerRect;

    // توهّج خلفي
    final glowAlpha = (0.18 + 0.5 * heat) * breathe;
    canvas.drawRect(
        inner.outerRect,
        Paint()
          ..shader = ui.Gradient.radial(
            coalRect.center,
            coalRect.longestSide * 0.62,
            [
              RitColors.glow.withOpacity(glowAlpha.clamp(0.0, 0.85).toDouble()),
              RitColors.ember.withOpacity(0.0),
            ],
          ));

    // الفحم
    for (var i = 0; i < coalCount; i++) {
      final u = coalUnit(i);
      ui.Offset p;
      if (shape == GrillShapeKind.round && !twoZone) {
        final r = math.sqrt(u.dx) * 0.9;
        final th = u.dy * 2 * math.pi;
        final c = coalRect.center;
        p = ui.Offset(c.dx + math.cos(th) * r * coalRect.width / 2,
            c.dy + math.sin(th) * r * coalRect.height / 2);
      } else {
        // كومة على جنب (أو شبك مستطيل): توزيع داخل مستطيل الفحم، والحدود بتقصّ الزايد.
        final k = shape == GrillShapeKind.round ? 0.18 : 0.04;
        final mx = coalRect.width * k + 4;
        final my = coalRect.height * k + 4;
        p = ui.Offset(coalRect.left + mx + u.dx * (coalRect.width - 2 * mx),
            coalRect.top + my + u.dy * (coalRect.height - 2 * my));
      }
      final sz = body.shortestSide * (0.036 + 0.026 * _h01(i, 1));
      final hot = (_h01(i, 2) * 0.6 + 0.4) * heat;
      final shimmer = 0.85 + 0.15 * math.sin(pulse * 2 * math.pi + i);
      final t = (hot * shimmer).clamp(0.0, 1.0).toDouble();
      final glowC = _coalColor(t);
      final base = Color.lerp(glowC, const Color(0xFF8C8277),
          ashLevel * _h01(i, 3) * 0.55 * (1 - hot))!;
      _drawCoal(canvas, p, sz, i, base, t);
    }
    canvas.restore();

    // الشبك: قضبان رفيعة
    if (showGrate) {
      final g = Paint()
        ..color = const Color(0xFF0B0806).withOpacity(0.78)
        ..strokeWidth = math.max(2.0, body.shortestSide * 0.012)
        ..strokeCap = StrokeCap.round;
      canvas.save();
      canvas.clipRRect(inner);
      final step = body.shortestSide * 0.075;
      for (var y = inner.top + step / 2; y < inner.bottom; y += step) {
        canvas.drawLine(ui.Offset(inner.left, y), ui.Offset(inner.right, y), g);
      }
      canvas.restore();
    }

    if (showZones) _paintZones(canvas, inner.outerRect);

    // لمعة على الحافة
    canvas.drawRRect(
        rr.deflate(1),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2
          ..color = Colors.white.withOpacity(0.08));
  }

  /// ٣ مراحل: فحم مطفي ← جمر ← جمر مضيء.
  static Color _coalColor(double t) => t < 0.55
      ? Color.lerp(const Color(0xFF2B221C), RitColors.ember, t / 0.55)!
      : Color.lerp(RitColors.ember, RitColors.glow, (t - 0.55) / 0.45)!;

  void _drawCoal(Canvas canvas, ui.Offset c, double r, int i, Color color, double t) {
    final path = Path();
    const n = 6;
    for (var k = 0; k < n; k++) {
      final a = k / n * 2 * math.pi + _h01(i, 10 + k) * 0.5;
      final rr = r * (0.7 + 0.5 * _h01(i, 20 + k));
      final pt = ui.Offset(c.dx + math.cos(a) * rr, c.dy + math.sin(a) * rr * 0.85);
      if (k == 0) {
        path.moveTo(pt.dx, pt.dy);
      } else {
        path.lineTo(pt.dx, pt.dy);
      }
    }
    path.close();
    canvas.drawPath(path, Paint()..color = color);
    // قلب مضيء صغير على القطع السخنة
    if (t > 0.45) {
      canvas.save();
      canvas.translate(c.dx, c.dy);
      canvas.scale(0.5);
      canvas.translate(-c.dx, -c.dy);
      canvas.drawPath(
          path, Paint()..color = RitColors.glow.withOpacity((t - 0.3).clamp(0.0, 0.9).toDouble()));
      canvas.restore();
    }
    canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1
          ..strokeJoin = StrokeJoin.round
          ..color = const Color(0xFF0F0B09));
  }

  void _paintZones(Canvas canvas, Rect inner) {
    final direct = Rect.fromLTWH(inner.right - inner.width * 0.5, inner.top,
        inner.width * 0.5, inner.height);
    final indirect = Rect.fromLTWH(inner.left, inner.top, inner.width * 0.5, inner.height);
    canvas.drawRect(direct, Paint()..color = RitColors.ember.withOpacity(0.18));
    canvas.drawRect(indirect, Paint()..color = RitColors.thyme.withOpacity(0.14));
    final dash = Paint()
      ..color = RitColors.cream.withOpacity(0.5)
      ..strokeWidth = 2;
    for (var y = inner.top; y < inner.bottom; y += 12) {
      canvas.drawLine(ui.Offset(inner.center.dx, y),
          ui.Offset(inner.center.dx, math.min(y + 6, inner.bottom)), dash);
    }
  }

  @override
  bool shouldRepaint(GrillPainter o) =>
      o.pulse != pulse ||
      o.heat != heat ||
      o.shape != shape ||
      o.twoZone != twoZone ||
      o.coalCount != coalCount ||
      o.showZones != showZones;
}
