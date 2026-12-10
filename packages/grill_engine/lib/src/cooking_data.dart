import 'dart:convert';

import 'models.dart';

enum ScaleKind { none, weight, thickness }

ScaleKind scaleKindFromKey(String k) => switch (k) {
      'weight' => ScaleKind.weight,
      'thickness' => ScaleKind.thickness,
      _ => ScaleKind.none,
    };

/// مرحلة في جدول الصنف: وش/ناحية + منطقة + مدة أساسية.
class StageSpec {
  final String id;
  final String labelAr;
  final String labelEn;

  /// الوش/الناحية اللي على الجمر دلوقتي (بتتحوّل لرسم في الواجهة).
  final String side;
  final Zone zone;
  final double minutes;
  final ScaleKind scale;
  final bool flipAfter;
  final bool donenessScaled;
  final String? noteAr;

  const StageSpec({
    required this.id,
    required this.labelAr,
    required this.labelEn,
    required this.side,
    required this.zone,
    required this.minutes,
    this.scale = ScaleKind.none,
    this.flipAfter = true,
    this.donenessScaled = false,
    this.noteAr,
  });

  factory StageSpec.fromJson(Map<String, dynamic> j) => StageSpec(
        id: j['id'] as String,
        labelAr: j['label_ar'] as String,
        labelEn: (j['label_en'] ?? j['label_ar']) as String,
        side: j['side'] as String,
        zone: zoneFromKey(j['zone'] as String),
        minutes: (j['minutes'] as num).toDouble(),
        scale: scaleKindFromKey((j['scale'] ?? 'none') as String),
        flipAfter: (j['flip_after'] ?? true) as bool,
        donenessScaled: (j['doneness_scaled'] ?? false) as bool,
        noteAr: j['note_ar'] as String?,
      );
}

class FoodItem {
  final String id;
  final String nameAr;
  final String nameEn;
  final String category;
  final String art;
  final double? refWeightG;
  final double? refThicknessCm;
  final ScaleKind scaleBasis;
  final double? thickThresholdCm;
  final bool baseBone;
  final bool supportsBone;
  final bool supportsFrozen;
  final bool supportsDoneness;
  final bool fatty;
  final bool large;
  final double footprintCm2;
  final double restMin;
  final Map<String, double> targetC;
  final double carryoverC;
  final String? doneCueAr;
  final String startHint;
  final bool lidHint;
  final List<StageSpec> stages;
  final String notesAr;

  const FoodItem({
    required this.id,
    required this.nameAr,
    required this.nameEn,
    required this.category,
    required this.art,
    required this.stages,
    this.refWeightG,
    this.refThicknessCm,
    this.scaleBasis = ScaleKind.none,
    this.thickThresholdCm,
    this.baseBone = false,
    this.supportsBone = false,
    this.supportsFrozen = true,
    this.supportsDoneness = false,
    this.fatty = false,
    this.large = false,
    this.footprintCm2 = 150,
    this.restMin = 0,
    this.targetC = const {},
    this.carryoverC = 0,
    this.doneCueAr,
    this.startHint = 'direct',
    this.lidHint = false,
    this.notesAr = '',
  });

  factory FoodItem.fromJson(Map<String, dynamic> j) {
    double? n(String k) => (j[k] as num?)?.toDouble();
    return FoodItem(
      id: j['id'] as String,
      nameAr: j['name_ar'] as String,
      nameEn: (j['name_en'] ?? j['name_ar']) as String,
      category: j['category'] as String,
      art: (j['art'] ?? j['id']) as String,
      refWeightG: n('ref_weight_g'),
      refThicknessCm: n('ref_thickness_cm'),
      scaleBasis: scaleKindFromKey((j['scale_basis'] ?? 'none') as String),
      thickThresholdCm: n('thick_threshold_cm'),
      baseBone: (j['base_bone'] ?? false) as bool,
      supportsBone: (j['supports_bone'] ?? false) as bool,
      supportsFrozen: (j['supports_frozen'] ?? true) as bool,
      supportsDoneness: (j['supports_doneness'] ?? false) as bool,
      fatty: (j['fatty'] ?? false) as bool,
      large: (j['large'] ?? false) as bool,
      footprintCm2: n('footprint_cm2') ?? 150,
      restMin: n('rest_min') ?? 0,
      targetC: ((j['target_c'] ?? <String, dynamic>{}) as Map)
          .map((k, v) => MapEntry(k as String, (v as num).toDouble())),
      carryoverC: n('carryover_c') ?? 0,
      doneCueAr: j['done_cue_ar'] as String?,
      startHint: (j['start_hint'] ?? 'direct') as String,
      lidHint: (j['lid_hint'] ?? false) as bool,
      stages: ((j['stages'] ?? []) as List)
          .map((e) => StageSpec.fromJson(e as Map<String, dynamic>))
          .toList(),
      notesAr: (j['notes_ar'] ?? '') as String,
    );
  }

