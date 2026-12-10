import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:rees_el_shawy/l10n/app_localizations.dart';

import 'core/engine/engine.dart';
import 'features/home/home_screen.dart';
import 'ui/design_system/theme.dart';
import 'ui/design_system/typography.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await preloadFonts();
  final engine = await loadGrillEngine();
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light,
  ));
  runApp(ProviderScope(
    overrides: [engineProvider.overrideWithValue(engine)],
    child: const ReesElShawyApp(),
  ));
}

class ReesElShawyApp extends StatelessWidget {
  const ReesElShawyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      onGenerateTitle: (c) => AppLocalizations.of(c).appName,
      debugShowCheckedModeBanner: false,
      theme: RitTheme.kraft(),
      darkTheme: RitTheme.dark(),
      // الداكن هو الافتراضي (الوضع الفاتح اختياري من الإعدادات)
      themeMode: ThemeMode.dark,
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
