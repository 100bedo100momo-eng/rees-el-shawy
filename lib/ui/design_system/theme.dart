import 'package:flutter/material.dart';

import 'colors.dart';
import 'typography.dart';

class RitTheme {
  RitTheme._();

  static ThemeData dark() => _build(RitPalette.darkPalette, Brightness.dark);
  static ThemeData kraft() => _build(RitPalette.kraftPalette, Brightness.light);

  static ThemeData _build(RitPalette p, Brightness b) {
    final scheme = ColorScheme(
      brightness: b,
      primary: p.accent,
      onPrimary: RitColors.cream,
      secondary: p.accentGlow,
      onSecondary: RitColors.ink,
      error: p.danger,
      onError: RitColors.cream,
      surface: p.surface,
      onSurface: p.text,
    );
    return ThemeData(
      useMaterial3: true,
      brightness: b,
      colorScheme: scheme,
      scaffoldBackgroundColor: p.bg,
      fontFamily: RitFonts.body,
      textTheme: RitText.textTheme(p.text, p.textDim),
      splashFactory: NoSplash.splashFactory,
      dividerColor: p.line,
      extensions: [p],
      pageTransitionsTheme: const PageTransitionsTheme(builders: {
        TargetPlatform.android: _RitTransitions(),
        TargetPlatform.iOS: _RitTransitions(),
      }),
    );
  }
}

/// انتقال بمعنى: الشاشة الجديدة بتطلع من تحت كأنها "سيخ بيتسحب" مع تكبير خفيف
/// للي وراها. ٢٦٠ مللي ثانية، مش Fade عام.
class _RitTransitions extends PageTransitionsBuilder {
  const _RitTransitions();

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    final curve = CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutCubic,
        reverseCurve: Curves.easeInCubic);
    final back = CurvedAnimation(
        parent: secondaryAnimation, curve: Curves.easeOutCubic);
    return ScaleTransition(
      scale: Tween<double>(begin: 1.0, end: 0.96).animate(back),
      child: SlideTransition(
        position: Tween<Offset>(begin: const Offset(0, 0.08), end: Offset.zero)
            .animate(curve),
        child: FadeTransition(
          opacity: Tween<double>(begin: 0.4, end: 1).animate(curve),
          child: child,
        ),
      ),
    );
  }
}

/// مدة الانتقالات الموحّدة (٢٠٠-٣٠٠ مللي ثانية).
const kRitTransition = Duration(milliseconds: 260);
