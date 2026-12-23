import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../core/storage/snapshots.dart';
import '../../../../shared/widgets/action_bar.dart';
import '../../../../shared/widgets/glass/glass_backdrop.dart';
import '../../../../shared/widgets/glass/glass_banner.dart';
import '../../../../shared/widgets/glass/glass_buttons.dart';
import '../../../../shared/widgets/glass/glass_states.dart';
import '../../../../shared/widgets/glass/glass_toast.dart';
import '../../../../shared/widgets/frost.dart';
import '../../application/controllers/alerts_inbox_controller.dart';
import '../../application/controllers/unread_count_controller.dart';
import '../../application/providers/notifications_providers.dart';
import '../../domain/entities/notification_item.dart';
import '../../domain/services/notification_deep_link_resolver.dart';
import '../utils/alerts_copy.dart';
import '../utils/alerts_link_opener.dart';
import '../widgets/alert_row.dart';
import '../widgets/alerts_shell.dart';

class NotificationsPage extends ConsumerWidget {
  const NotificationsPage({super.key, this.title});
  final String? title;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = AppPalette.of(context);
    final heading = title ?? alertsCopy(context, 'alerts.title');
    final inbox = ref.watch(alertsInboxControllerProvider);
    final unread = ref.watch(unreadCountProvider);
    final state = inbox.value;
    final showMarkAll = unread > 0 && (state?.items.isNotEmpty ?? false);
    // Keep feature flags/config warm so deep links resolve correctly.
    ref.watch(notificationDeepLinkResolverProvider);
    return Scaffold(
      extendBody: true,
      backgroundColor: palette.bg,
      bottomNavigationBar: const ActionBar(index: 3),
      body: Stack(
        fit: StackFit.expand,
        children: [
          const GlassBackdropBlobs(),
          SafeArea(
            bottom: false,
            child: AlertsContentWidth(
              child: Column(
                children: [
                  _AlertsHeader(
                    title: heading,
                    showMarkAll: showMarkAll,
                    markingAll: state?.markingAll ?? false,
                    onMarkAll: () {
                      if (state?.markingAll ?? false) return;
                      unawaited(
                        ref
                            .read(alertsInboxControllerProvider.notifier)
                            .markAllRead(),
                      );
                    },
                    onSettings: () => context.push('/alerts/settings'),
                  ),
                  Expanded(
                    child: _AlertsBody(
                      title: heading,
                      onOpen: (item) => _openAlert(context, ref, item),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AlertsHeader extends StatelessWidget {
  const _AlertsHeader({
    required this.title,
    required this.showMarkAll,
    required this.markingAll,
    required this.onMarkAll,
    required this.onSettings,
  });

  final String title;
  final bool showMarkAll;
  final bool markingAll;
  final VoidCallback onMarkAll;
  final VoidCallback onSettings;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final markAllLabel = alertsCopy(context, 'alerts.mark_all_read');
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 46),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final compact = constraints.maxWidth < 320;
            return Row(
              children: [
                Expanded(
                  child: Row(
                    children: [
                      Flexible(
                        child: Text(
                          title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: palette.ink,
                            fontSize: 20,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.5,
                            height: 1.25,
                          ),
                        ),
                      ),
                      if (showMarkAll) ...[
                        const SizedBox(width: 8),
                        Flexible(
                          child: _MarkAllButton(
                            label: markAllLabel,
                            loading: markingAll,
                            compact: compact,
                            onTap: markingAll ? null : onMarkAll,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                GlassIconButton(
                  icon: LucideIcons.settings,
                  semanticLabel: alertsCopy(context, 'alerts.settings_title'),
                  onTap: onSettings,
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _MarkAllButton extends StatelessWidget {
  const _MarkAllButton({
    required this.label,
    required this.loading,
    required this.compact,
    required this.onTap,
  });

  final String label;
  final bool loading;
  final bool compact;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final enabled = onTap != null && !loading;
    Widget spinner = SizedBox.square(
      dimension: 14,
      child: CircularProgressIndicator(strokeWidth: 2, color: palette.brand),
    );
    if (compact) {
      return Semantics(
        button: true,
        enabled: enabled,
        label: label,
        child: PressScale(
          enabled: enabled,
          onTap: onTap,
          child: Frost(
            radius: 999,
            blur: 20,
            rim: palette.rim.toARGB32(),
            colors: palette.ice,
            shadow: false,
            child: SizedBox.square(
              dimension: 42,
              child: Center(
                child: loading
                    ? spinner
                    : Icon(
                        LucideIcons.checkCheck,
                        size: 18,
                        color: palette.brand,
                      ),
              ),
            ),
          ),
        ),
      );
    }
    return Semantics(
      button: true,
      enabled: enabled,
      label: label,
      child: PressScale(
        enabled: enabled,
        onTap: onTap,
        child: Frost(
          radius: 999,
          blur: 20,
          rim: palette.rim.toARGB32(),
          colors: palette.ice,
          shadow: false,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 42),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (loading)
                    spinner
                  else
                    Icon(
                      LucideIcons.checkCheck,
                      size: 16,
                      color: palette.brand,
                    ),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: palette.brand,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        height: 1.2,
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

class _AlertsBody extends ConsumerWidget {
  const _AlertsBody({required this.title, required this.onOpen});

  final String title;
  final void Function(NotificationItem item) onOpen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = AppPalette.of(context);
    final inbox = ref.watch(alertsInboxControllerProvider);
    final unread = ref.watch(unreadCountProvider);
    final online = ref.watch(onlineProvider).value;
    return inbox.when(
      loading: () => ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 128),
        children: const [GlassLoading(cards: 5, cardHeight: 108)],
      ),
      error: (error, _) => ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 128),
        children: [
          GlassErrorState(
            error: error,
            message: alertsFailureMessage(
              context,
              error,
              fallbackKey: 'alerts.error_load',
            ),
            onRetry: () => ref.invalidate(alertsInboxControllerProvider),
          ),
        ],
      ),
      data: (state) {
        final children = <Widget>[];
        if (online == false) {
          children.add(
            GlassBanner(
              offline: true,
              tone: GlassBannerTone.warning,
              message: alertsCopy(context, 'alerts.offline'),
            ),
          );
          children.add(const SizedBox(height: 10));
        }
        if (state.refreshError != null) {
          children.add(
            GlassBanner(
              tone: GlassBannerTone.warning,
              message: alertsCopy(context, 'alerts.error_refresh'),
            ),
          );
          children.add(const SizedBox(height: 10));
        }
        if (state.actionError != null) {
          children.add(
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                GlassBanner(
                  tone: GlassBannerTone.error,
                  message: state.actionError!,
                ),
                if (unread > 0 && !state.markingAll)
                  Align(
                    alignment: Alignment.centerRight,
                    child: GlassTextButton(
                      label: alertsCopy(context, 'alerts.retry'),
                      onPressed: () => unawaited(
                        ref
                            .read(alertsInboxControllerProvider.notifier)
                            .markAllRead(),
                      ),
                    ),
                  ),
              ],
            ),
          );
          children.add(const SizedBox(height: 10));
        }
        if (state.items.isEmpty) {
          children.add(
            GlassEmptyState(
              icon: LucideIcons.bell,
              title: alertsCopy(context, 'alerts.empty_title'),
              body: alertsCopy(context, 'alerts.empty_body'),
            ),
          );
          children.add(const SizedBox(height: 16));
          children.add(_Footer(title: title));
        } else {
          for (var i = 0; i < state.items.length; i++) {
            final item = state.items[i];
            if (i > 0) children.add(const SizedBox(height: 10));
            children.add(
              AlertRow(
                item: item,
                pending: state.pendingReadIds.contains(item.id),
                onTap: () => onOpen(item),
              ),
            );
          }
          if (state.loadingMore) {
            children.add(
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 16),
                child: Center(
                  child: SizedBox.square(
                    dimension: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.2,
                      color: palette.brand,
                    ),
                  ),
                ),
              ),
            );
          } else if (state.loadMoreError != null) {
            children.add(
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Column(
                  children: [
                    Text(
                      alertsCopy(context, 'alerts.load_more_failed'),
                      textAlign: TextAlign.center,
                      style: TextStyle(color: palette.muted, fontSize: 12.5),
                    ),
                    const SizedBox(height: 2),
                    GlassTextButton(
                      label: alertsCopy(context, 'alerts.retry'),
                      onPressed: () => unawaited(
                        ref
                            .read(alertsInboxControllerProvider.notifier)
                            .loadMore(),
                      ),
                    ),
                  ],
                ),
              ),
            );
          }
          children.add(const SizedBox(height: 8));
          children.add(_Footer(title: title));
        }
        return NotificationListener<ScrollNotification>(
          onNotification: (notification) {
            final current = ref.read(alertsInboxControllerProvider).value;
            if (current == null || current.loadMoreError != null) {
              return false;
            }
            if (notification.depth == 0 &&
                notification.metrics.axis == Axis.vertical &&
                notification.metrics.pixels >=
                    notification.metrics.maxScrollExtent - 320) {
              unawaited(
                ref.read(alertsInboxControllerProvider.notifier).loadMore(),
              );
            }
            return false;
          },
          child: RefreshIndicator(
            color: palette.brand,
            backgroundColor: palette.isDark
                ? const Color(0xff1b263a)
                : Colors.white,
            onRefresh: () =>
                ref.read(alertsInboxControllerProvider.notifier).refresh(),
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 128),
              children: children,
            ),
          ),
        );
      },
    );
  }
}

class _Footer extends StatelessWidget {
  const _Footer({required this.title});
  final String title;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return Center(
      child: Text(
        'Sone See Yar · $title',
        style: TextStyle(color: palette.muted, fontSize: 11.5, height: 1.4),
      ),
    );
  }
}

Future<void> _openAlert(
  BuildContext context,
  WidgetRef ref,
  NotificationItem item,
) async {
  final resolver = ref.read(notificationDeepLinkResolverProvider);
  DeepLinkIntent intent = resolver.resolveItem(item);
  if (intent is SignOutSuspendedIntent) {
    // Informational when tapped from the inbox while still signed in.
    intent = const StayOnAlertsIntent();
  }
  final notifier = ref.read(alertsInboxControllerProvider.notifier);
  Future<MarkReadOutcome>? readFuture;
  if (!item.isRead) {
    readFuture = notifier.markReadOptimistic(item.id);
  }
  if (intent is StayOnAlertsIntent) {
    if (readFuture != null) {
      final outcome = await readFuture;
      if (!context.mounted) return;
      if (outcome == MarkReadOutcome.failed ||
          outcome == MarkReadOutcome.removed) {
        return;
      }
    }
    final noticeKey = intent.noticeKey;
    if (noticeKey != null && context.mounted) {
      showGlassToast(
        context,
        alertsCopy(context, noticeKey),
        tone: GlassBannerTone.warning,
      );
    }
    return;
  }
  if (readFuture != null) {
    // Route/external targets open immediately; the read request completes in
    // the background and the controller rolls back with a global notice.
    unawaited(readFuture);
  }
  await _applyIntent(context, ref, intent);
}

Future<void> _applyIntent(
  BuildContext context,
  WidgetRef ref,
  DeepLinkIntent intent,
) async {
  switch (intent) {
    case GoRouteIntent(:final location):
      unawaited(context.push(location));
    case ExternalUrlIntent(:final url):
      await openExternalAnnouncement(
        context: context,
        launcher: ref.read(urlLauncherServiceProvider),
        url: url,
      );
    case StayOnAlertsIntent(:final noticeKey):
      if (noticeKey != null && context.mounted) {
        showGlassToast(
          context,
          alertsCopy(context, noticeKey),
          tone: GlassBannerTone.warning,
        );
      }
    case SignOutSuspendedIntent():
      break;
  }
}
