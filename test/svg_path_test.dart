import 'package:flutter_test/flutter_test.dart';
import 'package:rees_el_shawy/ui/design_system/art/art_data.g.dart';
import 'package:rees_el_shawy/ui/design_system/svg_path.dart';

void main() {
  test('قارئ المسارات بيقرا مربع بسيط', () {
    final b = parseSvgPath('M10 10 L50 10 L50 40 L10 40 Z').getBounds();
    expect(b.left, 10);
    expect(b.right, 50);
    expect(b.bottom, 40);
  });

  test('نسبي وكيرف', () {
    final b = parseSvgPath('M0 0 c10 0 10 10 0 10 h-5 v5 z').getBounds();
    expect(b.height, closeTo(15, 1e-6));
  });

  test('كل رسومات الأصناف والأيقونات بتتقري من غير استثناء', () {
    for (final layers in kFoodArt.values) {
      for (final l in layers) {
        final b = parseSvgPath(l.d).getBounds();
        expect(b.width + b.height, greaterThan(0), reason: l.d);
      }
    }
    for (final paths in kIconPaths.values) {
      for (final d in paths) {
        final b = parseSvgPath(d).getBounds();
        expect(b.width + b.height, greaterThan(0), reason: d);
      }
    }
  });
}
