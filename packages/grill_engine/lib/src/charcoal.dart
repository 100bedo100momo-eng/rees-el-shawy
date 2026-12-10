import 'coefficients.dart';
import 'models.dart';

enum CharcoalAlert { none, refillSoon, settling, burnedOut }

/// متتبّع الفحم: مدة الاحتراق التقريبية + تنبيه قبل النفاد + فترة الانتظار بعد الإضافة.
class CharcoalTracker {
  final Coefficients c;
  final CoalType type;
  final DateTime litAt;
  final DateTime burnEndsAt;
  final DateTime? settleUntil;
  final bool lidClosed;
  final WindLevel wind;

  const CharcoalTracker._(this.c, this.type, this.litAt, this.burnEndsAt,
      this.settleUntil, this.lidClosed, this.wind);

  /// معدل الاحتراق (دقيقة/كيلو) بعد تأثير الغطا والهوا.
  static double burnMinutesPerKg(
      Coefficients c, CoalType type, bool lidClosed, WindLevel wind) {
    var rate = c.d(['charcoal', 'burn_min_per_kg', type.key]);
    if (!lidClosed) rate *= c.d(['charcoal', 'lid_open_burn']);
    rate *= c.d(['charcoal', 'wind_burn', wind.key]);
    return rate;
  }

  factory CharcoalTracker.start({
    required Coefficients c,
    required double kg,
    required CoalType type,
    required DateTime now,
    bool lidClosed = false,
    WindLevel wind = WindLevel.still,
  }) {
    final mins = kg * burnMinutesPerKg(c, type, lidClosed, wind);
    return CharcoalTracker._(c, type, now,
        now.add(Duration(seconds: (mins * 60).round())), null, lidClosed, wind);
  }

  Duration remaining(DateTime now) {
    final r = burnEndsAt.difference(now);
    return r.isNegative ? Duration.zero : r;
  }

  Duration totalBurn() => burnEndsAt.difference(litAt);

  double minutesBurning(DateTime now) =>
      now.difference(litAt).inSeconds / 60.0;

  /// 0..1 للشريط: المتبقي من الفحم.
  double remainingFraction(DateTime now) {
    final total = totalBurn().inSeconds;
    if (total <= 0) return 0;
    return (remaining(now).inSeconds / total).clamp(0.0, 1.0).toDouble();
  }

  bool shouldWarn(DateTime now) {
    final warn = c.d(['charcoal', 'warn_before_min']);
    final r = remaining(now);
    return r > Duration.zero && r.inSeconds <= warn * 60;
  }

  CharcoalAlert alert(DateTime now) {
    if (remaining(now) == Duration.zero) return CharcoalAlert.burnedOut;
    if (isSettling(now)) return CharcoalAlert.settling;
    if (shouldWarn(now)) return CharcoalAlert.refillSoon;
    return CharcoalAlert.none;
  }

  bool isSettling(DateTime now) =>
      settleUntil != null && now.isBefore(settleUntil!);

  /// مضاعف حرارة مؤقت: بعد الإضافة الحرارة بتنزل شوية لحد ما الفحم الجديد يولّع.
  double heatMultiplier(DateTime now) =>
      isSettling(now) ? c.d(['charcoal', 'settle_heat_drop']) : 1.0;

  /// إضافة فحم (الافتراضي ٣٠٠ جم): تمدّ مدة الاحتراق وتبدأ فترة الانتظار.
  CharcoalTracker addCoal(DateTime now, {double? grams}) {
    final g = grams ?? c.d(['charcoal', 'refill_grams']);
    final extra = g / 1000 * burnMinutesPerKg(c, type, lidClosed, wind);
    final base = burnEndsAt.isAfter(now) ? burnEndsAt : now;
    final settle = c.d(['charcoal', 'settle_min']);
    return CharcoalTracker._(
      c,
      type,
      litAt,
      base.add(Duration(seconds: (extra * 60).round())),
      now.add(Duration(seconds: (settle * 60).round())),
      lidClosed,
      wind,
    );
  }

  /// لو الهوا/الغطا اتغيّروا: نعيد حساب المتبقي بمعدل جديد.
  CharcoalTracker withConditions(DateTime now,
      {bool? lidClosed, WindLevel? wind}) {
    final newLid = lidClosed ?? this.lidClosed;
    final newWind = wind ?? this.wind;
    final oldRate = burnMinutesPerKg(c, type, this.lidClosed, this.wind);
    final newRate = burnMinutesPerKg(c, type, newLid, newWind);
    final remainingSec = remaining(now).inSeconds * (newRate / oldRate);
    return CharcoalTracker._(c, type, litAt,
        now.add(Duration(seconds: remainingSec.round())), settleUntil, newLid, newWind);
  }
}
