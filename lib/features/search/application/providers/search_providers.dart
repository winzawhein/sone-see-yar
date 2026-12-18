import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sone_see_yar/core/network/remote_source.dart';

import '../../domain/repositories/search_repository.dart';
import '../../data/repositories/search_repository_impl.dart';

final searchRepositoryProvider = Provider<SearchRepository>(
  (ref) => SearchRepositoryImpl(ref.watch(remoteSourceProvider)),
);
