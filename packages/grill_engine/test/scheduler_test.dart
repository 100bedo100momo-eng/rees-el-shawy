import 'package:grill_engine/grill_engine.dart';
import 'package:test/test.dart';

import 'helpers.dart';

void main() {
  final c = loadCoefficients();
  final data = loadData();
  final engine = GrillEngine(c, data);
  final serveAt = DateTime(2026, 12, 10, 20, 0);
  final now = DateTime(2026, 12, 10, 18, 30);

  PlanRequest request(List<PlanEntry> entries) => PlanRequest(
        grill: refGrill,
        coal: refCoal,
        conditions: refConditions,
        entries: entries,
        serveAt: serveAt,
        now: now,
      );

  final chicken = PlanEntry(id: 'c1', item: data.byId('whole_chicken'));
  final steak = PlanEntry(
      id: 's1', item: data.byId('steak'), doneness: Doneness.mediumRare);
  final kofta = PlanEntry(id: 'k1', item: data.byId('kofta'));

  group('معيار القبول 1: فرخة + ستيك + كفتة يخلصوا مع بعض', () {
    final plan = engine.buildPlan(request([chicken, steak, kofta]));

    test('كل الأصناف بتتقدّم في نفس الوقت بالظبط', () {
      for (final it in plan.schedule.items) {
        expect(it.serveAt, serveAt, reason: it.id);
      }
    });

    test('المدد الكلية (شوي + راحة) على الحرارة المرجعية', () {
      Duration total(String id) =>
          plan.planned.firstWhere((p) => p.entry.id == id).total;
      expect(total('c1'), const Duration(minutes: 67, seconds: 30));
      expect(total('s1'), const Duration(minutes: 8 + 5));
      expect(total('k1'), const Duration(minutes: 12 + 2));
    });

    test('الفرخة تبدأ الأول، ثم الكفتة ثم الستيك', () {
      final order = plan.schedule.items.map((e) => e.id).toList();
      expect(order, ['c1', 'k1', 's1']);
      expect(plan.schedule.items.first.start,
          serveAt.subtract(const Duration(minutes: 67, seconds: 30)));
    });

    test('الأحداث: تقليب/نقل/سحب/راحة/تقديم مرتّبة زمنيًا', () {
      final ev = plan.schedule.events;
      for (var i = 1; i < ev.length; i++) {
        expect(ev[i].at.isBefore(ev[i - 1].at), isFalse);
      }
      final chickenEvents = ev.where((e) => e.entryId == 'c1').toList();
      expect(chickenEvents.where((e) => e.kind == EventKind.flip).length, 3);
      // أيسر (غير مباشر) → تحمير (مباشر) = نقل
      expect(chickenEvents.where((e) => e.kind == EventKind.move).length, 1);
      expect(chickenEvents.where((e) => e.kind == EventKind.pull).length, 1);
      expect(chickenEvents.last.kind, EventKind.serve);
    });

    test('مفيش تعارض على الشبك للكمية دي', () {
      expect(plan.schedule.conflicts, isEmpty);
    });

    test('الفحم يكفي (١.٣٢ كجم بريكيت ≈ ٨٥ د) والبداية في المستقبل', () {
      // 1.5 ساعة من now لحد التقديم = 90 د > 85 د ⇒ تنبيه فحم
      expect(plan.warnings, contains(PlanWarning.coalInsufficient));
      expect(plan.warnings, isNot(contains(PlanWarning.startInPast)));
    });
  });

  test('حرارة أعلى = البداية بتتأخر (وقت أقل)', () {
    final hot = PlanRequest(
      grill: refGrill,
      coal: refCoal.copyWith(kg: 2.64),
      conditions: refConditions,
      entries: [chicken],
      serveAt: serveAt,
      now: now,
    );
    final a = engine.buildPlan(request([chicken]));
    final b = engine.buildPlan(hot);
    expect(b.schedule.firstStart.isAfter(a.schedule.firstStart), isTrue);
  });

  group('تعارض المناطق', () {
    test('٦ سيخ كفتة + ٢ ستيك فوق الجمر في نفس اللحظة', () {
      final many = PlanEntry(id: 'k6', item: data.byId('kofta'), count: 6);
      final two = PlanEntry(
          id: 's2',
          item: data.byId('steak'),
          count: 2,
          doneness: Doneness.mediumRare);
      final plan = engine.buildPlan(request([many, two]));
      expect(plan.schedule.conflicts, isNotEmpty);
      final conflict = plan.schedule.conflicts.first;
      expect(conflict.zone, Zone.direct);
      expect(conflict.suggestion, ConflictSuggestion.splitBatches);
      expect(conflict.batches, greaterThanOrEqualTo(2));
      expect(plan.warnings, contains(PlanWarning.zoneConflict));
    });
  });

  test('جدولة للأمام من بداية موحّدة', () {
    final planned = [chicken, steak]
        .map((e) => engine.stages.plan(e, engine.heat.compute(
            grill: refGrill, coal: refCoal, conditions: refConditions)))
        .toList();
    final s = engine.scheduler.forward(planned, now);
    expect(s.firstStart, now);
    expect(s.serveAt, now.add(const Duration(minutes: 67, seconds: 30)));
  });
}
