import 'charcoal.dart';
import 'coefficients.dart';
import 'cooking_data.dart';
import 'grid_planner.dart';
import 'heat.dart';
import 'models.dart';
import 'scheduler.dart';
import 'stage_planner.dart';

enum PlanWarning {
  /// الفحم مش هيكفي لحد وقت التقديم.
  coalInsufficient,

  /// فيه صنفين محتاجين نفس المنطقة في نفس الوقت.
  zoneConflict,

  /// وقت البدء في الماضي.
  startInPast,
}

class PlanRequest {
  final GrillProfile grill;
  final CoalSetup coal;
  final Conditions conditions;
  final List<PlanEntry> entries;
  final DateTime serveAt;
  final DateTime now;

  /// الفحم بقاله قد إيه مولّع (لو الخطة بتتحسب والفحم مولّع فعلًا).
  final double minutesBurning;

  const PlanRequest({
    required this.grill,
    required this.coal,
    required this.conditions,
    required this.entries,
    required this.serveAt,
    required this.now,
    this.minutesBurning = 0,
  });
}

class CookPlan {
  final HeatResult heat;
  final Schedule schedule;
  final List<PlannedItem> planned;
  final CharcoalTracker charcoal;
  final List<PlanWarning> warnings;

  const CookPlan(
      this.heat, this.schedule, this.planned, this.charcoal, this.warnings);
}

/// واجهة واحدة للـ Engine: حرارة ← مراحل ← جدولة عكسية ← تنبيهات.
class GrillEngine {
  final Coefficients coefficients;
  final CookingData data;
  late final HeatCalculator heat = HeatCalculator(coefficients);
  late final StagePlanner stages = StagePlanner(coefficients);
  late final GridPlanner grid = GridPlanner(coefficients);
  final Scheduler scheduler = Scheduler();

  GrillEngine(this.coefficients, this.data);

  CookPlan buildPlan(PlanRequest r) {
    final h = heat.compute(
      grill: r.grill,
      coal: r.coal,
      conditions: r.conditions,
      minutesBurning: r.minutesBurning,
    );
    final planned = r.entries.map((e) => stages.plan(e, h)).toList();
    final schedule = scheduler.reverse(
      planned,
      r.serveAt,
      directCapacityCm2: grid.zoneCapacityCm2(r.grill, Zone.direct),
      indirectCapacityCm2: grid.zoneCapacityCm2(r.grill, Zone.indirect),
    );
    final tracker = CharcoalTracker.start(
      c: coefficients,
      kg: r.coal.kg,
      type: r.coal.type,
      now: r.now,
      lidClosed: r.conditions.lidClosed,
      wind: r.conditions.wind,
    );

    final warnings = <PlanWarning>[];
    if (schedule.firstStart.isBefore(r.now)) warnings.add(PlanWarning.startInPast);
    if (schedule.conflicts.isNotEmpty) warnings.add(PlanWarning.zoneConflict);
    final needed = r.serveAt.difference(r.now);
    if (tracker.remaining(r.now) < needed) {
      warnings.add(PlanWarning.coalInsufficient);
    }
    return CookPlan(h, schedule, planned, tracker, warnings);
  }
}
