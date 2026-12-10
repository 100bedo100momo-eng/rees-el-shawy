import 'dart:convert';

/// غلاف على coefficients.json. كل رقم في الحساب بييجي من هنا،
/// فالمستخدم يقدر يعدّله من غير ما نلمس الكود.
class Coefficients {
  final Map<String, dynamic> raw;
  Coefficients(this.raw);

  factory Coefficients.fromJsonString(String source) =>
      Coefficients(json.decode(source) as Map<String, dynamic>);

  dynamic at(List<String> path) {
    dynamic cur = raw;
    for (final p in path) {
      if (cur is Map && cur.containsKey(p)) {
        cur = cur[p];
      } else {
        throw ArgumentError('Missing coefficient: ${path.join('.')}');
      }
    }
    return cur;
  }

  double d(List<String> path) => (at(path) as num).toDouble();

  String s(List<String> path) => at(path) as String;

  List<double> dl(List<String> path) =>
      (at(path) as List).map((e) => (e as num).toDouble()).toList();

  List<List<double>> pairs(List<String> path) => (at(path) as List)
      .map((e) => (e as List).map((x) => (x as num).toDouble()).toList())
      .toList();

  /// نسخة معدّلة (للتعلّم من السجل أو الضبط اليدوي).
  Coefficients withOverride(List<String> path, Object value) {
    final copy = json.decode(json.encode(raw)) as Map<String, dynamic>;
    dynamic cur = copy;
    for (var i = 0; i < path.length - 1; i++) {
      cur = (cur as Map)[path[i]];
    }
    (cur as Map)[path.last] = value;
    return Coefficients(copy);
  }
}
