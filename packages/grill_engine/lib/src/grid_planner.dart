import 'coefficients.dart';
import 'cooking_data.dart';
import 'heat.dart';
import 'models.dart';

class Placement {
  final String entryId;
  final FoodItem item;
  final int count;
  final Zone zone;
  const Placement(this.entryId, this.item, this.count, this.zone);

  double get footprintCm2 => item.footprintCm2 * count;
}

enum GridIssue { crowded, zoneCrowded, flareRisk }

class GridIssueEntry {
  final GridIssue issue;
  final Zone? zone;
  final String? entryId;
  const GridIssueEntry(this.issue, {this.zone, this.entryId});
}

class GridReport {
  final double gridAreaCm2;
  final double usedCm2;
  final double fillRatio;
  final Map<Zone, double> zoneFill;
  final List<GridIssueEntry> issues;
  const GridReport(
      this.gridAreaCm2, this.usedCm2, this.fillRatio, this.zoneFill, this.issues);

  bool get fits => !issues.any((i) =>
      i.issue == GridIssue.crowded || i.issue == GridIssue.zoneCrowded);
}

/// تحقق من اتساع القطع على الشبك (القسم 6 في المواصفات).
class GridPlanner {
  final Coefficients c;
  GridPlanner(this.c);

  double zoneAreaCm2(GrillProfile grill, Zone zone) {
    final share = c.d(['grid', 'direct_zone_share']);
    return grill.areaCm2 * (zone == Zone.direct ? share : 1 - share);
  }

  double zoneCapacityCm2(GrillProfile grill, Zone zone) =>
      zoneAreaCm2(grill, zone) * c.d(['grid', 'max_fill_ratio']);

  GridReport check(GrillProfile grill, List<Placement> placements,
      {HeatResult? heat}) {
    final maxFill = c.d(['grid', 'max_fill_ratio']);
    final area = grill.areaCm2;
    final used = placements.fold(0.0, (a, p) => a + p.footprintCm2);
    final ratio = used / area;
    final issues = <GridIssueEntry>[];
    if (ratio > maxFill) issues.add(const GridIssueEntry(GridIssue.crowded));

    final zoneFill = <Zone, double>{};
    for (final z in Zone.values) {
      final zUsed = placements
          .where((p) => p.zone == z)
          .fold(0.0, (a, p) => a + p.footprintCm2);
      final f = zUsed / zoneAreaCm2(grill, z);
      zoneFill[z] = f;
      if (f > maxFill) issues.add(GridIssueEntry(GridIssue.zoneCrowded, zone: z));
    }

    for (final p in placements) {
      if (p.item.fatty && p.zone == Zone.direct) {
        issues.add(GridIssueEntry(GridIssue.flareRisk, entryId: p.entryId));
      }
    }
    return GridReport(area, used, ratio, zoneFill, issues);
  }
}
