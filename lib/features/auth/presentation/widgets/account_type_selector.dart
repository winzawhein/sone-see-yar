import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../core/services/taps.dart';
import '../../../../l10n/strings.dart';
import '../../../../shared/widgets/frost.dart';
import '../../domain/entities/register_input.dart';

class AccountTypeSelector extends StatelessWidget {
  const AccountTypeSelector({
    super.key,
    required this.value,
    required this.onChanged,
    this.errorText,
  });

  final String value;
  final ValueChanged<String> onChanged;
  final String? errorText;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final reduce = MediaQuery.of(context).disableAnimations;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 14),
          child: Text(
            context.tr('Account type', 'အကောင့်အမျိုးအစား'),
            style: TextStyle(
              color: palette.ink,
              fontSize: 14,
              fontWeight: FontWeight.w600,
              height: Localizations.localeOf(context).languageCode == 'my'
                  ? 1.8
                  : 1.4,
            ),
          ),
        ),
        const SizedBox(height: 8),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: _AccountTypeCard(
                icon: LucideIcons.user,
                title: context.tr('Individual', 'တစ်ဦးချင်း'),
                help: context.tr(
                  'Buy and sell as a person',
                  'လူတစ်ဦးအနေဖြင့် ဝယ်ယူရောင်းချပါ',
                ),
                selected: value == AccountTypes.individual,
                onTap: () => onChanged(AccountTypes.individual),
                duration: reduce
                    ? Duration.zero
                    : const Duration(milliseconds: 180),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _AccountTypeCard(
                icon: LucideIcons.store,
                title: context.tr('Business', 'လုပ်ငန်း'),
                help: context.tr(
                  'Shop or company with a shop profile',
                  'ဆိုင်နှင့် ကုမ္ပဏီအတွက် ဆိုင်ပရိုဖိုင်',
                ),
                selected: value == AccountTypes.business,
                onTap: () => onChanged(AccountTypes.business),
                duration: reduce
                    ? Duration.zero
                    : const Duration(milliseconds: 180),
              ),
            ),
          ],
        ),
        if (errorText != null && errorText!.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(
              errorText!,
              style: TextStyle(color: palette.authError, fontSize: 13),
            ),
          ),
      ],
    );
  }
}

class _AccountTypeCard extends StatelessWidget {
  const _AccountTypeCard({
    required this.icon,
    required this.title,
    required this.help,
    required this.selected,
    required this.onTap,
    required this.duration,
  });

  final IconData icon;
  final String title;
  final String help;
  final bool selected;
  final VoidCallback onTap;
  final Duration duration;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return Semantics(
      button: true,
      selected: selected,
      checked: selected,
      inMutuallyExclusiveGroup: true,
      label: title,
      hint: help,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: tap(onTap),
        child: AnimatedContainer(
          duration: duration,
          constraints: const BoxConstraints(minHeight: 76),
          child: Stack(
            children: [
              Frost(
                radius: 18,
                blur: 18,
                rim: (selected ? palette.brand : palette.rim).toARGB32(),
                colors: selected
                    ? [
                        palette.brand.withValues(
                          alpha: palette.isDark ? .20 : .10,
                        ),
                        palette.authPaper,
                        palette.authPaper,
                      ]
                    : palette.ice,
                shadowColor: palette.shadow,
                shadowBlur: 12,
                shadowOffset: const Offset(0, 4),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            icon,
                            size: 18,
                            color: selected ? palette.brand : palette.authHint,
                          ),
                          const Spacer(),
                          Icon(
                            selected
                                ? LucideIcons.circleCheck
                                : LucideIcons.circle,
                            size: 17,
                            color: selected
                                ? palette.brand
                                : palette.authHint.withValues(alpha: 0.6),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        title,
                        style: TextStyle(
                          color: palette.ink,
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          height: 1.25,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        help,
                        style: TextStyle(
                          color: palette.authHint,
                          fontSize: 11.5,
                          height: 1.35,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (selected)
                Positioned.fill(
                  child: IgnorePointer(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: palette.brand, width: 1.5),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
