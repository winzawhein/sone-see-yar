import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sone_see_yar/core/network/remote_source.dart';

import '../../domain/repositories/pages_repository.dart';
import '../../data/repositories/pages_repository_impl.dart';

final pagesRepositoryProvider = Provider<PagesRepository>(
  (ref) => PagesRepositoryImpl(ref.watch(remoteSourceProvider)),
);
