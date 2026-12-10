import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:rees_el_shawy/l10n/app_localizations.dart';

import '../../core/engine/engine.dart';
import '../../ui/design_system/painters/arabesque.dart';
import '../../ui/design_system/art/food_art.dart';
import '../../ui/design_system/colors.dart';
import '../../ui/design_system/icons.dart';
import '../../ui/design_system/painters/grain_painter.dart';
import '../../ui/design_system/painters/grill_painter.dart';
import '../../ui/design_system/painters/smoke_painter.dart';
import '../../ui/design_system/theme.dart';
import '../../ui/design_system/typography.dart';
import '../../ui/design_system/widgets/rit_button.dart';
import '../../ui/design_system/widgets/rit_panel.dart';
import '../calculator/calculator_screen.dart';
import '../history/history_screen.dart';
import '../history/history_store.dart';
import '../library/tips_screen.dart';
import '../live_cook/live_cook_screen.dart';
import '../planner/cook_order.dart';
import '../planner/food_picker_screen.dart';
import '../settings/settings_screen.dart';
import '../setup/cook_setup.dart';
import '../setup/grill_setup_screen.dart';

/// الشاشة الرئيسية: بوستر مطعم كباب قديم متحوّل لتطبيق.
class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen>
    with SingleTickerProviderStateMixin {
  // الجمر بيتنفّس: دورة بطيئة ٥ ثواني
  late final AnimationController _breath = AnimationController(
      vsync: this, duration: const Duration(seconds: 5))
    ..repeat();

  @override
  void dispose() {
    _breath.dispose();
    super.dispose();
  }

  String _kgText(double v) => v
      .toStringAsFixed(2)
      .replaceFirst(RegExp(r'0+$'), '')
      .replaceFirst(RegExp(r'\.$'), '');

  void _push(Widget page) {
    Navigator.of(context).push(PageRouteBuilder<void>(
      transitionDuration: kRitTransition,
      reverseTransitionDuration: const Duration(milliseconds: 220),
      pageBuilder: (_, __, ___) => page,
      transitionsBuilder: (_, a, sa, child) {
        final c = CurvedAnimation(parent: a, curve: Curves.easeOutCubic);
        return SlideTransition(
          position: Tween(begin: const Offset(0, 0.12), end: Offset.zero).animate(c),
          child: FadeTransition(opacity: Tween(begin: 0.3, end: 1.0).animate(c), child: child),
        );
      },
    ));
  }

  /// فيه شوي شغّال؟ كمّله. غير كده ابدأ باختيار الأصناف.
  void _start() {
    if (ref.read(activeCookProvider)) {
      _push(const LiveCookScreen());
    } else {
      ref.read(cookOrderProvider.notifier).clear();
      _push(const FoodPickerScreen());
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final p = context.rit;
    final engine = ref.watch(engineProvider);
    final setup = ref.watch(cookSetupProvider);
    final active = ref.watch(activeCookProvider);
    final history = ref.watch(historyProvider);
    final grill = setup.grill(engine.coefficients);
    final heat = engine.heat
        .compute(grill: grill, coal: setup.coal, conditions: setup.conditions);
    final heatName = switch (heat.level) {
      HeatLevel.weak => l.heatWeak,
      HeatLevel.medium => l.heatMedium,
      HeatLevel.strong => l.heatStrong,
    };

    return Scaffold(
      body: RitBackground(
        color: p.bg,
        grain: p.dark ? const Color(0x14FFFFFF) : const Color(0x12000000),
        emberGlow: p.dark ? 1.0 : 0.0,
        child: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
            children: [
              _topBar(l, p),
              _hero(l, p, heat.glow, heatName, setup),
              const SizedBox(height: 6),
              Text(l.homeGreeting, style: RitText.display(RitColors.glow, size: 36)),
              Text(l.homeQuestion, style: RitText.display(p.text, size: 30)),
              const SizedBox(height: 6),
              Text(l.homeSub, style: RitText.body(p.textDim, size: 16)),
              const SizedBox(height: 18),
              RitButton(
                  label: active ? 'كمّل الشوي الشغّال' : l.startCooking,
                  icon: RitIcons.flame,
                  height: 68,
                  fontSize: 28,
                  onPressed: _start),
              const SizedBox(height: 14),
              ArabesqueDivider(color: p.textDim),
              const SizedBox(height: 14),
              _tiles(l, p),
              const SizedBox(height: 16),
              if (history.isNotEmpty) _lastSession(l, p, history.first),
              const SizedBox(height: 18),
              _safety(l, p),
            ],
          ),
        ),
      ),
    );
  }

  Widget _topBar(AppLocalizations l, RitPalette p) {
    return SizedBox(
      height: 64,
      child: Row(
        children: [
          Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(l.appName, style: RitText.display(p.text, size: 38, height: 1.0)),
              const SizedBox(height: 5),
              Transform.rotate(
                angle: -0.03,
                child: Container(
                    height: 5,
                    width: 86,
                    decoration: BoxDecoration(
                        color: RitColors.ember, borderRadius: BorderRadius.circular(3))),
              ),
            ],
          ),
          const Spacer(),
          Semantics(
            button: true,
            label: l.settings,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => _push(const SettingsScreen()),
              child: SizedBox(
                  width: 56,
                  height: 56,
                  child: Center(child: RitIcon(RitIcons.gear, color: p.textDim, size: 30))),
            ),
          ),
        ],
      ),
    );
  }

  Widget _hero(AppLocalizations l, RitPalette p, double glow, String heatName,
      CookSetup setup) {
    return SizedBox(
      height: 316,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          // شمس البوستر: قرص جمر مزاح عن المركز
          PositionedDirectional(
            start: -30,
            top: 18,
            child: Container(
              width: 262,
              height: 262,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: RitColors.ember.withOpacity(p.dark ? 0.9 : 0.8),
              ),
            ),
          ),
          PositionedDirectional(
            start: -18,
            top: 30,
            child: Container(
              width: 238,
              height: 238,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: RitColors.glow.withOpacity(0.55), width: 3),
              ),
            ),
          ),
          // الشوّاية (مايلة شوية)
          Positioned.fill(
            top: 40,
            child: Align(
              alignment: const Alignment(0.35, 0),
              child: Transform.rotate(
                angle: -0.07,
                child: SizedBox(
                  width: 264,
                  height: 264,
                  child: AnimatedBuilder(
                    animation: _breath,
                    builder: (_, __) => CustomPaint(
                      painter: GrillPainter(
                        shape: kindOf(setup.shape),
                        heat: glow,
                        pulse: _breath.value,
                        twoZone: setup.distribution == CoalDistribution.twoZone,
                        coalCount: 40,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          // الدخان
          const PositionedDirectional(
              start: 50, top: -6, child: SmokeLayer(width: 170, height: 150)),
          PositionedDirectional(
              end: 0, top: 22, child: RitStamp(text: l.heatLevel(heatName), color: RitColors.cream, angle: 4)),
          PositionedDirectional(
              start: 6,
              bottom: 8,
              child: RitStamp(text: l.coalKg(_kgText(setup.coalKg)), color: RitColors.glow, angle: -3)),
        ],
      ),
    );
  }

  Widget _tile(RitPalette p,
      {required VoidCallback onTap,
      required String icon,
      required String title,
      required String sub,
      required Color color,
      required double tilt,
      bool cutStart = true}) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Semantics(
        button: true,
        label: title,
        child: RitPanel(
      color: color,
      tilt: tilt,
      cutStart: cutStart,
      cut: 14,
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
      child: SizedBox(
        height: 84,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            RitIcon(icon, size: 30, color: RitColors.glow, strokeWidth: 2.6),
            const Spacer(),
            Text(title, style: RitText.display(p.text, size: 24, height: 1.0)),
            const SizedBox(height: 2),
            Text(sub,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: RitText.body(p.textDim, size: 12.5, height: 1.2)),
          ],
        ),
      ),
    ),
      ),
    );
  }

  Widget _tiles(AppLocalizations l, RitPalette p) {
    return Column(
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
                flex: 3,
                child: _tile(p,
                    onTap: () => _push(const GrillSetupScreen()),
                    icon: RitIcons.grill,
                    title: l.tileGrill,
                    sub: l.tileGrillSub,
                    color: p.surfaceHi,
                    tilt: -0.6)),
            const SizedBox(width: 12),
            Expanded(
                flex: 2,
                child: Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: _tile(p,
                      onTap: () => _push(const HistoryScreen()),
                      icon: RitIcons.history,
                      title: l.tileHistory,
                      sub: l.tileHistorySub,
                      color: p.surface,
                      tilt: 0.7,
                      cutStart: false),
                )),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
                flex: 2,
                child: _tile(p,
                    onTap: () => _push(const CalculatorScreen()),
                    icon: RitIcons.calc,
                    title: l.tileCalc,
                    sub: l.tileCalcSub,
                    color: p.surface,
                    tilt: 0.5)),
            const SizedBox(width: 12),
            Expanded(
                flex: 3,
                child: Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: _tile(p,
                      onTap: () => _push(const TipsScreen()),
                      icon: RitIcons.book,
                      title: l.tileTips,
                      sub: l.tileTipsSub,
                      color: p.surfaceHi,
                      tilt: -0.5,
                      cutStart: false),
                )),
          ],
        ),
      ],
    );
  }

  Widget _lastSession(AppLocalizations l, RitPalette p, HistoryEntry e) {
    final arts = e.arts.take(3).toList();
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => _push(const HistoryScreen()),
      child: Row(
        children: [
          SizedBox(
            width: 50.0 + 28 * (arts.length - 1).clamp(0, 2),
            height: 52,
            child: Stack(
              children: [
                for (var i = 0; i < arts.length; i++)
                  PositionedDirectional(start: 28.0 * i, child: FoodArt(arts[i], size: 50)),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(l.lastSession, style: RitText.display(p.text, size: 20, height: 1.1)),
                Text(e.names.join(' + '),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: RitText.body(p.textDim, size: 13.5, height: 1.3)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _safety(AppLocalizations l, RitPalette p) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        border: Border(
            top: BorderSide(color: p.line, width: 2),
            bottom: BorderSide(color: p.line, width: 2)),
      ),
      child: Row(
        children: [
          RitIcon(RitIcons.warn, color: p.danger, size: 24),
          const SizedBox(width: 10),
          Expanded(
              child: Text(l.safetyBanner,
                  style: RitText.body(p.textDim, size: 13.5, height: 1.35))),
        ],
      ),
    );
  }
}
