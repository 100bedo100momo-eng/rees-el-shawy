import 'dart:ui';

final RegExp _tok = RegExp(r'[MmLlHhVvCcQqZz]|-?(?:\d+\.?\d*|\.\d+)');

/// قارئ مبسّط لمسارات SVG (M L H V C Q Z - مطلق ونسبي).
/// بنكتب الأيقونات والرسومات كنصوص مسارات عشان نستخدم نفس البيانات في
/// الـ Mockups والتطبيق من غير أي حزمة خارجية.
Path parseSvgPath(String d) {
  final path = Path();
  final t = _tok.allMatches(d).map((m) => m.group(0)!).toList();
  var i = 0;
  var cx = 0.0, cy = 0.0, sx = 0.0, sy = 0.0;
  String cmd = 'M';

  bool isNum(int k) => k < t.length && !RegExp(r'[A-Za-z]').hasMatch(t[k]);
  double n() => double.parse(t[i++]);

  while (i < t.length) {
    if (RegExp(r'[A-Za-z]').hasMatch(t[i])) cmd = t[i++];
    final rel = cmd == cmd.toLowerCase();
    switch (cmd.toUpperCase()) {
      case 'M':
        var x = n(), y = n();
        if (rel) {
          x += cx;
          y += cy;
        }
        path.moveTo(x, y);
        cx = sx = x;
        cy = sy = y;
        cmd = rel ? 'l' : 'L';
        break;
      case 'L':
        while (isNum(i)) {
          var x = n(), y = n();
          if (rel) {
            x += cx;
            y += cy;
          }
          path.lineTo(x, y);
          cx = x;
          cy = y;
        }
        break;
      case 'H':
        while (isNum(i)) {
          var x = n();
          if (rel) x += cx;
          path.lineTo(x, cy);
          cx = x;
        }
        break;
      case 'V':
        while (isNum(i)) {
          var y = n();
          if (rel) y += cy;
          path.lineTo(cx, y);
          cy = y;
        }
        break;
      case 'C':
        while (isNum(i)) {
          var x1 = n(), y1 = n(), x2 = n(), y2 = n(), x = n(), y = n();
          if (rel) {
            x1 += cx;
            y1 += cy;
            x2 += cx;
            y2 += cy;
            x += cx;
            y += cy;
          }
          path.cubicTo(x1, y1, x2, y2, x, y);
          cx = x;
          cy = y;
        }
        break;
      case 'Q':
        while (isNum(i)) {
          var x1 = n(), y1 = n(), x = n(), y = n();
          if (rel) {
            x1 += cx;
            y1 += cy;
            x += cx;
            y += cy;
          }
          path.quadraticBezierTo(x1, y1, x, y);
          cx = x;
          cy = y;
        }
        break;
      case 'Z':
        path.close();
        cx = sx;
        cy = sy;
        break;
      default:
        i++;
    }
  }
  return path;
}
