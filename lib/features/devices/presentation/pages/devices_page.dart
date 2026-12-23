import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../core/utils/date_format.dart';
import '../../../../l10n/strings.dart';
import '../../../../shared/widgets/glass/glass_buttons.dart';
import '../../../../shared/widgets/glass/glass_chip.dart';
import '../../../../shared/widgets/glass/glass_dialog.dart';
import '../../../../shared/widgets/glass/glass_panel.dart';
import '../../../../shared/widgets/glass/glass_states.dart';
import '../../../../shared/widgets/glass/glass_toast.dart';
import '../../../profile/presentation/widgets/profile_shell.dart';
import '../../application/controllers/devices_controller.dart';
import '../../domain/entities/device.dart';

class DevicesPage extends ConsumerWidget {
  const DevicesPage({super.key, this.title});
  final String? title;

  Future<void> _remove(
    BuildContext context,
    WidgetRef ref,
    Device device,
  ) async {
    final confirmed = await showGlassDialog(
      context: context,
      title: context.tr('Remove this device?', 'ဤစက်ကို ဖယ်ရှားမည်လား။'),
      message: context.tr(
        'This device will be signed out and stop receiving notifications.',
        'ဤစက်မှ ထွက်ရမည်ဖြစ်ပြီး အသိပေးချက်များ ရတော့မည်မဟုတ်ပါ။',
      ),
      confirmLabel: context.tr('Remove', 'ဖယ်ရှားရန်'),
      destructive: true,
    );
    if (!confirmed || !context.mounted) return;
    await ref
        .read(devicesControllerProvider.notifier)
        .removeDevice(device.id);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(devicesControllerProvider);
    final action = ref.watch(devicesActionProvider);

    ref.listen<DevicesActionState>(devicesActionProvider, (previous, next) {
      final failure = next.failure;
      if (failure != null &&
          failure != previous?.failure &&
          failure.message != null) {
        showGlassToast(context, failure.message!, tone: GlassBannerTone.error);
        return;
      }
      final message = next.message;
      if (message != null && message != previous?.message) {
        showGlassToast(context, message, tone: GlassBannerTone.success);
      }
    });

    return ProfileSubPageScaffold(
      title: context.tr('Devices', 'စက်များ'),
      child: ProfileContentWidth(
        child: RefreshIndicator(
          onRefresh: () =>
              ref.read(devicesControllerProvider.notifier).refresh(),
          child: state.when(
            loading: () => ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 6, 16, 130),
              children: const [GlassLoading(cards: 3, cardHeight: 120)],
            ),
            error: (error, _) => ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 20, 16, 130),
              children: [
                GlassErrorState(
                  error: error,
                  message: context.tr(
                    'Could not load your devices.',
                    'သင့်စက်များကို မရယူနိုင်ပါ။',
                  ),
                  onRetry: () => ref.invalidate(devicesControllerProvider),
                ),
              ],
            ),
            data: (devices) => ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 6, 16, 130),
              children: [
                if (devices.isEmpty)
                  GlassEmptyState(
                    icon: LucideIcons.smartphone,
                    title: context.tr('No devices found.', 'စက် မတွေ့ပါ။'),
                  )
                else
                  for (var i = 0; i < devices.length; i++) ...[
                    if (i > 0) const SizedBox(height: 12),
                    _DeviceCard(
                      device: devices[i],
                      removing: action.isRemoving(devices[i].id),
                      onRemove: () => _remove(context, ref, devices[i]),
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

class _DeviceCard extends StatelessWidget {
  const _DeviceCard({
    required this.device,
    required this.removing,
    required this.onRemove,
  });
  final Device device;
  final bool removing;
  final VoidCallback onRemove;

  String _platformLabel(BuildContext context) => switch (device.platform
      .toLowerCase()) {
    'android' => 'Android',
    'ios' => 'iOS',
    'web' => context.tr('Web', 'ဝက်ဘ်'),
    final value => value.isEmpty ? context.tr('Unknown', 'မသိရ') : value,
  };

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final platform = _platformLabel(context);
    final version = device.appVersion.isEmpty ? '' : ' · ${device.appVersion}';
    final lastSeen = device.lastSeenAt == null
        ? context.tr('Never', 'မရှိသေး')
        : formatYangon(device.lastSeenAt, pattern: 'd MMM yyyy, HH:mm');
    final isWeb = device.platform.toLowerCase() == 'web';
    return GlassPanel(
      radius: 22,
      blur: 20,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  color: palette.isDark
                      ? const Color(0x1f92caff)
                      : const Color(0x14245aca),
                  border: Border.all(color: palette.rim),
                ),
                child: Icon(
                  isWeb
                      ? LucideIcons.monitor
                      : LucideIcons.smartphone,
                  size: 20,
                  color: palette.brand,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          device.deviceName,
                          style: TextStyle(
                            color: palette.ink,
                            fontSize: 14.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        if (device.isCurrent)
                          GlassChip(
                            label: context.tr('This device', 'ဤစက်'),
                            variant: GlassChipVariant.brand,
                          ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '$platform$version',
                      style: TextStyle(color: palette.muted, fontSize: 12.5),
                    ),
                    const SizedBox(height: 4),
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        GlassChip(
                          label: device.pushEnabled
                              ? context.tr('Push on', 'Push ဖွင့်ထားသည်')
                              : context.tr('Push off', 'Push ပိတ်ထားသည်'),
                          variant: device.pushEnabled
                              ? GlassChipVariant.success
                              : GlassChipVariant.neutral,
                        ),
                        Text(
                          context
                              .tr('Last seen :date', 'နောက်ဆုံးတွေ့ :date')
                              .replaceAll(':date', lastSeen),
                          style: TextStyle(
                            color: palette.muted,
                            fontSize: 11.5,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              if (!device.isCurrent)
                GlassTextButton(
                  label: removing
                      ? context.tr('Removing…', 'ဖယ်ရှားနေသည်…')
                      : context.tr('Remove', 'ဖယ်ရှားရန်'),
                  color: palette.destructive,
                  onPressed: removing ? null : onRemove,
                )
              else if (removing)
                SizedBox.square(
                  dimension: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: palette.brand,
                  ),
                ),
            ],
          ),
          if (device.isCurrent) ...[
            const SizedBox(height: 8),
            Text(
              context.tr(
                'Use Log out in Settings to sign out this device.',
                'ဤစက်မှ ထွက်ရန် ဆက်တင်များရှိ ထွက်ရန်ကို အသုံးပြုပါ။',
              ),
              style: TextStyle(color: palette.muted, fontSize: 11.5),
            ),
          ],
        ],
      ),
    );
  }
}
