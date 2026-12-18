import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sone_see_yar/core/network/remote_source.dart';

import '../../domain/repositories/system_repository.dart';
import '../../data/repositories/system_repository_impl.dart';

final systemRepositoryProvider = Provider<SystemRepository>(
  (ref) => SystemRepositoryImpl(ref.watch(remoteSourceProvider)),
);
