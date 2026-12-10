/// طبقة واحدة من رسمة Vector: مسار SVG + تعبئة + حدود (ألوان ARGB أو null).
class ArtLayer {
  final String d;
  final int? fill;
  final int? stroke;
  final double strokeWidth;
  const ArtLayer(this.d, this.fill, this.stroke, this.strokeWidth);
}
