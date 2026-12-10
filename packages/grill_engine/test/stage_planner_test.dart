import 'dart:math' as math;

import 'package:grill_engine/grill_engine.dart';
import 'package:test/test.dart';

import 'helpers.dart';

void main() {
  final c = loadCoefficients();
  final data = loadData();
  final planner = StagePlanner(c);
  final h = refHeat(c);

  PlanEntry entry(String id, {String? itemId, double? w, double? t, Doneness? d,
      bool? bone, bool frozen = false, int count = 1}) =>
    PlanEntry(
        id: id,
        item: data.byId(itemId ?? id),
        weightG: w,
        thicknessCm: t,
        doneness: d ?? Doneness.medium,
        boneIn: bone,
        frozenThawed: frozen,
        count: count);

  group('جدول الأوقات المبدئي (cooking_data.json)', () {
    test('إجمالي كل صنف داخل النطاق المكتوب في المواصفات', () {
      const ranges = {
        'whole_chicken': [55, 70],
        'half_chicken': [35, 45],
        'breast_quarter': [25, 30],
        'leg_quarter': [30, 38],
        'panee': [12, 16],
        'steak': [7, 9],
        'lamb_chops': [8, 12],
        'kebab': [8, 12],
        'kofta': [10, 14],
        'tarb': [5, 6],
        'liver': [5, 6],
        'lamb_shoulder': [90, 120],
        'whole_fish': [13, 16],
        'fish_fillet': [6, 8],
        'shrimp': [4, 6],
        'corn': [10, 15],
        'eggplant': [25, 30],
        'foil_potato': [40, 50],
        'pepper_tomato': [6, 8],
      };
      ranges.forEach((id, r) {
        final total = data.byId(id).totalBaseMinutes;
        expect(total, inInclusiveRange(r[0], r[1]), reason: id);
      });
    });

    test('الفرخة الكاملة: ظهر → صدر → أيمن → أيسر → تحمير', () {
      final s = data.byId('whole_chicken').stages;
      expect(s.map((e) => e.side).toList(),
          ['back', 'breast', 'right', 'left', 'breast']);
      expect(s.map((e) => e.zone).toList(), [
        Zone.indirect,
        Zone.indirect,
        Zone.indirect,
        Zone.indirect,
        Zone.direct
      ]);
      expect(data.byId('whole_chicken').restMin, inInclusiveRange(10, 15));
    });

    test('درجات الحرارة المستهدفة', () {
      expect(data.byId('whole_chicken').targetFor(Doneness.medium), 74);
      expect(data.byId('kofta').targetFor(Doneness.medium), 71);
      expect(data.byId('steak').targetFor(Doneness.mediumRare),
          inInclusiveRange(54, 57));
      expect(data.byId('steak').targetFor(Doneness.medium),
          inInclusiveRange(60, 63));
      expect(data.byId('steak').targetFor(Doneness.well), 71);
      expect(data.byId('whole_fish').targetFor(Doneness.medium), 63);
    });
  });

  group('معامل السُمك والوزن', () {
    test('سُمك مرجعي = 1', () {
      expect(planner.thicknessFactor(2.5, 2.5, 3), closeTo(1, 1e-9));
    });
    test('خطي للرفيع', () {
      expect(planner.thicknessFactor(1.25, 2.5, 3), closeTo(0.5, 1e-9));
    });
    test('تربيع للسميك (بعد الحد) ومتصل عند الحد', () {
      expect(planner.thicknessFactor(3, 2.5, 3), closeTo(1.2, 1e-9));
      expect(planner.thicknessFactor(4, 2.5, 3),
          closeTo(1.2 * math.pow(4 / 3, 2), 1e-9));
    });
    test('الوزن: ^0.67', () {
      expect(planner.weightFactor(1350, 1350), closeTo(1, 1e-9));
      expect(planner.weightFactor(2700, 1350),
          closeTo(math.pow(2, 0.67).toDouble(), 1e-9));
    });
  });

  group('معامل الحالة', () {
    test('مجمد مفكوك +10٪', () {
      final base = planner.plan(entry('panee'), h);
      final frozen = planner.plan(entry('panee', frozen: true), h);
      expect(frozen.cookDuration.inSeconds / base.cookDuration.inSeconds,
          closeTo(1.1, 0.002));
    });
    test('بعظم +15٪ لو الصنف الأساسي من غير عظم، و-15٪ للعكس', () {
      final withBone = planner.plan(entry('half_chicken'), h); // الأساس بعظم
      final noBone = planner.plan(entry('half_chicken', bone: false), h);
      expect(withBone.cookDuration.inSeconds / noBone.cookDuration.inSeconds,
          closeTo(1.15, 0.002));
    });
    test('متتبل بمخلل +0٪', () {
      final a = planner.plan(entry('steak'), h);
      final b = PlanEntry(
          id: 'x', item: data.byId('steak'), marinated: false);
      expect(planner.plan(b, h).cookDuration, a.cookDuration);
    });
    test('درجة الاستواء بتغيّر وقت الوشين', () {
      final mr = planner.plan(entry('steak', d: Doneness.mediumRare), h);
      final well = planner.plan(entry('steak', d: Doneness.well), h);
      // وشين × 3.5 د = 7د + 1د حروف
      expect(mr.cookDuration, const Duration(minutes: 8));
      expect(well.stages[0].duration.inSeconds, (3.5 * 1.6 * 60).round());
    });
  });

  group('عامل الزمن على المراحل', () {
    test('حرارة ضعيفة = وقت أطول بنفس النسبة', () {
      final weak = refHeat(c,
          coal: refCoal.copyWith(state: CoalState.lighting)); // 0.6
      final p = planner.plan(entry('kofta'), weak);
      expect(p.stages.first.duration.inSeconds, (3 * 60 / 0.6).round());
    });
    test('سُمك الكفتة 3.5 سم يطوّل المراحل', () {
      final thin = planner.plan(entry('kofta'), h);
      final thick = planner.plan(entry('kofta', t: 3.5), h);
      expect(thick.cookDuration, greaterThan(thin.cookDuration));
    });
  });

  group('قاعدة عامة للأصناف الجديدة', () {
    test('١٠ دقايق لكل ٢.٥ سم (مجموع الوشين)', () {
      final item = data.generic('صنف جديد', 2.5);
      final p = planner.plan(PlanEntry(id: 'g', item: item, thicknessCm: 2.5), h);
      expect(p.cookDuration, const Duration(minutes: 10));
      final thick = planner.plan(PlanEntry(id: 'g', item: item, thicknessCm: 5), h);
      expect(thick.cookDuration, const Duration(minutes: 20));
    });
  });
}
