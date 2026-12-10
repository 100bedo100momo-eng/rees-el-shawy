import 'dart:math' as math;

import 'coefficients.dart';

enum GrillShape { round, rect, barrel, table }

enum GrillSize { small, medium, large }

enum GridHeight { low, mid, high, custom }

enum CoalType { lump, briquette, coconut }

enum CoalState { lighting, halfAsh, fullAsh }

enum CoalDistribution { even, twoZone }

enum WindLevel { still, medium, strong }

enum Zone { direct, indirect }

enum Doneness { mediumRare, medium, well }

extension GrillShapeKey on GrillShape {
  String get key => name;
}

extension CoalTypeKey on CoalType {
  String get key => name;
}

extension CoalStateKey on CoalState {
  String get key => switch (this) {
        CoalState.lighting => 'lighting',
        CoalState.halfAsh => 'half_ash',
        CoalState.fullAsh => 'full_ash',
      };
}

extension DistributionKey on CoalDistribution {
  String get key => this == CoalDistribution.even ? 'even' : 'two_zone';
}

extension WindKey on WindLevel {
  String get key => name;
}

extension DonenessKey on Doneness {
  String get key => switch (this) {
        Doneness.mediumRare => 'medium_rare',
        Doneness.medium => 'medium',
        Doneness.well => 'well',
      };
}

Zone zoneFromKey(String k) => k == 'direct' ? Zone.direct : Zone.indirect;

/// ملف شخصي للشوّاية.
class GrillProfile {
  final String name;
  final GrillShape shape;

  /// للمستديرة: القطر. للباقي: العرض/الطول (سم).
  final double widthCm;

  /// للمستطيلة/البرميل/السفرة: العمق (سم). المستديرة بتتجاهله.
  final double depthCm;

  /// بُعد الشبك عن الفحم (سم).
  final double gridHeightCm;
  final bool hasLid;
  final bool hasVents;

  const GrillProfile({
    required this.name,
    required this.shape,
    required this.widthCm,
    this.depthCm = 0,
    this.gridHeightCm = 12,
    this.hasLid = true,
    this.hasVents = true,
  });

  /// مقاسات جاهزة (صغير/وسط/كبير) من coefficients.json.
  factory GrillProfile.preset({
    required String name,
    required GrillShape shape,
    required GrillSize size,
    required Coefficients coefficients,
    double gridHeightCm = 12,
    bool hasLid = true,
    bool hasVents = true,
  }) {
    final dims = coefficients.dl(['sizes', shape.key, size.name]);
    return GrillProfile(
      name: name,
      shape: shape,
      widthCm: dims[0],
      depthCm: dims.length > 1 ? dims[1] : 0,
      gridHeightCm: gridHeightCm,
      hasLid: hasLid,
      hasVents: hasVents,
    );
  }

  double get areaCm2 {
    if (shape == GrillShape.round) {
      final r = widthCm / 2;
      return math.pi * r * r;
    }
    return widthCm * depthCm;
  }

  GrillProfile copyWith({
    String? name,
    double? gridHeightCm,
    bool? hasLid,
    bool? hasVents,
  }) =>
      GrillProfile(
        name: name ?? this.name,
        shape: shape,
        widthCm: widthCm,
        depthCm: depthCm,
        gridHeightCm: gridHeightCm ?? this.gridHeightCm,
        hasLid: hasLid ?? this.hasLid,
        hasVents: hasVents ?? this.hasVents,
      );
}

class CoalSetup {
  final double kg;
  final CoalType type;
  final CoalState state;
  final CoalDistribution distribution;

  const CoalSetup({
    required this.kg,
    this.type = CoalType.lump,
    this.state = CoalState.fullAsh,
    this.distribution = CoalDistribution.twoZone,
  });

  double get grams => kg * 1000;

  CoalSetup copyWith({
    double? kg,
    CoalType? type,
    CoalState? state,
    CoalDistribution? distribution,
  }) =>
      CoalSetup(
        kg: kg ?? this.kg,
        type: type ?? this.type,
        state: state ?? this.state,
        distribution: distribution ?? this.distribution,
      );
}

class Conditions {
  final bool lidClosed;
  final WindLevel wind;
  final double tempC;
  final bool isNight;

  const Conditions({
    this.lidClosed = false,
    this.wind = WindLevel.still,
    this.tempC = 25,
    this.isNight = false,
  });

  Conditions copyWith({
    bool? lidClosed,
    WindLevel? wind,
    double? tempC,
    bool? isNight,
  }) =>
      Conditions(
        lidClosed: lidClosed ?? this.lidClosed,
        wind: wind ?? this.wind,
        tempC: tempC ?? this.tempC,
        isNight: isNight ?? this.isNight,
      );
}
