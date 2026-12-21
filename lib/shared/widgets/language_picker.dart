import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../app/theme/app_colors.dart';
import '../../l10n/strings.dart';
import '../providers/language.dart';
import 'glass/glass_buttons.dart';
import 'glass/glass_list_row.dart';
import 'glass/glass_sheet.dart';

const _scripts = {'en': 'Aa', 'my': 'က', 'zh': '文'};

Future<void> chooseLanguage(
  BuildContext context,
  WidgetRef ref, {
  Future<void> Function(String)? save,
}) async {
  final current = ref.read(languageProvider);
  final choice = await showGlassBottomSheet<String>(
    context: context,
    title: context.tr('Choose language', 'ဘာသာစကား ရွေးပါ'),
    builder: (_) => SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final code in languageNames.keys)
            _LanguageOption(code: code, selected: current == code),
        ],
      ),
    ),
  );
  if (!context.mounted || choice == null || choice == current) return;
  if (save != null) {
    await save(choice);
  } else {
    await ref.read(languageProvider.notifier).setLocale(choice);
  }
}

class LanguageRow extends ConsumerWidget {
  const LanguageRow({super.key, this.save});
  final Future<void> Function(String)? save;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = AppPalette.of(context);
    final locale = ref.watch(languageProvider);
    return GlassListRow(
      title: context.tr('Language', 'ဘာသာစကား'),
      leading: GlassIconTile(icon: LucideIcons.languages),
      showDivider: true,
      onTap: () => chooseLanguage(context, ref, save: save),
      trailing: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: p.brand.withValues(alpha: .09),
          border: Border.all(color: p.brand.withValues(alpha: .16)),
          borderRadius: BorderRadius.circular(24),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              languageNames[locale]!,
              style: TextStyle(
                color: p.brand,
                fontWeight: FontWeight.w600,
                fontSize: 13,
              ),
            ),
            const SizedBox(width: 6),
            Icon(LucideIcons.chevronDown, size: 15, color: p.brand),
          ],
        ),
      ),
    );
  }
}

class _LanguageOption extends StatelessWidget {
  const _LanguageOption({required this.code, required this.selected});
  final String code;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    final translated = switch (code) {
      'my' => context.tr('Burmese', 'မြန်မာ', '缅甸语'),
      'zh' => context.tr('Simplified Chinese', 'တရုတ် (အတိုကောက်)', '简体中文'),
      _ => context.tr('English', 'အင်္ဂလိပ်', '英语'),
    };
    final name = languageNames[code]!;
    return Semantics(
      selected: selected,
      button: true,
      inMutuallyExclusiveGroup: true,
      child: PressScale(
        key: ValueKey('language-$code'),
        onTap: () => Navigator.of(context).pop(code),
        child: Container(
          margin: const EdgeInsets.symmetric(vertical: 5),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: selected ? p.brand.withValues(alpha: .55) : p.rim,
            ),
            gradient: LinearGradient(
              colors: selected
                  ? [p.brand.withValues(alpha: .15), const Color(0x156473ff)]
                  : p.ice,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(15),
                  gradient: selected
                      ? const LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [Color(0xff389cff), Color(0xff4546e6)],
                        )
                      : null,
                  color: selected ? null : p.brand.withValues(alpha: .09),
                ),
                child: Text(
                  _scripts[code]!,
                  style: TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.w700,
                    color: selected ? Colors.white : p.brand,
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      style: TextStyle(
                        fontSize: 16,
                        color: p.ink,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (translated != name)
                      Text(
                        translated,
                        style: TextStyle(fontSize: 13, color: p.muted),
                      ),
                  ],
                ),
              ),
              Icon(
                selected
                    ? Icons.check_circle_rounded
                    : Icons.radio_button_unchecked_rounded,
                color: selected ? p.brand : p.muted.withValues(alpha: .45),
                size: 23,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
