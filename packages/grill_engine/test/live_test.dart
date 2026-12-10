import 'package:grill_engine/grill_engine.dart';
import 'package:test/test.dart';

import 'helpers.dart';

void main() {
  final c = loadCoefficients();
  final data = loadData();
  final engine = GrillEngine(c, data);
  final heat = refHeat(c);

  LiveSession session() {
    final planned = [
      PlanEntry(id: 'c1', item: data.byId('whole_chicken')),
      PlanEntry(
          id: 's1', item: data.byId('steak'), doneness: Doneness.mediumRare),
      PlanEntry(id: 'k1', item: data.byId('kofta')),
    ].map((e) => engine.stages.plan(e, heat)).toList();
    return LiveSession.fromPlanned(planned);
  }

  group('شاشة الشوي الحي (منطق)', () {
    test('المؤقت بينزل، ولما يوصل صفر بيستنى "قلبت"', () {
      final s = session();
      final k = s.byId('k1');
      expect(k.current.remainingSec, 180);
      k.tick(100);
      expect(k.current.remainingSec, 80);
      k.tick(100);
      expect(k.current.remainingSec, 0);
      expect(k.overdueSec, 20);
      expect(k.flipDue, isTrue);
    });

    test('قلبت: ينتقل للمرحلة التالية ويصفّر التأخير', () {
      final k = session().byId('k1');
      k.tick(200);
      k.flip();
      expect(k.stageIndex, 1);
      expect(k.overdueSec, 0);
      expect(k.flipDue, isFalse);
    });

    test('الإجراء القادم: قلب / نقل / سحب', () {
      final ch = session().byId('c1');
      expect(ch.nextAction, NextAction.flip);
      ch.stageIndex = 3; // جنب أيسر (غير مباشر) والتالي تحمير مباشر
      expect(ch.nextAction, NextAction.move);
      ch.stageIndex = 4;
      expect(ch.nextAction, NextAction.pull);
    });

    test('+دقيقة', () {
      final k = session().byId('k1');
      k.addSeconds(60);
      expect(k.current.remainingSec, 240);
    });

    test('إيقاف مؤقت', () {
      final k = session().byId('k1');
      k.pause();
      k.tick(50);
      expect(k.current.remainingSec, 180);
      k.resume();
      k.tick(50);
      expect(k.current.remainingSec, 130);
    });

    test('آخر مرحلة → راحة → جاهز', () {
      final st = session().byId('s1');
      for (var i = 0; i < 3; i++) {
        st.tick(10000);
        st.flip();
      }
      expect(st.status, LiveStatus.resting);
      expect(st.restRemainingSec, 300);
      st.tick(299);
      expect(st.status, LiveStatus.resting);
      st.tick(1);
      expect(st.status, LiveStatus.done);
    });

    test('تقدّم السيخ 0..1', () {
      final k = session().byId('k1');
      expect(k.progress, 0);
      k.tick(360); // نص الشوي: دور 1 وبعض الدور 2
      k.flip();
      k.tick(180);
      expect(k.progress, closeTo(0.5, 1e-9));
    });
  });

  group('تعديل طارئ (معيار القبول 3: أقل من ثانية)', () {
    final adj = EmergencyAdjuster(c);

    test('الفحم هدّى: كل الأزمنة × 1/0.8 وبسرعة', () {
      final s = session();
      final before = s.byId('c1').remainingCookSec;
      final sw = Stopwatch()..start();
      final r = adj.apply(s, EmergencyEvent.coalWeak);
      sw.stop();
      expect(sw.elapsedMilliseconds, lessThan(1000));
      expect(r.scale, closeTo(1.25, 1e-9));
      expect(s.byId('c1').remainingCookSec, closeTo(before * 1.25, 5));
      expect(r.delta, greaterThan(Duration.zero));
      expect(r.affected.length, 3);
    });

    test('الهوا زاد: النتيجة غير مؤكدة', () {
      final r = adj.apply(session(), EmergencyEvent.windUp);
      expect(r.uncertain, isTrue);
      expect(r.scale, greaterThan(1));
    });

    test('الجو بقى بارد: ١٠° أقل = +٥٪ (من ٢٠° لـ ١٠°)', () {
      final r = adj.apply(session(), EmergencyEvent.gotCold, currentTempC: 20);
      expect(r.scale, closeTo(1.05, 1e-9));
    });

    test('الراحة ما بتتأثرش', () {
      final s = session();
      final st = s.byId('s1');
      for (var i = 0; i < 3; i++) {
        st.tick(10000);
        st.flip();
      }
      adj.apply(s, EmergencyEvent.coalWeak);
      expect(st.restRemainingSec, 300);
    });

    test('قطعة اتحرقت من برّه: تتحوّل لغير مباشر وتطوّل ×2', () {
      final s = session();
      final k = s.byId('k1');
      final before = k.remainingCookSec;
      adj.apply(s, EmergencyEvent.burntOutside, itemId: 'k1');
      expect(k.burntOutside, isTrue);
      expect(k.current.zone, Zone.indirect);
      expect(k.remainingCookSec, closeTo(before * 2, 4));
      // باقي الأصناف ما اتغيّرتش
      expect(s.byId('s1').burntOutside, isFalse);
    });
  });

  group('ميزان الحرارة', () {
    const model = ThermometerModel();
    final steak = data.byId('steak');
    final t0 = DateTime(2026, 12, 10, 19, 0);

    test('السحب = الهدف - Carryover', () {
      final a = model.advise(
          item: steak, doneness: Doneness.mediumRare, currentC: 40,
          thicknessCm: 2.5);
      expect(a.targetC, 55.5);
      expect(a.carryoverC, 4);
      expect(a.pullAtC, closeTo(51.5, 1e-9));
      expect(a.reachedPull, isFalse);
    });

    test('Carryover بيزيد مع السُمك (محدود بـ ١.٥×)', () {
      expect(model.carryoverFor(steak, thicknessCm: 5), closeTo(6, 1e-9));
      expect(model.carryoverFor(steak, thicknessCm: 1), closeTo(2, 1e-9));
    });

    test('وصلت درجة السحب', () {
      final a = model.advise(
          item: steak, doneness: Doneness.mediumRare, currentC: 52);
      expect(a.reachedPull, isTrue);
      expect(a.remaining, Duration.zero);
      expect(a.overshoot, isFalse);
    });

    test('تعدّت الهدف', () {
      final a = model.advise(
          item: steak, doneness: Doneness.mediumRare, currentC: 58);
      expect(a.overshoot, isTrue);
    });

    test('تقدير الوقت المتبقي من قراءتين', () {
      final a = model.advise(
        item: steak,
        doneness: Doneness.mediumRare,
        currentC: 31.5,
        readings: [
          ThermoReading(t0, 21.5),
          ThermoReading(t0.add(const Duration(minutes: 2)), 31.5),
        ],
      );
      // 5°C/دقيقة؛ باقي 20°C لحد 51.5 ⇒ 4 دقايق
      expect(a.remaining, const Duration(minutes: 4));
    });

    test('تقدير بالتناسب لو قراءة واحدة', () {
      final a = model.advise(
        item: steak,
        doneness: Doneness.mediumRare,
        currentC: 28.25, // نص المسافة بين 5 و 51.5
        plannedCookTotalSec: 480,
      );
      expect(a.progress, closeTo(0.5, 1e-9));
      expect(a.remaining, const Duration(seconds: 240));
    });

    test('تطبيق التقدير على الصنف الحي', () {
      final k = session().byId('s1');
      k.setRemainingCookSeconds(120);
      expect(k.remainingCookSec, closeTo(120, 3));
    });
  });

  group('أمان الأكل والحاسبة', () {
    test('لحمة برّه التلاجة: ساعتين (ساعة في الصيف)', () {
      final f = FoodSafety(c);
      expect(f.check(const Duration(minutes: 30), 22), FoodSafetyStatus.ok);
      expect(f.check(const Duration(minutes: 100), 22), FoodSafetyStatus.warn);
      expect(f.check(const Duration(minutes: 121), 22), FoodSafetyStatus.discard);
      expect(f.check(const Duration(minutes: 61), 38), FoodSafetyStatus.discard);
    });

    test('حاسبة الكمية: ٦ أفراد × ٢٥٠ جم', () {
      final r = PortionCalculator(c).calculate(people: 6);
      expect(r.totalFoodKg, closeTo(1.5, 1e-9));
      expect(r.meatKg, closeTo(0.75, 1e-9));
      expect(r.chickenKg, closeTo(0.75, 1e-9));
      expect(r.charcoalKg, closeTo(1.25, 1e-9));
      expect(r.minTotalKg, closeTo(1.2, 1e-9));
      expect(r.maxTotalKg, closeTo(1.8, 1e-9));
    });
  });

  group('معامل قابل للتعديل من JSON (معيار القبول 5)', () {
    test('تغيير معامل الغطا يغيّر النتيجة بدون لمس الكود', () {
      final edited = c.withOverride(['heat', 'lid', 'closed'], 1.5);
      final h = HeatCalculator(edited).compute(
          grill: refGrill,
          coal: refCoal,
          conditions: refConditions.copyWith(lidClosed: true));
      expect(h.heatIndex, closeTo(1.5, 1e-9));
    });
  });

  group('شبك الشوّاية', () {
    final grid = GridPlanner(c);
    test('٧٠٪ كحد أقصى للاستخدام', () {
      // 2400 * 0.7 = 1680
      final ok = grid.check(refGrill, [
        Placement('a', data.byId('steak'), 4, Zone.direct),
        Placement('b', data.byId('kofta'), 5, Zone.indirect),
      ]);
      expect(ok.fits, isTrue);
      final crowded = grid.check(refGrill, [
        Placement('a', data.byId('whole_chicken'), 4, Zone.indirect),
      ]);
      expect(crowded.fits, isFalse);
      expect(crowded.issues.map((e) => e.issue), contains(GridIssue.crowded));
    });

    test('قطعة دهنية فوق الجمر = خطر لهب', () {
      final r = grid.check(refGrill, [
        Placement('a', data.byId('steak'), 1, Zone.direct),
        Placement('b', data.byId('shrimp'), 1, Zone.direct),
      ]);
      final flares =
          r.issues.where((i) => i.issue == GridIssue.flareRisk).toList();
      expect(flares.length, 1);
      expect(flares.first.entryId, 'a');
    });
  });
}
