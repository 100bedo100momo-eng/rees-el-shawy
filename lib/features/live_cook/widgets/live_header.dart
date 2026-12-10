import 'package:flutter/material.dart';
import 'package:rees_el_shawy/l10n/app_localizations.dart';

import '../../../core/engine/engine.dart';
import '../../../ui/design_system/colors.dart';
import '../../../ui/design_system/icons.dart';
import '../../../ui/design_system/painters/coal_bar_painter.dart';
import '../../../ui/design_system/typography.dart';
import '../../../ui/design_system/widgets/rit_panel.dart';
import '../live_cook_controller.dart';

/// الشريط العلوي: حالة الفحم + تقدير الوقت المتبقي له + وقت التقديم.
class LiveHeader extends StatefulWidget {
  final LiveCookState state;
  final VoidCallback onBack;
  const LiveHeader({super.key, required this.state, required this.onBack});

  @override
  State<LiveHeader> createState() => _LiveHeaderState();
}

class _LiveHeaderState extends State<LiveHeader>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(
      vsync: this, duration: const Duration(seconds: 3))
    ..repeat();

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  String _hhmm(DateTime t) {
    final h = t.hour % 12 == 0 ? 12 : t.hour % 12;
    return '$h:${t.minute.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.state;
    final l = AppLocalizations.of(context);
    final p = context.rit;
    final remaining = s.charcoal.remaining(s.now);
    final warn = s.charcoal.shouldWarn(s.now);
    final coalState = switch (s.coal.state) {
      CoalState.lighting => l.coalLighting,
      CoalState.halfAsh => l.coalHalfAsh,
      CoalState.fullAsh => l.coalFullAsh,
    };
    final allDone = s.session.remainingAll.inMinutes;
    final rtl = Directionality.of(context) == TextDirection.rtl;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Semantics(
              button: true,
              label: l.back,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: widget.onBack,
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
                child: Text(l.liveTitle,
                    style: RitText.display(p.text, size: 30))),
            RitStamp(
                text: l.serveAtLabel(_hhmm(s.serveAt)),
                color: RitColors.glow,
                angle: 2.5),
          ],
        ),
        const SizedBox(height: 6),
        RitPanel(
          cut: 12,
          cutStart: false,
          padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
          edgeColor: warn ? p.danger : p.line,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(children: [
                RitIcon(RitIcons.flame,
                    color: warn ? p.danger : RitColors.glow, size: 24),
                const SizedBox(width: 8),
                Expanded(
                  child: AnimatedBuilder(
                    animation: _pulse,
                    builder: (_, __) => SizedBox(
                      height: 26,
                      child: CustomPaint(
                        painter: CoalBarPainter(
                          fraction: s.charcoal.remainingFraction(s.now),
                          pulse: _pulse.value,
                          rtl: rtl,
                          warning: warn,
                        ),
                      ),
                    ),
                  ),
                ),
              ]),
              const SizedBox(height: 6),
              Row(children: [
                Text(coalState,
                    style: RitText.body(p.text, size: 14, weight: FontWeight.w700)),
                const SizedBox(width: 8),
                Text('·', style: RitText.body(p.textDim, size: 14)),
                const SizedBox(width: 8),
                Text(l.coalLeft(remaining.inMinutes),
                    style: RitText.body(warn ? p.danger : p.textDim,
                        size: 14, weight: FontWeight.w500)),
                const Spacer(),
                Text(l.allDoneIn(allDone),
                    style: RitText.body(p.textDim, size: 14, weight: FontWeight.w500)),
              ]),
            ],
          ),
        ),
      ],
    );
  }
}
