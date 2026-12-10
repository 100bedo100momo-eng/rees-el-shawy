import 'package:grill_engine/grill_engine.dart';
import 'package:test/test.dart';

import 'helpers.dart';

void main() {
  final c = loadCoefficients();
  final t0 = DateTime(2026, 12, 10, 18, 0);

  group('معدل الاحتراق', () {
    test('طبيعي ٦٠ د/كجم، بريكيت ٧٥، جوز هند ٥٠ (غطا مقفول وهوا متوسط=1)', () {
      // wind medium = 0.95 ⇒ نختبر بالهوا الساكن (1.0) والغطا المقفول (1.0)
      double rate(CoalType t) => CharcoalTracker.burnMinutesPerKg(
          c, t, true, WindLevel.still);
      expect(rate(CoalType.lump), 60);
      expect(rate(CoalType.briquette), 75);
      expect(rate(CoalType.coconut), 50);
    });

    test('الغطا المفتوح والهوا بيقللوا المدة', () {
      final base = CharcoalTracker.burnMinutesPerKg(
          c, CoalType.lump, true, WindLevel.still);
      expect(
          CharcoalTracker.burnMinutesPerKg(
              c, CoalType.lump, false, WindLevel.still),
          closeTo(base * 0.9, 1e-9));
      expect(
          CharcoalTracker.burnMinutesPerKg(
              c, CoalType.lump, true, WindLevel.strong),
          closeTo(base * 0.85, 1e-9));
    });
  });

  group('تتبّع الفحم', () {
    CharcoalTracker start() => CharcoalTracker.start(
        c: c,
        kg: 1,
        type: CoalType.lump,
        now: t0,
        lidClosed: true,
        wind: WindLevel.still);

    test('مدة الاحتراق = كيلو × المعدل', () {
      expect(start().totalBurn(), const Duration(minutes: 60));
      expect(start().remaining(t0.add(const Duration(minutes: 20))),
          const Duration(minutes: 40));
    });

    test('تنبيه قبل النفاد بـ ١٠ دقايق', () {
      final tr = start();
      expect(tr.shouldWarn(t0.add(const Duration(minutes: 49))), isFalse);
      expect(tr.shouldWarn(t0.add(const Duration(minutes: 50))), isTrue);
      expect(tr.alert(t0.add(const Duration(minutes: 55))),
          CharcoalAlert.refillSoon);
      expect(tr.alert(t0.add(const Duration(minutes: 61))),
          CharcoalAlert.burnedOut);
    });

    test('إضافة ٣٠٠ جم: تمدّ المدة وتبدأ فترة انتظار ٩ د بحرارة أقل', () {
      final at = t0.add(const Duration(minutes: 50));
      final refilled = start().addCoal(at);
      expect(refilled.remaining(at), const Duration(minutes: 10 + 18));
      expect(refilled.isSettling(at.add(const Duration(minutes: 5))), isTrue);
      expect(refilled.heatMultiplier(at.add(const Duration(minutes: 5))),
          closeTo(0.85, 1e-9));
      expect(refilled.heatMultiplier(at.add(const Duration(minutes: 10))), 1.0);
      expect(refilled.shouldWarn(at), isFalse);
    });

    test('الهوا زاد: المتبقي يقل بنسبة المعدل', () {
      final at = t0.add(const Duration(minutes: 20));
      final windy = start().withConditions(at, wind: WindLevel.strong);
      expect(windy.remaining(at).inSeconds, closeTo(40 * 60 * 0.85, 1));
    });

    test('الجزء المتبقي للشريط', () {
      expect(start().remainingFraction(t0.add(const Duration(minutes: 30))),
          closeTo(0.5, 1e-9));
    });
  });
}
