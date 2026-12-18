import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sone_see_yar/core/network/remote_source.dart';

import '../../../locations/application/providers/locations_providers.dart';
import '../../data/models/region_tree_dto.dart';
import '../../data/repositories/auth_repository_impl.dart';
import '../../domain/repositories/auth_repository.dart';
import '../../domain/repositories/device_registrar.dart';
import '../services/push_token_sync.dart';

final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => AuthRepositoryImpl(ref.watch(remoteSourceProvider)),
);

final pushMessagingProvider = Provider<PushMessaging>(
  (ref) => const NoopPushMessaging(),
);

final deviceRegistrarProvider = Provider<DeviceRegistrar>(
  (ref) => ApiDeviceRegistrar(ref.watch(remoteSourceProvider)),
);

final pushTokenSyncProvider = Provider<PushTokenSync>(
  (ref) => const NoopPushTokenSync(),
);

final regionsTreeProvider = FutureProvider.autoDispose<List<RegionNode>>(
  (ref) async {
    final payload = await ref.watch(locationsRepositoryProvider).regions();
    return parseRegionTree(payload.data);
  },
  retry: (_, _) => null,
);
