import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../core/services/taps.dart';
import '../../../../l10n/strings.dart';
import '../../../../shared/widgets/glass/glass_panel.dart';
import '../../../system/application/controllers/system_controller.dart';

class ProfileQuickLinks extends ConsumerWidget {
  const ProfileQuickLinks({super.key, this.guest = false, this.requireLogin});
  final bool guest;
  final void Function(String target)? requireLogin;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final billing = ref.watch(billingEnabledProvider);
    final links = <({IconData icon, String label, String path})>[
      if (billing)
        (
          icon: LucideIcons.receiptText,
          label: context.tr('My orders', 'ကျွန်ုပ်၏ အော်ဒါများ'),
          path: '/profile/orders',
        ),
    ];
    if (links.isEmpty) {
      return const SizedBox.shrink();
    }
    return Wrap(
      spacing: 9,
      runSpacing: 9,
      children: [
        for (final link in links)
          _QuickLinkChip(
            icon: link.icon,
            label: link.label,
            onTap: () {
              if (guest) {
                if (link.path.startsWith('/profile/')) {
                  requireLogin?.call(link.path);
                } else {
                  context.push('/login?next=${Uri.encodeQueryComponent(link.path)}');
                }
              } else {
                context.push(link.path);
              }
            },
          ),
      ],
    );
  }
}

class _QuickLinkChip extends StatelessWidget {
  const _QuickLinkChip({
    required this.icon,
    required this.label,
    required this.onTap,
  });
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return GlassPanel(
      radius: 16,
      blur: 18,
      padding: EdgeInsets.zero,
      shadow: false,
      child: Semantics(
        button: true,
        label: label,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: tap(onTap),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 44),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(icon, size: 16, color: palette.brand),
                  const SizedBox(width: 7),
                  Flexible(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: palette.ink,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
