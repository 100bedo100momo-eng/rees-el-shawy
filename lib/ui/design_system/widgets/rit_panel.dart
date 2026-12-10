import 'package:flutter/material.dart';

import '../colors.dart';

/// لوح بوستر: حواف مقصوصة بزاوية (Ticket) بدل الكارت الأبيض المدوّر.
/// [notch] أي ركن يتقص. [tilt] ميل خفيف جدًا (درجات) لإحساس اليد.
class RitPanel extends StatelessWidget {
  final Widget child;
  final Color? color;
  final Color? edgeColor;
  final double cut;
  final EdgeInsetsGeometry padding;
  final double tilt;
  final bool cutStart; // القص في ركن بداية-أعلى (يمين في RTL)

  const RitPanel({
    super.key,
    required this.child,
    this.color,
    this.edgeColor,
    this.cut = 16,
    this.padding = const EdgeInsets.all(16),
    this.tilt = 0,
    this.cutStart = true,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.rit;
    final shape = _TicketBorder(
        cut: cut,
        side: BorderSide(color: edgeColor ?? p.line, width: 2),
        cutStart: cutStart);
    Widget panel = Container(
      padding: padding,
      decoration: ShapeDecoration(color: color ?? p.surface, shape: shape),
      child: child,
    );
    if (tilt != 0) {
      panel = Transform.rotate(angle: tilt * 3.14159265 / 180, child: panel);
    }
    return panel;
  }
}

class _TicketBorder extends ShapeBorder {
  final double cut;
  final BorderSide side;
  final bool cutStart;
  const _TicketBorder(
      {required this.cut, required this.side, required this.cutStart});

  @override
  EdgeInsetsGeometry get dimensions => EdgeInsets.all(side.width);

  Path _path(Rect r, TextDirection? dir) {
    final rtl = dir == TextDirection.rtl;
    // الركن المقصوص: أعلى-بداية، وصغير تاني في أسفل-نهاية
    final topRight = cutStart ? rtl : !rtl;
    final c = cut;
    final s = cut * 0.55;
    final p = Path();
    if (topRight) {
      p.moveTo(r.left + s, r.top);
      p.lineTo(r.right - c, r.top);
      p.lineTo(r.right, r.top + c);
      p.lineTo(r.right, r.bottom - s);
      p.lineTo(r.right - s, r.bottom);
      p.lineTo(r.left + s, r.bottom);
      p.lineTo(r.left, r.bottom - s);
      p.lineTo(r.left, r.top + s);
    } else {
      p.moveTo(r.left + c, r.top);
      p.lineTo(r.right - s, r.top);
      p.lineTo(r.right, r.top + s);
      p.lineTo(r.right, r.bottom - s);
      p.lineTo(r.right - s, r.bottom);
      p.lineTo(r.left + s, r.bottom);
      p.lineTo(r.left, r.bottom - c);
      p.lineTo(r.left, r.top + c);
    }
    p.close();
    return p;
  }

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) =>
      _path(rect.deflate(side.width), textDirection);

  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) =>
      _path(rect, textDirection);

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {
    final path = _path(rect.deflate(side.width / 2), textDirection);
    canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = side.width
          ..strokeJoin = StrokeJoin.round
          ..color = side.color);
  }

  @override
  ShapeBorder scale(double t) =>
      _TicketBorder(cut: cut * t, side: side.scale(t), cutStart: cutStart);
}

/// "ختم" صغير مايل: تاج على شكل شريط (مثلاً "حرارة وسط").
class RitStamp extends StatelessWidget {
  final String text;
  final Color color;
  final double angle;
  const RitStamp(
      {super.key, required this.text, required this.color, this.angle = -3});

  @override
  Widget build(BuildContext context) => Transform.rotate(
        angle: angle * 3.14159265 / 180,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
          decoration: BoxDecoration(
            border: Border.all(color: color, width: 2.2),
            borderRadius: BorderRadius.circular(6),
          ),
          child: Text(text,
              style: TextStyle(
                  fontFamily: 'IBMPlexSansArabic',
                  fontWeight: FontWeight.w700,
                  fontSize: 14,
                  color: color,
                  height: 1.2)),
        ),
      );
}
