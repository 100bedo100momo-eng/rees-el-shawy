import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/alerts/alert_service.dart';
import '../../core/engine/engine.dart';
import '../history/history_store.dart';
import '../planner/cook_order.dart';
import '../setup/cook_setup.dart';

/// لقطة من حالة الشوي الحي. الـ [session] mutable داخليًا، فبنزوّد
/// [revision] مع كل تغيير عشان الواجهة تعيد البناء.
class LiveCookState {
  final LiveSession session;
  final CharcoalTracker charcoal;
  final HeatResult heat;
  final CoalSetup coal;
  final DateTime now;
  final DateTime serveAt;
  final Map<String, DateTime> startAt;
  final int revision;
  final AdjustmentResult? lastAdjustment;
  final DateTime? adjustedAt;

  const LiveCookState({
    required this.session,
    required this.charcoal,
    required this.heat,
    required this.coal,
    required this.now,
    required this.serveAt,
    required this.startAt,
    required this.revision,
    this.lastAdjustment,
    this.adjustedAt,
  });

  LiveCookState copyWith({
    CharcoalTracker? charcoal,
    DateTime? now,
    int? revision,
    AdjustmentResult? lastAdjustment,
    DateTime? adjustedAt,
  }) =>
      LiveCookState(
        session: session,
        charcoal: charcoal ?? this.charcoal,
        heat: heat,
        coal: coal,
        now: now ?? this.now,
        serveAt: serveAt,
        startAt: startAt,
        revision: revision ?? this.revision + 1,
        lastAdjustment: lastAdjustment ?? this.lastAdjustment,
        adjustedAt: adjustedAt ?? this.adjustedAt,
      );

  bool get showAdjustment =>
      lastAdjustment != null &&
      adjustedAt != null &&
      now.difference(adjustedAt!).inSeconds < 6;
}

/// شوي حي تجريبي (فرخة + ستيك + كفتة) لحد ما شاشات الإعداد والخطة تتوصّل.
class LiveCookController extends Notifier<LiveCookState> {
  Timer? _timer;
  DateTime _startedAt = DateTime.now();
  bool _saved = false;
  final Set<String> _alerted = {};

  @override
  LiveCookState build() {
    final engine = ref.read(engineProvider);
    final data = engine.data;
    final setup = ref.read(cookSetupProvider);
    final order = ref.read(cookOrderProvider);
    final grill = setup.grill(engine.coefficients);
    final coal = setup.coal;
    final cond = setup.conditions;
    final now = DateTime.now();
    _startedAt = now;

    // على الشبك المسطّح: وش وضهر بس (الكفتة/الكباب/الدُرة... قلبة واحدة)
    FoodItem adapt(FoodItem i) =>
        setup.surface == GrillSurface.grate ? twoFaceVersion(i) : i;

    final entries = order.isEmpty
        ? [
            PlanEntry(id: 'whole_chicken', item: adapt(data.byId('whole_chicken'))),
            PlanEntry(
                id: 'steak',
                item: adapt(data.byId('steak')),
                doneness: Doneness.mediumRare),
            PlanEntry(id: 'kofta', item: adapt(data.byId('kofta')), count: 3),
          ]
        : [
            for (final l in order)
              PlanEntry(
                  id: l.itemId,
                  item: adapt(data.byId(l.itemId)),
                  count: l.count,
                  doneness: l.doneness),
          ];
    // التقديم بعد أطول صنف من دلوقتي: الأطول يبدأ فورًا والباقي في معاده.
    final heat =
        engine.heat.compute(grill: grill, coal: coal, conditions: cond);
    final longest = entries
        .map((e) => engine.stages.plan(e, heat).total)
        .reduce((a, b) => a > b ? a : b);
    final serveAt = now.add(longest);
    final plan = engine.buildPlan(PlanRequest(
        grill: grill,
        coal: coal,
        conditions: cond,
        entries: entries,
        serveAt: serveAt,
        now: now));

    final startAt = {for (final s in plan.schedule.items) s.id: s.start};
    final session = LiveSession.fromPlanned(plan.planned, started: false);
    for (final i in session.items) {
      if (!startAt[i.id]!.isAfter(now)) i.start();
    }

    _timer = Timer.periodic(const Duration(seconds: 1), (_) => _onTick());
    ref.onDispose(() => _timer?.cancel());

    return LiveCookState(
      session: session,
      charcoal: plan.charcoal,
      heat: plan.heat,
      coal: coal,
      now: now,
      serveAt: serveAt,
      startAt: startAt,
      revision: 0,
    );
  }

