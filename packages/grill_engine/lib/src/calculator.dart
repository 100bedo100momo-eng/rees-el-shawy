import 'coefficients.dart';

class PortionResult {
  final double meatKg;
  final double chickenKg;
  final double charcoalKg;
  final double totalFoodKg;
  final double minTotalKg;
  final double maxTotalKg;

  const PortionResult(this.meatKg, this.chickenKg, this.charcoalKg,
      this.totalFoodKg, this.minTotalKg, this.maxTotalKg);
}

class PortionCalculator {
  final Coefficients c;
  PortionCalculator(this.c);

  /// حاسبة الكمية: ٢٠٠-٣٠٠ جم للفرد (القسم 12).
  PortionResult calculate({
    required int people,
    double meatShare = 0.5,
    double? gramsPerPerson,
  }) {
    final g = gramsPerPerson ?? c.d(['portions', 'meat_g_default']);
    final totalKg = people * g / 1000;
    final minKg = people * c.d(['portions', 'meat_g_min']) / 1000;
    final maxKg = people * c.d(['portions', 'meat_g_max']) / 1000;
    final coalKg = (c.d(['portions', 'charcoal_base_g']) +
            c.d(['portions', 'charcoal_g_per_kg_food']) * totalKg) /
        1000;
    return PortionResult(
        totalKg * meatShare, totalKg * (1 - meatShare), coalKg, totalKg, minKg, maxKg);
  }
}
