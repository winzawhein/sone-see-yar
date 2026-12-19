import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../core/services/session.dart';
import '../../application/controllers/unread_count_controller.dart';
import '../utils/alerts_copy.dart';

class AlertsNavBadge extends ConsumerWidget {
  const AlertsNavBadge({super.key, required this.color, this.iconSize = 20});

  final Color color;
  final double iconSize;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = AppPalette.of(context);
    final authenticated = ref.watch(
      sessionProvider.select((state) => state.isAuthenticated),
    );
    final count = ref.watch(unreadCountProvider);
    return Stack(
      clipBehavior: Clip.none,
      alignment: Alignment.center,
      children: [
        Icon(LucideIcons.bell, size: iconSize, color: color),
        if (authenticated && count > 0)
          Positioned(
            right: -11,
            top: -7,
            child: Container(
              constraints: const BoxConstraints(minWidth: 18, minHeight: 18),
              padding: const EdgeInsets.symmetric(horizontal: 4),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(999),
                gradient: LinearGradient(colors: palette.ctaGradient),
                border: Border.all(color: palette.bg, width: 1.5),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x451453d5),
                    blurRadius: 7,
                    offset: Offset(0, 2),
                  ),
                ],
              ),
              child: Text(
                formatUnreadBadge(count),
                maxLines: 1,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  height: 1.1,
                ),
              ),
            ),
          ),
      ],
    );
  }
}