  AlertService get _alerts => ref.read(alertServiceProvider);

  void _onTick() {
    final s = state;
    final now = DateTime.now();
    s.session.tick(1);
    for (final i in s.session.items) {
      if (i.status == LiveStatus.waiting && !s.startAt[i.id]!.isAfter(now)) {
        i.start();
      }
      _detectAlerts(i);
    }
    if (s.charcoal.shouldWarn(now) && _alerted.add('coal:${s.charcoal.burnEndsAt}')) {
      _alerts.fire(AlertKind.lowCoal);
    }
    if (s.session.items.isNotEmpty && s.session.allDone && !_saved) {
      _record(finished: true);
      _timer?.cancel();
    }
    state = s.copyWith(now: now);
  }

  /// بيسجّل الشوية في السجل مرة واحدة وبيقفل "الشوي الشغّال".
  void _record({required bool finished}) {
    if (_saved) return;
    _saved = true;
    final items = state.session.items;
    ref.read(historyProvider.notifier).add(HistoryEntry(
          at: _startedAt,
          names: [
            for (final i in items)
              i.entry.count > 1
                  ? '${i.entry.item.nameAr} ×${i.entry.count}'
                  : i.entry.item.nameAr
          ],
          arts: [for (final i in items) i.entry.item.art],
          finished: finished,
          minutes: DateTime.now().difference(_startedAt).inMinutes,
        ));
    ref.read(activeCookProvider.notifier).set(false);
  }

  /// إلغاء الشوي كله: يوقف المؤقتات ويسجّله "ملغي".
  void cancelAll() {
    _timer?.cancel();
    _record(finished: false);
  }

  /// إلغاء صنف واحد من الشوي (لو الأكل خلص أو اتغيّرت الخطة).
  void removeItem(String id) {
    state.session.items.removeWhere((i) => i.id == id);
    if (state.session.items.isEmpty) {
      cancelAll();
      return;
    }
    _bump();
  }

  void _detectAlerts(LiveItem i) {
    if (i.flipDue && _alerted.add('${i.id}:${i.stageIndex}')) {
      _alerts.fire(i.nextAction == NextAction.move
          ? AlertKind.move
          : (i.nextAction == NextAction.pull ? AlertKind.ready : AlertKind.flip));
    }
    if (i.status == LiveStatus.done && _alerted.add('${i.id}:done')) {
      _alerts.fire(AlertKind.ready);
    }
  }

  void _bump() => state = state.copyWith(now: DateTime.now());

  void flip(String id) {
    state.session.byId(id).flip();
    _bump();
  }

  void addMinute(String id) {
    state.session.byId(id).addSeconds(60);
    _bump();
  }

  void togglePause(String id) {
    final i = state.session.byId(id);
    i.paused ? i.resume() : i.pause();
    _bump();
  }

  void startNow(String id) {
    state.session.byId(id).start();
    _bump();
  }

  void emergency(EmergencyEvent e, {String? itemId}) {
    final sw = Stopwatch()..start();
    final r = EmergencyAdjuster(ref.read(engineProvider).coefficients).apply(
      state.session,
      e,
      itemId: itemId,
      currentTempC: 24,
    );
    sw.stop();
    state = state.copyWith(
        now: DateTime.now(), lastAdjustment: r, adjustedAt: DateTime.now());
  }

  /// "زوّدت" ٣٠٠ جرام فحم.
  void coalAdded() {
    state = state.copyWith(
        charcoal: state.charcoal.addCoal(DateTime.now()), now: DateTime.now());
  }
}

final liveCookProvider =
    NotifierProvider<LiveCookController, LiveCookState>(LiveCookController.new);
