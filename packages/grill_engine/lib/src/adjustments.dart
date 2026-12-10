import 'coefficients.dart';
import 'live_session.dart';

enum EmergencyEvent { coalWeak, windUp, gotCold, burntOutside }

class AdjustmentResult {
  final EmergencyEvent event;

  /// المعامل اللي اتضرب في الزمن المتبقي (1.0 = ما اتغيّرش).
  final double scale;

  /// الزيادة (أو النقص) في الزمن المتبقي لأطول صنف.
  final Duration delta;
  final bool uncertain;
  final List<String> affected;

  const AdjustmentResult(
      this.event, this.scale, this.delta, this.uncertain, this.affected);
}

/// أزرار التعديل الطارئ: تعيد حساب الباقي فورًا (عمليات حسابية خفيفة جدًا).
class EmergencyAdjuster {
  final Coefficients c;
  EmergencyAdjuster(this.c);

  AdjustmentResult apply(
    LiveSession session,
    EmergencyEvent event, {
    String? itemId,
    double currentTempC = 25,
  }) {
    final before = session.remainingAll;
    var scale = 1.0;
    var uncertain = false;
    final affected = <String>[];

    switch (event) {
      case EmergencyEvent.coalWeak:
        scale = 1 / c.d(['emergency', 'coal_weak_heat']);
        break;
      case EmergencyEvent.windUp:
        scale = 1 / c.d(['emergency', 'wind_up_heat']);
        uncertain = true;
        break;
      case EmergencyEvent.gotCold:
        scale = _coldScale(currentTempC);
        break;
      case EmergencyEvent.burntOutside:
        if (itemId != null) {
          session.byId(itemId).markBurntOutside(
              c.d(['emergency', 'burnt_outside_direct_cut']));
          affected.add(itemId);
        }
        break;
    }

    if (event != EmergencyEvent.burntOutside) {
      for (final i in session.items) {
        if (i.isCooking || i.status == LiveStatus.waiting) {
          i.scaleRemaining(scale);
          affected.add(i.id);
        }
      }
    }
    return AdjustmentResult(
        event, scale, session.remainingAll - before, uncertain, affected);
  }

  double _coldScale(double tempC) {
    final refC = c.d(['heat', 'temperature', 'ref_c']);
    final step = c.d(['heat', 'temperature', 'step_c']);
    final per = c.d(['heat', 'temperature', 'time_per_step']);
    final drop = c.d(['emergency', 'cold_drop_c']);
    double mult(double t) => 1 + per * (t < refC ? (refC - t) / step : 0.0);
    return mult(tempC - drop) / mult(tempC);
  }
}
