import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../application/controllers/maintenance_controller.dart';
import '../../application/controllers/system_controller.dart';
import '../pages/maintenance_screen.dart';

/// Shows the full-screen maintenance notice when `/config` reports maintenance
/// mode or when an API request returns `503 MAINTENANCE`.
class MaintenanceHost extends ConsumerWidget {
  const MaintenanceHost({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final config = ref.watch(appConfigProvider).value?.maintenance;
    final state = ref.watch(maintenanceProvider);
    if (!state.active && !(config?.enabled ?? false)) {
      return const SizedBox.shrink();
    }
    final message =
        _nonEmpty(state.message) ?? _nonEmpty(config?.message) ?? '';
    final endsAt = state.endsAt ?? config?.endsAt;
    return Positioned.fill(
      child: MaintenanceScreen(
        message: message,
        endsAt: endsAt,
        onRetry: () => ref.read(maintenanceProvider.notifier).retry(),
      ),
    );
  }

  static String? _nonEmpty(String? value) {
    final trimmed = value?.trim();
    return trimmed == null || trimmed.isEmpty ? null : trimmed;
  }
}
