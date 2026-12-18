import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sone_see_yar/core/extensions/payload_summary.dart';

import '../providers/my_listings_providers.dart';

final myListingsOverviewProvider = FutureProvider.autoDispose((ref) async {
  final result = await ref.watch(myListingsRepositoryProvider).mine();
  return result.summaries(['title'], ['status_label', 'price_display']);
}, retry: (_, _) => null);
