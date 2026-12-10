import 'cooking_data.dart';
import 'models.dart';

class ThermoReading {
  final DateTime at;
  final double tempC;
  const ThermoReading(this.at, this.tempC);
}

class ThermoAdvice {
  final double targetC;
  final double carryoverC;

  /// اسحب من الشبك عند الدرجة دي (الهدف - Carryover).
  final double pullAtC;
  final double currentC;
  final bool reachedPull;
  final bool overshoot;

  /// تقدير الوقت المتبقي لحد درجة السحب (null لو معروفش).
  final Duration? remaining;
  final double progress;

  const ThermoAdvice({
    required this.targetC,
    required this.carryoverC,
    required this.pullAtC,
    required this.currentC,
    required this.reachedPull,
    required this.overshoot,
    required this.remaining,
    required this.progress,
  });
}

class ThermometerModel {
  final double startTempC;
  const ThermometerModel({this.startTempC = 5});

  /// Carryover بيزيد مع السُمك: للرفيع بيقل وللسميك بيزيد (٠.٥ - ١.٥ من القيمة الأساسية).
  double carryoverFor(FoodItem item, {double? thicknessCm}) {
    var base = item.carryoverC;
    final ref = item.refThicknessCm;
    if (thicknessCm != null && ref != null && ref > 0) {
      base *= (thicknessCm / ref).clamp(0.5, 1.5).toDouble();
    }
    return base;
  }

  ThermoAdvice advise({
    required FoodItem item,
    required Doneness doneness,
    required double currentC,
    List<ThermoReading> readings = const [],
    double? thicknessCm,
    int? plannedCookTotalSec,
  }) {
    final target = item.targetFor(doneness);
    if (target == null) {
      throw ArgumentError('No target temperature for ${item.id}');
    }
    final carry = carryoverFor(item, thicknessCm: thicknessCm);
    final pull = target - carry;
    final reached = currentC >= pull;
    final overshoot = currentC > target;
    final span = pull - startTempC;
    final progress =
        span <= 0 ? 1.0 : ((currentC - startTempC) / span).clamp(0.0, 1.0).toDouble();

    Duration? remaining;
    if (reached) {
      remaining = Duration.zero;
    } else if (readings.length >= 2) {
      final a = readings.first;
      final b = readings.last;
      final dt = b.at.difference(a.at).inSeconds;
      final rate = dt > 0 ? (b.tempC - a.tempC) / dt : 0.0;
      if (rate > 0) {
        remaining = Duration(seconds: ((pull - currentC) / rate).round());
      }
    } else if (plannedCookTotalSec != null) {
      remaining =
          Duration(seconds: (plannedCookTotalSec * (1 - progress)).round());
    }

    return ThermoAdvice(
      targetC: target,
      carryoverC: carry,
      pullAtC: pull,
      currentC: currentC,
      reachedPull: reached,
      overshoot: overshoot,
      remaining: remaining,
      progress: progress,
    );
  }
}
