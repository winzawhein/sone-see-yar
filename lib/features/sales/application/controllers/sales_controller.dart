import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sone_see_yar/shared/models/summary.dart';
import 'package:sone_see_yar/core/extensions/payload_summary.dart';

import '../providers/sales_providers.dart';

final salesOverviewProvider = FutureProvider.autoDispose
    .family<List<Summary>, String>((ref, String id) async {
      final result = await ref.watch(salesRepositoryProvider).status(id);
      return result.summaries(['status_label', 'status'], ['listing.title']);
    }, retry: (_, _) => null);
