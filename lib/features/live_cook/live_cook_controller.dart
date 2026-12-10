import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/alerts/alert_service.dart';
import '../../core/engine/engine.dart';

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
  final Set<String> _alerted = {};

  @override
  LiveCookState build() {
    final engine = ref.read(engineProvider);
    final data = engine.data;
    const grill = GrillProfile(
        name: 'شوّايتي', shape: GrillShape.round, widthCm: 57, hasLid: true);
    const coal = CoalSetup(
        kg: 1.5,
        type: CoalType.lump,
        state: CoalState.fullAsh,
        distribution: CoalDistribution.twoZone);
    const cond = Conditions(wind: WindLevel.medium, tempC: 24);
    final now = DateTime.now();

    final entries = [
      PlanEntry(id: 'chicken', item: data.byId('whole_chicken')),
      PlanEntry(
          id: 'steak',
          item: data.byId('steak'),
          doneness: Doneness.mediumRare),
      PlanEntry(id: 'kofta', item: data.byId('kofta'), count: 3),
    ];
    // التقديم بعد أطول صنف من دلوقتي: الفرخة تبدأ فورًا والباقي في معاده.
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
    state = s.copyWith(now: now);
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
