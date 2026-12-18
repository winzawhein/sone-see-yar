import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:sone_see_yar/l10n/strings.dart';
import 'package:sone_see_yar/core/services/session.dart';
import 'package:sone_see_yar/core/services/taps.dart';
import 'package:sone_see_yar/shared/providers/language.dart';
import 'package:sone_see_yar/shared/widgets/frost.dart';
import 'package:sone_see_yar/shared/widgets/glass_background.dart';
import 'package:sone_see_yar/shared/widgets/action_bar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sone_see_yar/shared/widgets/resource_page.dart';

import '../../application/controllers/profile_controller.dart';

class ProfilePage extends ConsumerWidget {
  const ProfilePage({super.key, required this.title});
  final String title;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (ref.watch(sessionTokenProvider) == null) {
      return Scaffold(
        extendBody: true,
        bottomNavigationBar: const ActionBar(index: 4),
        appBar: AppBar(
          leadingWidth: 72,
          leading: const GlassBack(),
          title: Text(title),
        ),
        body: GlassBackground(
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              FilledButton.icon(
                onPressed: tap(() => context.go('/login?next=/profile')),
                icon: const Icon(LucideIcons.userRound),
                label: Text(context.tr('Sign in', 'အကောင့်ဝင်ရန်')),
              ),
              for (final row in [
                (
                  LucideIcons.heart,
                  context.tr('Saved', 'သိမ်းထားသည်များ'),
                  '/favorites',
                ),
                (
                  LucideIcons.layers,
                  context.tr('My listings', 'ကျွန်ုပ်၏ ကြော်ငြာများ'),
                  '/my_listings',
                ),
                (LucideIcons.menu, context.tr('Menu', 'မီနူး'), '/menu'),
              ])
                ListTile(
                  leading: Icon(row.$1),
                  title: Text(row.$2),
                  trailing: const Icon(LucideIcons.chevronRight),
                  onTap: tap(() => context.push(row.$3)),
                ),
              ListTile(
                leading: const Icon(LucideIcons.languages),
                title: Text(
                  context.tr('Language · မြန်မာ', 'ဘာသာစကား · English'),
                ),
                onTap: tap(() => ref.read(languageProvider.notifier).toggle()),
              ),
            ],
          ),
        ),
      );
    }
    final provider = profileOverviewProvider;
    return ResourcePage(
      tab: 4,
      title: title,
      items: ref.watch(provider),
      retry: () => ref.invalidate(provider),
    );
  }
}
