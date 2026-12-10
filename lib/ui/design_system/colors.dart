import 'package:flutter/material.dart';

/// ألوان "شارع الأكل المصري + دخان الفحم". ممنوع أي بنفسجي/أزرق في الواجهة.
class RitColors {
  RitColors._();

  // الداكن (الافتراضي)
  static const charcoal = Color(0xFF1A1512); // فحم
  static const surface = Color(0xFF262019); // سطح ثانوي
  static const surfaceHi = Color(0xFF302820); // سطح مرتفع (بوستر)
  static const ash = Color(0xFF8C8277); // رمادي رماد (نص ثانوي)
  static const cream = Color(0xFFF3E9D8); // كريمي (نص أساسي)
  static const ember = Color(0xFFE8561C); // جمر (الرئيسي)
  static const glow = Color(0xFFFF8A3D); // جمر مضيء
  static const tomato = Color(0xFFC0392B); // تحذير
  static const thyme = Color(0xFF7A8B3A); // جاهز/نجاح
  static const ink = Color(0xFF0F0B09); // حدود الرسومات

  // لون الورق الكرافت (الوضع الفاتح)
  static const kraft = Color(0xFFEFE3CC);
  static const kraftDeep = Color(0xFFE2D2B2);
  static const kraftInk = Color(0xFF2B211A);

  // ألوان الشوي (من نيّه لمحمّر)
  static const rawMeat = Color(0xFFD9776A);
  static const browned = Color(0xFF7A3B16);
}

/// لوحة ألوان تتغيّر بين الداكن والفاتح (ThemeExtension).
@immutable
class RitPalette extends ThemeExtension<RitPalette> {
  final Color bg;
  final Color surface;
  final Color surfaceHi;
  final Color text;
  final Color textDim;
  final Color accent;
  final Color accentGlow;
  final Color danger;
  final Color ok;
  final Color line;
  final bool dark;

  const RitPalette({
    required this.bg,
    required this.surface,
    required this.surfaceHi,
    required this.text,
    required this.textDim,
    required this.accent,
    required this.accentGlow,
    required this.danger,
    required this.ok,
    required this.line,
    required this.dark,
  });

  static const darkPalette = RitPalette(
    bg: RitColors.charcoal,
    surface: RitColors.surface,
    surfaceHi: RitColors.surfaceHi,
    text: RitColors.cream,
    textDim: RitColors.ash,
    accent: RitColors.ember,
    accentGlow: RitColors.glow,
    danger: RitColors.tomato,
    ok: RitColors.thyme,
    line: Color(0xFF3B3229),
    dark: true,
  );

  static const kraftPalette = RitPalette(
    bg: RitColors.kraft,
    surface: RitColors.kraftDeep,
    surfaceHi: Color(0xFFD8C6A2),
    text: RitColors.kraftInk,
    textDim: Color(0xFF6B5E50),
    accent: Color(0xFFC9460F),
    accentGlow: RitColors.ember,
    danger: RitColors.tomato,
    ok: Color(0xFF5E6D27),
    line: Color(0xFFC7B58F),
    dark: false,
  );

  @override
  RitPalette copyWith() => this;

  @override
  RitPalette lerp(ThemeExtension<RitPalette>? other, double t) {
    if (other is! RitPalette) return this;
    return t < 0.5 ? this : other;
  }
}

extension RitContext on BuildContext {
  RitPalette get rit =>
      Theme.of(this).extension<RitPalette>() ?? RitPalette.darkPalette;
}
