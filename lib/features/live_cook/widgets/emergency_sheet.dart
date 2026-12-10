import 'package:flutter/material.dart';
import 'package:rees_el_shawy/l10n/app_localizations.dart';

import '../../../core/engine/engine.dart';
import '../../../ui/design_system/colors.dart';
import '../../../ui/design_system/icons.dart';
import '../../../ui/design_system/typography.dart';
import '../../../ui/design_system/widgets/rit_button.dart';

/// نتيجة اختيار المستخدم في شاشة الطوارئ.
class EmergencyChoice {
  final EmergencyEvent event;
  final String? itemId;
  const EmergencyChoice(this.event, [this.itemId]);
}

Future<EmergencyChoice?> showEmergencySheet(
    BuildContext context, List<LiveItem> cookingItems) {
  return showModalBottomSheet<EmergencyChoice>(
    context: context,
    backgroundColor: context.rit.surface,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22))),
    builder: (_) => _EmergencySheet(items: cookingItems),
  );
}

class _EmergencySheet extends StatefulWidget {
  final List<LiveItem> items;
  const _EmergencySheet({required this.items});

  @override
  State<_EmergencySheet> createState() => _EmergencySheetState();
}

class _EmergencySheetState extends State<_EmergencySheet> {
  bool _pickItem = false;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final p = context.rit;
    final ar = Localizations.localeOf(context).languageCode == 'ar';
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(_pickItem ? l.emergencyWhichItem : l.emergencyTitle,
                style: RitText.display(p.text, size: 28)),
            const SizedBox(height: 10),
            if (!_pickItem) ...[
              _btn(l.emergencyCoalWeak, RitIcons.coals,
                  () => Navigator.pop(context, const EmergencyChoice(EmergencyEvent.coalWeak))),
              _btn(l.emergencyWindUp, RitIcons.wind,
                  () => Navigator.pop(context, const EmergencyChoice(EmergencyEvent.windUp))),
              _btn(l.emergencyCold, RitIcons.snow,
                  () => Navigator.pop(context, const EmergencyChoice(EmergencyEvent.gotCold))),
              _btn(l.emergencyBurnt, RitIcons.flame, () {
                if (widget.items.length == 1) {
                  Navigator.pop(context,
                      EmergencyChoice(EmergencyEvent.burntOutside, widget.items.first.id));
                } else {
                  setState(() => _pickItem = true);
                }
              }),
            ] else
              for (final i in widget.items)
                _btn(ar ? i.entry.item.nameAr : i.entry.item.nameEn, RitIcons.flame,
                    () => Navigator.pop(
                        context, EmergencyChoice(EmergencyEvent.burntOutside, i.id))),
          ],
        ),
      ),
    );
  }

  Widget _btn(String label, String icon, VoidCallback onTap) => Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: RitButton(
            label: label,
            icon: icon,
            kind: RitButtonKind.secondary,
            height: 64,
            fontSize: 21,
            onPressed: onTap),
      );
}
