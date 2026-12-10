import 'coefficients.dart';
import 'models.dart';

enum HeatWarning {
  /// الهوا الشديد بيزوّد الجمر لكن بيهرّب حرارة: نتيجة غير مؤكدة.
  windUncertain,

  /// الفحم موزّع بالتساوي: يُفضّل كومة على جنب لمنطقتين.
  suggestTwoZone,

  /// الحرارة واطية جدًا.
  lowHeat,

  /// غطا مقفول من غير فتحات تهوية: النار ممكن تطفي.
  closedWithoutVents,
}

enum HeatLevel { weak, medium, strong }

class HeatResult {
  final double densityGPerCm2;
  final double heatIndex;

  /// مضروب في كل أوقات الجدول الأساسي. 1.0 = حرارة متوسطة قياسية.
  final double timeFactor;
  final double tempTimeMultiplier;
  final Map<String, double> factors;
  final Map<Zone, double> zoneMultiplier;
  final List<HeatWarning> warnings;

  const HeatResult({
    required this.densityGPerCm2,
    required this.heatIndex,
    required this.timeFactor,
    required this.tempTimeMultiplier,
    required this.factors,
    required this.zoneMultiplier,
    required this.warnings,
  });

  bool get windUncertain => warnings.contains(HeatWarning.windUncertain);

  double timeFactorFor(Zone zone) => timeFactor * (zoneMultiplier[zone] ?? 1.0);

  HeatLevel get level => heatIndex < 0.75
      ? HeatLevel.weak
      : (heatIndex < 1.15 ? HeatLevel.medium : HeatLevel.strong);

  /// 0..1 لتوهّج الجمر في الرسم.
  double get glow => ((heatIndex - 0.35) / 1.25).clamp(0.0, 1.0).toDouble();
}

class HeatCalculator {
  final Coefficients c;
  HeatCalculator(this.c);

  /// مؤشر الحرارة وعامل الزمن (القسم 3.1 في المواصفات).
  ///
  /// [minutesBurning]: بقاله قد إيه الفحم مولّع (للتناقص المتأخر).
  /// [extraHeat]: مضاعف إضافي للتعديلات الطارئة / فترة الانتظار بعد إضافة الفحم.
  HeatResult compute({
    required GrillProfile grill,
    required CoalSetup coal,
    required Conditions conditions,
    double minutesBurning = 0,
    double extraHeat = 1.0,
  }) {
    final density = coal.grams / grill.areaCm2;
    final typeF = c.d(['heat', 'coal_type', coal.type.key]);
    final clampR = c.dl(['heat', 'density_ratio_clamp']);
    final ratio = ((density * typeF) / c.d(['heat', 'reference_density_g_cm2']))
        .clamp(clampR[0], clampR[1])
        .toDouble();

    var stateF = c.d(['heat', 'coal_state', coal.state.key]);
    final fadeStart = c.d(['heat', 'late_fade', 'start_min']);
    if (minutesBurning > fadeStart) {
      final fade = (1 -
              c.d(['heat', 'late_fade', 'per_min']) *
                  (minutesBurning - fadeStart))
          .clamp(c.d(['heat', 'late_fade', 'floor']), 1.0)
          .toDouble();
      stateF *= fade;
    }

    final heightF =
        _interp(c.pairs(['heat', 'grid_height_cm_points']), grill.gridHeightCm);
    final lidF = (conditions.lidClosed && grill.hasLid)
        ? c.d(['heat', 'lid', 'closed'])
        : c.d(['heat', 'lid', 'open']);
    final windF = c.d(['heat', 'wind', conditions.wind.key]);

    final hi = ratio * stateF * heightF * lidF * windF * extraHeat;

    final refC = c.d(['heat', 'temperature', 'ref_c']);
    final step = c.d(['heat', 'temperature', 'step_c']);
    final per = c.d(['heat', 'temperature', 'time_per_step']);
    final steps = conditions.tempC < refC ? (refC - conditions.tempC) / step : 0;
    final tempMult = 1 + per * steps;

    final clampT = c.dl(['heat', 'time_factor_clamp']);
    final timeFactor = (tempMult / hi).clamp(clampT[0], clampT[1]).toDouble();

    final dist = coal.distribution.key;
    final zoneMult = {
      Zone.direct: c.d(['heat', 'distribution_zone_time', dist, 'direct']),
      Zone.indirect: c.d(['heat', 'distribution_zone_time', dist, 'indirect']),
    };

    final warnings = <HeatWarning>[];
    if (conditions.wind.key == c.s(['heat', 'wind_uncertain_from']) ||
        conditions.wind == WindLevel.strong) {
      warnings.add(HeatWarning.windUncertain);
    }
    if (coal.distribution == CoalDistribution.even) {
      warnings.add(HeatWarning.suggestTwoZone);
    }
    if (hi < 0.6) warnings.add(HeatWarning.lowHeat);
    if (conditions.lidClosed && grill.hasLid && !grill.hasVents) {
      warnings.add(HeatWarning.closedWithoutVents);
    }

    return HeatResult(
      densityGPerCm2: density,
      heatIndex: hi,
      timeFactor: timeFactor,
      tempTimeMultiplier: tempMult,
      factors: {
        'density_ratio': ratio,
        'coal_state': stateF,
        'grid_height': heightF,
        'lid': lidF,
        'wind': windF,
        'extra': extraHeat,
      },
      zoneMultiplier: zoneMult,
      warnings: warnings,
    );
  }

  static double _interp(List<List<double>> pts, double x) {
    if (x <= pts.first[0]) return pts.first[1];
    if (x >= pts.last[0]) return pts.last[1];
    for (var i = 0; i < pts.length - 1; i++) {
      final a = pts[i];
      final b = pts[i + 1];
      if (x >= a[0] && x <= b[0]) {
        final t = (x - a[0]) / (b[0] - a[0]);
        return a[1] + (b[1] - a[1]) * t;
      }
    }
    return pts.last[1];
  }
}
