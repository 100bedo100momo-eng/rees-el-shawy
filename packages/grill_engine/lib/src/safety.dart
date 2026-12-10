import 'coefficients.dart';

enum FoodSafetyStatus { ok, warn, discard }

class FoodSafety {
  final Coefficients c;
  FoodSafety(this.c);

  /// اللحمة برّه التلاجة: ساعتين (ساعة لو الجو حر).
  FoodSafetyStatus check(Duration outOfFridge, double ambientC) {
    final hot = ambientC >= c.d(['safety', 'hot_temp_c']);
    final limit = Duration(
        minutes: ((hot
                    ? c.d(['safety', 'max_out_hours_hot'])
                    : c.d(['safety', 'max_out_hours'])) *
                60)
            .round());
    if (outOfFridge >= limit) return FoodSafetyStatus.discard;
    if (outOfFridge.inSeconds >= limit.inSeconds * 0.75) {
      return FoodSafetyStatus.warn;
    }
    return FoodSafetyStatus.ok;
  }
}
