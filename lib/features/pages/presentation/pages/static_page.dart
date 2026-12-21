import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../core/errors/app_failure.dart';
import '../../../../core/utils/date_format.dart';
import '../../../../l10n/strings.dart';
import '../../../../shared/widgets/glass/glass_backdrop.dart';
import '../../../../shared/widgets/glass/glass_buttons.dart';
import '../../../../shared/widgets/glass/glass_dialog.dart';
import '../../../../shared/widgets/glass/glass_panel.dart';
import '../../../../core/push/push_providers.dart';
import '../../../system/application/controllers/system_controller.dart';
import '../../application/controllers/pages_controller.dart';

class StaticPageScreen extends ConsumerWidget {
  const StaticPageScreen({super.key, required this.slug});
  final String slug;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = AppPalette.of(context);
    final page = ref.watch(staticPageProvider(slug));
    final fallbackTitle = switch (slug) {
      'terms' => context.tr('Terms', 'စည်းကမ်းသတ်မှတ်ချက်များ'),
      'privacy' => context.tr('Privacy', 'ကိုယ်ရေးအချက်အလက် မူဝါဒ'),
      'account-deletion' => context.tr(
        'Account deletion guide',
        'အကောင့်ဖျက်သိမ်းရန် လမ်းညွှန်',
      ),
      _ => context.tr('Page', 'စာမျက်နှာ'),
    };
    final title = page.value?.title ?? fallbackTitle;
    return Scaffold(
      backgroundColor: palette.bg,
      body: Stack(
        fit: StackFit.expand,
        children: [
          const GlassBackdropBlobs(),
          SafeArea(
            child: Column(
              children: [
                GlassPageHeader(
                  title: title,
                  onBack: () {
                    if (context.canPop()) {
                      context.pop();
                    } else {
                      context.go('/');
                    }
                  },
                ),
                Expanded(
                  child: page.when(
                    loading: () => Center(
                      child: CircularProgressIndicator(color: palette.brand),
                    ),
                    error: (error, _) => Center(
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: GlassPanel(
                          padding: const EdgeInsets.all(20),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                error is AppFailure && error.status == 404
                                    ? LucideIcons.fileQuestion
                                    : LucideIcons.circleAlert,
                                color: palette.destructive,
                                size: 28,
                              ),
                              const SizedBox(height: 10),
                              Text(
                                error is AppFailure && error.status == 404
                                    ? context.tr(
                                        'This page is not available.',
                                        'ဤစာမျက်နှာ မရနိုင်ပါ။',
                                      )
                                    : context.tr(
                                        'Could not load this page.',
                                        'ဤစာမျက်နှာကို မရယူနိုင်ပါ။',
                                      ),
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: palette.ink,
                                  fontSize: 14,
                                  height: 1.5,
                                ),
                              ),
                              const SizedBox(height: 12),
                              if (slug == 'terms') ...[
                                const _TermsLink(),
                                const SizedBox(height: 12),
                              ],
                              GlassSecondaryButton(
                                label: context.tr('Retry', 'ထပ်စမ်း'),
                                onPressed: () =>
                                    ref.invalidate(staticPageProvider(slug)),
                                minHeight: 44,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    data: (content) => RefreshIndicator(
                      onRefresh: () async {
                        ref.invalidate(staticPageProvider(slug));
                        await ref.read(staticPageProvider(slug).future);
                      },
                      child: SingleChildScrollView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
                        child: GlassPanel(
                          radius: 24,
                          padding: const EdgeInsets.all(20),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                content.title,
                                style: TextStyle(
                                  color: palette.ink,
                                  fontSize: 20,
                                  fontWeight: FontWeight.w700,
                                  height: 1.4,
                                ),
                              ),
                              if (content.updatedAt != null) ...[
                                const SizedBox(height: 4),
                                Text(
                                  context
                                      .tr(
                                        'Last updated :date',
                                        'နောက်ဆုံးမွမ်းမံ :date',
                                      )
                                      .replaceAll(
                                        ':date',
                                        formatYangon(
                                          content.updatedAt,
                                          pattern: 'd MMM yyyy',
                                        ),
                                      ),
                                  style: TextStyle(
                                    color: palette.muted,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                              const SizedBox(height: 12),
                              if (slug == 'terms') ...[
                                const _TermsLink(),
                                const SizedBox(height: 12),
                              ],
                              Text(
                                content.content,
                                style: TextStyle(
                                  color: palette.ink.withValues(alpha: 0.88),
                                  fontSize: 14,
                                  height: 1.7,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _TermsLink extends ConsumerWidget {
  const _TermsLink();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final configured = ref.watch(
      appConfigProvider.select((config) => config.value?.links.termsUrl),
    );
    final uri = Uri.tryParse(configured?.trim() ?? '');
    final url =
        uri != null &&
            uri.scheme == 'https' &&
            uri.host == 'www.soneseeyar.com' &&
            uri.userInfo.isEmpty
        ? uri.toString()
        : 'https://www.soneseeyar.com/terms';
    return GlassSecondaryButton(
      label: context.tr('Open in browser', 'ဘရောက်ဇာတွင် ဖွင့်ရန်'),
      icon: LucideIcons.externalLink,
      minHeight: 44,
      onPressed: () async {
        final opened = await ref
            .read(urlLauncherServiceProvider)
            .openExternal(url);
        if (!opened && context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                context.tr('Could not open the link.', 'လင့်ခ်ကို ဖွင့်မရပါ။'),
              ),
            ),
          );
        }
      },
    );
  }
}
