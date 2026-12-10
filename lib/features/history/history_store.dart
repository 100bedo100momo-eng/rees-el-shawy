import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// سجل شوية بسيط على الموبايل (آخر ٥٠ شوية).
class HistoryEntry {
  final DateTime at;
  final List<String> names; // "كفتة ×3"
  final List<String> arts; // مفاتيح الرسم
  final bool finished; // خلصت ولا اتلغت
  final int minutes; // مدة الشوي الفعلية
  final int? stars; // تقييم ١-٥ (اختياري)
  final String note;

  const HistoryEntry({
    required this.at,
    required this.names,
    required this.arts,
    required this.finished,
    required this.minutes,
    this.stars,
    this.note = '',
  });

  HistoryEntry copyWith({int? stars, String? note}) => HistoryEntry(
      at: at,
      names: names,
      arts: arts,
      finished: finished,
      minutes: minutes,
      stars: stars ?? this.stars,
      note: note ?? this.note);

  Map<String, dynamic> toJson() => {
        'at': at.toIso8601String(),
        'names': names,
        'arts': arts,
        'finished': finished,
        'minutes': minutes,
        'stars': stars,
        'note': note,
      };

  factory HistoryEntry.fromJson(Map<String, dynamic> j) => HistoryEntry(
        at: DateTime.tryParse(j['at'] as String? ?? '') ?? DateTime.now(),
        names: ((j['names'] ?? []) as List).cast<String>(),
        arts: ((j['arts'] ?? []) as List).cast<String>(),
        finished: (j['finished'] as bool?) ?? false,
        minutes: (j['minutes'] as num?)?.toInt() ?? 0,
        stars: (j['stars'] as num?)?.toInt(),
        note: (j['note'] as String?) ?? '',
      );
}

const _kHistory = 'history_v1';

class HistoryController extends Notifier<List<HistoryEntry>> {
  @override
  List<HistoryEntry> build() {
    _load();
    return const [];
  }

  Future<void> _load() async {
    try {
      final sp = await SharedPreferences.getInstance();
      final raw = sp.getString(_kHistory);
      if (raw == null) return;
      final list = (jsonDecode(raw) as List)
          .map((e) => HistoryEntry.fromJson(e as Map<String, dynamic>))
          .toList();
      state = [...state, ...list.where((e) => !state.any((s) => s.at == e.at))]
        ..sort((a, b) => b.at.compareTo(a.at));
    } catch (_) {}
  }

  Future<void> _save() async {
    try {
      final sp = await SharedPreferences.getInstance();
      await sp.setString(
          _kHistory, jsonEncode(state.map((e) => e.toJson()).toList()));
    } catch (_) {}
  }

  void add(HistoryEntry e) {
    state = [e, ...state].take(50).toList();
    _save();
  }

  void rate(HistoryEntry e, int stars, String note) {
    state = [for (final x in state) identical(x, e) ? x.copyWith(stars: stars, note: note) : x];
    _save();
  }

  void clear() {
    state = const [];
    _save();
  }
}

final historyProvider =
    NotifierProvider<HistoryController, List<HistoryEntry>>(HistoryController.new);

/// فيه شوي شغّال دلوقتي؟ (الهوم بيستخدمها عشان يعرض "كمّل الشوي").
class ActiveCook extends Notifier<bool> {
  @override
  bool build() => false;
  void set(bool v) => state = v;
}

final activeCookProvider =
    NotifierProvider<ActiveCook, bool>(ActiveCook.new);
