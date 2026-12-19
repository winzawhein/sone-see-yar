import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../core/config/environment.dart';
import '../../../../l10n/strings.dart';
import '../../../../shared/providers/language.dart';
import '../../../../shared/providers/theme.dart';
import '../../../../shared/widgets/glass/glass_list_row.dart';
import '../../../../shared/widgets/glass/glass_panel.dart';
import '../../../../shared/widgets/glass/glass_toggle.dart';
import '../../../system/application/controllers/system_controller.dart';
import '../../application/controllers/profile_controller.dart';

class StaticInfoPanel extends ConsumerWidget {
  const StaticInfoPanel({super.key, this.guest = false});
  final bool guest;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = AppPalette.of(context);
    final dark = ref.watch(isDarkModeProvider);
    final locale = ref.watch(languageProvider);
    final aboutExpanded = ref.watch(aboutExpandedProvider);
    final config = ref.watch(appConfigProvider).value;
    final reduceMotion = MediaQuery.of(context).disableAnimations;
    final support = config?.support;

    Future<void> toggleLanguage() async {
      final next = locale == 'my' ? 'en' : 'my';
      if (guest) {
        await ref.read(languageProvider.notifier).setLocale(next);
      } else {
        await ref.read(profileControllerProvider.notifier).updateLocale(next);
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        GlassPanel(
          radius: 24,
          blur: 22,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              GlassListRow(
                title: context.tr('Dark mode', 'ညဘက်သုံးစနစ်'),
                leading: GlassIconTile(icon: LucideIcons.moon),
                showDivider: true,
                onTap: () =>
                    ref.read(themeModeProvider.notifier).setDark(!dark),
                trailing: GlassToggle(
                  value: dark,
                  semanticLabel: context.tr('Dark mode', 'ညဘက်သုံးစနစ်'),
                  onChanged: (value) =>
                      ref.read(themeModeProvider.notifier).setDark(value),
                ),
              ),
              GlassListRow(
                title: context.tr('Language', 'ဘာသာစကား'),
                subtitle: context.tr(
                  'Tap to switch language',
                  'ဘာသာစကားပြောင်းရန် နှိပ်ပါ',
                ),
                leading: GlassIconTile(icon: LucideIcons.languages),
                showDivider: true,
                onTap: toggleLanguage,
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      locale == 'my' ? 'English' : 'မြန်မာ',
                      style: TextStyle(
                        color: palette.brand,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Icon(
                      LucideIcons.chevronRight,
                      size: 18,
                      color: palette.muted,
                    ),
                  ],
                ),
              ),
              GlassListRow(
                title: context.tr('Terms', 'စည်းကမ်းသတ်မှတ်ချက်များ'),
                leading: GlassIconTile(icon: LucideIcons.fileText),
                showDivider: true,
                onTap: () => context.push('/pages/terms'),
              ),
              GlassListRow(
                title: context.tr(
                  'Privacy',
                  'ကိုယ်ရေးအချက်အလက် မူဝါဒ',
                ),
                leading: GlassIconTile(icon: LucideIcons.shield),
                showDivider: true,
                onTap: () => context.push('/pages/privacy'),
              ),
              GlassListRow(
                title: context.tr(
                  'Account deletion guide',
                  'အကောင့်ဖျက်သိမ်းရန် လမ်းညွှန်',
                ),
                leading: GlassIconTile(icon: LucideIcons.userX),
                showDivider: true,
                onTap: () => context.push('/pages/account-deletion'),
              ),
              GlassListRow(
                title: context.tr('About us', 'ကျွန်ုပ်တို့အကြောင်း'),
                leading: GlassIconTile(icon: LucideIcons.info),
                onTap: () => ref.read(aboutExpandedProvider.notifier).toggle(),
                trailing: AnimatedRotation(
                  turns: aboutExpanded ? 0.5 : 0,
                  duration: reduceMotion
                      ? Duration.zero
                      : const Duration(milliseconds: 220),
                  child: Icon(
                    LucideIcons.chevronDown,
                    size: 19,
                    color: palette.muted,
                  ),
                ),
              ),
              AnimatedSize(
                duration: reduceMotion
                    ? Duration.zero
                    : const Duration(milliseconds: 220),
                curve: Curves.easeOut,
                child: aboutExpanded
                    ? Padding(
                        padding: const EdgeInsets.fromLTRB(4, 2, 4, 14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              context.tr(
                                'A marketplace for buyers and sellers across Myanmar.',
                                'မြန်မာနိုင်ငံတစ်ဝန်း ဝယ်ယူရောင်းချနိုင်သည့် ဈေးကွက်',
                              ),
                              style: TextStyle(
                                color: palette.ink,
                                fontSize: 13.5,
                                height: 1.55,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              '${config?.appName ?? 'Sone See Yar'} · ${context.tr('Version', 'ဗားရှင်း')} ${Environment.version}',
                              style: TextStyle(
                                color: palette.muted,
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            if (support != null &&
                                (support.email != null ||
                                    support.phone != null ||
                                    support.facebookUrl != null)) ...[
                              const SizedBox(height: 10),
                              if (support.email != null &&
                                  support.email!.isNotEmpty)
                                _SupportLine(
                                  icon: LucideIcons.mail,
                                  text: support.email!,
                                ),
                              if (support.phone != null &&
                                  support.phone!.isNotEmpty)
                                _SupportLine(
                                  icon: LucideIcons.phone,
                                  text: support.phone!,
                                ),
                              if (support.facebookUrl != null &&
                                  support.facebookUrl!.isNotEmpty)
                                _SupportLine(
                                  icon: LucideIcons.globe,
                                  text: support.facebookUrl!,
                                ),
                            ],
                          ],
                        ),
                      )
                    : const SizedBox.shrink(),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        Center(
          child: Text(
            'Sone See Yar · v${Environment.version}',
            style: TextStyle(
              color: palette.muted,
              fontSize: 11.5,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ],
    );
  }
}

class _SupportLine extends StatelessWidget {
  const _SupportLine({required this.icon, required this.text});
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 5),
      child: Semantics(
        label: text,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () async {
            await Clipboard.setData(ClipboardData(text: text));
            if (context.mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text(context.tr('Copied', 'ကူးယူပြီး'))),
              );
            }
          },
          child: Row(
            children: [
              Icon(icon, size: 15, color: palette.brand),
              const SizedBox(width: 7),
              Expanded(
                child: Text(
                  text,
                  style: TextStyle(
                    color: palette.ink,
                    fontSize: 12.5,
                    decoration: TextDecoration.underline,
                  ),
                ),
              ),
              Icon(LucideIcons.copy, size: 14, color: palette.muted),
            ],
          ),
        ),
      ),
    );
  }
}
