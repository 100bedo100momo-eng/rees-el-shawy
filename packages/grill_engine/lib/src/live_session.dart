import 'cooking_data.dart';
import 'models.dart';
import 'stage_planner.dart';

enum LiveStatus { waiting, cooking, resting, done }

enum NextAction { flip, move, pull, none }

class LiveStage {
  final StageSpec spec;
  Zone zone;
  int durationSec;
  int remainingSec;

  LiveStage(this.spec, this.zone, this.durationSec)
      : remainingSec = durationSec;
}

/// حالة صنف واحد في الشوي الحي (بدون أي اعتماد على UI).
class LiveItem {
  final String id;
  final PlanEntry entry;
  final List<LiveStage> stages;
  int restTotalSec;
  int restRemainingSec;
  int stageIndex = 0;
  int overdueSec = 0;
  bool paused = false;
  bool burntOutside = false;
  LiveStatus status = LiveStatus.waiting;

  LiveItem._(this.id, this.entry, this.stages, this.restTotalSec)
      : restRemainingSec = restTotalSec;

  factory LiveItem.fromPlanned(PlannedItem p, {bool started = true}) {
    final item = LiveItem._(
      p.entry.id,
      p.entry,
      p.stages
          .map((s) => LiveStage(s.spec, s.zone, s.duration.inSeconds))
          .toList(),
      p.rest.inSeconds,
    );
    item.status = started ? LiveStatus.cooking : LiveStatus.waiting;
    return item;
  }

  LiveStage get current => stages[stageIndex];

  bool get isCooking => status == LiveStatus.cooking;

  /// المؤقت وصل صفر وبينتظر "قلبت" من المستخدم.
  bool get flipDue => isCooking && current.remainingSec <= 0;

  LiveStage? get nextStage =>
      stageIndex + 1 < stages.length ? stages[stageIndex + 1] : null;

  NextAction get nextAction {
    if (!isCooking) return NextAction.none;
    final n = nextStage;
    if (n == null) return NextAction.pull;
    return n.zone != current.zone ? NextAction.move : NextAction.flip;
  }

  /// عدد الثواني المتبقية للشوي فقط.
  int get remainingCookSec {
    if (status == LiveStatus.resting || status == LiveStatus.done) return 0;
    var sum = current.remainingSec;
    for (var i = stageIndex + 1; i < stages.length; i++) {
      sum += stages[i].durationSec;
    }
    return sum;
  }

  int get remainingTotalSec {
    if (status == LiveStatus.done) return 0;
    if (status == LiveStatus.resting) return restRemainingSec;
    return remainingCookSec + restTotalSec;
  }

  int get totalCookSec => stages.fold(0, (a, s) => a + s.durationSec);

  /// 0..1 تقدّم الشوي (للسيخ اللي بيتملي).
  double get progress {
    if (status == LiveStatus.resting || status == LiveStatus.done) return 1.0;
    var done = 0;
    var total = 0;
    for (var i = 0; i < stages.length; i++) {
      total += stages[i].durationSec;
      if (i < stageIndex) {
        done += stages[i].durationSec;
      } else if (i == stageIndex) {
        done += stages[i].durationSec - stages[i].remainingSec;
      }
    }
    return total == 0 ? 1.0 : (done / total).clamp(0.0, 1.0).toDouble();
  }

  void start() {
    if (status == LiveStatus.waiting) status = LiveStatus.cooking;
  }

  void tick(int seconds) {
    if (paused) return;
    switch (status) {
      case LiveStatus.cooking:
        final cur = current;
        if (cur.remainingSec > 0) {
          cur.remainingSec -= seconds;
          if (cur.remainingSec < 0) {
            overdueSec += -cur.remainingSec;
            cur.remainingSec = 0;
          }
        } else {
          overdueSec += seconds;
        }
        break;
      case LiveStatus.resting:
        restRemainingSec -= seconds;
        if (restRemainingSec <= 0) {
          restRemainingSec = 0;
          status = LiveStatus.done;
        }
        break;
      case LiveStatus.waiting:
      case LiveStatus.done:
        break;
    }
  }

