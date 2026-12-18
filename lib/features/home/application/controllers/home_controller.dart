import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sone_see_yar/core/extensions/payload_summary.dart';

import '../providers/home_providers.dart';

final homeOverviewProvider = FutureProvider.autoDispose((ref) async {
  final result = await ref.watch(homeRepositoryProvider).feed();
  return result.summaries(['title'], ['price_display'], section: 'featured');
}, retry: (_, _) => null);
