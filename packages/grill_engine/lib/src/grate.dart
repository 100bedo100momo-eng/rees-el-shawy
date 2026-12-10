import 'cooking_data.dart';
import 'models.dart';

/// سطح الشوي: شبك مسطّح (وش وضهر بس) أو أسياخ (٣-٤ نواحي).
enum GrillSurface { grate, skewers }

final _sSide = RegExp(r'^s\d$');

/// بيحوّل الصنف لنسخة "وش وضهر" للشبك المسطّح:
///  * الأصناف اللي مراحلها s1..s4 (كفتة، كباب، دُرة، باذنجان...) بتتقسم نصّين
///    متساويين زمنيًا (وش أول ثم وش تاني) من غير ما يتغيّر إجمالي الزمن.
///  * الفرخة الكاملة: ظهر + جنب أيمن ← مرحلة "ظهر"، وصدر + جنب أيسر ← مرحلة "صدر"،
///    وتحمير الصدر النهائي زي ما هو.
///  * أي صنف تاني (ستيك، سمك...) أصلًا وش وضهر فبيرجع زي ما هو.
FoodItem twoFaceVersion(FoodItem item) {
  final stages = item.stages;
  final hasS = stages.any((s) => _sSide.hasMatch(s.side));
  final hasLR = stages.any((s) => s.side == 'right' || s.side == 'left');
  if (!hasS && !hasLR) return item;

  if (hasS) {
    final total = stages.fold<double>(0, (a, s) => a + s.minutes);
    final first = stages.first;
    final last = stages.last;
    StageSpec mk(StageSpec base, String side, String ar, String en, Zone z) =>
        StageSpec(
          id: '${base.id}_$side',
          labelAr: ar,
          labelEn: en,
          side: side,
          zone: z,
          minutes: total / 2,
          scale: first.scale,
          flipAfter: true,
          donenessScaled: first.donenessScaled,
          noteAr: first.noteAr,
        );
    // لو الصنف أصلاً مرحلتين (بطاطس بالقصدير) نحافظ على مرحلتيه.
    if (stages.length == 2) {
      return item.withStages([
        for (var i = 0; i < 2; i++)
          StageSpec(
            id: stages[i].id,
            labelAr: i == 0 ? 'الوش الأول' : 'الوش التاني',
            labelEn: i == 0 ? 'First side' : 'Second side',
            side: i == 0 ? 'face_a' : 'face_b',
            zone: stages[i].zone,
            minutes: stages[i].minutes,
            scale: stages[i].scale,
            flipAfter: stages[i].flipAfter,
            donenessScaled: stages[i].donenessScaled,
            noteAr: stages[i].noteAr,
          ),
      ]);
    }
    return item.withStages([
      mk(first, 'face_a', 'الوش الأول', 'First side', first.zone),
      mk(last, 'face_b', 'الوش التاني', 'Second side', last.zone),
    ]);
  }

  // فرخة كاملة: دمج الجنبين في الظهر/الصدر (نفس المنطقة).
  final out = <StageSpec>[];
  for (final s in stages) {
    final target = s.side == 'right'
        ? 'back'
        : (s.side == 'left' ? 'breast' : s.side);
    final idx = (s.side == 'right' || s.side == 'left')
        ? out.indexWhere((o) => o.side == target && o.zone == s.zone)
        : -1;
    if (idx >= 0) {
      final o = out[idx];
      out[idx] = StageSpec(
        id: o.id,
        labelAr: o.labelAr,
        labelEn: o.labelEn,
        side: o.side,
        zone: o.zone,
        minutes: o.minutes + s.minutes,
        scale: o.scale,
        flipAfter: o.flipAfter,
        donenessScaled: o.donenessScaled,
        noteAr: o.noteAr,
      );
    } else {
      out.add(s);
    }
  }
  return item.withStages(out);
}
