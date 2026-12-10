import 'dart:io';

import 'package:grill_engine/grill_engine.dart';

Coefficients loadCoefficients() => Coefficients.fromJsonString(
    File('../../assets/data/coefficients.json').readAsStringSync());

CookingData loadData() => CookingData.fromJsonString(
    File('../../assets/data/cooking_data.json').readAsStringSync());

/// شوّاية مستطيلة ٦٠×٤٠ (٢٤٠٠ سم²) + ١.٣٢ كجم بريكيت رمادي كامل + هوا متوسط +
/// ٢٠° = مؤشر حرارة 1.0 بالظبط (عامل زمن = 1.0).
const refGrill = GrillProfile(
  name: 'مرجعية',
  shape: GrillShape.rect,
  widthCm: 60,
  depthCm: 40,
  gridHeightCm: 12,
  hasLid: true,
  hasVents: true,
);

const refCoal = CoalSetup(
  kg: 1.32,
  type: CoalType.briquette,
  state: CoalState.fullAsh,
  distribution: CoalDistribution.twoZone,
);

const refConditions = Conditions(
  lidClosed: false,
  wind: WindLevel.medium,
  tempC: 20,
);

HeatResult refHeat(Coefficients c,
        {GrillProfile? grill,
        CoalSetup? coal,
        Conditions? cond,
        double minutes = 0,
        double extra = 1.0}) =>
    HeatCalculator(c).compute(
      grill: grill ?? refGrill,
      coal: coal ?? refCoal,
      conditions: cond ?? refConditions,
      minutesBurning: minutes,
      extraHeat: extra,
    );
