import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/engine/engine.dart';
import '../../ui/design_system/art/food_art.dart';
import '../../ui/design_system/colors.dart';
import '../../ui/design_system/icons.dart';
import '../../ui/design_system/theme.dart';
import '../../ui/design_system/typography.dart';
import '../../ui/design_system/widgets/rit_panel.dart';
import '../../ui/design_system/widgets/rit_screen.dart';

const _safety = [
  'اشوي في الهوا الطلق بس. الفحم بيطلّع أول أكسيد الكربون القاتل، ممنوع جوّه البيت أو البلكونة المقفولة.',
  'أي لحمة برّه التلاجة أكتر من ساعتين (ساعة في الصيف) ماتتاكلش.',
  'سكينة وطبق للني وسكينة وطبق للمستوي. ماتخلطهمش أبدًا.',
  'لو اللهب علي من الدهن: انقل القطعة لجنب أو رشّ شوية مية، وماتسيبهاش.',
  'ماتحطش مية على الفحم الوليع، وماتستخدمش بنزين أو كحول في الولاعة.',
];

const _habits = [
  'استنى الفحم يبقى رمادي من فوق قبل ما تحط الأكل (٢٠–٣٠ دقيقة).',
  'سيب ناحية من الشوّاية من غير فحم: دي منطقة الأمان للقطع اللي هتتحرق.',
  'اطلع اللحمة من التلاجة ١٥–٢٠ دقيقة قبل الشوي، وناشفها بمنديل.',
  'ماتضغطش على الستيك أو الكفتة بالسكينة، العصاير بتهرب.',
  'الراحة بعد الشوي مش رفاهية: بتكمّل الاستواء وبتحافظ على العصارة.',
];

/// نصايح: درجات الاستواء الآمنة + عادات + الأمان.
class TipsScreen extends ConsumerWidget {
  const TipsScreen({super.key});

  String _temps(FoodItem i) {
    final t = i.targetC;
    if (t.isEmpty) return '';
    if (t.containsKey('default')) return '${t['default']!.round()}°';
    String f(String k, String n) =>
        t.containsKey(k) ? '$n ${t[k]!.round()}°' : '';
    return [
      f('medium_rare', 'ميديم ريير'),
      f('medium', 'ميديم'),
      f('well', 'ويل'),
    ].where((e) => e.isNotEmpty).join(' · ');
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.rit;
    final data = ref.watch(engineProvider).data;
    final withTemp = data.items.where((i) => i.targetC.isNotEmpty).toList();

    Widget head(String t) => Padding(
          padding: const EdgeInsets.only(top: 6, bottom: 10),
          child: Text(t, style: RitText.display(p.text, size: 26)),
        );

    Widget bullet(String t, {Color? icon, String ic = RitIcons.check}) => Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: RitIcon(ic, size: 22, color: icon ?? RitColors.glow),
            ),
            const SizedBox(width: 10),
            Expanded(child: Text(t, style: RitText.body(p.text, size: 15.5))),
          ]),
        );

    return RitScreen(
      title: 'النصايح',
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 6, 16, 24),
        children: [
          head('درجة الحرارة من جوّه'),
          RitPanel(
            cut: 14,
            padding: const EdgeInsets.fromLTRB(14, 8, 14, 8),
            child: Column(children: [
              for (final i in withTemp)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Row(children: [
                    FoodArt(i.art, size: 40),
                    const SizedBox(width: 10),
                    Expanded(
                        child: Text(i.nameAr,
                            style: RitText.body(p.text, size: 16, weight: FontWeight.w700))),
                    Text(_temps(i),
                        style: RitText.body(RitColors.glow,
                            size: 14.5, weight: FontWeight.w700)),
                  ]),
                ),
              const SizedBox(height: 4),
              Text('اسحب القطعة قبل الهدف بـ٣–٥ درجات، لأن الحرارة بتكمّل ترتفع وهي بترتاح.',
                  style: RitText.body(p.textDim, size: 13.5)),
            ]),
          ),
          head('عادات الشوّاي الشاطر'),
          for (final t in _habits) bullet(t),
          head('الأمان'),
          RitPanel(
            cut: 14,
            edgeColor: p.danger,
            child: Column(children: [
              for (final t in _safety) bullet(t, icon: p.danger, ic: RitIcons.warn),
            ]),
          ),
        ],
      ),
    );
  }
}
