import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'system_controller.dart';

class MaintenanceState {
  const MaintenanceState({
    this.active = false,
    this.message,
    this.endsAt,
    this.retrying = false,
  });

  final bool active;
  final String? message;
  final DateTime? endsAt;
  final bool retrying;

  static const idle = MaintenanceState();
}

final maintenanceProvider =
    NotifierProvider<MaintenanceController, MaintenanceState>(
      MaintenanceController.new,
    );

/// Emits the time left until [endsAt] every second, then zero.
final maintenanceCountdownProvider = StreamProvider.autoDispose
    .family<Duration, DateTime>((ref, endsAt) {
      final controller = StreamController<Duration>();
      Timer? timer;

      void emit() {
        final left = endsAt.difference(DateTime.now());
        final remaining = left.isNegative ? Duration.zero : left;
        if (!controller.isClosed) controller.add(remaining);
        if (remaining <= Duration.zero) {
          timer?.cancel();
          timer = null;
          if (!controller.isClosed) controller.close();
        }
      }

      ref.onDispose(() {
        timer?.cancel();
        if (!controller.isClosed) controller.close();
      });
      emit();
      if (endsAt.isAfter(DateTime.now())) {
        timer = Timer.periodic(const Duration(seconds: 1), (_) => emit());
      }
      return controller.stream;
    });

class MaintenanceController extends Notifier<MaintenanceState> {
  @override
  MaintenanceState build() => MaintenanceState.idle;

  void show({String? message, DateTime? endsAt}) {
    final current = state;
    final nextMessage = _nonEmpty(message) ?? _nonEmpty(current.message);
    final nextEndsAt = endsAt ?? current.endsAt;
    if (current.active &&
        nextMessage == current.message &&
        nextEndsAt == current.endsAt) {
      return;
    }
    state = MaintenanceState(
      active: true,
      message: nextMessage,
      endsAt: nextEndsAt,
      retrying: current.retrying,
    );
  }

  void clear() {
    state = MaintenanceState.idle;
  }

  Future<void> retry() async {
    if (state.retrying) return;
    final before = state;
    state = MaintenanceState(
      active: before.active,
      message: before.message,
      endsAt: before.endsAt,
      retrying: true,
    );
    try {
      ref.invalidate(appConfigProvider);
      final config = await ref.read(appConfigProvider.future);
      if (!ref.mounted) return;
      if (config.maintenance.enabled) {
        state = MaintenanceState(
          active: true,
          message:
              _nonEmpty(config.maintenance.message) ??
              _nonEmpty(before.message),
          endsAt: config.maintenance.endsAt ?? before.endsAt,
        );
      } else {
        state = MaintenanceState.idle;
      }
    } catch (_) {
      if (ref.mounted) {
        state = MaintenanceState(
          active: before.active,
          message: before.message,
          endsAt: before.endsAt,
        );
      }
      rethrow;
    }
  }

  static String? _nonEmpty(String? value) {
    final trimmed = value?.trim();
    return trimmed == null || trimmed.isEmpty ? null : trimmed;
  }
}
