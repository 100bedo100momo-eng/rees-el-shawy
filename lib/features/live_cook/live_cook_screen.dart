import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:rees_el_shawy/l10n/app_localizations.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import '../../core/engine/engine.dart';
import '../../ui/design_system/painters/arabesque.dart';
import '../../ui/design_system/colors.dart';
import '../../ui/design_system/icons.dart';
import '../../ui/design_system/painters/grain_painter.dart';
import '../../ui/design_system/typography.dart';
import '../../ui/design_system/widgets/rit_button.dart';
import '../../ui/design_system/widgets/rit_panel.dart';
import '../../ui/design_system/widgets/rit_screen.dart';
import 'live_cook_controller.dart';
import 'widgets/emergency_sheet.dart';
import 'widgets/live_header.dart';
import 'widgets/live_item_card.dart';

/// شاشة الشوي الحي: كارت لكل صنف، مؤقت دائري كبير، زر "قلبت"، +دقيقة، إيقاف.
/// الشاشة بتفضل صاحية (Wakelock) والتباين عالي عشان تتقري في الشمس.
class LiveCookScreen extends ConsumerStatefulWidget {
  const LiveCookScreen({super.key});

  @override
  ConsumerState<LiveCookScreen> createState() => _LiveCookScreenState();
}

class _LiveCookScreenState extends ConsumerState<LiveCookScreen> {
  @override
  void initState() {
    super.initState();
    WakelockPlus.enable();
  }

  @override
  void dispose() {
    WakelockPlus.disable();
    super.dispose();
  }

  /// الأهم فوق: اللي محتاج تقليب دلوقتي، بعدين الشغّال بترتيب الأقرب، بعدين الراحة والمستني.
  List<LiveItem> _sorted(LiveSession s) {
    int rank(LiveItem i) {
      if (i.flipDue) return 0;
      switch (i.status) {
        case LiveStatus.cooking:
          return 1;
        case LiveStatus.resting:
          return 2;
        case LiveStatus.waiting:
          return 3;
        case LiveStatus.done:
          return 4;
      }
    }

    final list = [...s.items];
    list.sort((a, b) {
      final r = rank(a).compareTo(rank(b));
      if (r != 0) return r;
      return a.remainingTotalSec.compareTo(b.remainingTotalSec);
    });
    return list;
  }

  Future<void> _emergency() async {
    final st = ref.read(liveCookProvider);
    final cooking = st.session.items.where((i) => i.isCooking).toList();
    final choice = await showEmergencySheet(context, cooking);
    if (choice != null) {
      ref.read(liveCookProvider.notifier).emergency(choice.event, itemId: choice.itemId);
    }
  }

  Future<void> _cancelAll() async {
    final ok = await ritConfirm(context,
        title: 'نلغي الشوي؟',
        body: 'كل المؤقتات هتقف والشوية هتتسجّل في السجل على إنها ملغية.',
        yes: 'أيوه، إلغاء الشوي');
    if (!ok || !mounted) return;
    ref.read(liveCookProvider.notifier).cancelAll();
    Navigator.of(context).maybePop();
  }

  Future<void> _removeItem(LiveItem it) async {
    final ok = await ritConfirm(context,
        title: 'نشيل ${it.entry.item.nameAr}؟',
        body: 'هيتشال من الشوي ومؤقته هيقف. باقي الأصناف تكمّل عادي.',
        yes: 'أيوه، شيله');
    if (!ok || !mounted) return;
    ref.read(liveCookProvider.notifier).removeItem(it.id);
    // لو ده كان آخر صنف الشوي اتلغى كله
    if (ref.read(liveCookProvider).session.items.isEmpty) {
      Navigator.of(context).maybePop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final st = ref.watch(liveCookProvider);
    final ctl = ref.read(liveCookProvider.notifier);
    final l = AppLocalizations.of(context);
    final p = context.rit;
    final items = _sorted(st.session);
    final warn = st.charcoal.shouldWarn(st.now);

    return Scaffold(
      body: RitBackground(
        color: p.bg,
        grain: p.dark ? const Color(0x14FFFFFF) : const Color(0x12000000),
        emberGlow: p.dark ? 0.8 : 0.0,
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 4, 16, 0),
                child: LiveHeader(state: st, onBack: () => Navigator.of(context).maybePop()),
              ),
              if (st.showAdjustment) _adjustBanner(l, p, st.lastAdjustment!),
              if (warn || st.charcoal.isSettling(st.now))
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                  child: _coalBanner(l, p, warn, ctl),
                ),
              const SizedBox(height: 6),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 16),
                child: ArabesqueDivider(color: RitColors.ash, height: 16),
              ),
              Expanded(
                child: ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                  itemCount: items.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 14),
                  itemBuilder: (_, i) {
                    final it = items[i];
                    final startsIn = st.startAt[it.id]!.difference(st.now);
                    return LiveItemCard(
                      key: ValueKey(it.id),
                      item: it,
                      startsIn: startsIn,
                      onFlip: () => ctl.flip(it.id),
                      onPlusMinute: () => ctl.addMinute(it.id),
                      onPause: () => ctl.togglePause(it.id),
                      onStartNow: () => ctl.startNow(it.id),
                      onRemove: () => _removeItem(it),
                    );
                  },
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                child: st.session.allDone
                    ? RitButton(
                        label: 'تمام، خلّصنا',
                        icon: RitIcons.check,
                        height: 64,
                        onPressed: () => Navigator.of(context).maybePop())
                    : Row(children: [
                        Expanded(
                          flex: 3,
                          child: RitButton(
                            label: l.emergency,
                            icon: RitIcons.bolt,
                            kind: RitButtonKind.secondary,
                            height: 60,
                            onPressed: _emergency,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          flex: 2,
                          child: RitButton(
                            label: 'إلغاء',
                            icon: RitIcons.close,
                            kind: RitButtonKind.danger,
                            height: 60,
                            onPressed: _cancelAll,
                          ),
                        ),
                      ]),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _adjustBanner(AppLocalizations l, RitPalette p, AdjustmentResult r) {
    final mins = r.delta.inMinutes.abs();
    final text = r.delta.isNegative ? l.adjustedMinus(mins) : l.adjustedPlus(mins);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      child: RitPanel(
        cut: 10,
        color: p.surfaceHi,
        edgeColor: RitColors.glow,
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(text, style: RitText.body(p.text, size: 16, weight: FontWeight.w700)),
            if (r.uncertain)
              Text(l.windUncertain, style: RitText.body(p.textDim, size: 13)),
          ],
        ),
      ),
    );
  }

  Widget _coalBanner(AppLocalizations l, RitPalette p, bool warn, LiveCookController ctl) {
    return RitPanel(
      cut: 12,
      color: p.surfaceHi,
      edgeColor: warn ? p.danger : RitColors.glow,
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          RitIcon(warn ? RitIcons.warn : RitIcons.flame,
              color: warn ? p.danger : RitColors.glow, size: 30),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(warn ? l.refillTitle : l.settling,
                    style: RitText.body(p.text, size: 16, weight: FontWeight.w700)),
                if (warn)
                  Text(l.refillBody, style: RitText.body(p.textDim, size: 13.5)),
              ],
            ),
          ),
          if (warn)
            RitButton(
                label: l.refillDone,
                expand: false,
                height: 56,
                fontSize: 17,
                onPressed: ctl.coalAdded),
        ],
      ),
    );
  }
}