  /// "قلبت": يروح للمرحلة التالية، ولو آخر مرحلة يسحب من الشبك ويبدأ الراحة.
  void flip() {
    if (!isCooking) return;
    overdueSec = 0;
    if (stageIndex + 1 < stages.length) {
      stageIndex++;
    } else {
      current.remainingSec = 0;
      if (restTotalSec > 0) {
        status = LiveStatus.resting;
        restRemainingSec = restTotalSec;
      } else {
        status = LiveStatus.done;
      }
    }
  }

  /// +دقيقة (أو أي عدد ثواني) على المرحلة الحالية.
  void addSeconds(int seconds) {
    if (!isCooking) return;
    current.remainingSec += seconds;
    current.durationSec += seconds;
    if (current.remainingSec > 0) overdueSec = 0;
  }

  void pause() => paused = true;
  void resume() => paused = false;

  /// نضرب الزمن المتبقي (المرحلة الحالية + اللي بعدها) في معامل.
  void scaleRemaining(double k) {
    if (status != LiveStatus.cooking && status != LiveStatus.waiting) return;
    for (var i = stageIndex; i < stages.length; i++) {
      final s = stages[i];
      if (i == stageIndex) {
        final done = s.durationSec - s.remainingSec;
        s.remainingSec = (s.remainingSec * k).round();
        s.durationSec = done + s.remainingSec;
      } else {
        s.durationSec = (s.durationSec * k).round();
        s.remainingSec = s.durationSec;
      }
    }
  }

  /// يضبط إجمالي زمن الشوي المتبقي على قيمة معيّنة (من الميزان مثلاً).
  void setRemainingCookSeconds(int target) {
    final cur = remainingCookSec;
    if (cur <= 0) {
      current.remainingSec = target;
      current.durationSec += target;
      return;
    }
    scaleRemaining(target / cur);
  }

  /// قطعة اتحرقت من برّه: المراحل المباشرة المتبقية تتحوّل لغير مباشر وتطوّل.
  void markBurntOutside(double directCut) {
    if (!isCooking) return;
    burntOutside = true;
    final k = (1 / directCut).clamp(1.0, 2.0).toDouble();
    for (var i = stageIndex; i < stages.length; i++) {
      final s = stages[i];
      if (s.zone == Zone.direct) {
        s.zone = Zone.indirect;
        if (i == stageIndex) {
          final done = s.durationSec - s.remainingSec;
          s.remainingSec = (s.remainingSec * k).round();
          s.durationSec = done + s.remainingSec;
        } else {
          s.durationSec = (s.durationSec * k).round();
          s.remainingSec = s.durationSec;
        }
      }
    }
  }
}

class LiveSession {
  final List<LiveItem> items;
  LiveSession(this.items);

  factory LiveSession.fromPlanned(List<PlannedItem> planned,
          {bool started = true}) =>
      LiveSession(planned
          .map((p) => LiveItem.fromPlanned(p, started: started))
          .toList());

  void tick([int seconds = 1]) {
    for (final i in items) {
      i.tick(seconds);
    }
  }

  LiveItem byId(String id) => items.firstWhere((i) => i.id == id);

  /// الوقت المتبقي لحد ما كل حاجة تخلص (الأطول).
  Duration get remainingAll {
    var m = 0;
    for (final i in items) {
      if (i.remainingTotalSec > m) m = i.remainingTotalSec;
    }
    return Duration(seconds: m);
  }

  Duration get remainingCookAll {
    var m = 0;
    for (final i in items) {
      if (i.remainingCookSec > m) m = i.remainingCookSec;
    }
    return Duration(seconds: m);
  }

  bool get allDone => items.every((i) => i.status == LiveStatus.done);
}
