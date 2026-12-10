import 'models.dart';
import 'stage_planner.dart';

enum EventKind { start, flip, move, pull, restStart, serve }

class ScheduledStage {
  final PlannedStage stage;
  final DateTime start;
  final DateTime end;
  const ScheduledStage(this.stage, this.start, this.end);
}

class PlanEvent {
  final DateTime at;
  final String entryId;
  final EventKind kind;
  final int stageIndex;
  const PlanEvent(this.at, this.entryId, this.kind, this.stageIndex);
}

class ScheduledItem {
  final PlannedItem planned;
  final DateTime start;
  final DateTime cookEnd;
  final DateTime serveAt;
  final List<ScheduledStage> stages;

  const ScheduledItem(
      this.planned, this.start, this.cookEnd, this.serveAt, this.stages);

  String get id => planned.entry.id;
}

enum ConflictSuggestion { splitBatches, swapPriority }

class ZoneConflict {
  final Zone zone;
  final DateTime from;
  final DateTime to;
  final double usedCm2;
  final double capacityCm2;
  final List<String> entryIds;
  final ConflictSuggestion suggestion;
  final int batches;

  const ZoneConflict({
    required this.zone,
    required this.from,
    required this.to,
    required this.usedCm2,
    required this.capacityCm2,
    required this.entryIds,
    required this.suggestion,
    required this.batches,
  });
}

class Schedule {
  final DateTime serveAt;
  final List<ScheduledItem> items;
  final List<ZoneConflict> conflicts;

  const Schedule(this.serveAt, this.items, this.conflicts);

  DateTime get firstStart => items
      .map((i) => i.start)
      .reduce((a, b) => a.isBefore(b) ? a : b);

  Duration get span => serveAt.difference(firstStart);

  /// كل الأحداث مرتّبة زمنيًا: بداية، تقليبة، نقل، سحب، راحة، تقديم.
  List<PlanEvent> get events {
    final out = <PlanEvent>[];
    for (final it in items) {
      out.add(PlanEvent(it.start, it.id, EventKind.start, 0));
      for (var i = 0; i < it.stages.length; i++) {
        final s = it.stages[i];
        final isLast = i == it.stages.length - 1;
        if (isLast) {
          out.add(PlanEvent(s.end, it.id, EventKind.pull, i));
          if (it.planned.rest > Duration.zero) {
            out.add(PlanEvent(s.end, it.id, EventKind.restStart, i));
          }
        } else {
          final next = it.stages[i + 1];
          out.add(PlanEvent(
              s.end,
              it.id,
              next.stage.zone != s.stage.zone ? EventKind.move : EventKind.flip,
              i));
        }
      }
      out.add(PlanEvent(it.serveAt, it.id, EventKind.serve, it.stages.length));
    }
    out.sort((a, b) => a.at.compareTo(b.at));
    return out;
  }
}

class Scheduler {
  /// الجدولة العكسية (اخلصوا كلهم مع بعض): كل صنف تنتهي راحته عند [serveAt].
  Schedule reverse(
    List<PlannedItem> items,
    DateTime serveAt, {
    double? directCapacityCm2,
    double? indirectCapacityCm2,
  }) {
    final scheduled = <ScheduledItem>[];
    for (final p in items) {
      final start = serveAt.subtract(p.total);
      scheduled.add(_build(p, start));
    }
    return _finish(serveAt, scheduled, directCapacityCm2, indirectCapacityCm2);
  }

  /// جدولة للأمام من لحظة بداية موحّدة (من غير تنسيق نهاية).
  Schedule forward(
    List<PlannedItem> items,
    DateTime startAt, {
    double? directCapacityCm2,
    double? indirectCapacityCm2,
  }) {
    final scheduled = items.map((p) => _build(p, startAt)).toList();
    final serve = scheduled
        .map((s) => s.serveAt)
        .reduce((a, b) => a.isAfter(b) ? a : b);
    return _finish(serve, scheduled, directCapacityCm2, indirectCapacityCm2);
  }

  ScheduledItem _build(PlannedItem p, DateTime start) {
    var t = start;
    final stages = <ScheduledStage>[];
    for (final s in p.stages) {
      final end = t.add(s.duration);
      stages.add(ScheduledStage(s, t, end));
      t = end;
    }
    return ScheduledItem(p, start, t, t.add(p.rest), stages);
  }

  Schedule _finish(DateTime serveAt, List<ScheduledItem> items,
      double? directCap, double? indirectCap) {
    final conflicts = <ZoneConflict>[];
    if (directCap != null) {
      conflicts.addAll(_conflicts(items, Zone.direct, directCap));
    }
    if (indirectCap != null) {
      conflicts.addAll(_conflicts(items, Zone.indirect, indirectCap));
    }
    items.sort((a, b) => a.start.compareTo(b.start));
    return Schedule(serveAt, items, conflicts);
  }

  /// مسح زمني لمساحة المنطقة: لو الاستخدام عدّى السعة يطلّع تعارض.
  List<ZoneConflict> _conflicts(
      List<ScheduledItem> items, Zone zone, double capacity) {
    final cuts = <DateTime>{};
    for (final it in items) {
      for (final s in it.stages) {
        if (s.stage.zone == zone) {
          cuts
            ..add(s.start)
            ..add(s.end);
        }
      }
    }
    final sorted = cuts.toList()..sort();
    final out = <ZoneConflict>[];
    for (var i = 0; i < sorted.length - 1; i++) {
      final a = sorted[i];
      final b = sorted[i + 1];
      var used = 0.0;
      final ids = <String>[];
      var anyMulti = false;
      for (final it in items) {
        final active = it.stages.any((s) =>
            s.stage.zone == zone && !s.start.isAfter(a) && !s.end.isBefore(b));
        if (active) {
          used += it.planned.entry.footprintCm2;
          ids.add(it.id);
          if (it.planned.entry.count > 1) anyMulti = true;
        }
      }
      if (used > capacity) {
        final batches = (used / capacity).ceil();
        final last = out.isNotEmpty ? out.last : null;
        if (last != null &&
            last.zone == zone &&
            last.to == a &&
            _sameIds(last.entryIds, ids)) {
          out[out.length - 1] = ZoneConflict(
            zone: zone,
            from: last.from,
            to: b,
            usedCm2: last.usedCm2 > used ? last.usedCm2 : used,
            capacityCm2: capacity,
            entryIds: ids,
            suggestion: last.suggestion,
            batches: last.batches > batches ? last.batches : batches,
          );
        } else {
          out.add(ZoneConflict(
            zone: zone,
            from: a,
            to: b,
            usedCm2: used,
            capacityCm2: capacity,
            entryIds: ids,
            suggestion: anyMulti
                ? ConflictSuggestion.splitBatches
                : ConflictSuggestion.swapPriority,
            batches: batches,
          ));
        }
      }
    }
    return out;
  }

  bool _sameIds(List<String> a, List<String> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
}
