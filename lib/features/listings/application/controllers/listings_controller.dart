import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sone_see_yar/core/extensions/payload_summary.dart';

import '../providers/listings_providers.dart';

final listingsOverviewProvider = FutureProvider.autoDispose((ref) async {
  final result = await ref.watch(listingsRepositoryProvider).featured();
  return result.summaries(['title'], ['price_display']);
}, retry: (_, _) => null);
