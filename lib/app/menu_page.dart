import 'package:sone_see_yar/shared/widgets/language_picker.dart';
import 'package:sone_see_yar/core/services/taps.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../l10n/strings.dart';
import '../core/services/session.dart';
import '../features/auth/application/controllers/auth_controller.dart';
import '../shared/providers/language.dart';
import '../shared/widgets/glass_background.dart';
import 'router/destinations.dart';
import 'router/route_names.dart';

class MenuPage extends ConsumerWidget {
  const MenuPage({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final loggedIn = ref.watch(sessionTokenProvider) != null;
    return Scaffold(
      appBar: AppBar(
        leading: BackButton(
          onPressed: tap(() => Navigator.of(context).maybePop()),
        ),
        title: Text(context.tr('Menu', 'မီနူး')),
      ),
      body: GlassBackground(
        child: ListView(
          children: [
            ListTile(
              leading: const Icon(Icons.translate),
              title: Text(languageNames[ref.watch(languageProvider)]!),
              onTap: tap(() => chooseLanguage(context, ref)),
            ),
            ListTile(
              leading: Icon(loggedIn ? Icons.logout : Icons.login),
              title: Text(
                loggedIn
                    ? context.tr('Sign out', 'ထွက်ရန်')
                    : context.tr('Sign in', 'အကောင့်ဝင်ရန်'),
              ),
              onTap: tap(() {
                if (loggedIn) {
                  ref.read(authControllerProvider.notifier).logout();
                } else {
                  context.go(Routes.login);
                }
              }),
            ),
            const Divider(),
            for (final d in destinations.where((d) => !d.path.contains(':')))
              ListTile(
                leading: Icon(d.icon),
                title: Text(d.label(context)),
                trailing: Icon(
                  !loggedIn && d.private
                      ? Icons.lock_outline
                      : Icons.chevron_right,
                ),
                onTap: tap(() => context.go(d.path)),
              ),
          ],
        ),
      ),
    );
  }
}
