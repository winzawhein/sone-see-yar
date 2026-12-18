import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sone_see_yar/core/network/remote_source.dart';

import '../../domain/repositories/sales_repository.dart';
import '../../data/repositories/sales_repository_impl.dart';

final salesRepositoryProvider = Provider<SalesRepository>(
  (ref) => SalesRepositoryImpl(ref.watch(remoteSourceProvider)),
);
