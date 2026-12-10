import '../../core/engine/engine.dart';

/// بيحوّل "الوش/الناحية" في بيانات الصنف لرسم توضيحي (٢ أو ٤ نواحي).

const _fourSides = {'back', 'breast', 'right', 'left', 's1', 's2', 's3', 's4'};

int faceCountFor(FoodItem item) {
  for (final s in item.stages) {
    if (_fourSides.contains(s.side)) return 4;
  }
  return 2;
}

int faceIndexFor(String side, int faces) {
  if (faces == 4) {
    switch (side) {
      case 'back':
      case 's1':
        return 0;
      case 'breast':
      case 's2':
        return 1;
      case 'right':
      case 's3':
        return 2;
      case 'left':
      case 's4':
        return 3;
    }
    return 0;
  }
  switch (side) {
    case 'face_b':
    case 'skin_up':
    case 'breast': // فرخة على الشبك: ظهر (٠) ← صدر (١)
      return 1;
    default:
      return 0;
  }
}

/// النواحي اللي اتحمّرت قبل المرحلة الحالية.
Set<int> doneFacesFor(LiveItem item, int faces) {
  final out = <int>{};
  for (var i = 0; i < item.stageIndex && i < item.stages.length; i++) {
    out.add(faceIndexFor(item.stages[i].spec.side, faces));
  }
  if (item.status == LiveStatus.resting || item.status == LiveStatus.done) {
    for (var i = 0; i < faces; i++) {
      out.add(i);
    }
  }
  return out;
}
