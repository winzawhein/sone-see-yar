import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sone_see_yar/core/network/remote_source.dart';

import '../../domain/repositories/sellers_repository.dart';
import '../../data/repositories/sellers_repository_impl.dart';

final sellersRepositoryProvider = Provider<SellersRepository>(
  (ref) => SellersRepositoryImpl(ref.watch(remoteSourceProvider)),
);
