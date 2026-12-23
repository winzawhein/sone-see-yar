import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../core/push/push_messaging_service.dart';
import '../../../../shared/widgets/glass/glass_banner.dart';
import '../../../../shared/widgets/glass/glass_buttons.dart';
import '../../../../shared/widgets/glass/glass_panel.dart';
import '../../../../shared/widgets/glass/glass_states.dart';
import '../../../../shared/widgets/glass/glass_toggle.dart';
import '../../../notifications/application/controllers/push_coordinator.dart';
import '../../../notifications/domain/entities/notification_item.dart';
import '../../../notifications/presentation/utils/alerts_copy.dart';
import '../../../notifications/presentation/widgets/alert_type_icon.dart';
import '../../../notifications/presentation/widgets/alerts_shell.dart';
import '../../application/controllers/alert_settings_controller.dart';

class SettingsPage extends ConsumerWidget {
  const SettingsPage({super.key, this.title, this.tab});

  final String? title;
  final int? tab;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(pushCoordinatorProvider);
    final heading = title ?? alertsCopy(context, 'alerts.settings_title');
    final settings = ref.watch(alertSettingsControllerProvider);
    return AlertsSubPageScaffold(
      title: heading,
      child: AlertsContentWidth(
        child: settings.when(
          loading: () => ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 128),
            children: const [GlassLoading(cards: 2, cardHeight: 122)],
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
                  fallbackKey: 'settings.load_failed',
                ),
                onRetry: () => ref.invalidate(alertSettingsControllerProvider),
              ),
            ],
          ),
          data: (state) => ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 128),
            children: [
              _PreferencesPanel(state: state),
              const SizedBox(height: 14),
              const _AlwaysOnPanel(),
              const SizedBox(height: 14),
              const _PushPanel(),
            ],
          ),
        ),
      ),
    );
  }
}

class _PreferencesPanel extends ConsumerWidget {
  const _PreferencesPanel({required this.state});
  final AlertSettingsState state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = AppPalette.of(context);
    return GlassPanel(
      radius: 22,
      blur: 22,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const AlertIconTile(
                type: NotificationTypes.announcement,
                size: 44,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            alertsCopy(context, 'settings.marketing_title'),
                            style: TextStyle(
                              color: palette.ink,
                              fontSize: 15.5,
                              fontWeight: FontWeight.w600,
                              height: 1.35,
                            ),
                          ),
                        ),
                        if (state.saving) ...[
                          const SizedBox(width: 8),
                          SizedBox.square(
                            dimension: 14,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: palette.brand,
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      alertsCopy(context, 'settings.marketing_help'),
                      style: TextStyle(
                        color: palette.muted,
                        fontSize: 13,
                        height: 1.5,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              GlassToggle(
                value: state.marketing,
                enabled: !state.saving,
                semanticLabel: alertsCopy(context, 'settings.marketing_title'),
                onChanged: state.saving
                    ? null
                    : (value) => unawaited(
                        ref
                            .read(alertSettingsControllerProvider.notifier)
                            .setMarketing(value),
                      ),
              ),
            ],
          ),
          if (state.error != null) ...[
            const SizedBox(height: 12),
            GlassBanner(tone: GlassBannerTone.error, message: state.error!),
          ],
          if (state.message != null) ...[
            const SizedBox(height: 12),
            GlassBanner(tone: GlassBannerTone.success, message: state.message!),
          ],
        ],
      ),
    );
  }
}

class _AlwaysOnPanel extends StatelessWidget {
  const _AlwaysOnPanel();

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return GlassPanel(
      radius: 22,
      blur: 22,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            alertsCopy(context, 'settings.always_on'),
            style: TextStyle(
              color: palette.ink,
              fontSize: 16,
              fontWeight: FontWeight.w700,
              height: 1.35,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            alertsCopy(context, 'settings.always_help'),
            style: TextStyle(
              color: palette.muted,
              fontSize: 12.5,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 12),
          _AlwaysRow(
            icon: LucideIcons.layers,
            label: alertsCopy(context, 'settings.always_listings'),
          ),
          const SizedBox(height: 10),
          _AlwaysRow(
            icon: LucideIcons.receiptText,
            label: alertsCopy(context, 'settings.always_orders'),
          ),
          const SizedBox(height: 10),
          _AlwaysRow(
            icon: LucideIcons.shieldCheck,
            label: alertsCopy(context, 'settings.always_account'),
          ),
        ],
      ),
    );
  }
}

