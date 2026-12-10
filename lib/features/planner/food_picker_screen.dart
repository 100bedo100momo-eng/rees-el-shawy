import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/engine/engine.dart';
import '../../ui/design_system/art/food_art.dart';
import '../../ui/design_system/colors.dart';
import '../../ui/design_system/icons.dart';
import '../../ui/design_system/theme.dart';
import '../../ui/design_system/typography.dart';
import '../../ui/design_system/widgets/rit_button.dart';
import '../../ui/design_system/widgets/rit_panel.dart';
import '../../ui/design_system/widgets/rit_screen.dart';
import '../history/history_store.dart';
import '../live_cook/live_cook_controller.dart';
import '../live_cook/live_cook_screen.dart';
import 'cook_order.dart';

String donenessName(Doneness d) => switch (d) {
      Doneness.mediumRare => 'ميديم ريير',
      Doneness.medium => 'ميديم',
      Doneness.well => 'ويل دان',
    };

/// هتشوي إيه؟ اختار الأصناف وعدّدها، والتطبيق يحسب وقت البداية لكل واحد
/// عشان الكل يخلص مع بعض.
class FoodPickerScreen extends ConsumerWidget {
  const FoodPickerScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final engine = ref.watch(engineProvider);
    final order = ref.watch(cookOrderProvider);
    final ctl = ref.read(cookOrderProvider.notifier);
    final p = context.rit;
    final items = engine.data.items;

    OrderLine? line(String id) {
      for (final l in order) {
        if (l.itemId == id) return l;
      }
      return null;
    }

    final total = order.fold<int>(0, (a, l) => a + l.count);

    return RitScreen(
      title: 'هتشوي إيه؟',
      bottom: RitButton(
        label: total == 0 ? 'اختار صنف الأول' : 'يلا نشوي ($total)',
        icon: RitIcons.flame,
        height: 64,
        fontSize: 24,
        onPressed: total == 0
            ? null
            : () {
                // جلسة جديدة بالأصناف المختارة
                ref.read(activeCookProvider.notifier).set(true);
                ref.invalidate(liveCookProvider);
                Navigator.of(context).pushReplacement(MaterialPageRoute<void>(
                    builder: (_) => const LiveCookScreen()));
              },
      ),
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
        itemCount: items.length,
        separatorBuilder: (_, __) => const SizedBox(height: 10),
        itemBuilder: (_, i) {
          final it = items[i];
          final l = line(it.id);
          return RitPanel(
            cut: 12,
            cutStart: i.isEven,
            color: l != null ? p.surfaceHi : p.surface,
            edgeColor: l != null ? RitColors.glow : p.line,
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
            child: Column(children: [
              Row(children: [
                FoodArt(it.art, size: 54),
                const SizedBox(width: 12),
                Expanded(
                    child: Text(it.nameAr,
                        style: RitText.display(p.text, size: 24, height: 1.1))),
                RitStepper(
                  valueText: '${l?.count ?? 0}',
                  onMinus: l != null ? () => ctl.setCount(it.id, l.count - 1) : null,
                  onPlus: () => ctl.setCount(it.id, (l?.count ?? 0) + 1),
                ),
              ]),
              if (l != null && it.supportsDoneness) ...[
                const SizedBox(height: 10),
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: RitChoice<Doneness>(
                    options: [for (final d in Doneness.values) (d, donenessName(d))],
                    value: l.doneness,
                    onChanged: (d) => ctl.setDoneness(it.id, d),
                  ),
                ),
              ],
            ]),
          );
        },
      ),
    );
  }
}
