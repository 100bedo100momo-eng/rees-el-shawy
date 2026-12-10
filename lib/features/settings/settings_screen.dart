import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/alerts/alert_service.dart';
import '../../ui/design_system/colors.dart';
import '../../ui/design_system/theme.dart';
import '../../ui/design_system/typography.dart';
import '../../ui/design_system/widgets/rit_button.dart';
import '../../ui/design_system/widgets/rit_screen.dart';
import 'app_prefs.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  @override
  Widget build(BuildContext context) {
    final p = context.rit;
    final prefs = ref.watch(appPrefsProvider);
    final ctl = ref.read(appPrefsProvider.notifier);
    final alerts = ref.read(alertServiceProvider);

    Widget sect(String t, Widget w, {String? hint}) => Padding(
          padding: const EdgeInsets.only(bottom: 20),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(t, style: RitText.display(p.text, size: 22)),
            if (hint != null)
              Text(hint, style: RitText.body(p.textDim, size: 13.5)),
            const SizedBox(height: 8),
            w,
          ]),
        );

    return RitScreen(
      title: 'الإعدادات',
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          sect(
              'شكل التطبيق',
              RitChoice<bool>(
                options: const [(true, 'داكن (فحم)'), (false, 'فاتح (ورق كرافت)')],
                value: prefs.dark,
                onChanged: ctl.setDark,
              )),
          sect(
              'الصوت',
              RitChoice<bool>(
                options: const [(true, 'شغّال'), (false, 'مقفول')],
                value: prefs.sound,
                onChanged: (v) {
                  alerts.soundEnabled = v;
                  ctl.setSound(v);
                },
              )),
          sect(
              'الاهتزاز',
              RitChoice<bool>(
                options: const [(true, 'شغّال'), (false, 'مقفول')],
                value: prefs.vibration,
                onChanged: (v) {
                  alerts.vibrationEnabled = v;
                  ctl.setVibration(v);
                },
              )),
          sect(
              'جرّب التنبيهات',
              Wrap(spacing: 8, runSpacing: 8, children: [
                for (final k in AlertKind.values)
                  SizedBox(
                    width: 150,
                    child: RitButton(
                      label: switch (k) {
                        AlertKind.flip => 'قلّب',
                        AlertKind.move => 'انقل',
                        AlertKind.ready => 'جاهز',
                        AlertKind.lowCoal => 'فحم قليل',
                      },
                      kind: RitButtonKind.secondary,
                      height: 56,
                      fontSize: 18,
                      onPressed: () => alerts.fire(k),
                    ),
                  ),
              ])),
          sect(
              'عن التطبيق',
              Text(
                  'ريّس الشوي — حاسبة وإدارة توقيتات الشوي على الفحم، شغّال أوفلاين بالكامل.\nالنسخة ${AppPrefs.version}',
                  style: RitText.body(p.textDim, size: 15))),
        ],
      ),
    );
  }
}
