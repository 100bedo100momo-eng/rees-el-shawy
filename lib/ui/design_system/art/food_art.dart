import 'package:flutter/material.dart';

import '../svg_path.dart';
import 'art_data.g.dart';
import 'art_types.dart';

final Map<String, List<Path>> _artPaths = {};

List<Path> _paths(String key) => _artPaths.putIfAbsent(
    key, () => (kFoodArt[key] ?? const <ArtLayer>[]).map((l) => parseSvgPath(l.d)).toList());

/// رسمة صنف (Vector مخصص على لوحة ١٠٠×١٠٠).
class FoodArt extends StatelessWidget {
  final String art;
  final double size;
  final String? semanticLabel;

  const FoodArt(this.art, {super.key, this.size = 64, this.semanticLabel});

  @override
  Widget build(BuildContext context) => Semantics(
        label: semanticLabel,
        image: true,
        excludeSemantics: true,
        child: SizedBox(
          width: size,
          height: size,
          child: CustomPaint(painter: FoodArtPainter(art)),
        ),
      );
}

class FoodArtPainter extends CustomPainter {
  final String art;
  FoodArtPainter(this.art);

  @override
  void paint(Canvas canvas, Size size) {
    final layers = kFoodArt[art];
    if (layers == null) return;
    final paths = _paths(art);
    canvas.save();
    canvas.scale(size.width / 100.0, size.height / 100.0);
    for (var i = 0; i < layers.length; i++) {
      final l = layers[i];
      if (l.fill != null) {
        canvas.drawPath(
            paths[i],
            Paint()
              ..style = PaintingStyle.fill
              ..color = Color(l.fill!)
              ..isAntiAlias = true);
      }
      if (l.stroke != null) {
        canvas.drawPath(
            paths[i],
            Paint()
              ..style = PaintingStyle.stroke
              ..color = Color(l.stroke!)
              ..strokeWidth = l.strokeWidth
              ..strokeCap = StrokeCap.round
              ..strokeJoin = StrokeJoin.round
              ..isAntiAlias = true);
      }
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(FoodArtPainter o) => o.art != art;
}
