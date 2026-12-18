import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sone_see_yar/shared/models/summary.dart';
import 'package:sone_see_yar/core/extensions/payload_summary.dart';

import '../providers/sellers_providers.dart';

final sellersOverviewProvider = FutureProvider.autoDispose
    .family<List<Summary>, String>((ref, String id) async {
      final result = await ref.watch(sellersRepositoryProvider).details(id);
      return result.summaries(['name'], ['shop.name']);
    }, retry: (_, _) => null);
