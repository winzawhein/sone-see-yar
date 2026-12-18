import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sone_see_yar/core/network/remote_source.dart';

import '../../domain/repositories/my_listings_repository.dart';
import '../../data/repositories/my_listings_repository_impl.dart';

final myListingsRepositoryProvider = Provider<MyListingsRepository>(
  (ref) => MyListingsRepositoryImpl(ref.watch(remoteSourceProvider)),
);
