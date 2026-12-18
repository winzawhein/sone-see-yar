import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../shared/providers/language.dart';
import '../shared/providers/theme.dart';
import 'router/app_router.dart';
import 'theme/app_theme.dart';

class SoneSeeYarApp extends ConsumerWidget {
  const SoneSeeYarApp({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) => MaterialApp.router(
    debugShowCheckedModeBanner: false,
    title: 'Sone See Yar',
    theme: appTheme,
    darkTheme: appDarkTheme,
    themeMode: ref.watch(themeModeProvider),
    routerConfig: ref.watch(routerProvider),
    locale: Locale(ref.watch(languageProvider)),
    supportedLocales: const [Locale('en'), Locale('my')],
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
  );
}