class _AlwaysRow extends StatelessWidget {
  const _AlwaysRow({required this.icon, required this.label});
  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return Row(
      children: [
        _RoundIcon(icon: icon, color: palette.brand, size: 36),
        const SizedBox(width: 11),
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              color: palette.ink,
              fontSize: 14,
              fontWeight: FontWeight.w500,
              height: 1.4,
            ),
          ),
        ),
      ],
    );
  }
}

class _PushPanel extends ConsumerWidget {
  const _PushPanel();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = AppPalette.of(context);
    final coordinator = ref.watch(pushCoordinatorProvider);
    final status = coordinator.permissionStatus;
    final allowed =
        status == PushPermissionStatus.authorized ||
        status == PushPermissionStatus.provisional;
    final statusText = switch (status) {
      PushPermissionStatus.authorized || PushPermissionStatus.provisional =>
        alertsCopy(context, 'settings.push_allowed'),
      PushPermissionStatus.denied => alertsCopy(
        context,
        'settings.push_denied',
      ),
      PushPermissionStatus.notDetermined => alertsCopy(
        context,
        'settings.push_not_determined',
      ),
      PushPermissionStatus.unavailable => alertsCopy(
        context,
        'settings.push_unavailable',
      ),
    };
    final canAsk =
        coordinator.permissionLoaded &&
        !allowed &&
        status != PushPermissionStatus.unavailable;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 2, bottom: 8),
          child: Text(
            alertsCopy(context, 'settings.push_title'),
            style: TextStyle(
              color: palette.ink,
              fontSize: 16,
              fontWeight: FontWeight.w700,
              height: 1.35,
            ),
          ),
        ),
        GlassPanel(
          radius: 22,
          blur: 22,
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _RoundIcon(
                    icon: LucideIcons.bell,
                    color: allowed ? palette.success : palette.brand,
                    size: 44,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          alertsCopy(context, 'settings.push_row_title'),
                          style: TextStyle(
                            color: palette.ink,
                            fontSize: 15.5,
                            fontWeight: FontWeight.w600,
                            height: 1.35,
                          ),
                        ),
                        const SizedBox(height: 3),
                        if (!coordinator.permissionLoaded)
                          Row(
                            children: [
                              SizedBox.square(
                                dimension: 13,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: palette.brand,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                alertsCopy(context, 'alerts.loading'),
                                style: TextStyle(
                                  color: palette.muted,
                                  fontSize: 12.5,
                                ),
                              ),
                            ],
                          )
                        else
                          Text(
                            statusText,
                            style: TextStyle(
                              color: allowed ? palette.success : palette.muted,
                              fontSize: 13,
                              fontWeight: allowed
                                  ? FontWeight.w600
                                  : FontWeight.w500,
                              height: 1.4,
                            ),
                          ),
                      ],
                    ),
                  ),
                  if (coordinator.permissionLoaded && allowed)
                    Padding(
                      padding: const EdgeInsets.only(left: 8, top: 2),
                      child: Icon(
                        LucideIcons.circleCheck,
                        size: 22,
                        color: palette.success,
                        semanticLabel: alertsCopy(
                          context,
                          'settings.push_allowed',
                        ),
                      ),
                    ),
                ],
              ),
              if (coordinator.permissionLoaded &&
                  status == PushPermissionStatus.denied) ...[
                const SizedBox(height: 10),
                Text(
                  alertsCopy(context, 'settings.push_denied_help'),
                  style: TextStyle(
                    color: palette.muted,
                    fontSize: 12.5,
                    height: 1.45,
                  ),
                ),
              ],
              if (canAsk) ...[
                const SizedBox(height: 14),
                GlassSecondaryButton(
                  label: alertsCopy(context, 'settings.push_allow'),
                  icon: LucideIcons.bellRing,
                  loading: coordinator.requestingPermission,
                  minHeight: 46,
                  onPressed: coordinator.requestingPermission
                      ? null
                      : () => unawaited(
                          ref
                              .read(pushCoordinatorProvider.notifier)
                              .requestPermission(),
                        ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _RoundIcon extends StatelessWidget {
  const _RoundIcon({
    required this.icon,
    required this.color,
    required this.size,
  });

  final IconData icon;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Color.alphaBlend(
          color.withValues(alpha: palette.isDark ? 0.18 : 0.10),
          palette.ice.first,
        ),
        border: Border.all(color: palette.rim),
      ),
      child: Icon(icon, size: size * 0.46, color: color),
    );
  }
}
