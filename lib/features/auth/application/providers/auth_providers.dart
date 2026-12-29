import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sone_see_yar/core/network/remote_source.dart';

import '../../../../core/config/environment.dart';
import '../../../../core/push/push_messaging_service.dart';
import '../../../../core/push/push_providers.dart';
import '../../../locations/application/providers/locations_providers.dart';
import '../../data/models/region_tree_dto.dart';
import '../../data/repositories/auth_repository_impl.dart';
import '../../domain/repositories/auth_repository.dart';
import '../../domain/repositories/device_registrar.dart';
import '../controllers/session_controller.dart';
import '../services/google_id_token_service.dart';
import '../services/push_token_sync.dart';

final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => AuthRepositoryImpl(ref.watch(remoteSourceProvider)),
);

final googleIdTokenProvider = Provider<GoogleIdTokenService>(
  (ref) => FirebaseGoogleIdTokenService(),
);

final pushMessagingProvider = Provider<PushMessaging>(
  (ref) =>
      _PushMessagingServiceAdapter(ref.watch(pushMessagingServiceProvider)),
);

final deviceRegistrarProvider = Provider<DeviceRegistrar>(
  (ref) => ApiDeviceRegistrar(ref.watch(remoteSourceProvider)),
);

final pushTokenSyncProvider = Provider<PushTokenSync>((ref) {
  return PushTokenSyncService(
    messaging: ref.watch(pushMessagingProvider),
    registrar: ref.watch(deviceRegistrarProvider),
    authToken: () => ref.read(sessionTokenProvider),
    platform: () => Environment.apiPlatform,
    appVersion: () => Environment.version,
  );
});

final regionsTreeProvider = FutureProvider.autoDispose<List<RegionNode>>((
  ref,
) async {
  final payload = await ref.watch(locationsRepositoryProvider).regions();
  return parseRegionTree(payload.data);
}, retry: (_, _) => null);

class _PushMessagingServiceAdapter implements PushMessaging {
  const _PushMessagingServiceAdapter(this.service);

  final PushMessagingService service;

  @override
  Future<String?> requestToken() async {
    final status = await service.permissionStatus();
    if (status != PushPermissionStatus.authorized &&
        status != PushPermissionStatus.provisional) {
      return null;
    }
    return service.getToken();
  }
}