  /// نفس الصنف بمراحل مختلفة (لتحويل الأسياخ لشبك مثلاً).
  FoodItem withStages(List<StageSpec> newStages) => FoodItem(
        id: id,
        nameAr: nameAr,
        nameEn: nameEn,
        category: category,
        art: art,
        stages: newStages,
        refWeightG: refWeightG,
        refThicknessCm: refThicknessCm,
        scaleBasis: scaleBasis,
        thickThresholdCm: thickThresholdCm,
        baseBone: baseBone,
        supportsBone: supportsBone,
        supportsFrozen: supportsFrozen,
        supportsDoneness: supportsDoneness,
        fatty: fatty,
        large: large,
        footprintCm2: footprintCm2,
        restMin: restMin,
        targetC: targetC,
        carryoverC: carryoverC,
        doneCueAr: doneCueAr,
        startHint: startHint,
        lidHint: lidHint,
        notesAr: notesAr,
      );

  /// الهدف الداخلي حسب الاستواء (لو الصنف بيدعم الاستواء) وإلا الافتراضي.
  double? targetFor(Doneness d) {
    if (supportsDoneness && targetC.containsKey(d.key)) return targetC[d.key];
    return targetC['default'] ?? targetC[Doneness.medium.key];
  }

  double get totalBaseMinutes => stages.fold(0.0, (a, s) => a + s.minutes);

  /// قاعدة عامة للأصناف الجديدة: ١٠ دقايق لكل ٢.٥ سم (مجموع الوشين).
  factory FoodItem.generic({
    required String nameAr,
    required double thicknessCm,
    double minutesPer25cm = 10,
    double refThicknessCm = 2.5,
    bool fatty = false,
  }) {
    final perSide = minutesPer25cm / 2;
    return FoodItem(
      id: 'generic',
      nameAr: nameAr,
      nameEn: nameAr,
      category: 'other',
      art: 'steak',
      refThicknessCm: refThicknessCm,
      scaleBasis: ScaleKind.thickness,
      fatty: fatty,
      stages: [
        StageSpec(
            id: 'f1',
            labelAr: 'الوش الأول',
            labelEn: 'Face 1',
            side: 'face_a',
            zone: Zone.direct,
            minutes: perSide,
            scale: ScaleKind.thickness),
        StageSpec(
            id: 'f2',
            labelAr: 'الوش التاني',
            labelEn: 'Face 2',
            side: 'face_b',
            zone: Zone.direct,
            minutes: perSide,
            scale: ScaleKind.thickness,
            flipAfter: false),
      ],
    );
  }
}

class CookingData {
  final List<FoodItem> items;
  final double genericMinutesPer25;
  final double genericRefThickness;

  CookingData(this.items,
      {this.genericMinutesPer25 = 10, this.genericRefThickness = 2.5});

  factory CookingData.fromJsonString(String source) {
    final m = json.decode(source) as Map<String, dynamic>;
    final g = (m['generic_rule'] ?? <String, dynamic>{}) as Map<String, dynamic>;
    return CookingData(
      (m['items'] as List)
          .map((e) => FoodItem.fromJson(e as Map<String, dynamic>))
          .toList(),
      genericMinutesPer25:
          (g['minutes_per_2_5cm_total'] as num?)?.toDouble() ?? 10,
      genericRefThickness: (g['ref_thickness_cm'] as num?)?.toDouble() ?? 2.5,
    );
  }

  FoodItem byId(String id) =>
      items.firstWhere((i) => i.id == id, orElse: () => throw ArgumentError('Unknown item $id'));

  List<FoodItem> byCategory(String category) =>
      items.where((i) => i.category == category).toList();

  FoodItem generic(String nameAr, double thicknessCm, {bool fatty = false}) =>
      FoodItem.generic(
        nameAr: nameAr,
        thicknessCm: thicknessCm,
        minutesPer25cm: genericMinutesPer25,
        refThicknessCm: genericRefThickness,
        fatty: fatty,
      );
}
