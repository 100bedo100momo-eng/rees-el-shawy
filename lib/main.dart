import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:rees_el_shawy/l10n/app_localizations.dart';

import 'core/engine/engine.dart';
import 'features/home/home_screen.dart';
import 'features/settings/app_prefs.dart';
import 'features/setup/cook_setup.dart';
import 'ui/design_system/theme.dart';
import 'ui/design_system/typography.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await preloadFonts();
  final engine = await loadGrillEngine();
  final prefs = await loadSavedPrefs();
  final setup = await loadSavedSetup();
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light,
  ));
  runApp(ProviderScope(
    overrides: [
      engineProvider.overrideWithValue(engine),
      initialPrefsProvider.overrideWithValue(prefs),
      initialSetupProvider.overrideWithValue(setup),
    ],
    child: const ReesElShawyApp(),
  ));
}

class ReesElShawyApp extends ConsumerWidget {
  const ReesElShawyApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dark = ref.watch(appPrefsProvider.select((p) => p.dark));
    return MaterialApp(
      onGenerateTitle: (c) => AppLocalizations.of(c).appName,
      debugShowCheckedModeBanner: false,
      theme: RitTheme.kraft(),
      darkTheme: RitTheme.dark(),
      // الداكن هو الافتراضي (الوضع الفاتح اختياري من الإعدادات)
      themeMode: dark ? ThemeMode.dark : ThemeMode.light,
      locale: const Locale('ar'),
      supportedLocales: const [Locale('ar'), Locale('en')],
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: const HomeScreen(),
    );
  }
}
