import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/engine/engine.dart';
import '../../ui/design_system/colors.dart';
import '../../ui/design_system/icons.dart';
import '../../ui/design_system/theme.dart';
import '../../ui/design_system/typography.dart';
import '../../ui/design_system/widgets/rit_button.dart';
import '../../ui/design_system/widgets/rit_panel.dart';
import '../../ui/design_system/widgets/rit_screen.dart';
import '../setup/cook_setup.dart';

/// حاسبة الكمية: كام كيلو لحمة وفراخ وفحم لعدد الأفراد (٢٠٠–٣٠٠ جم للفرد).
class CalculatorScreen extends ConsumerStatefulWidget {
  const CalculatorScreen({super.key});

  @override
  ConsumerState<CalculatorScreen> createState() => _CalculatorScreenState();
}

class _CalculatorScreenState extends ConsumerState<CalculatorScreen> {
  int _people = 6;
  double _grams = 250;
  double _meatShare = 0.5;

  String _kg(double v) => v.toStringAsFixed(v < 10 ? 2 : 1);

  Widget _row(RitPalette p, String label, String value, {bool big = false}) =>
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(children: [
          Expanded(
              child: Text(label,
                  style: RitText.body(p.textDim, size: big ? 17 : 15))),
          Text(value,
              style: big
                  ? RitText.display(RitColors.glow, size: 30)
                  : RitText.body(p.text, size: 18, weight: FontWeight.w700)),
        ]),
      );

  @override
  Widget build(BuildContext context) {
    final p = context.rit;
    final engine = ref.watch(engineProvider);
    final r = PortionCalculator(engine.coefficients).calculate(
        people: _people, meatShare: _meatShare, gramsPerPerson: _grams);

    Widget sect(String t, Widget w) => Padding(
          padding: const EdgeInsets.only(bottom: 18),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(t, style: RitText.display(p.text, size: 22)),
            const SizedBox(height: 8),
            w,
          ]),
        );

    return RitScreen(
      title: 'الحاسبة',
      bottom: RitButton(
        label: 'ظبّط الفحم في شوّايتي (${_kg(r.charcoalKg)} كجم)',
        icon: RitIcons.flame,
        kind: RitButtonKind.secondary,
        fontSize: 18,
        onPressed: () {
          final kg = (r.charcoalKg * 4).round() / 4;
          ref.read(cookSetupProvider.notifier).update(
              (s) => s.copyWith(coalKg: kg.clamp(0.5, 6).toDouble()));
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text('الفحم اتظبط على $kg كجم'),
            duration: const Duration(seconds: 2),
          ));
        },
      ),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
        children: [
          sect(
              'كام فرد؟',
              RitStepper(
                valueText: '$_people',
                onMinus: _people > 1 ? () => setState(() => _people--) : null,
                onPlus: _people < 60 ? () => setState(() => _people++) : null,
              )),
          sect(
              'الأكل للفرد',
              RitChoice<double>(
                options: const [(200, '٢٠٠ جم'), (250, '٢٥٠ جم'), (300, '٣٠٠ جم')],
                value: _grams,
                onChanged: (v) => setState(() => _grams = v),
              )),
          sect(
              'لحمة ولا فراخ؟',
              RitChoice<double>(
                options: const [
                  (0.3, 'أغلبه فراخ'),
                  (0.5, 'نص ونص'),
                  (0.8, 'أغلبه لحمة'),
                ],
                value: _meatShare,
                onChanged: (v) => setState(() => _meatShare = v),
              )),
          RitPanel(
            cut: 14,
            color: p.surfaceHi,
            edgeColor: RitColors.glow,
            child: Column(children: [
              _row(p, 'إجمالي الأكل', '${_kg(r.totalFoodKg)} كجم', big: true),
              Divider(color: p.line, thickness: 2),
              _row(p, 'لحمة وكفتة', '${_kg(r.meatKg)} كجم'),
              _row(p, 'فراخ', '${_kg(r.chickenKg)} كجم'),
              _row(p, 'فحم', '${_kg(r.charcoalKg)} كجم'),
              Divider(color: p.line, thickness: 2),
              _row(p, 'المدى المعقول',
                  '${_kg(r.minTotalKg)} – ${_kg(r.maxTotalKg)} كجم'),
            ]),
          ),
        ],
      ),
    );
  }
}
