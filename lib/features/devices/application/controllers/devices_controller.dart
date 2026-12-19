import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/errors/app_failure.dart';
import '../../../../core/services/session.dart';
import '../../domain/entities/device.dart';
import '../../domain/repositories/devices_repository.dart';
import '../providers/devices_providers.dart';

/// Legacy summary provider kept for older pages/invalidation targets.
final devicesOverviewProvider = FutureProvider.autoDispose((ref) async {
  final devices = await ref.watch(devicesRepositoryProvider).fetchDevices();
  return [
    for (final device in devices)
      (title: device.deviceName, subtitle: device.platform),
  ];
}, retry: (_, _) => null);

final devicesControllerProvider =
    AsyncNotifierProvider.autoDispose<DevicesController, List<Device>>(
      DevicesController.new,
      retry: (_, _) => null,
    );

class DevicesActionState {
  const DevicesActionState({
    this.removing = const {},
    this.message,
    this.failure,
  });

  final Set<String> removing;
  final String? message;
  final AppFailure? failure;

  bool isRemoving(String id) => removing.contains(id);

  DevicesActionState copyWith({
    Set<String>? removing,
    String? message,
    bool clearMessage = false,
    AppFailure? failure,
    bool clearFailure = false,
  }) => DevicesActionState(
    removing: removing ?? this.removing,
    message: clearMessage ? null : (message ?? this.message),
    failure: clearFailure ? null : (failure ?? this.failure),
  );
}

final devicesActionProvider =
    NotifierProvider.autoDispose<DevicesActionController, DevicesActionState>(
      DevicesActionController.new,
    );

class DevicesActionController extends Notifier<DevicesActionState> {
  @override
  DevicesActionState build() => const DevicesActionState();

  void clearFeedback() {
    state = state.copyWith(clearMessage: true, clearFailure: true);
  }

  void begin(String id) {
    state = state.copyWith(
      removing: {...state.removing, id},
      clearMessage: true,
      clearFailure: true,
    );
  }

  void finish(
    String id, {
    String? message,
    AppFailure? failure,
    bool clearFailure = false,
  }) {
    state = state.copyWith(
      removing: {...state.removing}..remove(id),
      message: message,
      failure: failure,
      clearFailure: clearFailure,
    );
  }
}

class DevicesController extends AsyncNotifier<List<Device>> {
  @override
  Future<List<Device>> build() async {
    final token = ref.watch(sessionTokenProvider);
    if (token == null) {
      throw const AppFailure(FailureKind.unauthorized, status: 401);
    }
    return ref.watch(devicesRepositoryProvider).fetchDevices();
  }

  Future<void> refresh() async {
    final result = await AsyncValue.guard(
      () => ref.read(devicesRepositoryProvider).fetchDevices(),
    );
    if (!ref.mounted) return;
    state = result;
  }

  Future<bool> removeDevice(String id) async {
    final action = ref.read(devicesActionProvider.notifier);
    final current = state.value ?? const <Device>[];
    if (current.isEmpty || action.state.isRemoving(id)) return false;
    action.begin(id);
    try {
      final message = await ref
          .read(devicesRepositoryProvider)
          .removeDevice(id);
      if (!ref.mounted) return true;
      final latest = state.value ?? current;
      state = AsyncData(latest.where((device) => device.id != id).toList());
      action.finish(
        id,
        message: message ?? 'Device removed.',
        clearFailure: true,
      );
      return true;
    } on AppFailure catch (error) {
      if (!ref.mounted) return false;
      if (error.status == 404) {
        await refresh();
      }
      action.finish(id, failure: error);
      return false;
    } catch (_) {
      if (!ref.mounted) return false;
      action.finish(id, failure: const AppFailure(FailureKind.server));
      return false;
    }
  }
}
