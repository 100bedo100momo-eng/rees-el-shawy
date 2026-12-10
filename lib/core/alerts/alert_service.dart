import 'package:audioplayers/audioplayers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vibration/vibration.dart';

import '../../features/settings/app_prefs.dart';

enum AlertKind { flip, move, ready, lowCoal }

/// تنبيه لكل نوع: صوت قصير مميز + نمط اهتزاز مختلف.
///  flip    : تشششش (صوت الشوي)
///  move    : نقرتين خشب + تشش قصيرة
///  ready   : جرس نحاس
///  lowCoal : نغمتين هابطتين مستعجلتين
class AlertService {
  final Map<AlertKind, AudioPlayer> _players = {};
  bool soundEnabled = true;
  bool vibrationEnabled = true;

  static const _assets = {
    AlertKind.flip: 'sounds/flip_sizzle.wav',
    AlertKind.move: 'sounds/move_knock.wav',
    AlertKind.ready: 'sounds/ready_bell.wav',
    AlertKind.lowCoal: 'sounds/coal_low.wav',
  };

  static const _patterns = {
    AlertKind.flip: [0, 220, 120, 220],
    AlertKind.move: [0, 120, 90, 120, 90, 320],
    AlertKind.ready: [0, 700, 220, 700],
    AlertKind.lowCoal: [0, 160, 100, 160, 100, 160, 100, 420],
  };

  Future<void> fire(AlertKind kind) async {
    if (vibrationEnabled) {
      try {
        if (await Vibration.hasVibrator() == true) {
          Vibration.vibrate(pattern: _patterns[kind]!);
        }
      } catch (_) {}
    }
    if (soundEnabled) {
      try {
        final p = _players.putIfAbsent(kind, () => AudioPlayer());
        await p.stop();
        await p.play(AssetSource(_assets[kind]!), volume: 1.0);
      } catch (_) {}
    }
  }

  Future<void> dispose() async {
    for (final p in _players.values) {
      await p.dispose();
    }
  }
}

final alertServiceProvider = Provider<AlertService>((ref) {
  final s = AlertService();
  final pr = ref.read(initialPrefsProvider);
  s.soundEnabled = pr.sound;
  s.vibrationEnabled = pr.vibration;
  ref.onDispose(s.dispose);
  return s;
});
