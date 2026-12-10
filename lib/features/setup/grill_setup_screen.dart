import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/engine/engine.dart';
import '../../ui/design_system/colors.dart';
import '../../ui/design_system/painters/grill_painter.dart';
import '../../ui/design_system/theme.dart';
import '../../ui/design_system/typography.dart';
import '../../ui/design_system/widgets/rit_panel.dart';
import '../../ui/design_system/widgets/rit_screen.dart';
import 'cook_setup.dart';

GrillShapeKind kindOf(GrillShape s) => switch (s) {
      GrillShape.round => GrillShapeKind.round,
      GrillShape.rect => GrillShapeKind.rect,
      GrillShape.barrel => GrillShapeKind.barrel,
      GrillShape.table => GrillShapeKind.table,
    };

String shapeName(GrillShape s) => switch (s) {
      GrillShape.round => 'مستديرة',
      GrillShape.rect => 'مستطيلة',
      GrillShape.barrel => 'برميل',
      GrillShape.table => 'ترابيزة',
    };

String sizeName(GrillSize s) => switch (s) {
      GrillSize.small => 'صغيرة',
      GrillSize.medium => 'وسط',
      GrillSize.large => 'كبيرة',
    };

/// شوّايتي: الشكل والمقاس والسطح (شبك / أسياخ) + الفحم + الجو في شاشة واحدة.
class GrillSetupScreen extends ConsumerWidget {
  const GrillSetupScreen({super.key});

  Widget _section(BuildContext c, String title, Widget body, {String? hint}) {
    final p = c.rit;
    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(title, style: RitText.display(p.text, size: 22)),
        if (hint != null)
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Text(hint, style: RitText.body(p.textDim, size: 13.5)),
          ),
        const SizedBox(height: 8),
        body,
      ]),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(cookSetupProvider);
    final ctl = ref.read(cookSetupProvider.notifier);
    final engine = ref.watch(engineProvider);
    final p = context.rit;
    final grill = s.grill(engine.coefficients);
    final heat = engine.heat
        .compute(grill: grill, coal: s.coal, conditions: s.conditions);
    final dims = s.shape == GrillShape.round
        ? 'قطر ${grill.widthCm.round()} سم'
        : '${grill.widthCm.round()}×${grill.depthCm.round()} سم';

    return RitScreen(
      title: 'شوّايتي',
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          RitPanel(
            cut: 14,
            padding: const EdgeInsets.all(12),
            color: p.surfaceHi,
            child: Row(children: [
              SizedBox(
                width: 110,
                height: 110,
                child: CustomPaint(
                  painter: GrillPainter(
                    shape: kindOf(s.shape),
                    heat: heat.glow,
                    pulse: 0.3,
                    twoZone: s.distribution == CoalDistribution.twoZone,
                    coalCount: 26,
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('${shapeName(s.shape)} · $dims',
                          style: RitText.display(p.text, size: 22)),
                      const SizedBox(height: 4),
                      Text(
                          s.surface == GrillSurface.grate
                              ? 'شبك مسطّح: وش وضهر بس'
                              : 'أسياخ: بتتقلّب على كل النواحي',
                          style: RitText.body(p.textDim, size: 14)),
                      const SizedBox(height: 4),
                      Text('الحرارة: ${switch (heat.level) {
                        HeatLevel.weak => 'ضعيفة',
                        HeatLevel.medium => 'متوسطة',
                        HeatLevel.strong => 'عالية',
                      }}',
                          style: RitText.body(RitColors.glow,
                              size: 14, weight: FontWeight.w700)),
                    ]),
              ),
            ]),
          ),
          const SizedBox(height: 18),
          _section(
              context,
              'شكل الشوّاية',
              RitChoice<GrillShape>(
                options: [for (final v in GrillShape.values) (v, shapeName(v))],
                value: s.shape,
                onChanged: (v) => ctl.update((x) => x.copyWith(shape: v)),
              )),
          _section(
              context,
              'المقاس',
              RitChoice<GrillSize>(
                options: [for (final v in GrillSize.values) (v, sizeName(v))],
                value: s.size,
                onChanged: (v) => ctl.update((x) => x.copyWith(size: v)),
              )),
          _section(
              context,
              'الأكل بيتحط على إيه؟',
              RitChoice<GrillSurface>(
                options: const [
                  (GrillSurface.grate, 'شبك (وش وضهر)'),
                  (GrillSurface.skewers, 'أسياخ (كل النواحي)'),
                ],
                value: s.surface,
                onChanged: (v) => ctl.update((x) => x.copyWith(surface: v)),
              ),
              hint: 'على الشبك الكفتة والكباب والدُرة بيتقلبوا مرة واحدة بس.'),
          _section(
              context,
              'غطا',
              RitChoice<bool>(
                options: const [(false, 'من غير غطا'), (true, 'فيها غطا')],
                value: s.hasLid,
                onChanged: (v) => ctl.update((x) => x.copyWith(hasLid: v)),
              )),
          _section(
              context,
              'كمية الفحم',
              Row(children: [
                RitStepper(
                  valueText: '${s.coalKg.toStringAsFixed(2)} كجم',
                  onMinus: s.coalKg > 0.5
                      ? () => ctl.update((x) => x.copyWith(coalKg: x.coalKg - 0.25))
                      : null,
                  onPlus: s.coalKg < 6
                      ? () => ctl.update((x) => x.copyWith(coalKg: x.coalKg + 0.25))
                      : null,
                ),
              ])),
          _section(
              context,
              'نوع الفحم',
              RitChoice<CoalType>(
                options: const [
                  (CoalType.lump, 'فحم طبيعي'),
                  (CoalType.briquette, 'بريكيت'),
                  (CoalType.coconut, 'جوز هند'),
                ],
                value: s.coalType,
                onChanged: (v) => ctl.update((x) => x.copyWith(coalType: v)),
              )),
          _section(
              context,
              'حالة الفحم',
              RitChoice<CoalState>(
                options: const [
                  (CoalState.lighting, 'لسه بيولّع'),
                  (CoalState.halfAsh, 'نص رمادي'),
                  (CoalState.fullAsh, 'رمادي كامل'),
                ],
                value: s.coalState,
                onChanged: (v) => ctl.update((x) => x.copyWith(coalState: v)),
              )),
          _section(
              context,
              'توزيع الفحم',
              RitChoice<CoalDistribution>(
                options: const [
                  (CoalDistribution.twoZone, 'منطقتين (مباشر + غير مباشر)'),
                  (CoalDistribution.even, 'متوزّع على الشبك كله'),
                ],
                value: s.distribution,
                onChanged: (v) => ctl.update((x) => x.copyWith(distribution: v)),
              )),
          _section(
              context,
              'الهوا',
              RitChoice<WindLevel>(
                options: const [
                  (WindLevel.still, 'ساكن'),
                  (WindLevel.medium, 'متوسط'),
                  (WindLevel.strong, 'قوي'),
                ],
                value: s.wind,
                onChanged: (v) => ctl.update((x) => x.copyWith(wind: v)),
              )),
          _section(
              context,
              'درجة الحرارة برّه',
              RitStepper(
                valueText: '${s.tempC.round()}°',
                onMinus: s.tempC > -5
                    ? () => ctl.update((x) => x.copyWith(tempC: x.tempC - 1))
                    : null,
                onPlus: s.tempC < 48
                    ? () => ctl.update((x) => x.copyWith(tempC: x.tempC + 1))
                    : null,
              )),
        ],
      ),
    );
  }
}
