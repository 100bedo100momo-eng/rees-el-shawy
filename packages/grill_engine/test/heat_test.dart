import 'dart:math' as math;

import 'package:grill_engine/grill_engine.dart';
import 'package:test/test.dart';

import 'helpers.dart';

void main() {
  final c = loadCoefficients();

  group('مؤشر الحرارة', () {
    test('الإعداد المرجعي = 1.0', () {
      final h = refHeat(c);
      expect(h.heatIndex, closeTo(1.0, 1e-9));
      expect(h.timeFactor, closeTo(1.0, 1e-9));
      expect(h.level, HeatLevel.medium);
    });

    test('مساحة الشبك: مستديرة ومستطيلة', () {
      const round =
          GrillProfile(name: 'r', shape: GrillShape.round, widthCm: 57);
      expect(round.areaCm2, closeTo(math.pi * 28.5 * 28.5, 1e-6));
      expect(refGrill.areaCm2, 2400);
    });

    test('مقاس جاهز من coefficients.json', () {
      final g = GrillProfile.preset(
          name: 'وسط',
          shape: GrillShape.rect,
          size: GrillSize.medium,
          coefficients: c);
      expect(g.widthCm, 60);
      expect(g.depthCm, 40);
    });

    test('معامل نوع الفحم', () {
      expect(refHeat(c, coal: refCoal.copyWith(type: CoalType.lump)).heatIndex,
          closeTo(1.15, 1e-9));
      expect(
          refHeat(c, coal: refCoal.copyWith(type: CoalType.coconut)).heatIndex,
          closeTo(0.95, 1e-9));
    });

    test('معامل حالة الفحم', () {
      expect(
          refHeat(c, coal: refCoal.copyWith(state: CoalState.lighting))
              .heatIndex,
          closeTo(0.6, 1e-9));
      expect(
          refHeat(c, coal: refCoal.copyWith(state: CoalState.halfAsh))
              .heatIndex,
          closeTo(0.85, 1e-9));
    });

    test('التناقص المتأخر بعد ٤٥ دقيقة', () {
      expect(refHeat(c, minutes: 30).heatIndex, closeTo(1.0, 1e-9));
      // 75 دقيقة: 1 - 0.012 * 30 = 0.64
      expect(refHeat(c, minutes: 75).heatIndex, closeTo(0.64, 1e-9));
      // لا ينزل عن الحد الأدنى 0.4
      expect(refHeat(c, minutes: 500).heatIndex, closeTo(0.4, 1e-9));
    });

    test('معامل البُعد: واطي/وسط/عالي + ضبط يدوي بالاستيفاء', () {
      expect(refHeat(c, grill: refGrill.copyWith(gridHeightCm: 8)).heatIndex,
          closeTo(1.25, 1e-9));
      expect(refHeat(c, grill: refGrill.copyWith(gridHeightCm: 18)).heatIndex,
          closeTo(0.8, 1e-9));
      // 10 سم: بين 8 (1.25) و 12 (1.0) → 1.125
      expect(refHeat(c, grill: refGrill.copyWith(gridHeightCm: 10)).heatIndex,
          closeTo(1.125, 1e-9));
      // خارج النطاق: يتثبّت على الطرف
      expect(refHeat(c, grill: refGrill.copyWith(gridHeightCm: 30)).heatIndex,
          closeTo(0.8, 1e-9));
    });

    test('معامل الغطا: مقفول 1.2 (لو الشوّاية ليها غطا)', () {
      final closed = refConditions.copyWith(lidClosed: true);
      expect(refHeat(c, cond: closed).heatIndex, closeTo(1.2, 1e-9));
      final noLid = refGrill.copyWith(hasLid: false);
      expect(refHeat(c, grill: noLid, cond: closed).heatIndex,
          closeTo(1.0, 1e-9));
    });

    test('غطا مقفول من غير فتحات تهوية = تحذير', () {
      final h = refHeat(c,
          grill: refGrill.copyWith(hasVents: false),
          cond: refConditions.copyWith(lidClosed: true));
      expect(h.warnings, contains(HeatWarning.closedWithoutVents));
    });

    test('معامل الهوا + تحذير عدم اليقين', () {
      final still = refHeat(c, cond: refConditions.copyWith(wind: WindLevel.still));
      expect(still.heatIndex, closeTo(0.95, 1e-9));
      expect(still.windUncertain, isFalse);
      final strong =
          refHeat(c, cond: refConditions.copyWith(wind: WindLevel.strong));
      expect(strong.heatIndex, closeTo(1.1, 1e-9));
      expect(strong.windUncertain, isTrue);
    });

    test('حرارة الجو: كل ١٠° تحت ٢٠° = +٥٪ وقت', () {
      expect(refHeat(c, cond: refConditions.copyWith(tempC: 30)).timeFactor,
          closeTo(1.0, 1e-9));
      expect(refHeat(c, cond: refConditions.copyWith(tempC: 10)).timeFactor,
          closeTo(1.05, 1e-9));
      expect(refHeat(c, cond: refConditions.copyWith(tempC: 0)).timeFactor,
          closeTo(1.10, 1e-9));
    });

    test('كثافة الفحم: الضعف = حرارة أعلى (وقت أقل)', () {
      final h = refHeat(c, coal: refCoal.copyWith(kg: 2.64));
      expect(h.heatIndex, closeTo(2.0, 1e-9));
      expect(h.timeFactor, closeTo(0.5, 1e-9));
    });

    test('عامل الزمن بيتثبّت في حدود المنطق', () {
      final h = refHeat(c, coal: refCoal.copyWith(kg: 0.05));
      expect(h.timeFactor, lessThanOrEqualTo(2.2));
      expect(h.warnings, contains(HeatWarning.lowHeat));
    });

    test('توزيع متساوي = اقتراح كومة على جنب', () {
      final h = refHeat(c,
          coal: refCoal.copyWith(distribution: CoalDistribution.even));
      expect(h.warnings, contains(HeatWarning.suggestTwoZone));
      expect(h.timeFactorFor(Zone.indirect),
          lessThan(h.timeFactorFor(Zone.direct)));
    });
  });
}
