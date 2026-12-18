import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sone_see_yar/core/network/remote_source.dart';

import '../../domain/repositories/featured_repository.dart';
import '../../data/repositories/featured_repository_impl.dart';

final featuredRepositoryProvider = Provider<FeaturedRepository>(
  (ref) => FeaturedRepositoryImpl(ref.watch(remoteSourceProvider)),
);
