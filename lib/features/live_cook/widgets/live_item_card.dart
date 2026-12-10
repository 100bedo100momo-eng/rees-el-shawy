import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:rees_el_shawy/l10n/app_localizations.dart';

import '../../../core/engine/engine.dart';
import '../../../ui/design_system/art/food_art.dart';
import '../../../ui/design_system/colors.dart';
import '../../../ui/design_system/icons.dart';
import '../../../ui/design_system/painters/flip_indicator.dart';
import '../../../ui/design_system/painters/ring_timer_painter.dart';
import '../../../ui/design_system/painters/skewer_painter.dart';
import '../../../ui/design_system/typography.dart';
import '../../../ui/design_system/widgets/rit_button.dart';
import '../../../ui/design_system/widgets/rit_panel.dart';
import '../face_map.dart';

String fmtClock(int totalSec) {
  final s = totalSec < 0 ? 0 : totalSec;
  final m = s ~/ 60;
  final r = s % 60;
  return '${m.toString().padLeft(2, '0')}:${r.toString().padLeft(2, '0')}';
}

/// كارت صنف واحد في الشوي الحي.
class LiveItemCard extends StatefulWidget {
  final LiveItem item;
  final Duration? startsIn; // لو لسه مستني
  final VoidCallback onFlip;
  final VoidCallback onPlusMinute;
  final VoidCallback onPause;
  final VoidCallback onStartNow;
  final VoidCallback? onRemove;

  const LiveItemCard({
    super.key,
    required this.item,
    required this.onFlip,
    required this.onPlusMinute,
    required this.onPause,
    required this.onStartNow,
    this.onRemove,
    this.startsIn,
  });

  @override
  State<LiveItemCard> createState() => _LiveItemCardState();
}

