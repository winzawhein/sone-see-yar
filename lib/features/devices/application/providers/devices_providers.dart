import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sone_see_yar/core/network/remote_source.dart';

import '../../domain/repositories/devices_repository.dart';
import '../../data/repositories/devices_repository_impl.dart';

final devicesRepositoryProvider = Provider<DevicesRepository>(
  (ref) => DevicesRepositoryImpl(ref.watch(remoteSourceProvider)),
);
