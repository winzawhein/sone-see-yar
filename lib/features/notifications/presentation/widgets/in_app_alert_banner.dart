import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../core/services/app_notice.dart';
import '../../../../shared/widgets/glass/glass_buttons.dart';
import '../../../../shared/widgets/glass/glass_panel.dart';
import '../../../../shared/widgets/frost.dart';
import '../../application/controllers/push_coordinator.dart';
import '../utils/alerts_copy.dart';
import 'alert_type_icon.dart';

class InAppAlertBannerHost extends ConsumerWidget {
  const InAppAlertBannerHost({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notice = ref.watch(inAppNoticeProvider);
    final reduced = MediaQuery.disableAnimationsOf(context);
    return Align(
      alignment: Alignment.topCenter,
      child: SafeArea(
        bottom: false,
        child: IgnorePointer(
          ignoring: notice == null,
          child: AnimatedSwitcher(
            duration: reduced
                ? Duration.zero
                : const Duration(milliseconds: 220),
            transitionBuilder: (child, animation) {
              if (reduced) return child;
              final offset =
                  Tween<Offset>(
                    begin: const Offset(0, -0.08),
                    end: Offset.zero,
                  ).animate(
                    CurvedAnimation(
                      parent: animation,
                      curve: Curves.easeOutCubic,
                    ),
                  );
              return FadeTransition(
                opacity: animation,
                child: SlideTransition(position: offset, child: child),
              );
            },
            child: notice == null
                ? const SizedBox.shrink(key: ValueKey('no-notice'))
                : Padding(
                    key: ValueKey(
                      '${notice.kind.name}-${notice.title}-${notice.payload?.fingerprint ?? ''}',
                    ),
                    padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 460),
                      child: InAppAlertBanner(notice: notice),
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}

class InAppAlertBanner extends ConsumerWidget {
  const InAppAlertBanner({super.key, required this.notice});

  final InAppNotice notice;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = AppPalette.of(context);
    final payload = notice.payload;
    final isPush = notice.isPush;
    final semanticsLabel = [
      notice.title,
      if (notice.body != null && notice.body!.isNotEmpty) notice.body!,
    ].join('. ');
    final icon = payload?.type == 'chat.message'
        ? LucideIcons.messageCircle
        : switch (notice.kind) {
            InAppNoticeKind.error => LucideIcons.circleAlert,
            InAppNoticeKind.success => LucideIcons.circleCheck,
            InAppNoticeKind.warning => LucideIcons.triangleAlert,
            _ => LucideIcons.info,
          };
    final toneColor = switch (notice.kind) {
      InAppNoticeKind.error => palette.authError,
      InAppNoticeKind.success => palette.success,
      InAppNoticeKind.warning => palette.warning,
      _ => palette.brand,
    };
    void open() {
      ref.read(inAppNoticeProvider.notifier).dismiss();
      if (payload != null) {
        unawaited(
          ref
              .read(pushCoordinatorProvider.notifier)
              .handleForegroundPayload(payload),
        );
      }
    }

    void dismiss() => ref.read(inAppNoticeProvider.notifier).dismiss();
    return Semantics(
      liveRegion: true,
      container: true,
      label: semanticsLabel,
      button: isPush,
      child: PressScale(
        onTap: isPush ? open : null,
        child: GlassPanel(
          radius: 20,
          blur: 22,
          padding: const EdgeInsets.fromLTRB(12, 11, 8, 11),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (payload != null)
                AlertIconTile(type: payload.type ?? '', size: 40)
              else
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Color.alphaBlend(
                      toneColor.withValues(alpha: 0.12),
                      palette.ice.first,
                    ),
                    border: Border.all(color: palette.rim),
                  ),
                  child: Icon(icon, size: 19, color: toneColor),
                ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      notice.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: palette.ink,
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        height: 1.3,
                      ),
                    ),
                    if (notice.body != null && notice.body!.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        notice.body!,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: palette.muted,
                          fontSize: 12.5,
                          height: 1.4,
                        ),
                      ),
                    ],
                    if (isPush) ...[
                      const SizedBox(height: 4),
                      GlassTextButton(
                        label: alertsCopy(context, 'alerts.view'),
                        onPressed: open,
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 4),
              _BannerCloseButton(
                semanticLabel: alertsCopy(context, 'alerts.dismiss'),
                onTap: dismiss,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BannerCloseButton extends StatelessWidget {
  const _BannerCloseButton({required this.semanticLabel, required this.onTap});

  final String semanticLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return Semantics(
      button: true,
      label: semanticLabel,
      child: PressScale(
        onTap: onTap,
        child: SizedBox.square(
          dimension: 34,
          child: Frost(
            radius: 999,
            blur: 18,
            rim: palette.rim.toARGB32(),
            colors: palette.ice,
            shadow: false,
            child: Center(
              child: Icon(LucideIcons.x, size: 16, color: palette.ink),
            ),
          ),
        ),
      ),
    );
  }
}
