import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sone_see_yar/core/extensions/payload_summary.dart';

import '../providers/featured_providers.dart';

final featuredOverviewProvider = FutureProvider.autoDispose((ref) async {
  final result = await ref.watch(featuredRepositoryProvider).mine();
  return result.summaries(
    ['listing.title', 'title'],
    ['status_label', 'status'],
  );
}, retry: (_, _) => null);
