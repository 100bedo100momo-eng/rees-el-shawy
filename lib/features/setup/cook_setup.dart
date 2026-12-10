import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/engine/engine.dart';

/// إعدادات الشوّاية والفحم والجو — بتتحفظ على الموبايل وبتتحمّل مع فتح التطبيق.
class CookSetup {
  final GrillShape shape;
  final GrillSize size;
  final bool hasLid;
  final GrillSurface surface;
  final double coalKg;
  final CoalType coalType;
  final CoalState coalState;
  final CoalDistribution distribution;
  final WindLevel wind;
  final double tempC;

  const CookSetup({
    this.shape = GrillShape.rect,
    this.size = GrillSize.medium,
    this.hasLid = false,
    this.surface = GrillSurface.grate,
    this.coalKg = 1.5,
    this.coalType = CoalType.lump,
    this.coalState = CoalState.fullAsh,
    this.distribution = CoalDistribution.twoZone,
    this.wind = WindLevel.medium,
    this.tempC = 24,
  });

  CookSetup copyWith({
    GrillShape? shape,
    GrillSize? size,
    bool? hasLid,
    GrillSurface? surface,
    double? coalKg,
    CoalType? coalType,
    CoalState? coalState,
    CoalDistribution? distribution,
    WindLevel? wind,
    double? tempC,
  }) =>
      CookSetup(
        shape: shape ?? this.shape,
        size: size ?? this.size,
        hasLid: hasLid ?? this.hasLid,
        surface: surface ?? this.surface,
        coalKg: coalKg ?? this.coalKg,
        coalType: coalType ?? this.coalType,
        coalState: coalState ?? this.coalState,
        distribution: distribution ?? this.distribution,
        wind: wind ?? this.wind,
        tempC: tempC ?? this.tempC,
      );

  GrillProfile grill(Coefficients c) => GrillProfile.preset(
        name: 'شوّايتي',
        shape: shape,
        size: size,
        coefficients: c,
        hasLid: hasLid,
      );

  CoalSetup get coal => CoalSetup(
        kg: coalKg,
        type: coalType,
        state: coalState,
        distribution: distribution,
      );

  Conditions get conditions => Conditions(
        wind: wind,
        tempC: tempC,
        lidClosed: hasLid,
      );

  Map<String, dynamic> toJson() => {
        'shape': shape.name,
        'size': size.name,
        'hasLid': hasLid,
        'surface': surface.name,
        'coalKg': coalKg,
        'coalType': coalType.name,
        'coalState': coalState.name,
        'distribution': distribution.name,
        'wind': wind.name,
        'tempC': tempC,
      };

  factory CookSetup.fromJson(Map<String, dynamic> j) {
    T pick<T extends Enum>(List<T> v, String? n, T d) =>
        v.firstWhere((e) => e.name == n, orElse: () => d);
    const d = CookSetup();
    return CookSetup(
      shape: pick(GrillShape.values, j['shape'] as String?, d.shape),
      size: pick(GrillSize.values, j['size'] as String?, d.size),
      hasLid: (j['hasLid'] as bool?) ?? d.hasLid,
      surface: pick(GrillSurface.values, j['surface'] as String?, d.surface),
      coalKg: (j['coalKg'] as num?)?.toDouble() ?? d.coalKg,
      coalType: pick(CoalType.values, j['coalType'] as String?, d.coalType),
      coalState: pick(CoalState.values, j['coalState'] as String?, d.coalState),
      distribution: pick(
          CoalDistribution.values, j['distribution'] as String?, d.distribution),
      wind: pick(WindLevel.values, j['wind'] as String?, d.wind),
      tempC: (j['tempC'] as num?)?.toDouble() ?? d.tempC,
    );
  }
}

const _kSetup = 'cook_setup_v1';

/// الإعداد الحالي. التحميل من الذاكرة بيتم مرة واحدة في main().
class CookSetupController extends Notifier<CookSetup> {
  @override
  CookSetup build() => ref.read(initialSetupProvider);

  void update(CookSetup Function(CookSetup) f) {
    state = f(state);
    _save();
  }

  Future<void> _save() async {
    try {
      final sp = await SharedPreferences.getInstance();
      await sp.setString(_kSetup, jsonEncode(state.toJson()));
    } catch (_) {}
  }
}

final initialSetupProvider = Provider<CookSetup>((_) => const CookSetup());

final cookSetupProvider =
    NotifierProvider<CookSetupController, CookSetup>(CookSetupController.new);

Future<CookSetup> loadSavedSetup() async {
  try {
    final sp = await SharedPreferences.getInstance();
    final s = sp.getString(_kSetup);
    if (s != null) return CookSetup.fromJson(jsonDecode(s) as Map<String, dynamic>);
  } catch (_) {}
  return const CookSetup();
}
