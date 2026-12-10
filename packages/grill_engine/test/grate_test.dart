import 'package:grill_engine/grill_engine.dart';
import 'package:test/test.dart';

import 'helpers.dart';

void main() {
  final data = loadData();

  test('الشبك: كل الأصناف إجمالي زمنها ثابت ومفيش نواحي تالتة ورابعة', () {
    for (final it in data.items) {
      final g = twoFaceVersion(it);
      expect(g.totalBaseMinutes, closeTo(it.totalBaseMinutes, 1e-9),
          reason: it.id);
      for (final s in g.stages) {
        expect(
            ['s1', 's2', 's3', 's4', 'right', 'left'].contains(s.side), isFalse,
            reason: '${it.id}: ${s.side}');
      }
    }
  });

  test('الكفتة على الشبك: مرحلتين متساويتين (قلبة واحدة بس)', () {
    final g = twoFaceVersion(data.byId('kofta'));
    expect(g.stages.length, 2);
    expect(g.stages.map((s) => s.side), ['face_a', 'face_b']);
    expect(g.stages[0].minutes, closeTo(6, 1e-9));
    expect(g.stages[1].minutes, closeTo(6, 1e-9));
  });

  test('الدُرة: الوش الأول مباشر والتاني غير مباشر', () {
    final g = twoFaceVersion(data.byId('corn'));
    expect(g.stages[0].zone, Zone.direct);
    expect(g.stages[1].zone, Zone.indirect);
  });

  test('الفرخة الكاملة: ظهر ٢٥ + صدر ٢٥ + تحمير ٥', () {
    final g = twoFaceVersion(data.byId('whole_chicken'));
    expect(g.stages.length, 3);
    expect(g.stages.map((s) => s.minutes), [25.0, 25.0, 5.0]);
    expect(g.stages.last.zone, Zone.direct);
  });

  test('الستيك أصلًا وش وضهر: نفس الكائن', () {
    final st = data.byId('steak');
    expect(identical(twoFaceVersion(st), st), isTrue);
  });
}
