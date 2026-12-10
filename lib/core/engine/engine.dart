import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:grill_engine/grill_engine.dart';

export 'package:grill_engine/grill_engine.dart';

/// بيحمّل cooking_data.json + coefficients.json من الـ assets.
/// كل الأرقام بتتعدّل من الملفين من غير ما نلمس الكود.
Future<GrillEngine> loadGrillEngine() async {
  final coef = await rootBundle.loadString('assets/data/coefficients.json');
  final data = await rootBundle.loadString('assets/data/cooking_data.json');
  return GrillEngine(
      Coefficients.fromJsonString(coef), CookingData.fromJsonString(data));
}

/// بيتعمل له override في main() بعد التحميل.
final engineProvider = Provider<GrillEngine>(
    (ref) => throw UnimplementedError('engineProvider must be overridden'));
