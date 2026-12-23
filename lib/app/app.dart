import '../features/chat/application/controllers/chat_controller.dart';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../features/notifications/application/controllers/push_coordinator.dart';
import '../features/notifications/presentation/widgets/in_app_alert_banner.dart';
import '../features/system/presentation/widgets/maintenance_host.dart';
import '../shared/providers/language.dart';
import '../shared/providers/theme.dart';
import '../shared/widgets/offline_signal.dart';
import 'router/app_router.dart';
import 'theme/app_theme.dart';

class SoneSeeYarApp extends ConsumerWidget {
  const SoneSeeYarApp({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Keep the push coordinator alive for foreground/opened handling.
    ref.read(pushCoordinatorProvider);
    ref.listen(chatEventsProvider, (_, next) {
      if (next case AsyncData(:final value)) {
        ref.read(pushCoordinatorProvider.notifier).handleChatEvent(value);
      }
    });
    return MaterialApp.router(
      debugShowCheckedModeBanner: false,
      title: 'Sone See Yar',
      theme: appTheme,
      darkTheme: appDarkTheme,
      themeMode: ref.watch(themeModeProvider),
      routerConfig: ref.watch(routerProvider),
      locale: Locale(ref.watch(languageProvider)),
      supportedLocales: const [Locale('en'), Locale('my'), Locale('zh')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      builder: (context, child) => Stack(
        fit: StackFit.expand,
        children: [
          if (child != null) child else const SizedBox.shrink(),
          const InAppAlertBannerHost(),
          const OfflineNotice(),
          const MaintenanceHost(),
        ],
      ),
    );
  }
}
