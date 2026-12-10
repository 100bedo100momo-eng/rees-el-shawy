import 'dart:math' as math;

import 'coefficients.dart';
import 'cooking_data.dart';
import 'heat.dart';
import 'models.dart';

/// طلب صنف واحد في الخطة (الصنف + التفاصيل اللي اختارها المستخدم).
class PlanEntry {
  final String id;
  final FoodItem item;
  final int count;
  final double? weightG;
  final double? thicknessCm;
  final bool boneIn;
  final bool frozenThawed;
  final bool marinated;
  final Doneness doneness;

  PlanEntry({
    required this.id,
    required this.item,
    this.count = 1,
    this.weightG,
    this.thicknessCm,
    bool? boneIn,
    this.frozenThawed = false,
    this.marinated = true,
    this.doneness = Doneness.medium,
  }) : boneIn = boneIn ?? item.baseBone;

  double get footprintCm2 => item.footprintCm2 * count;
}

class PlannedStage {
  final StageSpec spec;
  final Zone zone;
  final Duration duration;
  const PlannedStage(this.spec, this.zone, this.duration);
}

class PlannedItem {
  final PlanEntry entry;
  final List<PlannedStage> stages;
  final Duration rest;

  const PlannedItem(this.entry, this.stages, this.rest);

  Duration get cookDuration =>
      stages.fold(Duration.zero, (a, s) => a + s.duration);

  /// شوي + راحة.
  Duration get total => cookDuration + rest;
}

class StagePlanner {
  final Coefficients c;
  StagePlanner(this.c);

  /// معامل السُمك: خطي للرفيعة، وتربيع للسميكة (بعد حد السُمك).
  double thicknessFactor(double t, double ref, double? threshold) {
    final floor = c.d(['cooking', 'scale_floor']);
    final exp = c.d(['cooking', 'thickness_exponent_thick']);
    double f;
    if (threshold == null || t <= threshold) {
      f = t / ref;
    } else {
      f = (threshold / ref) * math.pow(t / threshold, exp).toDouble();
    }
    return math.max(f, floor);
  }

  /// معامل الوزن: الوقت ~ الوزن^0.67 (تقريب فيزيائي لانتقال الحرارة).
  double weightFactor(double w, double ref) {
    final floor = c.d(['cooking', 'scale_floor']);
    final exp = c.d(['cooking', 'weight_exponent']);
    return math.max(math.pow(w / ref, exp).toDouble(), floor);
  }

  /// معامل الحالة: مجمد مفكوك / بعظم / متتبل.
  double conditionFactor(PlanEntry e) {
    var f = 1.0;
    if (e.frozenThawed && e.item.supportsFrozen) {
      f *= c.d(['cooking', 'frozen_thawed']);
    }
    if (e.item.supportsBone) {
      final bone = c.d(['cooking', 'bone_in']);
      if (e.boneIn && !e.item.baseBone) f *= bone;
      if (!e.boneIn && e.item.baseBone) f /= bone;
    }
    if (e.marinated) f *= c.d(['cooking', 'marinated']);
    return f;
  }

  double scaleFor(PlanEntry e, StageSpec s) {
    final item = e.item;
    switch (s.scale) {
      case ScaleKind.none:
        return 1.0;
      case ScaleKind.thickness:
        final ref = item.refThicknessCm;
        if (ref == null) return 1.0;
        return thicknessFactor(e.thicknessCm ?? ref, ref, item.thickThresholdCm);
      case ScaleKind.weight:
        final ref = item.refWeightG;
        if (ref == null) return 1.0;
        return weightFactor(e.weightG ?? ref, ref);
    }
  }

  PlannedItem plan(PlanEntry e, HeatResult heat) {
    final cond = conditionFactor(e);
    final stages = <PlannedStage>[];
    for (final s in e.item.stages) {
      var minutes = s.minutes * scaleFor(e, s) * cond;
      if (s.donenessScaled && e.item.supportsDoneness) {
        minutes *= c.d(['cooking', 'doneness_time', e.doneness.key]);
      }
      minutes *= heat.timeFactorFor(s.zone);
      stages.add(PlannedStage(s, s.zone, _dur(minutes)));
    }
    return PlannedItem(e, stages, _dur(e.item.restMin));
  }

  static Duration _dur(double minutes) =>
      Duration(seconds: (minutes * 60).round());
}
