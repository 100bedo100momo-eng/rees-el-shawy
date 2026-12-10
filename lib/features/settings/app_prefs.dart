import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// تفضيلات التطبيق (الثيم والصوت والاهتزاز).
class AppPrefs {
  static const version = '0.2.0';
  final bool dark;
  final bool sound;
  final bool vibration;
  const AppPrefs({this.dark = true, this.sound = true, this.vibration = true});

  AppPrefs copyWith({bool? dark, bool? sound, bool? vibration}) => AppPrefs(
      dark: dark ?? this.dark,
      sound: sound ?? this.sound,
      vibration: vibration ?? this.vibration);
}

final initialPrefsProvider = Provider<AppPrefs>((_) => const AppPrefs());

class AppPrefsController extends Notifier<AppPrefs> {
  @override
  AppPrefs build() => ref.read(initialPrefsProvider);

  Future<void> _put(String k, bool v) async {
    try {
      final sp = await SharedPreferences.getInstance();
      await sp.setBool(k, v);
    } catch (_) {}
  }

  void setDark(bool v) {
    state = state.copyWith(dark: v);
    _put('pref_dark', v);
  }

  void setSound(bool v) {
    state = state.copyWith(sound: v);
    _put('pref_sound', v);
  }

  void setVibration(bool v) {
    state = state.copyWith(vibration: v);
    _put('pref_vibration', v);
  }
}

final appPrefsProvider =
    NotifierProvider<AppPrefsController, AppPrefs>(AppPrefsController.new);

Future<AppPrefs> loadSavedPrefs() async {
  try {
    final sp = await SharedPreferences.getInstance();
    return AppPrefs(
      dark: sp.getBool('pref_dark') ?? true,
      sound: sp.getBool('pref_sound') ?? true,
      vibration: sp.getBool('pref_vibration') ?? true,
    );
  } catch (_) {
    return const AppPrefs();
  }
}
