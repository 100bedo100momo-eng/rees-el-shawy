import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../ui/design_system/art/food_art.dart';
import '../../ui/design_system/colors.dart';
import '../../ui/design_system/icons.dart';
import '../../ui/design_system/theme.dart';
import '../../ui/design_system/typography.dart';
import '../../ui/design_system/widgets/rit_button.dart';
import '../../ui/design_system/widgets/rit_panel.dart';
import '../../ui/design_system/widgets/rit_screen.dart';
import 'history_store.dart';

String niceDate(DateTime d) {
  const months = [
    'يناير', 'فبراير', 'مارس', 'أبريل', 'مايو', 'يونيو',
    'يوليو', 'أغسطس', 'سبتمبر', 'أكتوبر', 'نوفمبر', 'ديسمبر'
  ];
  final h = d.hour % 12 == 0 ? 12 : d.hour % 12;
  final ap = d.hour < 12 ? 'ص' : 'م';
  return '${d.day} ${months[d.month - 1]} · $h:${d.minute.toString().padLeft(2, '0')} $ap';
}

/// السجل: كل شوية وتقييمها بالنجوم.
class HistoryScreen extends ConsumerWidget {
  const HistoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.rit;
    final list = ref.watch(historyProvider);
    final ctl = ref.read(historyProvider.notifier);

    return RitScreen(
      title: 'السجل',
      bottom: list.isEmpty
          ? null
          : RitButton(
              label: 'مسح السجل',
              kind: RitButtonKind.ghost,
              height: 56,
              onPressed: () => ctl.clear()),
      child: list.isEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  RitIcon(RitIcons.flame, size: 56, color: p.textDim),
                  const SizedBox(height: 12),
                  Text('لسه ماشويتش حاجة',
                      style: RitText.display(p.text, size: 26)),
                  const SizedBox(height: 6),
                  Text('أول ما تخلّص شوية هتلاقيها هنا وتقيّمها.',
                      textAlign: TextAlign.center,
                      style: RitText.body(p.textDim, size: 15)),
                ]),
              ),
            )
          : ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              itemCount: list.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (_, i) {
                final e = list[i];
                return RitPanel(
                  cut: 12,
                  cutStart: i.isEven,
                  color: i.isEven ? p.surfaceHi : p.surface,
                  padding: const EdgeInsets.all(12),
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(children: [
                          SizedBox(
                            width: 40.0 + 22 * (e.arts.take(3).length - 1).clamp(0, 2),
                            height: 44,
                            child: Stack(children: [
                              for (var k = 0; k < e.arts.take(3).length; k++)
                                PositionedDirectional(
                                    start: 22.0 * k,
                                    child: FoodArt(e.arts[k], size: 42)),
                            ]),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                              child: Text(niceDate(e.at),
                                  style: RitText.body(p.textDim, size: 14))),
                          Text(e.finished ? 'خلصت' : 'اتلغت',
                              style: RitText.body(
                                  e.finished ? p.ok : p.danger,
                                  size: 14,
                                  weight: FontWeight.w700)),
                        ]),
                        const SizedBox(height: 8),
                        Text(e.names.join(' + '),
                            style: RitText.display(p.text, size: 22, height: 1.2)),
                        const SizedBox(height: 2),
                        Text('${e.minutes} دقيقة',
                            style: RitText.body(p.textDim, size: 13.5)),
                        if (e.finished) ...[
                          const SizedBox(height: 6),
                          Row(children: [
                            for (var s = 1; s <= 5; s++)
                              GestureDetector(
                                behavior: HitTestBehavior.opaque,
                                onTap: () => ctl.rate(e, s, e.note),
                                child: SizedBox(
                                  width: 48,
                                  height: 48,
                                  child: Center(
                                    child: RitIcon(RitIcons.star,
                                        size: 28,
                                        color: (e.stars ?? 0) >= s
                                            ? RitColors.glow
                                            : p.line),
                                  ),
                                ),
                              ),
                          ]),
                        ],
                      ]),
                );
              },
            ),
    );
  }
}
