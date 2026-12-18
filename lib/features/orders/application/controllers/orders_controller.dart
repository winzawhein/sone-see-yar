import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sone_see_yar/core/extensions/payload_summary.dart';

import '../providers/orders_providers.dart';

final ordersOverviewProvider = FutureProvider.autoDispose((ref) async {
  final result = await ref.watch(ordersRepositoryProvider).mine();
  return result.summaries(
    ['order_number', 'number', 'id'],
    ['status_label', 'status'],
  );
}, retry: (_, _) => null);