class _LiveItemCardState extends State<LiveItemCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 1100))
    ..repeat();

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  bool get _ar => Localizations.localeOf(context).languageCode == 'ar';

  String _stageLabel(StageSpec s) => _ar ? s.labelAr : s.labelEn;
  String _itemName(FoodItem i) => _ar ? i.nameAr : i.nameEn;

  @override
  Widget build(BuildContext context) {
    final it = widget.item;
    final l = AppLocalizations.of(context);
    final p = context.rit;
    final urgent = it.flipDue;
    final resting = it.status == LiveStatus.resting;
    final done = it.status == LiveStatus.done;
    final waiting = it.status == LiveStatus.waiting;

    final edge = urgent
        ? RitColors.glow
        : (resting || done ? p.ok : p.line);

    return GestureDetector(
      onHorizontalDragEnd: (d) {
        // Swipe للتقليب: سحبة سريعة في أي اتجاه
        if (it.isCooking && d.velocity.pixelsPerSecond.dx.abs() > 500) {
          widget.onFlip();
        }
      },
      child: AnimatedBuilder(
        animation: _pulse,
        builder: (_, child) => RitPanel(
          color: urgent ? Color.lerp(p.surface, RitColors.ember, 0.10 + 0.07 * math.sin(_pulse.value * 2 * math.pi)) : p.surface,
          edgeColor: edge,
          padding: const EdgeInsets.fromLTRB(14, 14, 14, 10),
          child: child!,
        ),
        child: waiting
            ? _buildWaiting(context, l, p)
            : _buildActive(context, l, p, urgent, resting, done),
      ),
    );
  }

  Widget _header(BuildContext context, AppLocalizations l, RitPalette p) {
    final it = widget.item;
    return Row(
      children: [
        FoodArt(it.entry.item.art, size: 40, semanticLabel: _itemName(it.entry.item)),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                  it.entry.count > 1
                      ? '${_itemName(it.entry.item)}  ×${it.entry.count}'
                      : _itemName(it.entry.item),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: RitText.display(p.text, size: 24)),
              if (it.isCooking) _zoneChip(l, p, it.current.zone),
            ],
          ),
        ),
      ],
    );
  }

  Widget _zoneChip(AppLocalizations l, RitPalette p, Zone z) {
    final direct = z == Zone.direct;
    return Padding(
      padding: const EdgeInsets.only(top: 2),
      child: Row(children: [
        RitIcon(direct ? RitIcons.flame : RitIcons.coals,
            size: 16,
            color: direct ? RitColors.glow : p.textDim,
            strokeWidth: 2.2),
        const SizedBox(width: 4),
        Text(direct ? l.zoneDirect : l.zoneIndirect,
            style: RitText.body(direct ? RitColors.glow : p.textDim,
                size: 13, weight: FontWeight.w500)),
      ]),
    );
  }

  Widget _buildWaiting(BuildContext context, AppLocalizations l, RitPalette p) {
    final mins = ((widget.startsIn?.inSeconds ?? 0) / 60).ceil();
    return Column(
      children: [
        _header(context, l, p),
        const SizedBox(height: 10),
        Row(children: [
          RitIcon(RitIcons.clock, color: p.textDim, size: 22),
          const SizedBox(width: 8),
          Expanded(
              child: Text(l.waitingStarts(mins),
                  style: RitText.body(p.textDim, size: 16, weight: FontWeight.w500))),
        ]),
        const SizedBox(height: 8),
        RitButton(
            label: l.btnStartNow,
            icon: RitIcons.play,
            kind: RitButtonKind.secondary,
            height: 56,
            fontSize: 18,
            onPressed: widget.onStartNow),
      ],
    );
  }

  Widget _buildActive(BuildContext context, AppLocalizations l, RitPalette p,
      bool urgent, bool resting, bool done) {
    final it = widget.item;
    final faces = faceCountFor(it.entry.item);
    final stage = it.current;

    // المؤقت الدائري
    late final String label;
    late final String digits;
    late final double fraction;
    Color digitColor = p.text;
    if (done) {
      label = l.ready;
      digits = '';
      fraction = 1;
      digitColor = p.ok;
    } else if (resting) {
      label = l.resting;
      digits = fmtClock(it.restRemainingSec);
      fraction = it.restTotalSec == 0 ? 0 : it.restRemainingSec / it.restTotalSec;
      digitColor = p.ok;
    } else if (urgent) {
      label = switch (it.nextAction) {
        NextAction.move => l.moveNow,
        NextAction.pull => l.pullNow,
        _ => l.flipNow,
      };
      digits = '+${fmtClock(it.overdueSec)}';
      fraction = 0;
      digitColor = RitColors.glow;
    } else {
      label = l.timerLeft;
      digits = fmtClock(stage.remainingSec);
      fraction = stage.durationSec == 0 ? 0 : stage.remainingSec / stage.durationSec;
    }

    final stageText = resting || done
        ? (done ? l.ready : l.restingHint)
        : _stageLabel(stage.spec);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _header(context, l, p),
        const SizedBox(height: 10),
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            // المؤقت الدائري الكبير
            Semantics(
              label: l.timerSemantics(digits),
              child: SizedBox(
                width: 154,
                height: 154,
                child: AnimatedBuilder(
                  animation: _pulse,
                  builder: (_, __) => CustomPaint(
                    painter: RingTimerPainter(
                      fraction: fraction,
                      urgent: urgent,
                      pulse: _pulse.value,
                      track: p.dark ? const Color(0xFF3A3028) : p.line,
                      arc: resting || done ? p.ok : RitColors.ember,
                    ),
                    child: Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(label,
                              style: RitText.body(
                                  urgent ? RitColors.glow : p.textDim,
                                  size: 14,
                                  weight: FontWeight.w700)),
                          const SizedBox(height: 4),
                          if (done)
                            RitIcon(RitIcons.check, size: 44, color: p.ok, strokeWidth: 3.4)
                          else
                            SizedBox(
                              width: 106,
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(digits, style: RitText.digits(digitColor, size: 34)),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (it.isCooking)
                    FlipIndicator(
                      faceCount: faces,
                      activeFace: faceIndexFor(stage.spec.side, faces),
                      doneFaces: doneFacesFor(it, faces),
                      flipDue: urgent,
                      size: 72,
                      semanticLabel: l.sideIndicator(_stageLabel(stage.spec)),
                    ),
                  const SizedBox(height: 6),
                  Text(stageText,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: RitText.body(p.text, size: 17, weight: FontWeight.w700, height: 1.25)),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        if (it.isCooking) _nextAction(l, p),
        const SizedBox(height: 6),
        SkewerProgress(progress: it.progress, semanticLabel: l.progressSemantics),
        const SizedBox(height: 10),
        if (it.isCooking) _buttons(l, p, it),
        if (it.entry.item.fatty && it.isCooking && it.current.zone == Zone.direct)
          Padding(
            padding: const EdgeInsets.only(top: 4, bottom: 4),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const RitIcon(RitIcons.warn, color: RitColors.glow, size: 20),
                const SizedBox(width: 6),
                Expanded(
                    child: Text(l.flareWarn,
                        style: RitText.body(p.textDim, size: 12.5, height: 1.35))),
              ],
            ),
          ),
        if (widget.onRemove != null && it.status != LiveStatus.done)
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: Semantics(
              button: true,
              label: 'شيل الصنف ده',
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: widget.onRemove,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 12),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    RitIcon(RitIcons.close, size: 18, color: p.danger, strokeWidth: 2.4),
                    const SizedBox(width: 6),
                    Text('شيل الصنف ده',
                        style: RitText.body(p.danger, size: 14, weight: FontWeight.w700)),
                  ]),
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _nextAction(AppLocalizations l, RitPalette p) {
    final it = widget.item;
    final n = it.nextStage;
    String text;
    switch (it.nextAction) {
      case NextAction.flip:
        text = l.nextFlip(_stageLabel(n!.spec));
        break;
      case NextAction.move:
        text = l.nextMove(
            n!.zone == Zone.direct ? l.zoneDirect : l.zoneIndirect,
            _stageLabel(n.spec));
        break;
      case NextAction.pull:
        final rest = (it.restTotalSec / 60).round();
        text = rest > 0 ? l.nextPullRest(rest) : l.nextPull;
        break;
      case NextAction.none:
        return const SizedBox.shrink();
    }
    return Row(children: [
      RitIcon(RitIcons.arrowNext, size: 18, color: p.textDim, strokeWidth: 2.4),
      const SizedBox(width: 6),
      Expanded(
          child: Text(text,
              style: RitText.body(p.textDim, size: 14, weight: FontWeight.w500))),
    ]);
  }

  Widget _buttons(AppLocalizations l, RitPalette p, LiveItem it) {
    final mainLabel = switch (it.nextAction) {
      NextAction.move => l.btnMoved,
      NextAction.pull => l.btnPulled,
      _ => l.btnFlipped,
    };
    return Row(
      children: [
        Expanded(
          flex: 4,
          child: RitButton(
            label: mainLabel,
            icon: RitIcons.flip,
            height: 60,
            kind: it.flipDue ? RitButtonKind.primary : RitButtonKind.secondary,
            onPressed: widget.onFlip,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          flex: 3,
          child: RitButton(
            label: l.btnPlusMinute,
            icon: RitIcons.plus,
            kind: RitButtonKind.secondary,
            height: 60,
            fontSize: 16,
            onPressed: widget.onPlusMinute,
          ),
        ),
        const SizedBox(width: 8),
        SizedBox(
          width: 64,
          child: RitButton(
            label: it.paused ? l.btnResume : l.btnPause,
            icon: it.paused ? RitIcons.play : RitIcons.pause,
            kind: RitButtonKind.ghost,
            height: 60,
            iconOnly: true,
            onPressed: widget.onPause,
          ),
        ),
      ],
    );
  }
}
