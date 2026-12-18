import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sone_see_yar/core/network/remote_source.dart';

import '../../domain/repositories/listings_repository.dart';
import '../../data/repositories/listings_repository_impl.dart';

final listingsRepositoryProvider = Provider<ListingsRepository>(
  (ref) => ListingsRepositoryImpl(ref.watch(remoteSourceProvider)),
);
