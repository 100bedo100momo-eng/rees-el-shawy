import 'package:flutter/material.dart';

import '../colors.dart';
import '../icons.dart';
import '../painters/grain_painter.dart';
import '../theme.dart';
import '../typography.dart';
import 'rit_button.dart';
import 'rit_panel.dart';

/// هيكل شاشة داخلية: خلفية الحبيبات + سهم رجوع + عنوان Lalezar.
class RitScreen extends StatelessWidget {
  final String title;
  final Widget child;
  final Widget? bottom;
  final List<Widget> actions;
  const RitScreen(
      {super.key,
      required this.title,
      required this.child,
      this.bottom,
      this.actions = const []});

  @override
  Widget build(BuildContext context) {
    final p = context.rit;
    final rtl = Directionality.of(context) == TextDirection.rtl;
    return Scaffold(
      body: RitBackground(
        color: p.bg,
        grain: p.dark ? const Color(0x14FFFFFF) : const Color(0x12000000),
        emberGlow: p.dark ? 0.6 : 0.0,
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 4, 16, 0),
                child: Row(children: [
                  Semantics(
                    button: true,
                    label: 'رجوع',
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => Navigator.of(context).maybePop(),
                      child: SizedBox(
                        width: 56,
                        height: 56,
                        child: Center(
                          child: Transform.scale(
                            scaleX: rtl ? -1 : 1,
                            child: RitIcon(RitIcons.arrowNext,
                                color: p.text, size: 28, strokeWidth: 2.8),
                          ),
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                      child: Text(title,
                          style: RitText.display(p.text, size: 30))),
                  ...actions,
                ]),
              ),
              Expanded(child: child),
              if (bottom != null)
                Padding(
                    padding: const EdgeInsets.fromLTRB(16, 6, 16, 10),
                    child: bottom),
            ],
          ),
        ),
      ),
    );
  }
}

/// نافذة تأكيد بنفس شكل البوستر (بدل AlertDialog الجاهز).
Future<bool> ritConfirm(
  BuildContext context, {
  required String title,
  required String body,
  required String yes,
  String no = 'لأ، كمّل',
  bool danger = true,
}) async {
  final p = context.rit;
  final r = await showDialog<bool>(
    context: context,
    barrierColor: const Color(0xCC000000),
    builder: (ctx) => Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20),
      child: RitPanel(
        color: p.surfaceHi,
        edgeColor: danger ? p.danger : RitColors.glow,
        padding: const EdgeInsets.all(18),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(title, style: RitText.display(p.text, size: 28)),
            const SizedBox(height: 8),
            Text(body, style: RitText.body(p.textDim, size: 16)),
            const SizedBox(height: 16),
            RitButton(
                label: yes,
                kind: danger ? RitButtonKind.danger : RitButtonKind.primary,
                onPressed: () => Navigator.of(ctx).pop(true)),
            const SizedBox(height: 10),
            RitButton(
                label: no,
                kind: RitButtonKind.secondary,
                onPressed: () => Navigator.of(ctx).pop(false)),
          ],
        ),
      ),
    ),
  );
  return r ?? false;
}

/// شريحة اختيار (خيار واحد من كذا) بزوايا مقصوصة، ≥ ٤٨ بكسل ارتفاع.
class RitChoice<T> extends StatelessWidget {
  final List<(T, String)> options;
  final T value;
  final ValueChanged<T> onChanged;
  const RitChoice(
      {super.key,
      required this.options,
      required this.value,
      required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final p = context.rit;
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final o in options)
          Semantics(
            button: true,
            selected: o.$1 == value,
            label: o.$2,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => onChanged(o.$1),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                constraints: const BoxConstraints(minHeight: 48, minWidth: 64),
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                decoration: BoxDecoration(
                  color: o.$1 == value ? RitColors.ember : p.surface,
                  borderRadius: const BorderRadiusDirectional.only(
                    topStart: Radius.circular(16),
                    topEnd: Radius.circular(6),
                    bottomStart: Radius.circular(6),
                    bottomEnd: Radius.circular(16),
                  ),
                  border: Border.all(
                      color: o.$1 == value ? RitColors.glow : p.line, width: 2),
                ),
                child: Text(o.$2,
                    style: RitText.body(
                        o.$1 == value ? Colors.white : p.text,
                        size: 16,
                        weight: FontWeight.w700)),
              ),
            ),
          ),
      ],
    );
  }
}

/// عدّاد + / − بأزرار كبيرة.
class RitStepper extends StatelessWidget {
  final String valueText;
  final VoidCallback? onMinus;
  final VoidCallback? onPlus;
  const RitStepper(
      {super.key, required this.valueText, this.onMinus, this.onPlus});

  @override
  Widget build(BuildContext context) {
    final p = context.rit;
    Widget btn(String icon, VoidCallback? f, String label) => SizedBox(
          width: 60,
          child: RitButton(
              label: label,
              icon: icon,
              iconOnly: true,
              kind: RitButtonKind.secondary,
              height: 56,
              onPressed: f),
        );
    return Row(mainAxisSize: MainAxisSize.min, children: [
      btn(RitIcons.plus, onPlus, 'زوّد'),
      SizedBox(
        width: 92,
        child: Center(
            child: Text(valueText, style: RitText.digits(p.text, size: 28))),
      ),
      btn('plus_min', onMinus, 'نقّص'),
    ]);
  }
}
