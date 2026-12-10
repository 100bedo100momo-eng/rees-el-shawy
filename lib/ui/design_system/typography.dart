import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// الخطوط:
///  - العناوين: Lalezar (عرض بشخصية)
///  - النصوص: IBM Plex Sans Arabic
///  - الأرقام والمؤقتات: IBM Plex Mono Bold (أرقام ثابتة العرض + سُمك واضح)
class RitFonts {
  RitFonts._();
  static const display = 'Lalezar';
  static const body = 'IBMPlexSansArabic';
  static const numeric = 'IBMPlexMono';
}

class RitText {
  RitText._();

  static const _tab = [FontFeature.tabularFigures()];

  static TextStyle display(Color c, {double size = 32, double height = 1.1}) =>
      TextStyle(
          fontFamily: RitFonts.display,
          fontSize: size,
          height: height,
          color: c,
          letterSpacing: 0);

  static TextStyle body(Color c,
          {double size = 16,
          FontWeight weight = FontWeight.w400,
          double height = 1.45}) =>
      TextStyle(
          fontFamily: RitFonts.body,
          fontSize: size,
          fontWeight: weight,
          height: height,
          color: c);

  /// أرقام المؤقت: كبيرة وتتقري من بعيد.
  static TextStyle digits(Color c, {double size = 56}) => TextStyle(
      fontFamily: RitFonts.numeric,
      fontWeight: FontWeight.w700,
      fontSize: size,
      height: 1.0,
      color: c,
      fontFeatures: _tab);

  static TextTheme textTheme(Color text, Color dim) => TextTheme(
        displayLarge: display(text, size: 44),
        displayMedium: display(text, size: 36),
        headlineMedium: display(text, size: 28),
        titleLarge: display(text, size: 24),
        titleMedium: body(text, size: 18, weight: FontWeight.w700),
        bodyLarge: body(text, size: 17),
        bodyMedium: body(text, size: 15),
        bodySmall: body(dim, size: 13),
        labelLarge: body(text, size: 17, weight: FontWeight.w700),
        labelMedium: body(dim, size: 13, weight: FontWeight.w500),
      );
}

/// يتأكد إن الخطوط اتحمّلت قبل أول إطار (عشان ما يبانش وميض).
Future<void> preloadFonts() async {
  const files = {
    RitFonts.display: ['assets/fonts/Lalezar-Regular.ttf'],
    RitFonts.numeric: ['assets/fonts/IBMPlexMono-Bold.ttf'],
  };
  for (final entry in files.entries) {
    final loader = FontLoader(entry.key);
    for (final f in entry.value) {
      loader.addFont(rootBundle.load(f));
    }
    await loader.load();
  }
}
