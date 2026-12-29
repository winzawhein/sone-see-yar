import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../l10n/strings.dart';
import '../../../../shared/widgets/frost.dart';
import '../../../../shared/widgets/glass/glass_buttons.dart';
import '../../domain/entities/auth_method.dart';

class AuthMethodSelector extends StatelessWidget {
  const AuthMethodSelector({
    super.key,
    required this.methods,
    required this.value,
    required this.onChanged,
    this.enabled = true,
  });

  final List<AuthMethod> methods;
  final AuthMethod value;
  final ValueChanged<AuthMethod> onChanged;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    if (methods.length < 2) return const SizedBox.shrink();
    final palette = AppPalette.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Semantics(
        container: true,
        explicitChildNodes: true,
        label: context.tr('Sign-in methods', 'အကောင့်ဝင်နည်းများ', '登录方式'),
        child: Frost(
          radius: 17,
          blur: 18,
          rim: palette.authBorder.toARGB32(),
          colors: [palette.authPaper, palette.authPaper],
          shadow: false,
          child: Padding(
            padding: const EdgeInsets.all(4),
            child: Row(
              children: [
                for (var index = 0; index < methods.length; index++) ...[
                  if (index > 0) const SizedBox(width: 4),
                  Expanded(
                    child: _AuthMethodTab(
                      method: methods[index],
                      selected: methods[index] == value,
                      enabled: enabled,
                      onTap: () => onChanged(methods[index]),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _AuthMethodTab extends StatelessWidget {
  const _AuthMethodTab({
    required this.method,
    required this.selected,
    required this.enabled,
    required this.onTap,
  });

  final AuthMethod method;
  final bool selected;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final label = method == AuthMethod.email
        ? context.tr('Email', 'အီးမေးလ်', '邮箱')
        : context.tr('Phone', 'ဖုန်း', '手机号');
    final icon = method == AuthMethod.email
        ? LucideIcons.mail
        : LucideIcons.smartphone;
    return Semantics(
      button: true,
      selected: selected,
      enabled: enabled,
      inMutuallyExclusiveGroup: true,
      label: label,
      child: PressScale(
        enabled: enabled && !selected,
        onTap: enabled && !selected ? onTap : null,
        child: AnimatedContainer(
          duration: MediaQuery.disableAnimationsOf(context)
              ? Duration.zero
              : const Duration(milliseconds: 180),
          curve: Curves.easeOut,
          constraints: const BoxConstraints(minHeight: 42),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(13),
            gradient: selected
                ? LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      palette.authAccent.withValues(
                        alpha: palette.isDark ? 0.28 : 0.15,
                      ),
                      palette.authAccent.withValues(alpha: 0.07),
                    ],
                  )
                : null,
            border: selected
                ? Border.all(color: palette.authAccent.withValues(alpha: 0.55))
                : null,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 17,
                color: selected ? palette.authAccent : palette.authHint,
              ),
              const SizedBox(width: 7),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: selected ? palette.authAccent : palette.authHint,
                    fontSize: 14,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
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
