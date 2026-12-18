import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sone_see_yar/core/extensions/payload_summary.dart';

import '../providers/favorites_providers.dart';

final favoritesOverviewProvider = FutureProvider.autoDispose((ref) async {
  final result = await ref.watch(favoritesRepositoryProvider).mine();
  return result.summaries(
    ['title', 'listing.title'],
    ['price_display', 'listing.price_display'],
  );
}, retry: (_, _) => null);
