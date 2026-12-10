import 'package:flutter/material.dart';

import 'art/art_data.g.dart';
import 'svg_path.dart';

/// أيقونات مخصصة بخط واحد سميك وأطراف مدوّرة (مفيش Material Icons ولا إيموجي).
/// الأسماء هي مفاتيح `kIconPaths` المتولّدة من tools/art/art_src.py.
class RitIcons {
  RitIcons._();
  static const flame = 'flame';
  static const clock = 'clock';
  static const flip = 'flip';
  static const thermo = 'thermo';
  static const history = 'history';
  static const calc = 'calc';
  static const book = 'book';
  static const gear = 'gear';
  static const plus = 'plus';
  static const pause = 'pause';
  static const play = 'play';
  static const check = 'check';
  static const warn = 'warn';
  static const wind = 'wind';
  static const snow = 'snow';
  static const arrowNext = 'arrow_next';
  static const star = 'star';
  static const bell = 'bell';
  static const grill = 'grill';
  static const bolt = 'bolt';
  static const close = 'close';
  static const coals = 'coals';
}

final Map<String, List<Path>> _iconCache = {};

List<Path> _pathsFor(String name) => _iconCache.putIfAbsent(
    name, () => (kIconPaths[name] ?? const <String>[]).map(parseSvgPath).toList());

/// أيقونة مرسومة. [semanticLabel] وصف نصي لقارئات الشاشة.
class RitIcon extends StatelessWidget {
  final String name;
  final double size;
  final Color? color;
  final double strokeWidth;
  final String? semanticLabel;

  const RitIcon(this.name,
      {super.key,
      this.size = 26,
      this.color,
      this.strokeWidth = 2.4,
      this.semanticLabel});

  @override
  Widget build(BuildContext context) {
    final c = color ?? DefaultTextStyle.of(context).style.color ?? Colors.white;
    return Semantics(
      label: semanticLabel,
      image: true,
      excludeSemantics: true,
      child: SizedBox(
        width: size,
        height: size,
        child: CustomPaint(
          painter: _IconPainter(name, c, strokeWidth),
        ),
      ),
    );
  }
}

class _IconPainter extends CustomPainter {
  final String name;
  final Color color;
  final double strokeWidth;
  _IconPainter(this.name, this.color, this.strokeWidth);

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 24.0;
    canvas.save();
    canvas.scale(s);
    final p = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    for (final path in _pathsFor(name)) {
      canvas.drawPath(path, p);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_IconPainter o) =>
      o.name != name || o.color != color || o.strokeWidth != strokeWidth;
}
